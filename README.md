# Feedbox

Feedbox is a free, open-source feedback and roadmap board. Each product gets a public board where people post ideas and upvote them, and the owner moves ideas through Open, Planned, Building and Shipped and publishes a changelog. Signed-in people can also write to the owner (see "Contact the owner" below).

It is built with Next.js, Supabase and Vercel, and is the worked example for an article about the TRIAD protocol (Tracker-Recorded, Independently Approved Development).

Status: version 1. The board, idea pages, posting, voting, comments, sign-in by email link and the changelog are styled to the six designs in [`design/`](design/), and owners have their tools and the changelog editor (see "Owners" below).

## Run it locally

Needs Node 24 (see `.nvmrc`) and, for the local database, Docker. The app reads four settings, all explained in [`.env.example`](.env.example): `NEXT_PUBLIC_SUPABASE_URL`, `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY` (never a secret key), `FEEDBOX_BOARD_SLUG` (the one board this deployment shows, `lumen` locally) and, optionally, `NEXT_PUBLIC_SITE_URL`. A missing setting stops the app with `Missing environment variable <NAME>`.

```sh
npm ci
npm run e2e:supabase           # the local Supabase in Docker, with the demo board lumen
cp .env.example .env.local     # then paste the "Publishable" key that `npx supabase status` prints
npm run dev                    # http://localhost:3000
npm run lint
npm run typecheck
npm test
```

`.env.local` is never committed. Locally, sign-in emails do not leave the computer: Mailpit catches them (its address is in `npx supabase status`), sent as `Feedbox <feedbox@example.com>`.

With Docker running (for example `colima start`), the end-to-end tests and the tests of the SQL scripts:

```sh
npm run test:e2e       # Playwright, against the local database only
npm run test:checks    # every set-up script and check, against the local database only
```

## Set up your own Feedbox

A Feedbox deployment is one Next.js app on Vercel and one Supabase project for each environment (for example a Preview project and a Production project). Every value that is yours (project names, the board, the owner, addresses) is typed in a dashboard or into a script's block "values" in the Supabase SQL Editor; nothing in the repository needs editing. The general steps:

1. **Supabase project:** create it. In its dashboard: Authentication requires email confirmation; the two email templates are those in [`supabase/templates/`](supabase/templates/) (subjects in [`supabase/config.toml`](supabase/config.toml)); an SMTP sender of your own (Authentication, SMTP); the Site URL and Redirect URLs are your app's address.
2. **The database**, in the project's SQL Editor, in this order. Each script is pasted whole into a new query; a set-up script takes your values in its block "values" at the top (type them between the quotes, change nothing else), refuses with a plain message and changes nothing when a value is missing or the project is not in the state it expects, and is safe if pasted twice. Each has a read-only check beside it: run it right after, with the same values; it must say `PASS`.
   1. [`supabase/setup/project-marker.sql`](supabase/setup/project-marker.sql) (the project's name, for example `myapp-prod`), then [`project-marker-check.sql`](supabase/setup/project-marker-check.sql). Every later script checks this name, so nothing runs in the wrong project.
   2. The migrations in [`supabase/migrations/`](supabase/migrations/), oldest first, each file whole: `20261113000000_feedbox_v1.sql`, `20261118000000_board_owner_ids.sql`, `20261118120000_merge_undo.sql`, `20261119120000_messages.sql`, `20261206130000_message_key.sql`.
   3. [`supabase/setup/board.sql`](supabase/setup/board.sql) (the project's name, the board's slug, name, tagline and intro), then [`board-check.sql`](supabase/setup/board-check.sql).
3. **Vercel:** import the repository and set the four settings of [`.env.example`](.env.example) for each environment (see "Settings on Vercel" below), with the board's slug as `FEEDBOX_BOARD_SLUG`.
4. **The owner:** sign in once on the deployment and set a display name. Then, in the SQL Editor, [`supabase/setup/first-owner.sql`](supabase/setup/first-owner.sql) (the project's name, the board's slug and the email address the owner signs in with), then [`first-owner-check.sql`](supabase/setup/first-owner-check.sql). The email address stays in the SQL Editor; never save a copy with it in the repository.
5. **Later, when a person asks to be removed:** [`supabase/setup/remove-person.sql`](supabase/setup/remove-person.sql) (the project's name and the person's User UID), with [`remove-person-check.sql`](supabase/setup/remove-person-check.sql) before and after it (see "Privacy").

For a test project only, [`supabase/seed.sql`](supabase/seed.sql) adds the demo board `lumen` with invented people, ideas and votes (after step 2.2; the local database gets it on every reset).

`npm run test:checks` runs every set-up script and check against the local database in each state they can meet, wrong ones too (CI job `db`); a later migration updates the fingerprint the scripts expect, in the same pull request.

**The author's deployment, as the example:** Feedbox's own Supabase projects are `feedbox-preview` (with the demo board `lumen`) and `feedbox-prod` (the board `feedbox`), on Vercel at https://triad-feedbox-delta.vercel.app. They were set up before these general scripts existed, with scripts made for them; those are kept unchanged in [`supabase/history/nik/`](supabase/history/nik/), whose README says which of them still run there. Their dashboard settings are recorded in [docs/dashboard-settings.md](docs/dashboard-settings.md).

## Contact the owner

Every page's footer has **Contact the owner** (`/contact`). A signed-in person writes a message of up to 2,000 characters, for example a question or a request to be removed (see "Privacy"), and presses **Send message**; the page says "Your message was sent to the owner." A visitor is asked to sign in first. At most 5 messages per person per hour.

No email is sent. The message is stored in the database, and the board's owners read it on **Messages** (`/messages`), a page only they see: the header shows "Messages (2)" while two are unread. Each message shows its date, the sender's display name and the email address they sign in with, so the owner can answer from their own email, and **Mark as read** or **Mark as unread**. The form says so above the button: "The owner will see your name and the email address you sign in with, so they can answer you." Nobody else, not even the sender, reads a message through the app.

It is built as a small part with general names (the table `messages`, `lib/messages/`, the pages `app/contact/` and `app/messages/`), so it can be carried over to another app; [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md), section 8, says how.

## Owners

An owner of a board looks after it. On each idea's page an owner sees the **Owner tools** box, and can:

- **change the status**: Open, Planned, Building or Shipped, forward or back. An idea that is in a changelog entry stays Shipped;
- **merge** an idea into another one (a duplicate into the original). Everyone who voted for the duplicate gets a vote on the original, unless they had one already, so nobody counts twice; the comments move along and say where they came from; the duplicate's address then leads to the original. The form says what will happen before the button, and asks plainly: "Merge “…” into “…”? You can undo this from that idea's page.";
- **undo a merge**: on the original's page an owner sees "“<duplicate>” was merged into this idea." with an **Undo merge** button. The duplicate comes back on the board exactly as before, at the same address; everyone who had voted for it counts on it again; the original loses the votes it gained only through the merge (a person who had voted for both keeps a vote on each); the comments go back. What happened in between stays where it was made: a new vote or comment on the original stays there, and a vote someone removed in the meantime is not added back. A wrong merge never needs SQL. Merges made before the undo existed (task F6a) show the note without the button;
- while an owner merges or undoes, other people can go on voting and commenting: a vote or comment on an idea that is being merged waits for the merge and is then refused with a sentence that says where to vote or comment instead, and nothing anyone did is lost or counted twice (task F6b, `npm run test:races`);
- **hide or unhide** an idea, and each comment. Hidden things vanish for everyone else and stay visible to owners, marked "Hidden";
- **read the messages** people sent with Contact the owner, on `/messages` (see above);
- **see changes as they happen**: while an owner has the board or Messages open in a visible tab, new ideas, votes (and votes taken back), comments and messages show within about 5 seconds, and so does the count in "Messages (n)", without a reload. What the owner is typing and where they have scrolled stay as they were. The page asks the Feedbox server every 5 seconds whether anything changed (`/api/changes`, owners only; it answers with a marker, never content) and asks nothing while the tab is hidden. If Feedbox cannot be reached several times in a row, one quiet line says that live updates are paused; it goes away when they work again. Members' and visitors' pages do not change (task LU1);
- **write the changelog** at `/changelog/new` (from the button "Write a changelog entry" on the changelog page): a title, a release date, and one line for each Shipped idea that is not in the changelog yet. Publishing shows the entry on `/changelog` at once.

Owners also see hidden ideas in the board's lists. Everything an owner does goes through the owner functions in the database (`set_idea_status`, `merge_ideas`, `undo_merge`, `hide_idea`, `unhide_idea`, `hide_comment`, `unhide_comment`, `publish_changelog_entry`, `board_messages`, `set_message_read`), which check that the person owns the board.

**How a person becomes an owner:** only with reviewed SQL, never from the app. The person signs in once and sets a display name; then a script adds a row to `board_owners`, and a read-only check confirms it. A board's first owner: [`supabase/setup/first-owner.sql`](supabase/setup/first-owner.sql) with [`first-owner-check.sql`](supabase/setup/first-owner-check.sql) (see "Set up your own Feedbox", step 4). It refuses in the wrong project, refuses a person without a display name, refuses when the board already has an owner, and is safe if pasted twice. A further owner is a reviewed script of its own, like the author's: [`supabase/history/nik/production/owner-nik.sql`](supabase/history/nik/production/owner-nik.sql) (the board `feedbox` on Production) and [`supabase/history/nik/preview/owner-nik.sql`](supabase/history/nik/preview/owner-nik.sql) (the board `lumen` on the Preview), each with its check in [`supabase/history/nik/checks/`](supabase/history/nik/checks/).

## Privacy

What Feedbox stores, and where:

- **Supabase Auth** (part of the Supabase project): each person's email address, when they signed up and last signed in, and Supabase's own sign-in log. Only the project's administrators can read it. The app shows an email address in one place only: on the Messages page, to the owners of a board, the address of each person who sent that board a message, with that message (see "Contact the owner").
- **The Feedbox tables** (the same Supabase project): the display name the person chose (never an email address: a name with "@" is refused), and the ideas, votes and comments they wrote, each with its time. For owners also which ideas or comments they hid, which changelog entries they wrote, and which merges they made or undid. The messages a person sent to a board's owners, each with its time and whether an owner has read it. The merge log also keeps, for each merge, whose votes it moved, so the merge can be undone; nobody can read that part through the app, not even an owner.
- **The browser:** only the sign-in session, in HTTP-only cookies. No analytics, no tracking, no other cookies. An owner's open board or Messages page asks the Feedbox server every 5 seconds whether anything changed; that request carries the same session cookies and nothing else, and the answer holds no content.
- **Resend** sends the sign-in emails and keeps a log of what it sent, as its own terms say. **Vercel** hosts the app and keeps its request logs, as its own terms say.

Everything a person writes on a board (display name, ideas, comments, the number of votes) is public on that board, except what an owner has hidden.

**Removing a person on request.** The removal is a reviewed script, like every SQL in this project ("SQL is code" in [TRIAD.md](TRIAD.md)):

A person asks with **Contact the owner**; the owner sees their sign-in email with the message, so the right person can be found.

1. Find the person's **User UID** in the Supabase dashboard (the project, Authentication, Users, search by their email address). The email address itself is never written into the repository.
2. In the project's SQL Editor, paste [`supabase/setup/remove-person-check.sql`](supabase/setup/remove-person-check.sql) into a new query and type two values into its block "values": the project's name (as in its project marker) and the User UID. Run it: it says how much will go, as counts only, never the person's name or email address.
3. Paste [`supabase/setup/remove-person.sql`](supabase/setup/remove-person.sql) into a new query, type the same two values, and run it. It deletes the person; the database removes with them their profile, their ideas (with every vote, comment and changelog line on those ideas, also other people's), their votes and their comments, their votes in the merge log (so an undo of a merge does not bring them back), and their messages to the owners, and the vote and comment counts follow. What stays: everything other people wrote on other people's ideas, and the records of what the person did as an owner (a hidden comment or idea, a changelog entry, a merge or its undo), with only the link to them cleared.
4. Run the check again, with the same values: it must PASS. Never save a copy of either script with the values in a repository.

The script refuses, and changes nothing, when a value is missing or the User UID is not one, in the wrong project, on a database that does not match every migration, for a person who does not exist (or was removed already), for a person who owns a board (they are removed as an owner first), when someone else's idea was merged into one of theirs, or when it was pasted twice into one query. Its messages never repeat the person's name or email address.

**The author's deployment, as the example:** for `feedbox-preview` and `feedbox-prod`, each request is a reviewed copy of the template [`supabase/history/nik/people/remove-person.sql`](supabase/history/nik/people/remove-person.sql) and its check [`supabase/history/nik/checks/person-removal.sql`](supabase/history/nik/checks/person-removal.sql), saved as `remove-<date>.sql` and `person-removal-<date>.sql` beside them with only their block "request" changed (the project and the User UID; a unit test makes sure nothing else differs). They remove and keep exactly the same as the general scripts, and accept only those two project names.

Backups of the Supabase project, and the Resend and Vercel logs, keep older data until they expire under those services' own terms.

## Settings on Vercel

The four settings of [`.env.example`](.env.example), each of type Config (none is a secret), set once for Preview and once for Production (the Vercel project, Settings, Environment Variables). The author's values are the example:

| Setting | Value from | The author's Preview | The author's Production |
|---|---|---|---|
| `NEXT_PUBLIC_SUPABASE_URL` | Supabase dashboard: the project's URL, `https://<project ID>.supabase.co` | feedbox-preview's | feedbox-prod's |
| `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY` | Supabase dashboard, Project Settings, API Keys: the publishable key (`sb_publishable_...`) | feedbox-preview's | feedbox-prod's |
| `FEEDBOX_BOARD_SLUG` | the board's slug (`supabase/setup/board.sql`) | `lumen` | `feedbox` |
| `NEXT_PUBLIC_SITE_URL` | the Production address (optional; not set on Preview) | not set | `https://triad-feedbox-delta.vercel.app` |

`NEXT_PUBLIC_` values are built into the code, so a deployment sees a changed setting only after it is built again: push a new commit, or use Redeploy in Vercel.

Every other setting that lives only in a dashboard (Vercel, Supabase and Resend: email templates, the email sender, sign-in URLs) is recorded for the author's deployment, with who checked it and when, in [docs/dashboard-settings.md](docs/dashboard-settings.md) (the rule is in the section "Dashboard settings" of [TRIAD.md](TRIAD.md)). Secret values (the Resend keys) are never written down; they live only in the dashboards.

The two sign-in emails ("Confirm signup" for a person's first sign-in, "Magic Link" for every later one) are in [`supabase/templates/`](supabase/templates/); each Supabase project's dashboard must hold the same text.

## Is TRIAD ready?

Before a TRIAD session, one command runs 19 checks of every piece on the Mac: the Claude desktop app, Chrome, Claude Code, Node.js, the project, reports and Obsidian folders, Docker, the GitHub sign-in, SSH, the private reports repository, the required checks and the latest CI run on `main`, Vercel Production and its build of `main`, and the two Supabase projects (the Preview and the Production project, asked with no key).

It reads your folders, repositories, addresses and Supabase projects from a settings file outside the repository, made once from the example (no key or password goes in it):

```sh
mkdir -p ~/.config/triad
cp scripts/triad-ready.example.conf ~/.config/triad/triad-ready.conf   # then type your values
scripts/triad-ready.sh
```

It prints one `PASS` or `FAIL` line per check (each `FAIL` says what to do) and ends with `READY: all 19 checks passed.` or `NOT READY: K of 19 checks failed.` Without the settings file, or with a setting missing, it says which, runs no check and ends with `NOT READY`. It only reads: it changes, starts and signs in to nothing, and needs no key. See the header of [`scripts/triad-ready.sh`](scripts/triad-ready.sh).

The design brief and the six screen sources are in [`design/`](design/).

Licence: MIT, see [LICENSE](LICENSE).
