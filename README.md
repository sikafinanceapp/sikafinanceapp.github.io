# Sika: private personal finance

Sika tracks income and spending, your cash position, your statement of financial position, cash flow and net worth, in any currency. People you invite get their own private, encrypted space.

This guide takes you from nothing to a live website, one click at a time. Plan on about 45 minutes the first time. Everything here is free.

---

## What you are setting up

You need two free services:

- **Supabase** handles sign-in and stores the data. It is a database with a login system built in.
- **GitHub Pages** puts the app on the internet at an address like `https://yourname.github.io/sika/`.

There are three files:

- `index.html` is the whole app.
- `schema.sql` sets up the database. You run it once.
- `README.md` is this guide.

> **Try it first:** open `index.html` from GitHub Pages before you connect Supabase and it runs as a demo with sample data. Nothing is saved anywhere except that device.

---

## Step 1. Create your Supabase project

1. Go to **supabase.com** and click **Start your project**. Sign up with GitHub or an email address.
2. Click **New project**.
3. Fill in:
   - **Name:** `sika`
   - **Database password:** click **Generate a password**, then save it in a safe place. (You rarely need it, but don’t lose it.)
   - **Region:** the one closest to most of your users, for example **Canada (Central)**.
   - **Plan:** Free.
4. Click **Create new project** and wait 1 to 2 minutes until the dashboard appears.

## Step 2. Set up the database

1. In the left menu, click **SQL Editor**.
2. Click **New query** (or the **+** button).
3. Open `schema.sql` in any text editor (Notepad on Windows, TextEdit on Mac). Select everything (Ctrl+A or Cmd+A) and copy it.
4. Paste it into the Supabase query box.
5. Click **Run** (bottom right), or press Ctrl+Enter.
6. You should see **Success. No rows returned**. If Supabase warns that the query contains destructive operations, that refers to the safety lines that reset old security rules. Click **Run this query** to confirm.

You can run this file again later at any time. It only fixes or adds what’s missing and never deletes anyone’s data.

## Step 3. Copy your two keys

1. Click the **gear icon** (Project Settings) at the bottom of the left menu.
2. Open **API Keys**.
3. Copy the **Publishable key**. It starts with `sb_publishable_`. If you only see a **Legacy API Keys** tab, copy the **anon public** key instead. Either works.
4. Find the **Project URL**. It looks like `https://abcdefghijklmnop.supabase.co` and is shown under **Data API**, or when you click **Connect** at the top of the dashboard.

> **Never** use the key called **secret** or **service_role**. It bypasses all security and must never go into the app. The publishable key is designed to be public; the database rules from Step 2 do the protecting.

Keep both values in a note for Step 5.

## Step 4. Put the app on GitHub Pages

1. Go to **github.com** and sign in, or create a free account.
2. Click the **+** at the top right, then **New repository**.
3. **Repository name:** `sika`. Choose **Public**. (Public lets anyone check that the app’s code does what this guide says, which builds trust with your users.) Click **Create repository**.
4. On the new page, click **uploading an existing file**. Drag in `index.html`, `schema.sql` and `README.md`. Click **Commit changes**.
5. Click **Settings** (top of the repository), then **Pages** in the left menu.
6. Under **Build and deployment**, set **Source** to **Deploy from a branch**. Set **Branch** to **main** and the folder to **/ (root)**. Click **Save**.
7. Wait 1 to 2 minutes and refresh the page. Your address appears at the top, for example `https://kay-ansah.github.io/sika/`. Copy it.

## Step 5. Connect the app to Supabase

1. In your GitHub repository, click `index.html`.
2. Click the **pencil icon** (Edit this file) at the top right of the file.
3. Near the top you’ll see:

   ```js
   const CONFIG = {
     SUPABASE_URL: '',
     SUPABASE_KEY: '',
   ```

4. Paste your values **between the quote marks**, so it looks like this:

   ```js
     SUPABASE_URL: 'https://abcdefghijklmnop.supabase.co',
     SUPABASE_KEY: 'sb_publishable_xxxxxxxxxxxxxxxx',
   ```

   Keep the quote marks and the commas.
5. Click **Commit changes**, then **Commit changes** again in the box that appears.
6. Wait about a minute for GitHub Pages to update.

## Step 6. Tell Supabase where the app lives

1. Back in Supabase, open **Authentication** in the left menu, then **URL Configuration**.
2. Set **Site URL** to your GitHub Pages address, for example `https://kay-ansah.github.io/sika/`.
3. Under **Redirect URLs**, click **Add URL** and add the same address. Save.

This makes confirmation and password-reset emails send people back to your app.

## Step 7. Decide how sign-up emails work

Supabase’s built-in email is only meant for testing. It sends very few emails per hour and may only deliver to your own team’s addresses. You have two choices.

**Quick start (fine while you test):**

1. Go to **Authentication**, then **Sign In / Providers** (on some dashboards just **Providers**), then **Email**.
2. Turn **Confirm email** off and save.

People can then register without clicking an email link. Invite codes still control who can join.

**Recommended before you invite others (free, using Gmail):**

1. Create a Gmail account just for Sika, for example `sika.finance.app@gmail.com`.
2. In that Google account, open **Manage your Google Account**, then **Security**. Turn on **2-Step Verification**.
3. In the same Security page, search for **App passwords**. Create one named `Supabase` and copy the 16-letter password.
4. In Supabase, go to **Authentication**, then **Emails** (or **Email templates**), then **SMTP Settings**. Turn on **Enable custom SMTP** and fill in:
   - **Sender email:** your Sika Gmail address
   - **Sender name:** `Sika`
   - **Host:** `smtp.gmail.com`
   - **Port:** `465`
   - **Username:** your Sika Gmail address
   - **Password:** the 16-letter app password
5. Save. Password-reset emails now work for everyone. You can turn **Confirm email** back on if you like.

## Step 8. Create your own account (you become the administrator)

1. Open your GitHub Pages address on your phone or computer.
2. Tap **Create account**. Because you’re the first person, no invite code is needed, and this account automatically becomes the administrator.
3. Choose a strong password of at least 10 characters. A short sentence works well, such as `my cedi jar is full`.
4. **Save your recovery key.** Copy it into a password manager, or tap **Save as a file** and keep the file somewhere private. Write it on paper too if you like.
5. Enter your first name and main currency, then add your accounts with today’s balances.

> **Why the recovery key matters:** your records are locked with your password on your own device. Nobody, including you as the administrator, can open someone else’s records. So if a person forgets their password, only their recovery key can get them back in. Password plus recovery key both lost means the records are gone. That is the price of real privacy.

## Step 9. Invite people

1. In the app, open **Admin** (in the menu, or under **More** on a phone).
2. Under **Invite someone**, you can lock the invite to one email address, add a note and choose how many people can use it.
3. Tap **Create invite**, then **Copy link**, **WhatsApp** or **Email**.
4. The person opens the link. Their invite code is filled in for them and they create their own account.

In **Sign-up** you can switch between **Invite only** (safest) and **Open to anyone**. You can also post an announcement that everyone sees, for example about planned maintenance.

---

## Using Sika day to day

- **Every day (10 seconds):** tap **+** and record cash and card spending as it happens. Pick a category chip and save. Sika suggests the category once it has seen a shop before.
- **Once a month:**
  1. Download each bank and card statement as **CSV**, **Excel**, **OFX** or **QFX** from your bank’s website. Look for “Download transactions” or “Export”.
  2. Open **Import**, choose the account and drop the file in.
  3. Sika remembers each bank’s file layout, so step 2 of the import is usually already right.
  4. Purchases you already typed in are matched and skipped, so nothing is counted twice.
  5. Credit card payments are paired with the matching bank withdrawal into one transfer.
  6. Anything Sika isn’t sure about waits in **Review**. Choose once with **Remember** ticked and it sorts itself next time.
- **When values change:** on an investment, property or vehicle account, tap **Update value**. Sika records the change as a revaluation. It moves your net worth without counting as income.
- **Recurring items:** add rent, salary, loan payments and subscriptions under **Recurring**. They are recorded automatically the next time you open Sika on or after the due date.
- **Reports:** see the statement of financial position (with any comparison date), the statement of cash flows, the net worth trend, and income and spending by category. Each one exports to CSV.

## Moving from another money app

Export your history from the old app as CSV or Excel. Look in its settings for **Export** or **Backup**. In Sika, open **Import** and choose **From another money app**.

Sika recognizes the columns from Mint, YNAB, Monarch and most other apps. It matches their accounts and categories to yours and creates any that are missing. You can merge categories later under **Categories and rules**.

## What you, as the administrator, can and can’t see

**You can see:**

- Each person’s email, when they joined and when they were last active.
- How many encrypted records each person has.
- Totals across Sika: sessions, imports and storage used.

**You can’t see:**

- Anyone’s accounts, balances, transactions, categories, notes or reports.
- In the Supabase dashboard, those exist only as scrambled text, such as `v1.Xa9k…`.

This holds as long as the app’s code is the code in your public repository. Keeping the repository public is how your users can verify it.

## Making someone else an administrator

In Supabase, open **SQL Editor**, then **New query**, and run this with their email:

```sql
insert into public.admins (user_id)
select id from auth.users where email = 'their.email@example.com';
```

Adding a second administrator is a good idea, so Sika is never left without one.

## Updating the app later

When you receive a new version of `index.html`:

1. Open your current `index.html` on GitHub and copy your two `CONFIG` lines.
2. Upload the new file to replace the old one, or edit it and paste the new code in.
3. Put your two `CONFIG` lines back.
4. If the new version comes with a new `schema.sql`, run it again in the SQL Editor.

Nobody’s data is affected.

## If something goes wrong

**“That invite code isn’t valid…”**
The code has been used up, has expired, was revoked, or is locked to a different email. Create a new invite in **Admin**.

**Sign-up says “Check your email” but nothing arrives**
Set up Gmail sending (Step 7), or turn **Confirm email** off.

**“Couldn’t load the admin numbers”**
Run `schema.sql` again and make sure it finishes with **Success**.

**The page says to open Sika over https**
Use your GitHub Pages address. Opening the file directly from your computer won’t work, because encryption needs a secure address.

**Nothing loads after a quiet week**
Free Supabase projects pause after about a week without visitors. Open the Supabase dashboard and click **Restore project**.

**Someone forgot their password and lost their recovery key**
On the reset screen they can choose **I’ve lost my recovery key**. This starts a fresh, empty vault. Their old records can’t be recovered by anyone.

**“Delete my account” fails**
In Supabase, go to **Authentication**, then **Users**, find the person and delete them. Their records are removed automatically.

## Known limits of this first version

- **PDF statements:** not yet supported. Use your bank’s CSV or Excel download, which is usually next to the PDF.
- **Exchange rates:** today’s rates are used to convert every period. The rate on the original date isn’t kept yet.
- **Offline:** Sika needs an internet connection. Entries aren’t saved offline.
- **Budgets:** monthly only, in your main currency.
