# Install your own Feedbox

This guide takes you from nothing to your own Feedbox, a public board where people post ideas and vote, with you as its owner. Follow the steps in order; each one says what you should see before you go on.

- **Part A, on your computer** (about 15 minutes, plus the first download of the database images): the app and a local database, with your own board and you signed in as its owner. It needs no account anywhere.
- **Part B, hosted**: the same on Supabase (the database and sign-in) and Vercel (the app), so others can use it.
- **Part C**: removing a person who asks to be removed.

Nothing in the repository needs editing. Your own values (names, addresses, keys) go into dashboards, into your own `.env.local` (never committed), or into the block "values" at the top of a set-up script.

**If a step fails:** every set-up script refuses with a plain message and changes nothing. Read the message, fix what it says, and run the step again. Every check script ends with a row `0 | overall | PASS` or `FAIL`; on a FAIL, read the rows marked FAIL. (Their last sentence, "send this result to Claude.ai", is the author's own routine; you can ignore it.)

## Part A: on your computer

### A1. What you need

- **Git**.
- **Node.js 24**: the version in `.nvmrc`. With [nvm](https://github.com/nvm-sh/nvm), `nvm install` in the project folder installs and uses it. Check with `node -v`: it prints `v24.` followed by more numbers.
- **A container runtime** for the local database: Docker Desktop, or on a Mac OrbStack or colima. See Supabase's [CLI getting started](https://supabase.com/docs/guides/local-development/cli/getting-started) page. It must be running: `docker info` prints details, not an error.
- **The project folder inside your home folder** (for example `~/code/feedbox`). The local database reads the email templates from the project folder, and colima, for one, shares only your home folder with its containers. In a folder it does not share, the sign-in emails arrive with a broken link (it points to `../`).
- **The Supabase command-line tool comes with the project.** You run it as `npx supabase …` and do not install it separately.

### A2. Get the code

On GitHub, fork this repository to your own account (you need the fork for Vercel in Part B). Then:

```sh
git clone <your fork's address> feedbox
cd feedbox
nvm install        # if you use nvm; then check: node -v
npm ci
```

`npm ci` prints a line `added … packages`. Warnings after it (about `npm audit`, or `allow-scripts` and `fsevents`) do not stop anything here.

### A3. Start the local database

```sh
npm run e2e:supabase
```

This starts the local Supabase in your container runtime, with only the parts Feedbox needs. The first time, it downloads the images, which takes several minutes. Later starts take seconds. It ends with a table that includes `Project URL` and `Publishable`.

It also loads a demo board, `lumen`, with invented people. You do not need it, so start from an empty database, exactly as a new hosted project is:

```sh
npx supabase db reset --no-seed
```

It ends with `Finished supabase db reset`. The database now has every Feedbox migration (`supabase/migrations/`) and nothing else: no board and no people.

### A4. Your board, in the local database

Feedbox's set-up scripts are in `supabase/setup/`. Each takes your values in a block at its top:

```sql
-- values:begin (type your values between the quotes; change nothing else)
  v_name constant text := '';  -- ...
-- values:end
```

Copy the scripts to a folder **outside** the repository, so your values are never committed:

```sh
mkdir -p ../feedbox-sql
cp supabase/setup/*.sql ../feedbox-sql/
```

Open each copy in a text editor when its step comes, type your values between the quotes `''` in its block "values", save it, and run it as shown. Each run prints `Target: local stack (127.0.0.1:55422)`, then: for a check, a table; for a changing script, `DO` when it worked, or an `ERROR:` with `Refused: …` that says what is wrong.

Choose two names now:
- a **project name** for the local database, for example `myfeedbox-local`: 2 to 40 lowercase letters, digits and dashes, and not `local`;
- a **slug** for your board, for example `myapp`: the same rule.

1. **Mark the project.** In `../feedbox-sql/project-marker.sql`, type the project name. Then in `project-marker-check.sql` type the same, and run both:

   ```sh
   npx supabase db query --file ../feedbox-sql/project-marker.sql
   npx supabase db query --file ../feedbox-sql/project-marker-check.sql
   ```

   The check shows `0 | overall | PASS | PASS: all 2 checks passed.` Every later script reads this name and refuses in a project with another name.
2. **The migrations** were applied by `db reset` in A3, so there is nothing to run here. In Part B you paste them yourself.
3. **The board.** In `board.sql` type the project name, the slug, the board's name (for example `MyApp`), a tagline (one line, may stay empty) and an intro (a short paragraph, may stay empty). In `board-check.sql` type the same five values. Run both:

   ```sh
   npx supabase db query --file ../feedbox-sql/board.sql
   npx supabase db query --file ../feedbox-sql/board-check.sql
   ```

   The check shows `PASS: all 4 checks passed.`

### A5. The app's settings

```sh
cp .env.example .env.local
npx supabase status
```

Open `.env.local` in a text editor. It explains each of its four settings. Here:
- `NEXT_PUBLIC_SUPABASE_URL`: leave it as it is. It is the `Project URL` that `npx supabase status` printed, `http://127.0.0.1:55421`.
- `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY=`: paste the `Publishable` key it printed, the one starting `sb_publishable_`. Never paste the `Secret` key here or anywhere in the app.
- `FEEDBOX_BOARD_SLUG=lumen`: replace `lumen` (the demo board) with your slug, for example `FEEDBOX_BOARD_SLUG=myapp`.
- `NEXT_PUBLIC_SITE_URL=`: leave it empty.

### A6. Run the app and sign in

```sh
npm run dev
```

1. Open http://localhost:3000. You see your board: its tagline (or, without one, its name) as the heading, your intro, and no ideas yet. The header says `Viewing as visitor`.
2. Click **Sign in**, type any email address (for example `you@example.com`; locally no email leaves your computer), and click **Send me a link**. The page says `Check your email`.
3. Open **Mailpit**, which catches the local emails, at the address `npx supabase status` prints under `Mailpit` (`http://127.0.0.1:55424`). Open the email `Your first Feedbox sign-in link` and click its link.
4. The page `Finish signing in` opens. Click **Finish signing in**.
5. Feedbox asks for the **name shown with your ideas** (a name, not an email address). Type one and click **Continue**. The header now shows `Signed in as` and your name.

### A7. Make yourself the owner

In `../feedbox-sql/first-owner.sql`, type the project name, the slug and the email address you signed in with. In `first-owner-check.sql` type the same three values. Run both:

```sh
npx supabase db query --file ../feedbox-sql/first-owner.sql
npx supabase db query --file ../feedbox-sql/first-owner-check.sql
```

The check shows `PASS: all 5 checks passed.` Reload the board: the header says `Signed in as owner`, and the header has **Messages**, which only an owner sees. Part A is done.

To stop: press Ctrl+C where `npm run dev` runs, then `npx supabase stop`. Your local data stays for the next `npm run e2e:supabase`.

**Optional, the tests:** `npm run lint`, `npm run typecheck` and `npm test` need nothing else. `npm run test:e2e` and `npm run test:checks` reset the local database to the demo board, so run them only when you no longer need your local board.

## Part B: hosted, on Supabase and Vercel

You need a Supabase account, a Vercel account (both have free plans) and your fork on GitHub. You also need a way to send sign-in emails: an email sending provider that offers SMTP, with a domain you may send from. Resend is one example, not a requirement.

Part B was written against the documentation pages it names, not tried on a new account. If a screen looks different from what is described here, the linked page is the reference.

One Supabase project serves one deployment. For a separate test environment (Vercel's Previews), make a second Supabase project the same way, with its own project name, and set Vercel's Preview settings to it (B5).

### B1. A Supabase project

1. In the [Supabase Dashboard](https://supabase.com/dashboard/new), create a new project. Choose a region near your users and a strong database password, and keep the password in your password manager; Feedbox itself never needs it. See [Getting started](https://supabase.com/docs/guides/getting-started). *Not checked:* the other options on the creation screen. Leave them at their defaults: the migrations set every permission and row-level security rule they need themselves, and the checks in B3 confirm the result.
2. Note two things from the project's **Connect** dialog, or from **Settings > API Keys** ([API keys](https://supabase.com/docs/guides/api/api-keys)):
   - the **Project URL**, `https://<project ID>.supabase.co`;
   - the **publishable key**, starting `sb_publishable_`.

   Never use a secret key (`sb_secret_…`) for Feedbox. The app needs none.

### B2. The project's sign-in settings

All in the project's dashboard, under **Authentication**:

1. **Confirm email: on.** On the Auth Providers page, Email. See [General configuration](https://supabase.com/docs/guides/auth/general-configuration) and [Email templates](https://supabase.com/docs/guides/auth/auth-email-templates), which name this page and setting. A new person's first sign-in then gets the "Confirm sign up" email. *Not checked:* whether it is on by default; the documentation does not say, so look.
2. **Email templates** ([Email templates](https://supabase.com/docs/guides/auth/auth-email-templates)): two of them, each with a subject and a body.
   - **Confirm sign up:** subject `Your first Feedbox sign-in link`; the body is the whole of [`supabase/templates/confirmation.html`](supabase/templates/confirmation.html).
   - **Magic link** (the documentation calls it "Magic link or OTP"): subject `Your Feedbox sign-in link`; the body is the whole of [`supabase/templates/magic_link.html`](supabase/templates/magic_link.html).

   Paste each file unchanged. Its link goes to Feedbox's own `/auth/confirm` page, which signs in only when the person presses the button, so an email scanner that opens links cannot use them up. (These are the same subjects and bodies that `supabase/config.toml` gives the local database.)
3. **SMTP** ([Custom SMTP](https://supabase.com/docs/guides/auth/auth-smtp)): turn on custom SMTP and fill in the sender email (an address at your sending domain), the sender name (for example `Feedbox`), and your provider's host, port, username and password.
   - The built-in email service delivers only to the project team's own addresses, at 2 emails an hour, and is not meant for production, so others could not sign in without this.
   - For Resend, the values are on its page [Send with Supabase SMTP](https://resend.com/docs/send-with-supabase-smtp): host `smtp.resend.com`, port `465`, username `resend`, and the password is a Resend API key. That key is a secret: it goes only into this dashboard field.
4. **URL Configuration** ([Redirect URLs](https://supabase.com/docs/guides/auth/redirect-urls)):
   - **Site URL:** your app's address. You know it after B5: first leave the default, then come back and set it.
   - **Redirect URLs:** `https://<your app's address>/**`. For a test project that serves Vercel's Previews and your computer, add `http://localhost:3000/**` and the Vercel pattern `https://*-<team-or-account-slug>.vercel.app/**` instead.

### B3. The database, in the SQL Editor

Open the project's **SQL Editor**, which the [Database overview](https://supabase.com/docs/guides/database/overview) links to. *Not checked:* Supabase has no documentation page for the editor itself (its old address now answers "not found").

For each file below, in this order:
1. Click **+ New query** and paste the whole file. For a set-up script, paste from your copy in `../feedbox-sql/` or type the values into the editor; never save your values in the repository.
2. Check that the editor shows the first line (`-- <path> | <N> lines | last line: …`) and, at the bottom, the last line it names.
3. Click **Run**.

Choose a project name for this project, for example `myfeedbox-prod` (2 to 40 lowercase letters, digits and dashes, not `local`).

1. [`supabase/setup/project-marker.sql`](supabase/setup/project-marker.sql) (the project name), then [`project-marker-check.sql`](supabase/setup/project-marker-check.sql) with the same value: `PASS`.
2. The seven migrations in [`supabase/migrations/`](supabase/migrations/), oldest first, each file whole and unchanged, each in its own new query:
   - `20261113000000_feedbox_v1.sql`
   - `20261118000000_board_owner_ids.sql`
   - `20261118120000_merge_undo.sql`
   - `20261119120000_messages.sql`
   - `20261206130000_message_key.sql`
   - `20261208120000_post_key.sql`
   - `20261209180000_edit_idea.sql`

   Each must run without an error.
3. [`supabase/setup/board.sql`](supabase/setup/board.sql) (the project name, slug, name, tagline, intro), then [`board-check.sql`](supabase/setup/board-check.sql) with the same values: `PASS`. This check also confirms that all seven migrations are applied unchanged.

### B4. Vercel

1. In Vercel, add a new project from your fork on GitHub ([Getting started with Vercel](https://vercel.com/docs/getting-started-with-vercel): the New Project page, connect GitHub, select the repository). Vercel builds Next.js apps without extra settings. *Not checked:* that the import screen detects Next.js by itself; the page describes this only for the command-line tool.
2. Before or right after the first deployment, set the four settings as **Environment Variables** of the project ([Environment variables](https://vercel.com/docs/environment-variables)), for the Production environment:

   | Name | Value |
   |---|---|
   | `NEXT_PUBLIC_SUPABASE_URL` | the Project URL from B1 |
   | `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY` | the publishable key from B1 |
   | `FEEDBOX_BOARD_SLUG` | your board's slug from B3 |
   | `NEXT_PUBLIC_SITE_URL` | your app's Production address, for example `https://myfeedbox.vercel.app` (after the first deployment you know it) |

   A change applies only to new deployments, so **redeploy** after setting or changing them. If a setting is missing, the app stops with `Missing environment variable <NAME>`.
3. Deployments from the Production Branch (usually `main`) are Production; other branches get Previews ([Environments](https://vercel.com/docs/deployments/environments)). New projects protect Previews with Vercel Authentication ([Deployment protection](https://vercel.com/docs/deployment-protection)), so only your Vercel team sees them.
4. Go back to B2, step 4: set the Site URL and Redirect URLs to your Production address.

### B5. Previews (optional)

For Previews with their own data, make a second Supabase project with B1 to B3 (another project name, for example `myfeedbox-preview`). Set the Preview environment's three settings in Vercel to that project and its board, and leave `NEXT_PUBLIC_SITE_URL` unset for Previews: the sign-in link then returns to the Preview's own address.

### B6. You as the owner

1. Open your app's address. You see your board, with `Viewing as visitor`.
2. Sign in with your email address (**Sign in**, **Send me a link**). Open the email, click its link, click **Finish signing in**, and type the name shown with your ideas.
3. In the SQL Editor: [`supabase/setup/first-owner.sql`](supabase/setup/first-owner.sql) (the project name, the slug, and the email address you signed in with), then [`first-owner-check.sql`](supabase/setup/first-owner-check.sql) with the same values: `PASS`. The email address stays in the SQL Editor; neither script repeats it in a message.
4. Reload your board: `Signed in as owner`. Feedbox is installed.

More owners for a board are not part of this set-up: `first-owner.sql` makes only the first one.

## Part C: removing a person on request

A person asks with **Contact the owner**, at the foot of every page. As the owner you see their sign-in email address with their message, so you can find the right person.

1. In the Supabase dashboard, **Authentication > Users** ([Users](https://supabase.com/docs/guides/auth/users)), find the person by their email address and copy their user ID, the **User UID**. *Not checked:* the exact label of the ID in that list; the documentation names the field `id`. Locally, where there is no dashboard: `npx supabase db query "select id, email from auth.users"` lists everyone's ID with their email address.
2. In the SQL Editor (locally: `npx supabase db query --file …` on a copy, as in A4), run [`supabase/setup/remove-person-check.sql`](supabase/setup/remove-person-check.sql) with the project name and the User UID. Before the removal it says `FAIL`, and that is expected: row 3, "person removed", counts what will go (ideas, votes, comments, messages). It never shows a name or an email address.
3. Run [`supabase/setup/remove-person.sql`](supabase/setup/remove-person.sql) with the same two values.
   - **What goes:** the person, their profile, their ideas (with every vote, comment and changelog line on them, also other people's), their votes and comments, their votes in the merge log, and their messages. The vote and comment counts follow.
   - **What stays:** everything other people wrote elsewhere, and the records of what the person did as an owner, with only the link to them cleared.
   - **It refuses** for a person who owns a board, or into one of whose ideas another person's idea was merged. Those cases need a reviewed script of their own.
4. Run the check again: `PASS`.

Backups of the Supabase project, and the logs of your email provider and of Vercel, keep older data until they expire under those services' own terms.

## What is where

- `INSTALL.md` (this file): installing.
- [`README.md`](README.md): what Feedbox does, owners, privacy, and how the project is built and tested.
- [`.env.example`](.env.example): the app's four settings.
- [`supabase/setup/`](supabase/setup/): the set-up scripts and their checks.
- [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md): how the parts connect.
