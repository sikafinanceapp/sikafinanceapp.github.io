-- =====================================================================
--  SIKA · database setup
--  Paste this whole file into Supabase > SQL Editor > New query > Run.
--  Safe to run again later: it only adds what is missing and refreshes
--  the functions and security rules.
--
--  What this database stores:
--   * records  : each person's financial data, ENCRYPTED on their device.
--                The database (and you, as its owner) only see scrambled text.
--   * vaults   : each person's locked data key (useless without their
--                password or recovery key).
--   * profiles : email, join date, last visit (for the admin console).
--   * events   : simple usage counts (sessions, imports) with no financial data.
--   * invites  : invite codes you create in the Admin screen.
-- =====================================================================

-- ---------- 1. Tables -------------------------------------------------
create table if not exists public.app_settings (
  key text primary key,
  value jsonb not null,
  updated_at timestamptz not null default now()
);
insert into public.app_settings (key, value) values
  ('registration_mode', '"invite"'::jsonb),
  ('announcement', '""'::jsonb)
on conflict (key) do nothing;

create table if not exists public.admins (
  user_id uuid primary key references auth.users (id) on delete cascade,
  created_at timestamptz not null default now()
);

create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  email text,
  created_at timestamptz not null default now(),
  last_seen timestamptz
);

create table if not exists public.vaults (
  user_id uuid primary key references auth.users (id) on delete cascade,
  wrapped_dek text not null,
  recovery_dek text not null,
  kdf jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.records (
  id uuid primary key,
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  kind text not null check (kind in ('settings', 'account', 'category', 'txn', 'rule', 'budget', 'recurring', 'import')),
  payload text not null check (length(payload) < 400000),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists records_user_idx on public.records (user_id, created_at);

create table if not exists public.events (
  id bigint generated always as identity primary key,
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  event text not null,
  qty integer not null default 1,
  created_at timestamptz not null default now()
);
create index if not exists events_time_idx on public.events (created_at);

create table if not exists public.invites (
  code text primary key,
  email text,
  note text,
  max_uses integer not null default 1,
  uses integer not null default 0,
  expires_at timestamptz,
  revoked boolean not null default false,
  created_by uuid references auth.users (id) on delete set null,
  created_at timestamptz not null default now()
);

-- ---------- 2. Helper functions ---------------------------------------
create or replace function public.is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.admins where user_id = auth.uid());
$$;

create or replace function public.set_updated_at() returns trigger
language plpgsql set search_path = public as $$
begin
  new.updated_at = now();
  return new;
end $$;

drop trigger if exists records_set_updated on public.records;
create trigger records_set_updated before update on public.records
  for each row execute function public.set_updated_at();

-- Runs whenever someone signs up. Enforces invite codes and makes the
-- very first person the administrator.
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  v_first boolean;
  v_mode text;
  v_code text := upper(trim(coalesce(new.raw_user_meta_data ->> 'invite_code', '')));
  v_inv public.invites%rowtype;
begin
  select not exists (select 1 from public.profiles) into v_first;
  select coalesce((select value #>> '{}' from public.app_settings where key = 'registration_mode'), 'invite') into v_mode;

  if not v_first and v_mode <> 'open' then
    select * into v_inv from public.invites where code = v_code for update;
    if not found
       or v_inv.revoked
       or v_inv.uses >= v_inv.max_uses
       or (v_inv.expires_at is not null and v_inv.expires_at < now())
       or (coalesce(v_inv.email, '') <> '' and lower(v_inv.email) <> lower(new.email)) then
      raise exception 'INVITE_INVALID: a valid invite code is required';
    end if;
    update public.invites set uses = uses + 1 where code = v_code;
  end if;

  insert into public.profiles (id, email) values (new.id, new.email);
  if v_first then
    insert into public.admins (user_id) values (new.id) on conflict do nothing;
  end if;
  return new;
end $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- Settings anyone may read before signing in (no personal data).
create or replace function public.get_public_settings() returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object(
    'registration_mode', coalesce((select value #>> '{}' from public.app_settings where key = 'registration_mode'), 'invite'),
    'announcement',      coalesce((select value #>> '{}' from public.app_settings where key = 'announcement'), ''),
    'setup',             not exists (select 1 from public.profiles)
  );
$$;

create or replace function public.touch_session() returns void
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then return; end if;
  update public.profiles set last_seen = now() where id = auth.uid();
  insert into public.events (user_id, event) values (auth.uid(), 'session');
end $$;

create or replace function public.log_event(p_event text, p_qty integer default 1) returns void
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null or p_event not in ('import', 'export') then return; end if;
  insert into public.events (user_id, event, qty)
  values (auth.uid(), p_event, greatest(0, least(coalesce(p_qty, 1), 100000)));
end $$;

-- Lets a person delete their own account and every record with it.
create or replace function public.delete_my_account() returns void
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'NOT_SIGNED_IN'; end if;
  if public.is_admin() and (select count(*) from public.admins) = 1 and (select count(*) from public.profiles) > 1 then
    raise exception 'LAST_ADMIN: make someone else an admin first';
  end if;
  delete from auth.users where id = auth.uid();
end $$;

-- ---------- 3. Admin console (counts only, never financial data) -------
create or replace function public.admin_overview() returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare r jsonb;
begin
  if not public.is_admin() then raise exception 'NOT_ADMIN'; end if;
  select jsonb_build_object(
    'users_total',     (select count(*) from public.profiles),
    'users_new_30d',   (select count(*) from public.profiles where created_at > now() - interval '30 days'),
    'active_7d',       (select count(*) from public.profiles where last_seen > now() - interval '7 days'),
    'active_30d',      (select count(*) from public.profiles where last_seen > now() - interval '30 days'),
    'vaults',          (select count(*) from public.vaults),
    'records_total',   (select count(*) from public.records),
    'records_30d',     (select count(*) from public.records where created_at > now() - interval '30 days'),
    'records_by_kind', (select coalesce(jsonb_object_agg(kind, n), '{}'::jsonb)
                          from (select kind, count(*) as n from public.records group by kind) k),
    'storage_bytes',   (select coalesce(sum(length(payload)), 0) from public.records),
    'imports_total',   (select count(*) from public.events where event = 'import'),
    'imported_rows',   (select coalesce(sum(qty), 0) from public.events where event = 'import'),
    'sessions_30d',    (select count(*) from public.events where event = 'session' and created_at > now() - interval '30 days'),
    'invites_open',    (select count(*) from public.invites
                          where not revoked and uses < max_uses and (expires_at is null or expires_at > now())),
    'signups_by_month', (select coalesce(jsonb_agg(jsonb_build_object('m', m, 'n', n) order by m), '[]'::jsonb) from (
                          select to_char(date_trunc('month', created_at), 'YYYY-MM') as m, count(*) as n
                          from public.profiles where created_at > now() - interval '12 months' group by 1) s),
    'activity_by_day', (select coalesce(jsonb_agg(jsonb_build_object('d', d, 'users', u, 'sessions', ss) order by d), '[]'::jsonb) from (
                          select to_char(created_at, 'YYYY-MM-DD') as d, count(distinct user_id) as u,
                                 count(*) filter (where event = 'session') as ss
                          from public.events where created_at > now() - interval '30 days' group by 1) a)
  ) into r;
  return r;
end $$;

create or replace function public.admin_users()
returns table (u_email text, u_joined timestamptz, u_last_seen timestamptz, u_records bigint, u_has_vault boolean, u_is_admin boolean)
language sql stable security definer set search_path = public as $$
  select p.email, p.created_at, p.last_seen,
         (select count(*) from public.records r where r.user_id = p.id),
         exists (select 1 from public.vaults v where v.user_id = p.id),
         exists (select 1 from public.admins a where a.user_id = p.id)
  from public.profiles p
  where public.is_admin()
  order by p.created_at desc;
$$;

create or replace function public.admin_set_setting(p_key text, p_value text) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'NOT_ADMIN'; end if;
  if p_key not in ('registration_mode', 'announcement') then raise exception 'UNKNOWN_SETTING'; end if;
  if p_key = 'registration_mode' and p_value not in ('invite', 'open') then raise exception 'BAD_VALUE'; end if;
  insert into public.app_settings (key, value, updated_at)
  values (p_key, to_jsonb(left(coalesce(p_value, ''), 500)), now())
  on conflict (key) do update set value = excluded.value, updated_at = now();
end $$;

-- ---------- 4. Row-level security: everyone sees only their own rows ---
alter table public.app_settings enable row level security;
alter table public.admins       enable row level security;
alter table public.profiles     enable row level security;
alter table public.vaults       enable row level security;
alter table public.records      enable row level security;
alter table public.events       enable row level security;
alter table public.invites      enable row level security;

drop policy if exists "own profile" on public.profiles;
create policy "own profile" on public.profiles for select using (id = auth.uid());

drop policy if exists "own vault select" on public.vaults;
drop policy if exists "own vault insert" on public.vaults;
drop policy if exists "own vault update" on public.vaults;
drop policy if exists "own vault delete" on public.vaults;
create policy "own vault select" on public.vaults for select using (user_id = auth.uid());
create policy "own vault insert" on public.vaults for insert with check (user_id = auth.uid());
create policy "own vault update" on public.vaults for update using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "own vault delete" on public.vaults for delete using (user_id = auth.uid());

drop policy if exists "own records select" on public.records;
drop policy if exists "own records insert" on public.records;
drop policy if exists "own records update" on public.records;
drop policy if exists "own records delete" on public.records;
create policy "own records select" on public.records for select using (user_id = auth.uid());
create policy "own records insert" on public.records for insert with check (user_id = auth.uid());
create policy "own records update" on public.records for update using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "own records delete" on public.records for delete using (user_id = auth.uid());

drop policy if exists "admins manage invites" on public.invites;
create policy "admins manage invites" on public.invites for all using (public.is_admin()) with check (public.is_admin());
-- admins, app_settings and events have no policies on purpose:
-- they are only reachable through the functions above.

-- ---------- 5. Permissions ---------------------------------------------
grant usage on schema public to anon, authenticated;
revoke all on public.app_settings, public.admins, public.profiles, public.vaults,
              public.records, public.events, public.invites from anon, authenticated;
grant select on public.profiles to authenticated;
grant select, insert, update, delete on public.vaults, public.records, public.invites to authenticated;

revoke execute on function public.is_admin(), public.admin_overview(), public.admin_users(),
  public.admin_set_setting(text, text), public.delete_my_account(), public.touch_session(),
  public.log_event(text, integer), public.get_public_settings() from public, anon;
grant execute on function public.get_public_settings() to anon, authenticated;
grant execute on function public.is_admin(), public.admin_overview(), public.admin_users(),
  public.admin_set_setting(text, text), public.delete_my_account(), public.touch_session(),
  public.log_event(text, integer) to authenticated;

-- Done. You should see "Success. No rows returned".
