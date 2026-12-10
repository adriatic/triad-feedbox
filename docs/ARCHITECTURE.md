# Feedbox architecture

How the parts of Feedbox connect, written from the code at commit `1a13023` (tag `f5`, task A1).

Every statement names the file it comes from, so it can be checked line by line. Line numbers refer to `1a13023`, except in the parts updated by task O2 (the Owner mark for everyone), task F6 (the owner tools and the changelog editor), task CT1 (contact the owner) and tasks LU1 and LU2 (live updates for owners), which name files and functions instead, or the lines of their own migration. Five short names are used throughout:

- **the migration** means `supabase/migrations/20261113000000_feedbox_v1.sql`, the Feedbox v1 migration;
- **the O2 migration** means `supabase/migrations/20261118000000_board_owner_ids.sql` (task O2, decision F5-D1);
- **the CT1 migration** means `supabase/migrations/20261119120000_messages.sql` (task CT1, messages to the owner);
- **the OSF3 migration** means `supabase/migrations/20261206130000_message_key.sql` (task OSF3, a message sent twice is stored once);
- **the OSF4c migration** means `supabase/migrations/20261208120000_post_key.sql` (task OSF4c, an idea or a comment posted twice is stored once);
- **the EDIT1 migration** means `supabase/migrations/20261209180000_edit_idea.sql` (task EDIT1, editing an idea's title and details);
- **data.ts** means `lib/supabase/data.ts`.

If this file and the code disagree, the code is right and this file has a fault. CLAUDE.md requires every task that changes how the parts connect to update this file in the same pull request.

## Contents

1. [The parts](#1-the-parts)
2. [Who talks to whom](#2-who-talks-to-whom)
3. [The paths](#3-the-paths)
4. [Keys: which key is used where](#4-keys-which-key-is-used-where)
5. [Rules that hold everywhere](#5-rules-that-hold-everywhere)
6. [Where settings live](#6-where-settings-live)
7. [Not built yet, and open decisions](#7-not-built-yet-and-open-decisions)
8. [The messages part (to carry over to another app)](#8-the-messages-part-to-carry-over-to-another-app)

## 1. The parts

### 1.1 The visitor's browser

- **What it gets:** the HTML that the app's server renders, and the app's JavaScript bundle.
- **No Supabase client:** the browser talks only to the app; it never calls Supabase itself.
  - No component imports a Supabase client. The files that use Supabase are all server code: `app/**/page.tsx`, `app/**/actions.ts`, `app/auth/sign-out/route.ts`, `proxy.ts`, data.ts, since task CT1 `lib/messages/data.ts`, and since task LU1 `app/api/changes/route.ts` and `lib/live/data.ts`. `app/ideas/new/PostIdeaForm.tsx:14` and `components/Header.tsx:5` import only TypeScript types from data.ts, and types are removed at build time.
  - The browser client `lib/supabase/browser.ts` was deleted in task F5b.
  - A build of this code (A1, 2026-11-18) has no Supabase address, no key and no Supabase client in `.next/static/`, the files sent to the browser.
- **Browser code that does work** (the `"use client"` files):
  - The vote button: `components/VoteButton.tsx`, `components/useVote.ts`.
  - The search box: `components/SearchBox.tsx`.
  - The sort menu: `components/SortMenu.tsx`.
  - The forms: `app/ideas/new/PostIdeaForm.tsx`, `app/ideas/[id]/CommentForm.tsx` (since task OSF4c with the time limit of `components/useAnswerTimeLimit.ts`, 3.4), `app/sign-in/SignInForm.tsx`, `app/auth/confirm/ConfirmForm.tsx`, `app/welcome/WelcomeForm.tsx`, and since task CT1 `app/contact/ContactForm.tsx` and `app/messages/MarkButton.tsx`.
  - The header and footer, which know the current page: `components/Header.tsx`, `components/Footer.tsx`.
  - Dates: `components/LocalDate.tsx`.
  - Live updates for owners (task LU1): `components/LiveUpdates.tsx`, with its timing in `lib/live/poller.ts`. It asks the app's own `GET /api/changes`, never Supabase (3.12).
- **What it keeps:** only the session cookies that the server sets (see 3.7).

### 1.2 The Next.js app (on Vercel)

Next.js 16, App Router (`package.json`). It has five kinds of server code:

| Kind | Files | What it does |
|---|---|---|
| Pages (server components) | `app/page.tsx` (the board), `app/ideas/[id]/page.tsx`, `app/ideas/new/page.tsx`, `app/changelog/page.tsx`, `app/changelog/new/page.tsx`, `app/contact/page.tsx` and `app/messages/page.tsx` (task CT1), `app/sign-in/page.tsx`, `app/auth/confirm/page.tsx`, `app/welcome/page.tsx`, `app/not-found.tsx`, `app/layout.tsx` | Read from Supabase on the server and render HTML |
| Server actions (`"use server"`) | `app/ideas/new/actions.ts` (`postIdea`, `findSimilar`), `app/ideas/[id]/actions.ts` (`addComment`), `app/ideas/[id]/owner-actions.ts` (`changeStatus`, `mergeInto`, `setIdeaHidden`, `setCommentHidden`; task F6; `undoMerge`, task F6a), `app/changelog/new/actions.ts` (`publishEntry`; task F6), `app/contact/actions.ts` (`sendToOwner`; task CT1), `app/messages/actions.ts` (`markMessage`; task CT1), `components/vote-action.ts` (`vote`), `app/sign-in/actions.ts` (`sendLink`), `app/auth/confirm/actions.ts` (`finishSignIn`), `app/welcome/actions.ts` (`saveDisplayName`) | Called by the browser's forms and buttons; they run on the server and call Supabase |
| Route handlers | `app/auth/sign-out/route.ts`; `app/api/changes/route.ts` (task LU1) | Sign-out: `POST` signs out, `GET` answers 405. Changes: `GET` answers an owner of the board with the board's change marker, anyone else with a refusal in words (3.12) |
| Proxy (Next.js 16's name for middleware) | `proxy.ts` | Runs before every page request: refreshes the session cookies and sends a person without a display name to /welcome |
| Server-side Supabase access | `lib/supabase/server.ts` (the client), data.ts (all reads, and the vote write), `lib/messages/data.ts` (the messages part, task CT1), `lib/live/data.ts` (the rows of the change marker, task LU1), `lib/supabase/env.ts` (settings), `lib/supabase/site.ts` (the site's own address) | The only way the app reaches Supabase |

**The core library:** `lib/feedbox/` is pure TypeScript with no Supabase or Next.js imports (`eslint.config.mjs`, `no-restricted-imports`). It holds the rules the screens share: permissions, validation, sorting, tab counts, the vote button's states, date formats and the changelog grouping. Its unit tests sit beside the code (`lib/feedbox/*.test.ts`). The messages part keeps its own rules and words the same way, in `lib/messages/core.ts` (section 8).

**One board per deployment:** a deployment shows one board, named by the setting `FEEDBOX_BOARD_SLUG` (`lib/supabase/env.ts:22-25`). It is read with `getBoard()` (data.ts:15-24).

### 1.3 Supabase

Each hosted project has two parts the app uses: Postgres and Supabase Auth.

**Postgres.** Everything is created by the migration, except the function `board_owner_ids`, which the O2 migration adds, the merge log with `undo_merge`, which the F6a migration (`supabase/migrations/20261118120000_merge_undo.sql`) adds, the messages, which the CT1 migration adds, and the keys against storing a post twice: `messages.client_key` (the OSF3 migration) and `ideas.client_key` and `comments.client_key` (the OSF4c migration), each nullable, with a unique index on (author_id, client_key) for rows with a key, and written by signed-in people (3.4), and the column `ideas.edited_at` with the function `edit_idea` (the EDIT1 migration, 3.13). Line numbers below without a file name are those of the v1 migration.

- **Eight tables** (migration lines 36-148): `boards`, `profiles`, `board_owners`, `ideas`, `votes`, `comments`, `changelog_entries`, `changelog_items`.
- **The merge log, two tables more** (F6a migration lines 44-71):
  - `idea_merges`: one row per merge (board, source, target, the owner, the time, the comments it moved, the ideas merged earlier into the source that it pointed at the target, and when and by whom it was undone). Owners of the board read it (policy `idea_merges_read_owner`, line 429); nobody writes it except through `merge_ideas` and `undo_merge`.
  - `idea_merge_votes`: one row per vote the merge took from the source (who, when they voted, whether the merge added a vote for them on the target, whether they removed their vote on the target since). Nobody reads or writes it through the API, not even an owner, because who voted for what is private (a person reads only their own votes); RLS is on with no policy and no grant. Its rows go with the person (`on delete cascade` on `profiles`).
- **Messages, one table more** (CT1 migration lines 40-58, task CT1): `messages`, one row per message a signed-in person sends to the owners of one board (board, sender, text, time, and when an owner marked it read). The text is 1 to 2000 characters with nothing to trim at either end (check `messages_body_check`). A signed-in person with a display name inserts only `board_id` and `body`, as themselves, to a board that exists (policy `messages_insert_own`, lines 213-219); the board's owners read its messages (policy `messages_read_owner`, lines 221-223); nobody else reads any, not even the sender. There is no update or delete rule. Its rows go with the person (`on delete cascade` on `profiles`), so removing a person removes their messages. No table holds an email address: an owner sees a sender's sign-in email only through `board_messages` (below).
- **Row-level security (RLS):** it is on for every table (lines 804-811), with policies at lines 813-928. The grants first revoke everything from `anon` and `authenticated` and then grant back only what is needed, column by column for writes (lines 726-797).
- **Functions the app may call:**
  - `is_board_owner` (lines 172-185);
  - `has_display_name` (lines 190-203);
  - `similar_ideas` (lines 687-717);
  - `board_owner_ids` (O2 migration lines 21-38): the user ids of one board's owners, and nothing else, for everyone. It is security definer with `search_path` set to `''`, stable, and only `anon` and `authenticated` may execute it (`supabase/tests/11_board_owner_ids.sql`);
  - the owner functions `set_idea_status`, `merge_ideas`, `hide_idea`, `unhide_idea`, `hide_comment`, `unhide_comment` and `publish_changelog_entry` (lines 463-677). Since F6a, `merge_ideas` is the version in the F6a migration (lines 187-274: the same name, arguments, result and rules, and it also writes the merge log);
  - `undo_merge` (F6a migration lines 293-404), for owners only: see 3.10;
  - `remove_my_vote` (F6a migration lines 139-180, task F6b): the only way to take a vote back (3.5);
  - `board_messages(board)` (CT1 migration lines 136-167), for owners of that board only (42501 for anyone else, visitors cannot call it at all): the board's messages, newest first, each with the sender's display name and the email address they sign in with, read from `auth.users`. It is the only function that reads `auth.users` for the app (`tests/sql-files.test.ts`);
  - `set_message_read(message, read)` (CT1 migration lines 169-193), for owners of the message's board only: marks it read or unread.

  The app calls `is_board_owner` (data.ts:44), `similar_ideas` (data.ts:173, 199), since O2 `board_owner_ids` (`getOwnerIds` in data.ts), since F6 every owner function, each from one server action (3.10), since F6a `undo_merge` and a read of `idea_merges` (`getMergeNotes` in data.ts), and since CT1 an insert into `messages`, a count of the unread ones, `board_messages` and `set_message_read` (all in `lib/messages/data.ts`, 3.11).
- **Triggers** (lines 235-453):
  - a profile for every new user (5a);
  - rate limits of 5 ideas, 30 comments and 100 votes per person per hour (5b), and since CT1 5 messages (trigger `messages_rate_limit`; the CT1 migration replaces `private.recent_count` and `private.enforce_rate_limit`, lines 61-130, with versions that know the kind "message"; the other kinds do exactly as before);
  - the idea timestamps, and "an idea in the changelog stays Shipped" (5c);
  - posting an idea casts the author's vote (5d);
  - `vote_count` follows `votes` (5e);
  - `comment_count` counts visible comments (5f);
  - changelog lines must name a Shipped idea of the same board (5g);
  - since F6b, `votes_refuse_merged` and `comments_refuse_merged` (function `private.refuse_merged_idea`, F6a migration lines 78-113): before a vote or a comment is written, they lock the idea's row (key share), so they wait for a merge or an undo of that idea in progress, and then read the idea as it is now. On an idea that was just merged they refuse in words, naming the idea it went into ("This idea was just merged into “<target>”. Vote there." or "… Post your comment there."), with the detail `merged:<id>`. This rule moved here from the policies `votes_insert_own` and `comments_insert_own` (F6a migration lines 117-128), because a policy sees the database as it was when the request started, not after a merge it waited for (section 5, rule 21).
- **Helpers in the schema `private`**, which the API does not expose (lines 24-26, 755): `recent_count` (the only one `authenticated` may execute; the rate-limit trigger needs it) and the trigger functions.
- **Project marker:** each project also has a row in `triad.project` that names it (CLAUDE.md, "SQL scripts in this project"; `supabase/marker/*.sql`). Only the check scripts and changing scripts read it; the app never does.

**Supabase Auth.**

- **Sign-in:** by email link only. The app asks for a link with `signInWithOtp` (`app/sign-in/actions.ts:26-29`) and redeems it with `verifyOtp` (`app/auth/confirm/actions.ts:23`).
- **Email templates:** the two templates are files in this repository (`supabase/templates/confirmation.html`, `supabase/templates/magic_link.html`). Nik pastes them into each hosted project (CLAUDE.md, "Sign-in emails").
- **Users and profiles:** users live in `auth.users`. A trigger gives each new user a row in `public.profiles` with no display name (migration lines 236-250). A profile never holds an email address (comment at line 45; `supabase/tests/01_structure.sql`, "no emails"). Since task CT1 one function shows an email address to someone: `board_messages` shows the owners of a board the sign-in email of each person who sent that board a message, and nothing else (3.11).

### 1.4 Resend

- **Who sends:** Supabase Auth sends the sign-in emails through the SMTP server set in each hosted project's dashboard (Authentication, SMTP). In the author's deployment that is Resend's, `smtp.resend.com`, port 465, from `Feedbox <feedbox@pactresearch.net>`; another deployment sets its own.
- **Where that is set:** each hosted project's dashboard (for the author's deployment: docs/dashboard-settings.md, "Sign-in by email"). It is not in this repository, and the app never talks to Resend.
- **Locally:** Mailpit catches every email instead, and nothing is sent. The local sender is the neutral `Feedbox <feedbox@example.com>` (`supabase/config.toml`, `[local_smtp]`; task OSF2).

### 1.5 Vercel: Preview and Production

| | Preview | Production |
|---|---|---|
| Built from | every pushed branch | `main` |
| Address | `https://triad-feedbox-git-<branch>-nikolaj-ivancics-projects.vercel.app` | https://feedbox.pactresearch.net (since task OSF6; the earlier address https://triad-feedbox-delta.vercel.app still answers, as a second Production domain) |
| Supabase project | `feedbox-preview` | `feedbox-prod` |
| Board (`FEEDBOX_BOARD_SLUG`) | `lumen` (from `supabase/seed.sql`) | `feedbox` (from `supabase/history/nik/production/board-feedbox.sql`) |
| `NEXT_PUBLIC_SITE_URL` | not set; the email link returns to the address in use (`lib/supabase/site.ts:9-17`) | `https://feedbox.pactresearch.net` (set in task OSF6c, pull request #27; see [dashboard-settings.md](dashboard-settings.md)) |
| Who can open it | Vercel sign-in needed (Standard Protection) | public |

Source: docs/dashboard-settings.md, "Vercel". The values themselves live only in Vercel. This table is the author's deployment; another deployment has its own addresses, projects and board (INSTALL.md).

### 1.6 GitHub

- **Repository:** `adriatic/triad-feedbox`. Work happens on one branch per task, with one pull request into `main`. Merges happen only in a merge task (TRIAD.md, "Branches, pull requests and merging").
- **CI:** the workflow `.github/workflows/ci.yml` runs on every push and every pull request. Its five jobs:
  - `lint`, `typecheck` and `unit`;
  - `db`: a local Supabase database in Docker on the runner; pgTAP tests in `supabase/tests/`, then `npm run test:checks`;
  - `e2e`: the local Supabase stack in Docker, the app built and started on `127.0.0.1:3000`, then Playwright.
- **Required checks:** `main` requires those five plus Vercel's own status, `Vercel` (CLAUDE.md, "The ruleset on `main`"; `scripts/triad-ready.sh` checks this).
- **CI uses no hosted project and no secret:** `ci.yml` has no `secrets.` line (see 4).
- **Preview visitor check (task P1a):** the workflow `.github/workflows/preview-visitor.yml` reads a pull request's hosted Preview as a visitor: the board, the tabs, search, one idea and the changelog (`e2e-preview/visitor.spec.ts`, config `playwright.preview.config.ts`). It writes nothing.
  - **Started by** each pull request from this repository (`pull_request`: opened, synchronize, reopened; task P1c, the fallback of decision P1-D1). Task P1b found that Vercel's `repository_dispatch` event `vercel.deployment.success` never reaches GitHub Actions here. That start stays in the file, as does the start by hand (`workflow_dispatch`, with the address and the commit).
  - **Waits for Vercel (pull_request runs):** for the commit status `Vercel` on the pull request's head commit to be success, checking every 30 seconds for at most 10 minutes. If Vercel's build fails or is never marked ready, the check posts `error` with a plain description.
  - **The Preview's address** comes from the Vercel bot's comment on the pull request (`previewUrl`), never from the `Vercel` status, whose link goes to Vercel's inspector. Only the comment's entry whose inspector link is the one in that commit's `Vercel` status is used. The address must be `https://<name>.vercel.app`; with no such comment, the check posts `error`.
  - **The address is the branch's:** it always shows the branch's newest Preview, which could be newer than the commit being checked. Runs are grouped by branch (concurrency, cancel in progress), so a newer push cancels the older run, and only the newest commit gets a result.
  - **Never for forks:** a pull request from a fork is skipped at once, since the job holds the bypass secret.
  - **Runs only** for a commit that is the head of an open pull request from this repository; otherwise it ends at once and posts nothing. Never for forks.
  - **Shows** the commit status `Preview visitor check` (pending, then success, failure or error, with the first failed check in one line). It is **not** a required check.
  - **Reaches the Preview** past Vercel's sign-in with the bypass secret `VERCEL_AUTOMATION_BYPASS_SECRET` (see 4), sent as the header `x-vercel-protection-bypass` only to the Preview's own origin. No trace, HAR or video is recorded, since a trace keeps request headers.
  - **Proved before it reaches a Preview:** the same spec runs in CI's `e2e` job against the local app with the Lumen seed (Playwright project `preview-visitor-local`). Its checks expect no count or order from the seed, since the Preview's data has changed since.
- **Reports:** the task reports live in the private repository `adriatic/triad-reports`, not in this repository (task REP1; the public branch `cc-reports` was deleted in task REP2). The reports folder on the Mac is its working copy (TRIAD.md, "Reports").

### 1.7 The local setup (Nik's Mac and the CI runner)

- **Local Supabase:** the Supabase CLI runs it in Docker (colima on the Mac). Its settings are in `supabase/config.toml`: API on port 55421 and database on 55422 (lines 14 and 38), Mailpit for email.
  - `npm run db:start` starts the database only.
  - `npm run e2e:supabase` starts the full stack the end-to-end tests need (`package.json`, `README.md`).
- **Playwright:**
  - The config (`playwright.config.ts`) builds the app and starts it on `http://127.0.0.1:3000`, with the local URL, the local publishable key and `FEEDBOX_BOARD_SLUG=lumen` (lines 25-35).
  - Tests run in the time zone `America/Los_Angeles` (line 23).
  - `e2e/local-supabase.ts:26-28` refuses any Supabase address other than `127.0.0.1`.
- **Mirrored sign-in settings:** the local stack mirrors the hosted sign-in settings except where a difference is on purpose (docs/dashboard-settings.md, "Local Supabase (`supabase/config.toml`) against these settings").
- **A local run by hand:** `.env.example` names the four settings with their local defaults; it is copied to `.env.local`, which is never committed (`.gitignore` keeps `.env.example` only; task OSF2).
- **The TRIAD readiness check** (`scripts/triad-ready.sh`) holds no one's paths, accounts, repositories, project IDs or addresses. It reads them from a settings file on the Mac, outside the repository: `~/.config/triad/triad-ready.conf`, made from `scripts/triad-ready.example.conf` (task OSF2). The file is read line by line, never run, and holds no key. Without it, or with a setting missing, the script names what is missing and runs no check.

## 2. Who talks to whom

```mermaid
flowchart LR
  subgraph Person
    B["Browser<br/>(HTML, JS bundle, session cookies)"]
    M["Email inbox"]
  end
  subgraph Vercel["Vercel (Preview per branch, Production from main)"]
    P["proxy.ts<br/>(every page request)"]
    S["Pages, server actions,<br/>/auth/sign-out and /api/changes routes"]
  end
  subgraph Supabase["Supabase project<br/>(feedbox-preview or feedbox-prod)"]
    A["Supabase Auth"]
    D["Postgres<br/>(RLS, triggers, functions)"]
  end
  R["Resend SMTP"]
  subgraph GitHub
    G["Repository adriatic/triad-feedbox"]
    C["GitHub Actions CI<br/>(local Supabase in Docker)"]
  end
  B -- "page requests, form posts,<br/>server-action calls;<br/>owner's visible tab: GET /api/changes every 5 s" --> P
  P --> S
  P -- "refresh session,<br/>read display name" --> A
  P --> D
  S -- "publishable key +<br/>person's session" --> D
  S -- "signInWithOtp, verifyOtp,<br/>getUser, signOut" --> A
  A -- "sign-in email" --> R
  R --> M
  M -- "link to /auth/confirm" --> B
  G -- "every push" --> C
  G -- "every push" --> Vercel
```

**The same picture in words:**

1. The browser talks only to the app on Vercel: page requests, form posts and server-action calls, and, since task LU1, an owner's visible board or Messages tab asking `GET /api/changes` every 5 seconds. It never talks to Supabase.
2. On every page request, `proxy.ts` runs first. It asks Supabase Auth who the person is, which also refreshes the session, and for a signed-in person it reads the display name from Postgres.
3. The pages, server actions and the two routes talk to Supabase:
   - to Postgres, with the publishable key and the person's session, so row-level security decides what each person may read and write;
   - to Supabase Auth, to send a link, redeem it, check who is signed in, and sign out.
4. Supabase Auth sends the sign-in email through Resend. The person opens the link from the inbox, and it leads back to the app's `/auth/confirm`.
5. Every push to GitHub starts CI on GitHub Actions, which uses only a local Supabase in Docker. It also starts a Vercel build: a Preview for a branch, Production for `main`.

## 3. The paths

### 3.1 Reading the board (`/`)

1. The browser asks for `/`, perhaps with `?tab=`, `?sort=new` or `?q=`.
2. `proxy.ts` refreshes the session (3.7) and lets the request through.
3. `app/layout.tsx:27-28` reads the board (`getBoard`, data.ts:15-24) and the viewer (`getViewer`, data.ts:35-49).
   - The viewer is "visitor" without a user, "owner" when `is_board_owner` says so, and "member" otherwise.
   - Both reads are cached for the request (`cache`, data.ts:15 and 35), so the page reuses them.
4. `app/page.tsx:37` reads every idea of the board that RLS lets this viewer see (`getIdeas`, data.ts:87-92).
   - The policy `ideas_read` lets anyone read ideas that are not hidden; owners also read hidden ones (migration lines 836-838).
5. The page picks the tab and the order in `lib/feedbox/list.ts`:
   - `ideasForTab` and `tabCounts` (lines 38-60);
   - merged ideas are never listed, and hidden ideas only for owners (`isListed`, lines 16-19);
   - "Most votes" means most votes first, then newest; "Newest" means newest first (lines 26-35).
6. It reads which of the shown ideas this person has voted for (`getMyVotes`, data.ts:154-164). The policy `votes_read_own` lets a person read only their own votes (migration lines 846-848).
7. The server renders the HTML.
   - The current tab is plain text, not a link (`app/page.tsx:60-71`).
   - The sort menu keeps the order in the address (`components/SortMenu.tsx`).

### 3.2 Searching (the board's search box)

1. The person types in **Search ideas**. `components/SearchBox.tsx:17-24` waits 300 ms after the last keystroke (`SIMILAR_DEBOUNCE_MS`, `lib/feedbox/screens.ts:12`), then changes the address to `?q=…` with `router.replace`.
   - Without JavaScript, Return submits the same address as a plain GET (line 27).
2. The server renders the board again (3.1). With 3 or more characters (`isSearchable`, `lib/feedbox/screens.ts:25-27`), `searchIdeaIds` calls `similar_ideas` on the server with the details included and at most 20 results (data.ts:170-181; `SEARCH_LIMIT`, screens.ts:17).
3. `similar_ideas` (migration lines 687-717) runs with the caller's own rights (`security invoker`). It:
   - scores word similarity on the title and, here, on the details;
   - keeps scores of 0.3 or more;
   - leaves out merged and hidden ideas;
   - orders by score, then votes.
4. The page shows the ideas of the current tab that are among those matches (`app/page.tsx:40-43`). The limit of 20 applies to the whole board, before the tab is chosen, so when more than 20 ideas on the board match, a tab can show fewer matches than it has. With fewer than 3 characters it says "Type at least 3 characters to search." (line 79).

### 3.3 Similar ideas while typing a title (Post an idea)

1. On `/ideas/new` the person types a title. `app/ideas/new/PostIdeaForm.tsx:33-58` waits 300 ms after the last keystroke, once the title has 3 or more characters.
2. The browser calls the server action `findSimilar(text)` (`app/ideas/new/actions.ts:45-55`). It is a request to the app's own server, not to Supabase. Task F5b moved it there: before F5b the browser asked Supabase directly, and on the Preview that showed nothing.
3. On the server, `findSimilar` reads the board and the viewer, then calls `getSimilarIdeas` (data.ts:196-208). That runs `similar_ideas` on titles only, with at most 5 results (`SIMILAR_LIMIT`, `lib/feedbox/screens.ts:15`), and marks the ideas this person has voted for (`getMyVotes`).
4. The result goes back to the browser, which lists the ideas, each with its own vote button (`PostIdeaForm.tsx:124-128` and `SimilarIdea` from line 135, which uses the same `useVote` as the board).
   - If the lookup fails, the form shows "Similar ideas could not be loaded just now. Check the ideas on the board before posting." (`actions.ts:51-53`; `PostIdeaForm.tsx:45-49`). It does not show an empty list.
5. Return in **Title** moves to **Details**; it does not post (`PostIdeaForm.tsx:79-85`, task F5b).

### 3.4 Posting an idea

1. A visitor who opens `/ideas/new` is sent to `/sign-in?next=%2Fideas%2Fnew` (`app/ideas/new/page.tsx:10`). A person without a display name never gets this far, because `proxy.ts` sends them to /welcome first (3.7).
2. **Post idea** submits the form to the server action `postIdea` (`app/ideas/new/actions.ts:15-36`).
3. The action checks the title and details with the core library (`validateTitle`, `validateBody` in `lib/feedbox/validation.ts`). It then checks that the person is signed in, and inserts `board_id`, `title` and `body` (lines 29-33).
4. The database checks everything again:
   - **Grant:** only those three columns may be written (migration line 771). The author is `auth.uid()` by default (line 73).
   - **Policy `ideas_insert_own`:** the author must be the person and must have a display name (lines 839-841).
   - **Checks on the table:** the title is 4 to 120 characters on one line, and the details at most 4000 (lines 86-91).
   - **Rate limit:** at most 5 ideas an hour (lines 292-294).
5. Triggers then:
   - set the timestamps (5c);
   - cast the author's own vote (5d, lines 361-377), so a new idea starts with 1 vote;
   - raise `vote_count` (5e).
6. The action redirects to `/ideas/<id>` (line 35). A refusal comes back to the form in words (`refusalMessage`, `lib/feedbox/screens.ts:83`).
7. **A late answer, a broken connection, and a post sent twice (task OSF4c, the same as the contact form, 8).** The Post idea form and the comment form:
   - after 10 seconds without an answer (`useAnswerTimeLimit` in `components/useAnswerTimeLimit.ts`, `ANSWER_TIME_LIMIT_MS` in `lib/feedbox/time-limit.ts`) say "Your idea has not been posted yet. Check the connection and try again; your text is kept." (or "Your comment …", `POST_NOT_SENT`), keep the text and make the button usable again; an answer that comes later still shows;
   - catch a failed request (a broken connection) and say the same, keeping the text, instead of an error page;
   - send a key (`crypto.randomUUID()`, hidden field `client_key`) made when the button is pressed, the same for every retry of the same text; a changed text, or the next comment after one is posted, gets a new key;
   - on the server, `insertIdea` and `insertComment` (`lib/supabase/post-key.ts`) insert the key. The database refuses the same key twice from one person (23505 on `ideas_author_client_key_idx` or `comments_author_client_key_idx`), and that counts as posted: a comment is reported posted, and an idea goes to the stored idea's page (looked up by the key). On a database without the columns (the OSF4c migration not applied yet), PostgREST answers `PGRST204` and the row is posted again without the key, so the app works before and after the migration;
   - the rate-limit trigger runs before the unique index, so a refused retry is not counted, and posting an idea casts the author's vote only when the idea is stored (`supabase/tests/16_post_key.sql`).

### 3.5 Voting and unvoting

1. A visitor's vote button is a link to `/sign-in?next=<this page>` (`components/VoteButton.tsx:49-56`).
2. For a signed-in person, a click shows the change at once (`components/useVote.ts:20-38`; the states are in `lib/feedbox/votes.ts`). A second click while the first is still being sent is ignored (`useVote.ts:17-18, 40-48`).
3. The browser calls the server action `vote(ideaId, want)` (`components/vote-action.ts:9-11`). It is a request to the app's own server, not to Supabase. Task F5b moved it there.
4. On the server, `setMyVote` (data.ts:218-237) checks the session.
   - **Vote:** it inserts `{ idea_id }`; the voter is `auth.uid()` by default (migration line 100).
   - **Unvote:** since task F6b it calls `remove_my_vote(idea_id)`; votes are no longer deleted directly through the API (the delete grant and the policy `votes_delete_own` are gone, F6a migration lines 182-183).
5. The database decides:
   - **One vote:** the primary key `(idea_id, user_id)` allows one vote per person per idea (migration lines 98-103). A second vote fails with code 23505, which `setMyVote` ignores (`isDuplicateVote`, `lib/feedbox/screens.ts:78-80`). So a double click or a second tab never counts twice.
   - **Who may vote:** the policy `votes_insert_own` requires the person's own vote, a display name, and an idea that is not hidden (F6a migration lines 117-122). That the idea is not merged is checked by the trigger `votes_refuse_merged`, which first waits for a merge or an undo of the idea in progress (1.3; task F6b).
   - **Unvoting:** `remove_my_vote` removes only the caller's own vote (`auth.uid()`). It locks the idea first, so it waits for a merge or an undo in progress instead of deadlocking with it. On an idea that was just merged it refuses in words: "This idea was just merged into “<target>”. Your vote moved there with it; remove it there if you wish." It also notes in the merge log that the person removed their vote on a merge's target, so an undo does not give it back.
   - **Words:** a refusal with the detail `merged:` is shown as the database wrote it (`isMergedRefusal` and `refusalMessage` in `lib/feedbox/screens.ts`); every other database error is shown, as before, as "Voting did not work. Reload the page and try again." 
   - **The count:** the rate limit allows 100 votes an hour (5b), and `vote_count` follows the `votes` table (5e).
6. `setMyVote` then reads the new count and the person's own vote back from the database (data.ts:230-236). The button shows those values, so the database is the authority. A failure is shown in words under the button (`VoteButton.tsx:71-75`).

### 3.6 Commenting

1. On `/ideas/<id>`, a signed-in person with a display name sees the comment box if the idea is not hidden (`app/ideas/[id]/page.tsx:31, 84-85`). A visitor sees **Sign in to comment** (lines 86-91).
2. **Post comment** calls the server action `addComment` (`app/ideas/[id]/actions.ts:13-27`). It checks the text with `validateComment`, checks the session, and inserts `{ idea_id, body }`.
3. The database checks:
   - **Grant:** only those two columns (migration line 774).
   - **Policy `comments_insert_own`:** the author's own comment, a display name, and an idea that is not hidden (F6a migration lines 123-128). That the idea is not merged is checked by the trigger `comments_refuse_merged`, which first waits for a merge or an undo in progress and then says "This idea was just merged into “<target>”. Post your comment there." (task F6b). The text the person wrote stays in the box.
   - **Text:** 1 to 2000 characters (lines 115-117).
   - **Rate limit:** 30 comments an hour (5b).
   - **Count:** a trigger keeps `comment_count` (5f).
4. The action refreshes the idea page (`revalidatePath`, line 25). The comments are listed oldest first, flat (data.ts:118-136).
5. The **Owner** mark appears next to a comment written by an owner of the board, for every viewer: visitors, members and owners (task O2, decision F5-D1). `getOwnerIds` in data.ts asks `board_owner_ids` for the owners' ids; if that fails, for example in a project where the O2 migration has not run yet, the page still loads without the mark and the server logs the reason (`lib/supabase/data.test.ts`). See 3.10.
6. **Hidden comments (task F6):** an owner has **Hide comment** or **Unhide comment** on every comment (`CommentHideButton` in `app/ideas/[id]/OwnerTools.tsx`, server action `setCommentHidden` in `app/ideas/[id]/owner-actions.ts`, database functions `hide_comment` and `unhide_comment`). A hidden comment is marked "Hidden" for owners; for everyone else RLS leaves it out (migration lines 866-874) and it does not count in `comment_count` (5f).
7. **Moved comments (task F6):** a comment that a merge moved here reads "From the merged idea “<title>”" (`moved_from_idea_id`, read by `getComments` with `getIdeaTitles` in data.ts).

### 3.7 Signing in by email link

**Ask for a link:**

1. On `/sign-in`, the person enters an email address and presses **Send me a link**. The server action `sendLink` (`app/sign-in/actions.ts:17-40`):
   - checks the address's form;
   - makes the return address `<site>/auth/confirm?next=<path>`, where `<site>` comes from `siteOrigin()` (`lib/supabase/site.ts:9-17`) and `<path>` is made safe by `safeNextPath` (`lib/feedbox/next-path.ts:9-27`), which never points back to /sign-in or /auth/;
   - calls `signInWithOtp` with `shouldCreateUser: true`.
2. Supabase Auth sends one of two emails through Resend (1.4):
   - **"Your first Feedbox sign-in link"** (Confirm signup) on a person's first sign-in;
   - **"Your Feedbox sign-in link"** (Magic Link) on every later sign-in.

   In both, the link is `{{ .RedirectTo }}&token_hash={{ .TokenHash }}&type=email` (`supabase/templates/*.html:3`), so it leads to the app's `/auth/confirm`, never through supabase.co (CLAUDE.md, "Sign-in emails").
3. If too many emails were sent, the form says so in words (`actions.ts:34-35`).

**Use the link:**

4. Opening the link shows `/auth/confirm` with a **Finish signing in** button (`app/auth/confirm/page.tsx`, `ConfirmForm.tsx`).
   - **The page does not sign in on load.** A mail scanner that opens the link in advance therefore cannot use it up (`app/auth/confirm/page.tsx:9`; `actions.ts:9-13`).
   - The page is not indexed and sends no referrer (`page.tsx:7`).
5. Pressing the button runs the server action `finishSignIn` (`app/auth/confirm/actions.ts:14-34`).
   - It accepts only `type=email`, calls `verifyOtp({ type: "email", token_hash })`, and on success Supabase sets the session cookies.
   - It then goes to `next`, or to `/welcome?next=…` when the person has no display name yet (line 33).
   - A used or expired link gives "This sign-in link has expired or was already used. Ask for a new one."

**Choose a name (first sign-in):**

6. `/welcome` asks for the display name once (`app/welcome/page.tsx`, `WelcomeForm.tsx`). The server action `saveDisplayName` (`app/welcome/actions.ts:10-22`) checks it with `validateDisplayName` and updates `profiles.display_name`.
   - The database allows the person to update only that column (migration line 770) and only their own row (lines 823-826).
   - The table's check requires 2 to 40 characters, no "@", and single spaces (lines 51-59).
7. **No name, no other page:** until the name is set, `proxy.ts:39-50` sends every page request except `/welcome` and `/auth/…` to `/welcome?next=<that page>`.

**Session cookies and their refresh:**

8. The session lives in cookies that `@supabase/ssr` sets (`lib/supabase/server.ts:6-9`).
   - On every page request, `proxy.ts:17-36` creates a server client with the request's cookies and calls `supabase.auth.getUser()`. That call asks Supabase Auth and refreshes an expired session.
   - New cookies are written onto the request and onto the response (lines 25-29), and onto a redirect too (line 48).
   - Server components cannot set cookies; `server.ts:18-23` relies on the proxy having refreshed them already.
   - Every "who is this?" in the app uses `getUser()`, which asks the Auth server, so a tampered cookie is not trusted (data.ts:30-37).
   - Locally, an access token lasts 3600 s and refresh tokens rotate (`supabase/config.toml:173, 179-182`). The hosted values live in the Supabase dashboard.

### 3.8 Signing out

1. **Sign out** in the header is a form that POSTs to `/auth/sign-out` (`components/Header.tsx:59-63`).
2. `app/auth/sign-out/route.ts:5-9` calls `signOut({ scope: "local" })`, which signs out this device only, and redirects to `/` with status 303.
3. A `GET` to `/auth/sign-out` answers 405, so a link or a prefetch cannot sign anyone out (lines 11-13; `e2e/auth.spec.ts:218-219`).

### 3.9 The changelog (`/changelog`)

1. `app/changelog/page.tsx:16` reads the changelog (`getChangelog`, data.ts:250-272) and the board's ideas.
   - **Entries:** the policy `changelog_entries_read` shows published entries to everyone, and drafts only to owners (migration lines 888-890).
   - **Lines:** they are readable when their entry is (lines 904-906).
2. `publishedChangelog` (`lib/feedbox/changelog.ts:23-50`) keeps only published entries and orders them newest release first. It drops lines whose idea is hidden and entries left with no lines.
3. Each release date is a calendar date, shown as written in any time zone (`formatDate`, `lib/feedbox/format.ts:26-31`).
4. Each line links to its idea. On /changelog the header reads "<board> Changelog" with **Back to the board**, and neither the header nor the footer links to /changelog (`components/Header.tsx:19-55`, `components/Footer.tsx:10-21`).
5. **Owners** see the button **Write a changelog entry**, which leads to the editor `/changelog/new` (`app/changelog/page.tsx`, task F6). Nobody else sees it.
6. **The editor** (`app/changelog/new/page.tsx` and `ChangelogForm.tsx`, task F6; no design exists, so it reuses the Post an idea layout):
   - a visitor is sent to sign in; a member reads "Only the owners of <board> can write the changelog.";
   - it offers the Shipped, visible, unmerged ideas that are in no entry yet (`ideasReadyForChangelog`, `lib/feedbox/changelog.ts`), all ticked, each with one line to write; the release date starts as the owner's own today;
   - **Publish** calls the server action `publishEntry` (`app/changelog/new/actions.ts`). It checks the title, date and lines with the core library (`validateChangelogTitle`, `validateReleaseDate`, `validateChangelogNote`, `checkChangelogPicks`), then, with the owner's session, inserts the entry (policy `changelog_entries_insert_owner`), its lines (policy `changelog_items_insert_owner`; the trigger 5g accepts only Shipped ideas of the same board), and calls `publish_changelog_entry`;
   - these are three requests, not one transaction: if a later one fails, the action deletes the entry it made (policy `changelog_entries_delete_owner`; its lines go with it), so no half-made draft stays;
   - afterwards the owner lands on `/changelog`, where the entry shows at once.

### 3.10 What an owner sees and does

1. **Who is an owner:** a person listed in `board_owners` for this board. Rows are added by reviewed SQL only: a board's first owner with `supabase/setup/first-owner.sql` (task OSF2), the author's owners with `supabase/history/nik/production/owner-nik.sql` and `supabase/history/nik/preview/owner-nik.sql`; there is no insert policy (migration lines 828-832). `getViewer` calls `is_board_owner` (data.ts:43-46).
2. **The header** reads "Signed in as owner" (`viewerStateLabel`, `lib/feedbox/permissions.ts:49-53`).
3. **Hidden ideas and comments:** an owner also sees them, marked "Hidden", in the board's lists and on the idea page (`app/page.tsx:36, 99`; `app/ideas/[id]/page.tsx`). Visitors and members never see them: RLS does not return them, and a hidden idea's page answers "This page could not be found." (`canSeeIdea`, `lib/feedbox/permissions.ts`).
   - RLS lets owners read them (migration lines 836-838, 866-874).
   - Search and similar ideas still leave hidden ideas out (`similar_ideas`, line 713).
4. **The Owner mark:** since task O2 (decision F5-D1, decided by Nik on 2026-11-18), everyone sees **Owner** next to comments written by any owner of the board, not only owners.
   - The ids come from the function `board_owner_ids` (O2 migration lines 21-38), which returns the owners' user ids only, never an email or another column (`supabase/tests/11_board_owner_ids.sql`; `e2e/screens.spec.ts`, "everyone sees the Owner mark").
   - The table `board_owners` and its policy `board_owners_read` are unchanged: reading the table directly, an owner sees all owners of the board and anyone else at most their own row (migration lines 830-832).
5. **The Owner tools** (task F6, as in `Idea.dc.html`): on every idea page an owner sees the box **Owner tools** (`OwnerTools` in `app/ideas/[id]/OwnerTools.tsx`). Visitors and members never get it: the page renders it only for the role `owner`, and every function behind it checks `is_board_owner` again (42501 otherwise). Each tool is a form that calls one server action in `app/ideas/[id]/owner-actions.ts`, which calls one owner function with the owner's own session; the browser never calls Supabase. Refusals come back in words (`ownerRefusalMessage`, `lib/feedbox/screens.ts`: the database's own message for 23514).
   - **Status:** a list of Open, Planned, Building and Shipped and **Change status** → `changeStatus` → `set_idea_status`. Any change but "the same again" is allowed; an idea in a changelog entry stays Shipped, so the list is disabled with a note (`isInChangelog` in data.ts; trigger 5c in the database).
   - **Merge into another idea:** opens a panel. The owner picks the target from the visible, unmerged ideas (`mergeTargets`, `lib/feedbox/merge.ts`), and the panel says what will happen before the button: the target's new vote count as a range, since a person's votes are readable only by that person (`mergePreview`), the comments that move, that the idea leaves the board, and then plainly "Merge “<source>” into “<target>”? You can undo this from that idea's page." (task F6a; until then it said "There is no undo"). The button → `mergeInto` → `merge_ideas` (F6a migration lines 187-274): the merge log written first, votes copied without double counting, comments moved with `moved_from_idea_id`, the idea marked `merged_into_id`.
   - **After a merge:** the owner lands on the target at `/ideas/<target>?merged=<source>`, which says "“<source>” was merged into this idea. Its votes and comments are here now: N votes in all." The source's own address leads there too (a temporary redirect, since a merge can be undone); for visitors and members the note shows only on that address, and only when the source really was merged into this idea.
   - **Undo merge (task F6a, replaces decision F1-D8 "no undo in v1"):** on the target's page an owner always sees one note per idea merged into it ("“<source>” was merged into this idea.", `getMergeNotes` and `mergeNotes`, `lib/feedbox/merge.ts`), newest first. A merge in the log that is not undone has an **Undo merge** button → `undoMerge` → `undo_merge`. Afterwards the owner stays on the target at `/ideas/<target>?unmerged=<source>`, which says "Merge undone: “<source>” is back on the board, with N votes and M comments." with a link to it, and the note is gone.
     - What the undo does: the source is back on the board as it was (same row, address, title, details, author, date and status); ideas merged into it before point at it again; everyone whose vote the merge took counts on it again; the target loses the votes the merge added; a person who had voted for both keeps a vote on each; the moved comments go back with the mark they had before.
     - What happened in between stays where it was made: a new vote or comment on the target stays; a person who removed their vote on the target since gets it back on neither idea (noted by `remove_my_vote`).
     - Two merges into one target, the older undone first: a vote that the newer merge also needed stays on the target, and from then on belongs to the newer merge, whose own undo takes it.
     - Refusals, in words, with nothing changed: not an owner (42501); already undone; the merged idea or the target no longer exists; the target has itself been merged since ("Undo that merge first"); the source is no longer merged into the target.
     - Merges made before the F6a migration have no log row: their note stays, without the Undo merge button. So does the note for an idea that was merged into another idea that was then merged here; it can be undone in turn once that later merge is undone.
   - **At the same moment as other people (task F6b).** `merge_ideas` and `undo_merge` lock every idea they change in one statement, in id order (F6a migration lines 206-208 and 325-327); a vote, a comment and `remove_my_vote` lock their idea first. So whoever comes second waits for whoever came first, then sees what the first one did. Each case runs in two database sessions at the same time in `scripts/test-races.sh` (`npm run test:races`, CI job `db`):

     | Case | What happens | Test |
     |---|---|---|
     | A vote on the merged idea while the merge runs | Waits; then refused: "This idea was just merged into “<target>”. Vote there." Nothing is written | a1 |
     | An unvote on the merged idea while the merge runs | Waits; then refused: "… Your vote moved there with it; remove it there if you wish." The vote is on the target, counted once | a2 |
     | A comment on the merged idea while the merge runs | Waits; then refused: "… Post your comment there." Nothing is written; the text stays in the box | b |
     | A comment on the target while a merge runs | Waits; then written on the target | b2 |
     | A vote on the target while an undo runs | Waits; then written on the target, where it stays | c1 |
     | An unvote on the target while an undo runs, the undo first | The undo takes the vote the merge added and gives the person's vote back on the other idea; the unvote then finds nothing to remove there | c2 |
     | The same, the unvote first | Removed in the meantime: the undo gives it back on neither idea | c3 |
     | A vote, or comments, on the merged idea while the undo runs | Wait; then written on the idea that is back, where they stay | c4, c5 |
     | Two owners merge the same idea into two others | The second is told "This idea has already been merged."; merged once, one log row | d1 |
     | Two owners undo the same merge | The second is told "This merge has already been undone."; undone once | d2 |
     | An undo while its target is merged into a third idea | In the order they came: the merge first, then the undo is refused in words ("Undo that merge first"); or the undo first, then the merge goes through without the idea that is back | d3, d4, d6, d7 |
     | An undo and a merge that both touch an idea merged earlier, or queue behind a third request | No deadlock: both lock in id order | d5, d6, d7 (before F6b, d7 ended in "deadlock detected") |
   - **Hide idea / Unhide idea:** → `setIdeaHidden` → `hide_idea` or `unhide_idea`.
6. **The changelog editor:** see 3.9.
7. **Guarded by:** `scripts/test-races.sh` (task F6b, the table above), `e2e/owner.spec.ts` (status, merge with its counts, undo of a merge with every idea, vote and comment as before, hide and unhide of an idea and a comment, publishing; a member and a visitor never see the panel, Undo merge, the hidden items or the editor) and, in the database, `supabase/tests/06_owner_functions.sql`, `07_merge.sql`, `08_changelog.sql` and `12_merge_undo.sql` (task F6a: the log, the undo, the in-between cases, two merges into one target, refusals, who may read and write the log).

### 3.11 Contact the owner and Messages (task CT1)

Decided by Nik on 2026-11-19 at 11:42 AM: a message is stored in the database and the owner reads it on a Messages page that only owners see. No email is sent, and there is no new key, secret or account. Built as the messages part (section 8).

1. **The way in:** every page's footer has **Contact the owner** next to **See what shipped**, except /contact itself (`components/Footer.tsx`).
2. **A visitor** on `/contact` reads one sentence, "Only signed-in people can send a message to the owner of <board>.", and **Sign in to contact the owner**, which leads to `/sign-in?next=%2Fcontact` (`app/contact/page.tsx`; decision (a) of task CT1).
3. **A signed-in person** sees the box **Your message** with a counter ("12 / 2000"), the sentence "The owner will see your name and the email address you sign in with, so they can answer you." and **Send message** (`app/contact/ContactForm.tsx`; decision (b)). The button calls the server action `sendToOwner` (`app/contact/actions.ts`), which calls `sendMessage` (`lib/messages/data.ts`): the text is checked and trimmed (`checkMessage`, `lib/messages/core.ts`), the session is checked, and `{ board_id, body }` is inserted with the person's own session.
4. **The database decides:** the column grant, the policy `messages_insert_own` (the sender's own message, a display name, a board that exists), the length check, and the rate limit of 5 messages an hour (1.3). A refusal is shown in words: "You are posting quickly. Try again in a few minutes." for the limit, "Write your message first." for an empty box, otherwise "Sending your message did not work. Reload the page and try again." The text stays in the box. After sending, the page says "Your message was sent to the owner." and the box is empty.
5. **An owner** sees **Messages** in the header, with the number of unread messages when there are any ("Messages (2)"), except on /messages itself (`components/Header.tsx`; the count comes from `countUnread` in `lib/messages/data.ts`, called in `app/layout.tsx` for owners only; RLS would give anyone else 0). On a phone the link has a row of its own under the header's first row.
6. **`/messages`** (`app/messages/page.tsx`) is for the board's owners only; anyone else, visitors included, is sent to the board. It lists `board_messages` newest first: the date (`LocalDate`, in the viewer's time zone), the sender's name and email (a `mailto:` link, so the owner answers from their own email), the text, the mark **New** while unread, and **Mark as read** or **Mark as unread** (`app/messages/MarkButton.tsx` → `markMessage` → `set_message_read`). With no messages it says "No messages yet."
7. **Guarded by:** `supabase/tests/13_messages.sql` (who may send, who may read, the email for owners only, read and unread, the length rules, the rate limit, removal of a person), `supabase/tests/01_structure.sql`, `scripts/test-sql-checks.sh` (sections G3 and N: the pasted scripts on both projects), `e2e/messages.spec.ts` (the visitor's view, sending with the counter and the errors in words and the limit, the owner reading with the name and email, read and unread, the header count, the phone header) and `e2e/screens.spec.ts` (the footer link, and no link to the page you are on).

### 3.12 Live updates for owners (task LU1)

Decided by Nik on 2026-11-28 at 5:23 PM: while an owner's page is open and visible, it asks the Feedbox server for changes every 5 seconds. The browser still never talks to the database. No Supabase Realtime, and no new key, secret or account.

1. **Where:** on the board (`/`) and on Messages (`/messages`), for owners only. `components/Header.tsx` mounts `LiveUpdates` when the viewer's role is `owner` and the path is in `LIVE_PATHS` (`lib/live/words.ts`). The header count "Messages (n)" is part of the board page, so it follows too. Members' and visitors' pages do not ask (`e2e/live.spec.ts`, "members and visitors do not ask for changes").
2. **The route:** `GET /api/changes` (`app/api/changes/route.ts`) reads the board with `getBoard`, the viewer with `getViewer` (Supabase Auth's `getUser`, then `is_board_owner`), and refuses in words: 401 for a visitor, 403 for a signed-in person who is not an owner, 404 without a board (`CHANGES_REFUSALS`). For an owner it answers `{"marker": "<64 hexadecimal characters>"}` with `Cache-Control: no-store`, and no content. It only reads, so it never counts against the posting rate limits (rule 7 counts inserted rows).
3. **The marker** (`lib/live/marker.ts`, `lib/live/data.ts`): the sha256 of one line per row an owner may read on the board: every idea (id, status, vote count, comment count, merged into, hidden, `updated_at`), every comment on the board's ideas (id, idea, hidden) and every message to the board (id, read). The rows are read with the owner's own session, so RLS decides, in pages of 1000 ordered by id (the Data API returns at most 1000 rows per request).
   - **Why removals change it:** it is a fingerprint of the whole set of rows, not a "latest change" time. A removed comment, message or idea takes its line out. A vote added or taken back changes the idea's `vote_count`, which the trigger `votes_after_change` keeps in step on every insert and delete (migration lines 380-398); `remove_my_vote` deletes the row, so the trigger runs. Hiding a comment changes its line and the idea's `comment_count`; a merge changes `merged_into_id`, the moved comments' idea and the counts; marking a message read changes its line.
   - **What it does not see:** an owner may not read other people's votes (policy `votes_read_own`), so one person's vote taken back and another person's vote added on the same idea within one 5-second interval leave the count, and so the marker and the page, as they were.
   - **No database change:** every column it reads was already readable by owners.
4. **The timing** (`lib/live/poller.ts`, tested in `lib/live/poller.test.ts`): ask at once, then 5 seconds after each answer (never two requests at once). Since task LU2 the first answer is compared with the marker the page was drawn with: `app/layout.tsx` (for owners) and the pages `/` and `/messages` read it with `drawnMarker` (`lib/live/data.ts`, React `cache`, so once per request) before anything else they show, the header passes it to `LiveUpdates`, and a first answer that differs calls `router.refresh()` at once. So a change made after the page was drawn and before its first answer (for example while the tab was opened in the background) shows at that first answer, not only after the next change. When the drawn marker cannot be read, the page is still drawn and its first answer is only remembered, as in task LU1. Every later answer that differs from the last one calls `router.refresh()`. No requests while `document.visibilityState` is `hidden`; when the tab is shown again, ask at once. A failed request is quiet; after 3 in a row the line "Live updates are paused. They start again on their own when Feedbox can be reached." shows under the header, and goes at the next answer.
5. **The refresh:** `router.refresh()` renders the page and the layout again on the server and merges the result into the page, so React keeps what is typed in a box (the search box's own state) and the scroll position. The vote buttons take the new counts from the server (`useVote`, task LU1), unless a click of the owner's own is on its way.
6. **Cost:** since task LU2, every page drawn for an owner (and every refresh) also reads the marker once, before the page's own reads; the layout cannot tell which page it is drawing, so this also happens on an owner's pages without live updates. Each request is one call to Supabase Auth in `proxy.ts`, one in `getViewer`, the reads of the board, the profile and `is_board_owner`, and the three paged reads above, for each owner's visible tab every 5 seconds.
7. **Guarded by:** `lib/live/poller.test.ts` (visible, hidden, visible again, failures, never two at once; since task LU2 the drawn marker), `lib/live/marker.test.ts` (added, changed and removed ideas, votes, comments and messages), `lib/live/data.test.ts` (paging) and `e2e/live.spec.ts` (two browser sessions: a member's vote, idea, vote taken back, comment and message show on the owner's open board, Messages page and header count within 10 seconds without a reload, keeping the search text and the scroll position; a hidden tab asks nothing and asks at once when shown; since task LU2, a change made after the page is drawn and before its first answer shows at that answer, and every test waits for the answer of the page it opened, not of the page before; one quiet line after failures; a visitor and a member are refused).

### 3.13 Editing an idea (task EDIT1)

Decisions EDIT-D1 (b) and EDIT1-D1 (Nik, 2026-12-09): an owner may edit any idea's title and details, at any time; the author only while the idea is Open (and not merged). Comments and changelog entries are not editable.

1. **The button:** on an idea's page, `canEditIdea` (`lib/feedbox/permissions.ts`) decides whether to show **Edit idea** (`app/ideas/[id]/EditIdea.tsx`): for an owner, and for the author of an Open idea that is not merged or hidden. It sits under the idea, above the Owner tools.
2. **The form:** the title and details in their boxes, prefilled, with **Save** and **Cancel**. As the other forms (3.4, item 7): after 10 seconds without an answer, or when the request fails, it says "Your changes have not been saved yet. …" (`EDIT_NOT_SAVED`, `lib/feedbox/time-limit.ts`), keeps the text and lets the person save again.
3. **The server action** `editIdea` (`app/ideas/[id]/edit-actions.ts`) checks the limits (`validateTitle`, `validateBody`), then calls the function `edit_idea` with the person's own session; the browser never calls Supabase. Refusals come back in words (`editRefusalMessage`, `lib/feedbox/screens.ts`: the database's own message for 42501, P0002 and 23514; on a database without the function, PGRST202, "Editing ideas is not available on this board yet.").
4. **The database** (the EDIT1 migration): `edit_idea(p_idea_id, p_title, p_body)`, security definer with `search_path = ''`, callable by signed-in people only. It locks the idea, checks the caller (an owner of the board; otherwise the author, while Open, not merged, not hidden), cleans the title as the table's check requires and checks the limits, then writes only `title`, `body` and `edited_at`. The same text again changes nothing and keeps `edited_at`, so a repeated save does no harm. Signed-in people still have no update right on `ideas`, so this function is the only way to change an idea's words (`docs/INVARIANTS.md`, rule 13).
5. **"Edited":** `getIdea` (data.ts) reads `edited_at`, and the idea's page shows "Edited" with the date (`LocalDate`, the reader's time zone) next to "Posted by". On a database without the column (the EDIT1 migration not applied yet), Postgres answers 42703 and the idea is read again without it, so the page works before and after the migration.
6. **Live updates and search:** the trigger `ideas_before_update` already moves `updated_at` when the title or details change, so an owner's change marker (3.12) notices an edit; `similar_ideas` reads the title when asked, so it finds the new title at once.
7. **Guarded by:** `supabase/tests/17_edit_idea.sql`, `lib/feedbox/permissions.test.ts`, `tests/edit-actions.test.ts`, `e2e/edit.spec.ts`, and for the hosted projects `scripts/test-sql-checks.sh` (sections G6, N4 and M5).

## 4. Keys: which key is used where

| Key | Where it is used | Where it lives |
|---|---|---|
| Publishable key of feedbox-preview or feedbox-prod (`sb_publishable_…`) | The app's server only: `lib/supabase/server.ts:12`, `proxy.ts:17-19`, read through `lib/supabase/env.ts:18-20` | Vercel setting `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY`, per environment (docs/dashboard-settings.md, "App settings on Vercel") |
| Secret key of either hosted project | **Nowhere in the app, CI or the Mac.** No file reads one (`lib/supabase/env.ts:4-5`: "Only the publishable key is ever read") | Only in the Supabase dashboard (the GitHub Actions secrets below were deleted on 2026-11-18) |
| Local development keys (publishable and secret) of the Supabase stack in Docker | Playwright and the e2e helpers, read at run time from `npx supabase status` and never written to a file (`e2e/local-supabase.ts:1-4`). The local secret key is used only by `e2e/helpers.ts:11-13`, to make sign-in links without email, set up a state, and tidy up | Printed by the local stack; valid only at 127.0.0.1 |
| Resend API keys `feedbox-preview` and `feedbox-prod` | Supabase Auth's SMTP password, one key per project | Only in Supabase and Resend (docs/dashboard-settings.md, "Resend") |
| Vercel Protection Bypass for Automation secret (task P1a) | Only the step "Read the Preview as a visitor" of `.github/workflows/preview-visitor.yml`, as the header `x-vercel-protection-bypass` on requests to the Preview's own origin (`e2e-preview/visitor.spec.ts`). Never in an address, a log or an uploaded file | Vercel (Deployment Protection) and the GitHub Actions secret `VERCEL_AUTOMATION_BYPASS_SECRET` (docs/dashboard-settings.md). Created by Nik in Vercel on 2026-12-05 (task P1b). Claude Code set it in GitHub from the clipboard at 9:16 PM Pacific from a real copy (task P1d), after the 7:57 PM attempt (task P1b) had set other text from the clipboard; the value is in no file |
| GitHub Actions secrets `SUPABASE_PREVIEW_URL`, `SUPABASE_PREVIEW_PUBLISHABLE_KEY`, `SUPABASE_PREVIEW_SECRET_KEY` (created 2026-11-13) | **Deleted on 2026-11-18** by Nik's decision A1-D1 (task A1a). Nothing ever used them: `.github/workflows/ci.yml` has no `secrets.` line, and no commit on any branch ever used them in a workflow | Nowhere. The repository has no Actions secret (`gh secret list` shows none); values were never read |

**About the `NEXT_PUBLIC_` names:**

- Next.js copies `NEXT_PUBLIC_` values into browser code that reads them.
- Since F5b, no browser code reads the Supabase URL or key, so they stay on the server. A build of this code has neither in `.next/static/` (1.1).
- The names were kept so that the Vercel settings did not have to change.

## 5. Rules that hold everywhere

Each rule names the test or check that guards it.

| # | Never… | Guarded by |
|---|---|---|
| 1 | The browser never calls Supabase itself; every read and write goes through the app's server | `e2e/fixtures.ts` (since task F6; before, only `e2e/screens.spec.ts`): every test in `auth.spec.ts`, `owner.spec.ts`, `screens.spec.ts`, since task CT1 `messages.spec.ts`, and since task LU1 `live.spec.ts` (which also shows that the owner's live updates go only to `/api/changes`) aborts and records any browser request to the local Supabase API, and fails if there was one (task F5b). `lib/supabase/env.test.ts` checks that only `env.ts` reads the Supabase settings |
| 2 | No secret key in the app, on the Mac or in a commit | CLAUDE.md, "Three rules" 1 and 3; `.gitignore` excludes every `.env*`; `e2e/local-supabase.ts:26-28` refuses any Supabase address but 127.0.0.1 |
| 3 | A table never goes without row-level security, and anon and authenticated never get more than the listed grants | `supabase/tests/01_structure.sql`: RLS on every table, exact table and column privileges, and `search_path=''` on every security definer function |
| 4 | Never more than one vote per person per idea | The primary key on `votes` (migration lines 98-103); `supabase/tests/04_votes.sql` (a second vote fails with 23505; nobody votes as someone else); `e2e/screens.spec.ts:288` (a double click, a reload and a second insert through the API give one vote) |
| 5 | Nobody writes `vote_count`, `comment_count`, `status`, `hidden_at` or `published_at` directly | Column grants (migration lines 767-780) and triggers 5c-5f; `supabase/tests/03_ideas.sql` ("what nobody may write directly"); `supabase/tests/01_structure.sql` |
| 6 | Nobody votes, posts or comments without a display name | Policies with `has_display_name()` (migration lines 839-841, 849-858, 875-884); `proxy.ts:39-50`; `e2e/auth.spec.ts:40` (step 4: nothing else can be done before the name is set) |
| 7 | A person never exceeds 5 ideas, 30 comments, 100 votes or (since task CT1) 5 messages an hour | Trigger 5b (migration lines 257-300; for messages, CT1 migration lines 61-130); `supabase/tests/09_rate_limits.sql`, `13_messages.sql`; `e2e/screens.spec.ts:327` and `e2e/messages.spec.ts` (the refusal in words) |
| 8 | `/auth/confirm` never signs in on page load | `app/auth/confirm/actions.ts:9-13`; `e2e/auth.spec.ts:47-52` and `145-151` (after opening the link the header still reads "Viewing as visitor") |
| 9 | A sign-in link never goes through supabase.co (`{{ .ConfirmationURL }}`) | `tests/email-templates.test.ts`; CLAUDE.md, "Sign-in emails" |
| 10 | `next` never leads off the site, or back into /sign-in or /auth/ | `safeNextPath` (`lib/feedbox/next-path.ts:9-27`); `lib/feedbox/next-path.test.ts` |
| 11 | Sign-out never happens on a GET | `app/auth/sign-out/route.ts:11-13`; `e2e/auth.spec.ts:218-219` (405) |
| 12 | A moment is never shown in the server's time zone; a calendar date is never shifted | `components/LocalDate.tsx`; `lib/feedbox/format.ts`; `lib/feedbox/format.test.ts`; `e2e/screens.spec.ts:390` (a post at 5:04 PM Pacific on Nov 17 reads Nov 17 in Los Angeles and Nov 18 in UTC and Berlin) |
| 13 | No link leads to the page you are on: header, footer, the current tab, the ticked sort order | `e2e/screens.spec.ts:145` (header, task F5c) and `:172` (footer, tabs, sort menu, and every visitor page checked for links to its own address, task F5d; `/contact` since task CT1); `e2e/messages.spec.ts` (`/contact` signed in, and `/messages` for an owner, task CT1) |
| 14 | A profile never holds an email address, and a display name never contains "@"; no table has an email column | `profiles` has no email column; check `profiles_display_name_check` (migration lines 53-59); `supabase/tests/01_structure.sql`; `e2e/auth.spec.ts:68` |
| 15 | A migration is never edited after it ran on feedbox-preview | `tests/sql-files.test.ts:68-74` pins the file's sha256 |
| 16 | The tests never touch a hosted project | `e2e/local-supabase.ts:26-28`; `ci.yml` (no secrets; local Supabase only); TRIAD.md, "Hosted databases"; CLAUDE.md, "Three rules" 2 |
| 17 | Only an owner of the board changes a status, merges or undoes a merge, hides or unhides, or publishes the changelog, and only through the owner functions | The functions check `is_board_owner` (migration section 6; `undo_merge` in the F6a migration); no grant lets anyone write `status`, `merged_into_id`, `hidden_at` or `published_at` (rule 5), or either merge log table; the app calls them only from server actions; `supabase/tests/06_owner_functions.sql`, `07_merge.sql`, `08_changelog.sql`, `12_merge_undo.sql`; `e2e/owner.spec.ts` |
| 18 | Visitors and members never see the Owner tools, hidden ideas or comments, or the changelog editor | RLS (migration lines 836-838, 866-874, 888-890); the pages render the tools only for owners; `e2e/owner.spec.ts` (task F6) |
| 19 | A person becomes an owner, or is removed, only by a reviewed script, never from the app | No insert policy on `board_owners`; `supabase/setup/first-owner.sql` and `supabase/setup/remove-person.sql`, and the author's `supabase/history/nik/production/owner-nik.sql`, `supabase/history/nik/preview/owner-nik.sql` and `supabase/history/nik/people/remove-person.sql`, each with its check and tested in `scripts/test-sql-checks.sh`; a removal copy may change only its block "request" (`tests/sql-files.test.ts`) |
| 20 | A wrong merge never needs SQL to repair: an owner undoes it from the app, and nobody, not even an owner, reads who voted from the merge log | `undo_merge` (F6a migration); RLS on `idea_merges` (owners read) and `idea_merge_votes` (nobody); `supabase/tests/12_merge_undo.sql`; `supabase/history/nik/checks/<project>-merge-undo.sql` rows 4-6; `e2e/owner.spec.ts` (task F6a) |
| 21 | A vote, unvote or comment is never lost or counted twice because a merge or an undo of its idea runs at the same moment: it waits, then either goes through where it was made or is refused in words that say where to go; two owners never deadlock | Trigger `refuse_merged_idea` and `remove_my_vote` lock the idea first; `merge_ideas` and `undo_merge` lock every idea they change in one statement in id order (F6a migration, task F6b); `scripts/test-races.sh` (two sessions at the same time, cases a1-d7; CI job `db`); `supabase/tests/04_votes.sql`, `05_comments.sql`; `supabase/history/nik/checks/<project>-merge-undo.sql` row 7 |
| 22 | A message is read only by the owners of its board, and a person's email address is shown only to the owners of a board that person sent a message to, only with those messages; nothing is sent by email (task CT1) | RLS on `messages` (CT1 migration lines 211-223); `board_messages` checks `is_board_owner` and is the only function that reads `auth.users` for the app (`tests/sql-files.test.ts`); `supabase/tests/13_messages.sql`; `supabase/history/nik/checks/<project>-messages.sql` rows 3-6; `e2e/messages.spec.ts` |
| 23 | Nobody but an owner of the board gets its change marker, the marker never carries content, and live updates never use Supabase Realtime or ask Supabase from the browser (task LU1) | `app/api/changes/route.ts` (401 or 403 in words); `lib/live/marker.ts` (a sha256 only); `package.json` (`e2e:supabase` leaves out the realtime service); `e2e/live.spec.ts` (refusals, only the key `marker`) and `e2e/fixtures.ts` |

## 6. Where settings live

- **Dashboard settings** (Vercel, Supabase Auth, Resend): docs/dashboard-settings.md (the rule: TRIAD.md, "Dashboard settings"). It is the source of truth, records who checked each setting and when, and names secrets only by name. Values are not copied here.
- **The app's environment variables:**
  - `NEXT_PUBLIC_SUPABASE_URL`, `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY` and `FEEDBOX_BOARD_SLUG` are read only through `lib/supabase/env.ts`. A missing one fails with "Missing environment variable <NAME>" (`env.ts:9-12`; `lib/supabase/env.test.ts`).
  - `NEXT_PUBLIC_SITE_URL` is optional, read in `lib/supabase/site.ts:10`.
  - In Vercel they are set per environment (docs/dashboard-settings.md, "App settings on Vercel"). Locally and in CI they come from `npx supabase status` (`playwright.config.ts:30-34`).
- **Local Supabase settings:** `supabase/config.toml`. Where they differ from hosted, the difference is on purpose (docs/dashboard-settings.md, "Local Supabase (`supabase/config.toml`) against these settings").
- **SQL run on a hosted project** (each file reviewed and tested; TRIAD.md, "SQL is code"; CLAUDE.md, "SQL scripts in this project"):
  - **A new installer** (task OSF2; the guide is INSTALL.md, task OSF5): the general set-up scripts in `supabase/setup/`, in this order: `project-marker.sql`, the migrations in `supabase/migrations/` oldest first, `board.sql`, and after the owner's first sign-in `first-owner.sql`, each with its read-only check `<name>-check.sql` beside it. Each takes its values (the project's name, the board, the owner's sign-in email) in a block "values" at its top, typed in the SQL Editor; the files in the repository hold no one's values, only empty ones (`tests/sql-files.test.ts`). `scripts/test-sql-checks.sh`, section S, takes a fresh local database through all four steps and every refusal.
  - **Removing a person on request, in any installation** (task OSF2b): `supabase/setup/remove-person.sql` with its check `remove-person-check.sql`, the project's name and the person's User UID typed into their block "values". One `delete from auth.users`; the rest goes by the database's own `on delete cascade` rules (profile, ideas with everything on them, votes, comments, merge-log votes, messages), and `on delete set null` clears the person's link on what they did as an owner (`hidden_by`, `changelog_entries.created_by`, `idea_merges.merged_by` and `undone_by`). It refuses in the wrong project, on a database that does not match every migration, for a person who does not exist or owns a board, when another person's idea was merged into one of theirs, and when pasted twice (a transaction-local mark, `triad.removed_person`); neither file reads or shows a name or an email address. It removes and keeps exactly what the author's template `supabase/history/nik/people/remove-person.sql` does (`tests/sql-files.test.ts`). `scripts/test-sql-checks.sh`, section S2, removes a person with an idea, votes, comments, a merge-log vote and a message from the fresh project of section S, and shows every refusal changing nothing.
  - **The author's two projects:** the scripts made for them before task OSF2, moved unchanged to `supabase/history/nik/` (its README says which still run there: the person-removal template and its check, and the current read-only checks). Their first lines still name the folders they were pasted from (`scripts/sql-files.ts`, `headerPath`).

## 7. Not built yet, and open decisions

**Built in task F6:** the owner tools on the idea page and the changelog editor (3.6, 3.9, 3.10).

**Built in task F6a:** undoing a merge from the app (3.10), with the merge log (1.3).

**Built in task F6b:** merges and undos while other people vote, unvote and comment, and two owners at the same moment (3.5, 3.6, 3.10 "At the same moment", rule 21). Asked by Nik, TRIAD chat, 2026-11-18 6:19 PM. Decision **F1-D8** ("no undo in v1") is replaced: Nik, TRIAD chat, 2026-11-18 5:54-6:06 PM, after running F6 on the Preview: an owner can undo any merge from the app, and a wrong merge never needs SQL.

**Built in task CT1:** Contact the owner and Messages (1.3, 3.11, rule 22, section 8). Decided by Nik on 2026-11-19 at 11:42 AM; choices (a) only signed-in people send, and (b) the owner sees the sender's name and sign-in email, made by Claude.ai.

**Built in task LU1:** live updates for owners on the board, Messages and the header count (1.1, 1.2, 2, 3.12, rule 23). Decided by Nik on 2026-11-28 at 5:23 PM: the page asks the Feedbox server every 5 seconds while it is open and visible; no Supabase Realtime. No database change.

**Changed in task LU2:** live updates start from the marker the page was drawn with (3.12, points 4, 6 and 7), so a change made before a page's first answer is no longer missed until the next change; and `e2e/live.spec.ts` waits for the answer of the page it opened. Decided by Nik on 2026-12-04 at 3:44 PM (CM1b-D3). No database change.

**Built in task OSF4c:** a time limit, kept text and a key per post for the Post idea and comment forms (1.3, 3.4 point 7), as task OSF3 did for messages. Decided by Nik on 2026-12-08 at 11:57 AM (OSF4b-D1 (A)).

**Built in task OSF2:** settings and general set-up instead of the author's values (decisions OSF1-D1 and OSF1-D2, Nik, 2026-12-06 12:57 PM): `.env.example`; the general set-up scripts in `supabase/setup/` (6); the author's own scripts moved unchanged to `supabase/history/nik/`; a neutral local sender (1.4); the readiness check's settings in a file outside the repository (1.7).

**Not built in version 1 (F1, section 11):** CAPTCHA, many boards per deployment, and editing or unpublishing a changelog entry in the app (the database allows both for owners; no screen offers them). The check of the hosted Preview was designed in task P1 and built in task P1a (1.6).

**Decisions** (from the F5, A1, F6 and F6a reports, as recorded in the merge task M11):
- **F5-D1 (decided 2026-11-18, done in task O2):** everyone may read who the board's owners are, so the Owner mark shows for every viewer (see 3.6 and 3.10).
- **F5-D2 (decided; built in task P1a):** an end-to-end check of the hosted Preview, as a visitor only (1.6). Started on 2026-12-05 at 6:08 PM; design decisions P1-D1 (a), P1-D2 (a) and P1-D3 by Nik at 6:18 PM.
- **A1-D2 (decided 2026-11-18, fixed later):** the search limit of 20 applies to the whole board before the tab is chosen (see 3.2); it is fixed later, with F6's database work or when a board grows, not now. F6 needed no database change; see the F6 report, decision F6-D2.
- **F6-D1 (recorded in task F6a; Nik did not answer, Claude.ai took the recommendation, Nik may change it):** owners do not find hidden ideas by the board's search; they find them in the tab lists, and never in similar ideas (`similar_ideas` leaves them out, migration line 713).
- **F6-D2 (recorded in task F6a, the same way):** the search limit of 20 (A1-D2) is not fixed now.
- **F6-D3 (recorded in task F6a, the same way):** the merge panel keeps the vote count as a range.
- **F6-D4 (decided before the merge of F6, M11: keep as built):** a removal copy names the person's User UID in this public repository, never an email address.

## 8. The messages part (to carry over to another app)

Task CT1 built "Contact the owner" as a small part with plain, general names, because the same feature is planned for another app (pact-web). This section says what the part is, what it needs from the app around it, and how to carry it over. Nothing in it is specific to Feedbox's ideas, votes or comments.

**What it does:** a signed-in person sends a plain-text message to the owners of one board. The message is stored in the database; no email is sent. The board's owners read the messages on a page only they see, with each sender's name and sign-in email, answer from their own email, and mark each message read or unread.

**Its files:**

| Layer | File | What it holds |
|---|---|---|
| Database | `supabase/migrations/20261119120000_messages.sql` | The table `messages`; RLS (`messages_insert_own`, `messages_read_owner`); the owner functions `board_messages(board)` and `set_message_read(message, read)`; the rate limit kind "message" (trigger `messages_rate_limit`) |
| Database | `supabase/migrations/20261206130000_message_key.sql` (task OSF3) | The column `messages.client_key` (uuid, may be empty) and the unique index `messages_author_client_key_idx` on (author_id, client_key) for rows with a key; signed-in people may write the column |
| Rules and words | `lib/messages/core.ts` (tests: `lib/messages/core.test.ts`) | `MESSAGE_MAX` (2000), `MESSAGES_PER_HOUR` (5), `checkMessage` and `cleanMessage` (trim, 1 to 2000 characters as a person counts them), `messageCounter`, `inboxLabel` ("Messages (2)"), `inboxSummary`, `replyHref` (a `mailto:` link), and every sentence on the screens (`MESSAGE_WORDS`). Pure TypeScript, no Supabase or Next.js import |
| Server | `lib/messages/data.ts` | `sendMessage`, `countUnread`, `getInbox`, `setMessageRead`, each through the Supabase server client with the person's own session |
| Screens | `app/contact/page.tsx`, `app/contact/ContactForm.tsx`, `app/contact/actions.ts`; `app/messages/page.tsx`, `app/messages/MarkButton.tsx`, `app/messages/actions.ts` | The two pages and their server actions |
| Wiring | `components/Footer.tsx` (the link), `components/Header.tsx` and `app/layout.tsx` (the count for owners), `app/globals.css` (section "Contact the owner and Messages") | The only places the rest of the app knows about the part |
| Tests | `supabase/tests/13_messages.sql`, `supabase/tests/14_message_key.sql`, `lib/messages/data.test.ts`, `e2e/messages.spec.ts`, the checks `supabase/history/nik/checks/<project>-messages.sql` and `<project>-message-key[-before].sql` and their cases in `scripts/test-sql-checks.sh` | |

**A message sent twice is stored once (task OSF3).** The form (`app/contact/ContactForm.tsx`) lets a person send again when no answer came within 10 seconds (task MW1c). If the first send did reach the database, that retry used to store a second copy (shown in task OSF1).
- When Send is pressed, the form makes a key (`crypto.randomUUID()`) and puts it in the hidden field `client_key`; it keeps the same key for every retry of the same text. A changed text is a new message with a new key, and after "sent" the next message gets a new key.
- `sendMessage` (`lib/messages/data.ts`) inserts the key. The database refuses the same key twice from one person (23505 on `messages_author_client_key_idx`), and `sendMessage` reports that as sent, because the message is stored. Every other error is reported as before.
- A form sent before the page's script has started carries no key and is stored as before. On a database without the column (the OSF3 migration not applied yet), PostgREST answers `PGRST204`, and `sendMessage` sends again without the key; so the app works before and after the migration.
- The rate-limit trigger runs before the unique index: a refused retry is not counted, but a retry of a person's fifth message in the hour meets the limit first ("You are posting quickly…"); the message itself is stored once (`supabase/tests/14_message_key.sql`, section 5).

**What it needs from the app around it:**

1. A table `public.boards` with a `uuid` primary key `id` (a message belongs to one board; in an app without boards, one row for the whole site is enough).
2. A table `public.profiles` keyed by the `auth.users` id, with a `display_name` (the sender's name on the Messages page; `on delete cascade` removes a person's messages with them).
3. The functions `public.is_board_owner(board uuid)` (who may read and mark) and `public.has_display_name()` (who may send).
4. A rate limit trigger function that takes the kind as its argument, here `private.enforce_rate_limit('message')` with `private.recent_count(kind, user)`. An app without one can drop the trigger, or carry over the two functions with only the kind "message".
5. Supabase Auth, so that `auth.users` holds the sender's email and `auth.uid()` names the sender.
6. On the server: a Supabase server client that sends the person's session (`createClient` in `lib/supabase/server.ts`), the current board's id, and whether the viewer is an owner (`getViewer` in data.ts). On the screens: a date component in the viewer's time zone (`components/LocalDate.tsx`) and the shared styles (`.card`, `.btn`, `.textarea`, `.alert`, `.chip`).

**To carry it over:** copy the migration (renaming the board and profile tables if the other app names them differently), `lib/messages/`, the two page folders and the CSS section; add the footer link, the header link and the count; then run its tests there. Its rules hold in the database itself (RLS, the length check, the rate limit, the owner checks), so screens built differently stay safe.

