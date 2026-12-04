# CLAUDE.md: working rules for Claude Code in this repository

Only what the repository cannot show. What the code, `package.json`, `README.md`, `docs/ARCHITECTURE.md` or a script's header already says is not repeated here (task CM1).

## Where things are
- Local folder on Nik's Mac: `/Users/nikolajivancic/Work/triad-feedbox`
- Reports and task texts: `/Users/nikolajivancic/CC reports and tasks/`; design inputs: its `feedbox-inputs/` (also copied into `design/`)
- Vercel project `triad-feedbox`, team `nikolaj-ivancics-projects`. Supabase: organisation TRIAD (Pro plan), projects `feedbox-preview` and `feedbox-prod`, region Americas

Feedbox is the worked example for an article about TRIAD (Tracker-Recorded, Independently Approved Development). Keep everything generic. Nothing from pact-web goes in this repository.

## GitHub account and how to push
- Every git and GitHub action runs as the account `adriatic`. There is no second account.
- **Before any git command, run `git rev-parse --show-toplevel`** and check that it prints `/Users/nikolajivancic/Work/triad-feedbox`.
- Push over SSH (`origin` is `git@github.com:adriatic/triad-feedbox.git`; the key for github.com is set in `~/.ssh/config`).
- **GitHub CLI:** `gh` is the single program `~/gh-cli` (not on `PATH`, not a folder). Put **`env -u GH_TOKEN`** before every command, so it uses its stored sign-in (account `adriatic`, macOS keychain, `~/.config/gh`); the shell's `GH_TOKEN` is limited to chosen repositories and is refused here.
  - Read-only check: `env -u GH_TOKEN ~/gh-cli api repos/adriatic/triad-feedbox --jq .full_name`
  - Pull request (after pushing): `env -u GH_TOKEN ~/gh-cli pr create --repo adriatic/triad-feedbox --base main --head <branch> --title "..." --body-file <file>`
  - Checks: `env -u GH_TOKEN ~/gh-cli pr checks <number> --repo adriatic/triad-feedbox`
  - Merge, only in a merge task: `env -u GH_TOKEN ~/gh-cli pr merge <number> --repo adriatic/triad-feedbox --squash --match-head-commit <approved sha>`
- **Never print, copy or move a token.** Never run `gh auth token`, never use `--show-token`, never echo `GH_TOKEN`. Never open key or environment files; refer to them by name only. Do not look for other credentials.
- CI runs on the branch push itself, and Vercel builds a Preview of every pushed branch at `https://triad-feedbox-git-<branch>-nikolaj-ivancics-projects.vercel.app`, so checks and the Preview can be verified before the pull request exists.

## Branches, pull requests and merging
1. Each task works on its own branch from `main`, named after the task in lowercase with a short topic (for example `cm1-claude-md`, `mw1b-live-members`), and opens exactly ONE pull request into `main`.
2. Never push to `main` directly. The ruleset on `main` restricts deletions, blocks force pushes, requires a pull request (0 approvals) and six status checks: `lint`, `typecheck`, `unit`, `db`, `e2e` (the jobs of `.github/workflows/ci.yml`) and `Vercel`.
3. **Never merge** in a build task. Merging is a separate merge task (M2, M3, …), given only after Nik says "merge" in his chat with Claude.ai. Nik's word, with its time, is recorded in the TRIAD tracker, and the merge task message quotes it.
4. A merge task: check that the branch head is the approved commit, confirm the pull request's checks are green, squash-merge with gh (`--match-head-commit`), delete the branch, confirm that the Production deployment of `main` succeeds, tag the merge commit with the task's code in lowercase (for example `lu1`, `mw1`, `cm1`), and report.

## Three rules that are never broken
1. **You never hold a Supabase secret key**: not in a file on the Mac, not in your shell, not in a commit. No secret key of a hosted project exists anywhere outside the Supabase dashboard. (The three unused GitHub Actions secrets `SUPABASE_PREVIEW_SECRET_KEY`, `SUPABASE_PREVIEW_PUBLISHABLE_KEY` and `SUPABASE_PREVIEW_URL` were deleted on 2026-11-18, Nik's decision A1-D1.)
2. **You never apply a change to a hosted database.** No `supabase login`, no `supabase db push`, no SQL against `feedbox-preview` or `feedbox-prod`. You write the migration; Claude.ai reads it line by line; Nik runs it, first on Preview, then on Production. Local Supabase in Docker (colima) for tests is fine.
3. **No secrets on the Mac for this project.** No `.env.local` with keys, no Supabase CLI login, no machine-user token. `.gitignore` excludes every `.env*` file.

## Reports
- Every task ends with a report `summary-task-<id>-<topic>.md` in `/Users/nikolajivancic/CC reports and tasks/`, also committed to the branch `cc-reports` of `adriatic/triad-feedbox` (file at the branch root; not the repository `adriatic/cc-reports`) and pushed.
- Form: first the results, links, check names and commit hashes. Then "Steps for Nik", only for what only a person can judge: each step with its code (`<task>-1`, `<task>-2`, …) and a Result line; at most two windows and five steps; never watching windows for changes or searching dense pages. Say plainly when none are needed. Then "Decisions for Nik", in their own section at the end, each saying plainly "your decision" with a recommendation.
- Before pushing, search the report for unfilled placeholders or missing items and fix them; push it once. The closing message in the terminal gives the `cc-reports` commit hash.
- `cc-reports` is never merged into `main`. Use a separate worktree or `git switch`; never mix report commits into a task branch.
- **Architecture description (task A1):** every task that changes how the parts connect (a new path, a new service, a key, or a rule in the "never" list) updates `docs/ARCHITECTURE.md` in the same pull request, and its report says so.
- **Steps check links by clicking (Nik, F5d-3, 2026-11-17):** a step checks what a link does by clicking it, never by Chrome's hover address box, which did not show on Nik's Mac.

## Database
- Supabase projects were created with "Automatically expose new tables" ON and "Enable automatic RLS" OFF. So every migration revokes the default grants, grants explicitly, and enables RLS on every table it creates: revoke all from anon and authenticated, grant back only what is needed (column by column for writes), enable RLS, add policies. Every security definer function: `set search_path = ''` and full schema names.
- One migration per database task in `supabase/migrations/`. It must run as one script in the Supabase SQL Editor (no psql commands).
- `supabase/seed.sql` (Lumen) is for local and feedbox-preview only. `supabase/production/` holds the few rows feedbox-prod needs.
- Tests: `supabase/tests/NN_name.sql`, each in a transaction that is rolled back, sharing `supabase/tests/_helpers.psql`. Test boards never use the slug `lumen`.
- **A migration is never edited after it has run on feedbox-preview**, not even its comment lines: production must get exactly the file that ran on Preview (`tests/sql-files.test.ts` pins its sha256). A fix is a new migration.

## SQL is code (Nik, 2026-11-13)
Every query Nik runs is written, tested and reviewed like any other code. Nik never types SQL from the tracker and never compares results by eye.
- **Every SQL Nik runs is a file in this repository**, reviewed by Claude.ai line by line, and run from a raw GitHub link pinned to a commit. That includes read-only checks.
- **Which project:** SQL cannot tell feedbox-preview from feedbox-prod (Supabase exposes no project name or ref), so each hosted project holds a marker row in `triad.project`, set once with `supabase/marker/feedbox-preview.sql` or `supabase/marker/feedbox-prod.sql`; the local database is marked `local` by `supabase/marker/local.sql` on every reset. Every check, and every changing script, reads the marker first and refuses in the wrong project.
- **Check scripts** (`supabase/checks/<project>-<moment>.sql`):
  - ONE read-only `SELECT`, with no `$` quoting and no statement that changes anything.
  - It never errors when an object is missing; tables that may not exist are read through `query_to_xml` behind a `to_regclass` test.
  - Row 1 checks the project marker. Row 0 is the overall `PASS`/`FAIL`. Columns `n`, `check_name`, `result` (`PASS` or `FAIL`) and `message`, in plain words: what was found and what was expected.
  - Every expected value is written inside the script; long values are md5 fingerprints taken from a fresh local install.
  - The shared blocks (`-- shared:<name>:begin` … `end`) are identical in every check (a unit test enforces this).
- **Changing scripts** are ONE `do` block, so they are all or nothing. They check the project and the expected state before changing anything. A refusal says what was found, says that nothing was changed, and, when the cause can be a double paste, says that the script may have been pasted twice into one query. To detect a double paste in the same query, compare the row's `xmin` with `pg_current_xact_id()`.
- **Header and footer:** every pasted SQL file (except a migration that has already run) starts with `-- <path> | <N> lines | last line: -- end of <file name>` and ends with `-- end of <file name>`. `npm run sql:headers` sets N, and `unit` fails if either line is wrong.
- **Tests:** `scripts/test-sql-checks.sh` (`npm run test:checks`, CI job `db`) sends each script as the SQL Editor does, as one query string, and shows each check PASSing on its state and FAILing on wrong states (wrong project, empty, seeded, tampered), and each changing script refusing with nothing changed. Add every new script and state there.
- **Steps for Nik with SQL always start with this step: clear all existing queries in the Supabase SQL Editor,** so no earlier query can be run by mistake (clicks found by Nik, 2026-11-13 9:12 PM):
  1. At the top of the SQL Editor, click each "Untitled query" tab.
  2. Its orange dot turns into an ×. Click the ×, which deletes that query.
  3. Repeat until no query tab is left.

  Then, for each script: click **+ New query**, paste from the pinned link, and check that the editor shows the header line and, at the bottom, the last line it names, before clicking **Run**.

## Sign-in emails
- The two email templates in `supabase/templates/` link to `{{ .RedirectTo }}&token_hash={{ .TokenHash }}&type=email`, so both land on `/auth/confirm`, which signs in only when the button is pressed. **Never `{{ .ConfirmationURL }}`**: it goes through supabase.co and comes back with `code=`, which `/auth/confirm` does not accept.
- The hosted projects require email confirmation, and each project's dashboard (Authentication, Emails, Templates) must hold exactly these two subjects and bodies. Nik pastes them; a change to a template file is a step for Nik in both projects.

## Dashboard settings
**Rule (Nik, 2026-11-15 9:04 PM): dashboard settings are code too, and are checked.** Every setting that lives only in a dashboard (Vercel, Supabase, Resend) is written in [`docs/dashboard-settings.md`](docs/dashboard-settings.md), the source of truth, with who checked it and when. When a task needs a dashboard change, the task changes that file in the same pull request and gives Nik the step; after Nik's check, the "Checked" column is updated. **Secrets never appear there**: a row marked **SECRET** names the value and where it lives; never write, ask for or copy the value.

## Is TRIAD ready?
`scripts/triad-ready.sh` (task T1; what it checks: its header, `README.md`, `tests/triad-ready.test.ts`) only reads. Nik runs it in a NEW Terminal tab, not inside Claude Code. When you add a piece to TRIAD, add its check in the script, in `README.md` and in `tests/triad-ready.test.ts`, and update the count of checks in all three.

## Later
- Later tasks add `TRIAD.md` and `templates/` (at the root).
