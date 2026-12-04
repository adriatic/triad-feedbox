# Task CM1: CLAUDE.md cut down to the rules that cannot be found in the code

Date: 2026-12-03 (Pacific). Repository adriatic/triad-feedbox, branch `cm1-claude-md` from `main` (tag `mw1`, 71ce6c5).

## In short

- **CLAUDE.md:** from **211 lines, 4,369 words** to **83 lines, 1,753 words**: 61% fewer lines and 60% fewer words.
- **Moved:** the record of dashboard settings, verbatim, to the new **`docs/dashboard-settings.md`** (89 lines, 1,319 words), under the same headings. CLAUDE.md keeps the rule and names the file in one line.
- **KEEP:** every rule in the KEEP group is in the new file with its meaning unchanged. Only the wording is shorter.
- **DROP:** everything dropped is shown by the repository. The table below names where.
- **Changed files:** only `CLAUDE.md` and `docs/dashboard-settings.md`. No code change, no database change.
- **Local checks:** lint, typecheck and unit (243 tests in 21 files) passed.
- **Commit:** `5f1d781a7dadca741152701a8f680441f3bf5f39`.
- **CI:** green on both runs, but the branch push needed one rerun of `e2e`. The first attempt failed on M2 because of a race in a test helper that this task did not touch; see "CI result". Vercel: success.
- **Pull request:** https://github.com/adriatic/triad-feedbox/pull/14 (open, not merged).
- **triad-ready.sh:** all 19 checks passed. The folder is back on `main`.
- **Not in the old CLAUDE.md, so nothing to keep:** two of the task's KEEP examples.
  - Publishing to dev.to through its API with the key in the Keychain is not in this repository's CLAUDE.md, or anywhere in the repository.
  - The reports' current form (Steps for Nik with codes and Result lines, decisions at the end) is in the task texts, not in CLAUDE.md.

  I did not add either rule; see decisions CM1-D2 and CM1-D3.

## Counts

| | Lines | Words |
|---|---|---|
| CLAUDE.md before (main, 71ce6c5) | 211 | 4,369 |
| CLAUDE.md after (5f1d781) | 83 | 1,753 |
| docs/dashboard-settings.md (new, MOVE) | 89 | 1,319 |

Words are counted by `wc -w`.

## Every part of the old CLAUDE.md

The "Old lines" column refers to CLAUDE.md at 71ce6c5.

| Old lines | Part | Group | Why | Where the repository shows it (DROP) or where it now is (KEEP, MOVE) |
|---|---|---|---|---|
| 1 | Title | KEEP | | New line 1 |
| 4 | GitHub repository and its address | DROP | The repository shows it | `git remote -v`; `docs/ARCHITECTURE.md:123`; `scripts/triad-ready.sh` (Project folder check) |
| 5 | Local folder on Nik's Mac | KEEP | Not in the code, and the `git rev-parse` rule needs it | New "Where things are" |
| 6-7 | Reports folder; design inputs folder (`feedbox-inputs`) | KEEP | Outside the repository | New "Where things are" (one line) |
| 8 | Production address | DROP | Shown | `README.md:83`; `scripts/triad-ready.sh` (Vercel Production check) |
| 8 | Vercel project and team names | KEEP | Not in the code (only in dashboard links) | New "Where things are" |
| 9 | Supabase organisation TRIAD, Pro plan, two projects, region | KEEP | The plan and region are nowhere in the repository | New "Where things are" |
| 11 | Feedbox is TRIAD's worked example; keep it generic; nothing from pact-web | KEEP | A rule, not in the code | New line after "Where things are" |
| 14 | One account, `adriatic` | KEEP | Rule | New "GitHub account" |
| 15 | Run `git rev-parse --show-toplevel` first | KEEP | Rule | New "GitHub account" |
| 16 | Remote over SSH, the key in `~/.ssh/config` | KEEP | How this Mac works (the remote itself is in `.git/config`, but the SSH rule is not) | New "GitHub account" (shortened) |
| 17-21 | `gh` is `~/gh-cli`, always `env -u GH_TOKEN`; the four commands | KEEP | How gh is used on this Mac | New "GitHub account" |
| 22 | Never print, copy or move a token; no key files; look for no credentials | KEEP | Rule | New "GitHub account" (word for word) |
| 23 | CI runs on the push; Preview address of every branch | KEEP | The address pattern is not in the code | New "GitHub account" |
| 26 | One branch per task, `f<n>-<topic>`, one pull request | KEEP | Rule | New "Branches" 1 |
| 27 | Never push to main; the ruleset and the six required checks | KEEP (the history "since M2/M3/M5" DROPPED) | The ruleset is a GitHub setting, not in the code. The history of when each check became required is in the M2, M3 and M5 reports and in `git log -p CLAUDE.md` | New "Branches" 2 |
| 28 | Never merge in a build task; merge only after Nik's "merge", recorded in the tracker | KEEP | Rule | New "Branches" 3 (word for word) |
| 29 | What a merge task does | KEEP | Rule | New "Branches" 4 (word for word) |
| 30 | The CI jobs and what each runs | DROP | Shown | `.github/workflows/ci.yml:16-93` (lint, typecheck, unit, db with `supabase test db`, `test:checks`, `test:races`, e2e with `e2e:supabase` and `test:e2e`). That all five plus Vercel are required stays in new "Branches" 2 |
| 33 | Never hold a Supabase secret key (with the A1-D1 deletion) | KEEP | Rule | New "Three rules" 1. `docs/ARCHITECTURE.md:428` names it as "Three rules" 1, so the heading and numbering are unchanged |
| 34 | Never apply a change to a hosted database; Nik runs every change | KEEP | Rule | New "Three rules" 2 (word for word) |
| 35 | No secrets on the Mac for this project | KEEP | Rule | New "Three rules" 3 (word for word) |
| 37 | Projects created with "expose new tables" ON and "automatic RLS" OFF, so migrations revoke, grant and enable RLS | KEEP | A dashboard choice, not in the code | New "Database", first item (joined with the grants rule of line 66, which says the same in detail) |
| 40 | Every task ends with a report in the folder and on `cc-reports` | KEEP | Rule | New "Reports" 1. I added "of `adriatic/triad-feedbox` … not the repository `adriatic/cc-reports`", as the task asks. Same meaning, and it removes the mix-up with pact-web's reports repository |
| 41 | Order: decisions, then Steps for Nik, then results | KEEP, unchanged | I am unsure whether this is still the rule. The task texts now ask for decisions at the end, so I kept it as written; see CM1-D3 | New "Reports" 2 |
| 42 | Search the report for placeholders before sending | KEEP | Rule | New "Reports" 3 |
| 43 | `cc-reports` never merged into main; worktree or switch | KEEP | Rule | New "Reports" 4 |
| 44 | docs/ARCHITECTURE.md rule (task A1) | KEEP | Rule | New "Reports" 5 (word for word) |
| 45 | Steps check links by clicking (F5d-3) | KEEP | A warning learned from a defect | New "Reports" 6 (word for word) |
| 48-62 | Commands (`npm ci`, `dev`, lint, typecheck, test, build, `db:*`, `test:db`, `test:checks`, `test:races`, `sql:headers`, `e2e:supabase`, `test:e2e`, `screenshots`, `db:types`) | DROP | Shown | The names and what they run: `package.json:11-28`. Install, dev and the three checks: `README.md:13-19`. Docker or colima, `e2e:supabase` and `test:e2e`: `README.md:21-26`. Ports 5542x: `supabase/config.toml:3`. `test:checks`: header of `scripts/test-sql-checks.sh:1-15`. `test:races`: header of `scripts/test-races.sh:1-8`. `screenshots`: header of `e2e/screenshots.spec.ts:1-8`. `test:e2e` against local Supabase only: `e2e/local-supabase.ts:26-28` and `docs/ARCHITECTURE.md:442`. `db:types`: `package.json:25` (it writes the "Generated … do not edit" line). `sql:headers` is still named in new "SQL is code" |
| 65 | One migration per database task; runs as one script in the SQL Editor | KEEP | Rule | New "Database" |
| 66 | Grants, RLS, security definer with `search_path = ''` | KEEP | Rule for writing migrations (checked afterwards by `supabase/tests/01_structure.sql`) | New "Database", first item |
| 67 | `seed.sql` local and Preview only; `supabase/production/` for prod | KEEP | Rule (the seed's header also says it, but the rule about `production/` is not written elsewhere) | New "Database" |
| 68 | pgTAP tests: naming, rolled back, `_helpers.psql`, never the slug `lumen` | KEEP | The `lumen` rule is not in the code | New "Database" |
| 69 | A migration is never edited after it ran on Preview | KEEP | Rule, from a defect | New "Database" (shortened; same meaning) |
| 72-89 | SQL is code: files only, pinned links, project marker, check scripts, shared blocks, changing scripts, header and footer, tests, clearing the SQL Editor | KEEP | Rules. `README.md:64` and `docs/ARCHITECTURE.md:94` name the section "SQL is code", so the heading is unchanged | New "SQL is code" (only shortened wording) |
| 92 | The two templates: file names, subjects, `verifyOtp` details | DROP (details) | Shown | `supabase/templates/confirmation.html` and `magic_link.html`; subjects in `supabase/config.toml:266-272` and in `docs/dashboard-settings.md`; the button-only sign-in in `app/auth/confirm/actions.ts:9-13` and `docs/ARCHITECTURE.md` rule 8 |
| 92 | The link form, and **never `{{ .ConfirmationURL }}`** | KEEP | A warning learned from a defect | New "Sign-in emails" 1. `docs/ARCHITECTURE.md:435` names "Sign-in emails", so the heading is unchanged |
| 93 | Hosted projects require confirmation; each dashboard must hold both templates; a change is a step for Nik in both projects | KEEP | A dashboard rule | New "Sign-in emails" 2 (word for word) |
| 94 | `config.toml` mirrors this locally; `tests/email-templates.test.ts` keeps them in line | DROP | Shown | `supabase/config.toml:237, 266-272`; `tests/email-templates.test.ts` |
| 95 | A fresh local stack sends default emails for a few seconds; `global-setup.ts` waits | DROP | Shown | `e2e/global-setup.ts:1-8` explains it in full |
| 98-100 | Dashboard settings rule; secrets never written | KEEP | Rule | New "Dashboard settings" (now naming `docs/dashboard-settings.md` as the place) |
| 102-184 | The record: Vercel settings and their notes, Supabase sign-in, URL configuration, providers and rate limits, local against hosted, choices at creation, Resend | MOVE | Needed only when a task touches a dashboard; long | `docs/dashboard-settings.md:7-89`, verbatim. The only edits: two references "(see "Sign-in emails")" and "(see "Three rules")" now say "CLAUDE.md". CLAUDE.md lists the moved section names, because other files still point at them there (see CM1-D1) |
| 187-189 | triad-ready.sh: what it is, run in a new Terminal tab | KEEP (short) | Who runs it and where is a rule | New "Is TRIAD ready?" |
| 191-193 | What it prints, the 19 checks, that it only reads, the `TRIAD_*` overrides | DROP | Shown | The header of `scripts/triad-ready.sh:1-47`; `README.md:91-99`; `tests/triad-ready.test.ts`. "Only reads" stays in CLAUDE.md in a few words |
| 194 | When you add a piece to TRIAD, add its check everywhere and update the count | KEEP | Rule | New "Is TRIAD ready?". "Here" (CLAUDE.md's list of checks) is gone with the list, so the places are now the script, `README.md` and `tests/triad-ready.test.ts` |
| 197 | No link to the page you are on | DROP | Shown, and guarded by tests | `docs/ARCHITECTURE.md:439` (rule 13); `e2e/screens.spec.ts:131` and `:158` |
| 198 | `app/` routes | DROP | Shown | `app/` itself; `docs/ARCHITECTURE.md` 1.2 (lines 44-59) and 3.1-3.12 |
| 199 | `proxy.ts` | DROP | Shown | `docs/ARCHITECTURE.md:53`; `proxy.ts` |
| 200 | `lib/supabase/`; the browser never calls Supabase itself | DROP | Shown, and guarded | `docs/ARCHITECTURE.md:427` (rule 1) and `:31`; `e2e/fixtures.ts` |
| 201 | `components/` and what each does | DROP | Shown | `components/` (each file has a header comment); `docs/ARCHITECTURE.md` 3.x |
| 202 | `app/globals.css` | DROP | Shown | The file's own comments |
| 203 | `e2e/` files, including the note on members-live.spec.ts | DROP (the note was also out of date in its MW1b wording, corrected only in MW1c) | Shown | `e2e/` (each spec has a header comment; `members-live.spec.ts:1-27` says what it does and what MW1c fixed) |
| 204 | `screenshots/F5/` | DROP | Shown | `e2e/screenshots.spec.ts:1-8` |
| 205 | `lib/feedbox/` is pure TypeScript | DROP | Shown, and enforced | `eslint.config.mjs:10-16` (`no-restricted-imports`: no Supabase, Next or React); `docs/ARCHITECTURE.md:56` |
| 206 | `lib/messages/` | DROP | Shown | `docs/ARCHITECTURE.md` section 8 (line 484) |
| 207 | `lib/live/` | DROP | Shown | `docs/ARCHITECTURE.md` 3.12 (line 390); the files' headers |
| 208 | `design/` | DROP | Shown | `design/FEEDBOX-DESIGN-BRIEF.md`; `README.md:101` |
| 209 | `supabase/` folders | DROP | Shown | The folders and their files' headers; `docs/ARCHITECTURE.md:459` (where the SQL Nik runs lives) |
| 210 | `scripts/` and `tests/` | DROP | Shown | Each script's header; the tests' names |
| 211 | "Later tasks add `TRIAD.md` and `templates/`" | KEEP | I am unsure. It is a plan, not a rule, and it may belong in the tracker. Nothing in the repository shows it, so I kept it | New "Later" |

**Added, not in the old file:**
- The opening line says what CLAUDE.md holds.
- One paragraph under "Dashboard settings" lists the section names that moved, because other files still point at them in CLAUDE.md (see CM1-D1).
- Nothing else is new.

## CI result

| Run | Trigger | Result |
|---|---|---|
| 47256458395, attempt 1 | Push of 5f1d781 | lint, typecheck, unit and db **success**; e2e **failure**: 40 passed, 1 failed, 1 skipped (14.6 min) |
| 47256458395, attempt 2 (rerun of the failed job) | The same commit | e2e **success**: 41 passed, 1 skipped (8.5 min). Run conclusion: **success** |
| 47259922147 | Pull request #14 | lint, typecheck, unit, db and e2e **success** (e2e 41 passed, 1 skipped, 8.4 min) |
| Vercel | 5f1d781 | **success** (Preview built) |

The skipped test is `e2e/screenshots.spec.ts`, which runs only with `npm run screenshots`. It was skipped in every run before this one too.

**Why attempt 1 failed.** This was not caused by this branch, which changes only Markdown. The failed test was "lost messages: M2". Its very first step waited 6.7 minutes for a vote button, until the test's time limit. The page snapshot shows "Welcome to Lumen": the test person had no display name.

The cause is a race in the test helper `signIn` (`e2e/helpers.ts:54-59`):
1. It clicks Continue on /welcome, and then only waits until the header no longer says "Viewing as visitor".
2. But /welcome already says "Signed in", so the helper can return before the name is saved.
3. M2's next `goto` then cancels the save, and the proxy sends the person back to /welcome.

The helper is in every e2e test that names a new person, so any of them can hit this, rarely. It passed in every earlier run, including MW1c's three. This task may not change that file, so I am proposing the fix as a decision (CM1-D4).

## Pull request

https://github.com/adriatic/triad-feedbox/pull/14, from `cm1-claude-md` to `main`, head `5f1d781a7dadca741152701a8f680441f3bf5f39`. Open, **not merged**. Its checks: lint, typecheck, unit, db, e2e and Vercel all pass.

## Step 6: triad-ready.sh (run on cm1-claude-md at 5f1d781)

```
PASS macOS version: macOS 27.2.1 (build 26B131). Information only.
PASS Claude desktop app: running (this check cannot see whether its link to Claude.ai works).
PASS Chrome: running.
PASS Claude Code: installed, version 2.1.333.
PASS Node.js: v24.15.0, the major version 24 that the project's .nvmrc asks for.
PASS Project folder: /Users/nikolajivancic/Work/triad-feedbox is a clone of adriatic/triad-feedbox, on branch cm1-claude-md.
PASS Git working tree: clean; last commit 5f1d781 CM1: cut CLAUDE.md down to the rules that cannot be found in the code. Information only.
PASS Reports folder: /Users/nikolajivancic/CC reports and tasks exists and has write permission (nothing was written); it holds feedbox-inputs and 161 summary-task reports.
PASS Obsidian vault: /Users/nikolajivancic/Obsidian/pact-web and its TRIAD folder (with TRIAD setup.md) exist.
PASS Docker: running (Docker 29.5.2). The local database itself is not looked at.
PASS GitHub sign-in: the stored GitHub sign-in is account adriatic, and it can read adriatic/triad-feedbox.
PASS git over SSH: the project folder can read branch main from GitHub over SSH (Claude Code pushes over SSH; a push was not tried).
PASS Reports branch: cc-reports exists on GitHub (latest commit 882f085).
PASS Required checks: branch main requires lint typecheck unit db e2e Vercel before a merge.
PASS CI on main: the latest CI run passed (commit 71ce6c5, 2026-12-04T02:44:55Z).
PASS Vercel Production: https://triad-feedbox-delta.vercel.app answers HTTP 200 and the page contains the word Feedbox.
PASS Vercel build of main: Vercel's status on the latest commit of main is success.
PASS Supabase feedbox-preview: the address of project qrbeiveyomidfafivuta answers HTTP 401 and asks for a key, as expected (no key is sent; the database itself is not looked at).
PASS Supabase feedbox-prod: the address of project imlitxtkpvrcmijgdsrw answers HTTP 401 and asks for a key, as expected (no key is sent; the database itself is not looked at).
READY: all 19 checks passed.
```

Afterwards the local folder was switched back to `main` (71ce6c5, clean).

## The full new CLAUDE.md (at 5f1d781)

````markdown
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
1. Each task works on its own branch from `main`, named `f<n>-<topic>` (for example `f2-core`), and opens exactly ONE pull request into `main`.
2. Never push to `main` directly. The ruleset on `main` restricts deletions, blocks force pushes, requires a pull request (0 approvals) and six status checks: `lint`, `typecheck`, `unit`, `db`, `e2e` (the jobs of `.github/workflows/ci.yml`) and `Vercel`.
3. **Never merge** in a build task. Merging is a separate merge task (M2, M3, …), given only after Nik says "merge" in his chat with Claude.ai. Nik's word, with its time, is recorded in the TRIAD tracker, and the merge task message quotes it.
4. A merge task: check that the branch head is the approved commit, confirm the pull request's checks are green, squash-merge with gh (`--match-head-commit`), delete the branch, confirm that the Production deployment of `main` succeeds, tag the merge commit `f<n>`, and report.

## Three rules that are never broken
1. **You never hold a Supabase secret key**: not in a file on the Mac, not in your shell, not in a commit. No secret key of a hosted project exists anywhere outside the Supabase dashboard. (The three unused GitHub Actions secrets `SUPABASE_PREVIEW_SECRET_KEY`, `SUPABASE_PREVIEW_PUBLISHABLE_KEY` and `SUPABASE_PREVIEW_URL` were deleted on 2026-11-18, Nik's decision A1-D1.)
2. **You never apply a change to a hosted database.** No `supabase login`, no `supabase db push`, no SQL against `feedbox-preview` or `feedbox-prod`. You write the migration; Claude.ai reads it line by line; Nik runs it, first on Preview, then on Production. Local Supabase in Docker (colima) for tests is fine.
3. **No secrets on the Mac for this project.** No `.env.local` with keys, no Supabase CLI login, no machine-user token. `.gitignore` excludes every `.env*` file.

## Reports
- Every task ends with a report `summary-task-<id>-<topic>.md` in `/Users/nikolajivancic/CC reports and tasks/`, also committed to the branch `cc-reports` of `adriatic/triad-feedbox` (file at the branch root; not the repository `adriatic/cc-reports`) and pushed.
- Order: decisions Nik must make, then Steps for Nik (complete, numbered), then results, links, check names and commit hashes.
- Before sending, search the report for unfilled placeholders or missing items and fix them.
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

Other files still name sections that moved there in task CM1: "App settings on Vercel", "Vercel", "Sign-in by email", "Resend", "Local Supabase against these settings"; they are in `docs/dashboard-settings.md` under the same headings. ("Commands" and "Layout" were dropped: see `package.json` and `eslint.config.mjs`.)

## Is TRIAD ready?
`scripts/triad-ready.sh` (task T1; what it checks: its header, `README.md`, `tests/triad-ready.test.ts`) only reads. Nik runs it in a NEW Terminal tab, not inside Claude Code. When you add a piece to TRIAD, add its check in the script, in `README.md` and in `tests/triad-ready.test.ts`, and update the count of checks in all three.

## Later
- Later tasks add `TRIAD.md` and `templates/` (at the root).
````

## Steps for Nik

None are needed.

## Decisions for Nik

- **CM1-D1. Update the files that still point at moved or dropped CLAUDE.md sections?** Your decision. This task could change no other file. These still name a CLAUDE.md section that is now in `docs/dashboard-settings.md` or gone:
  - `lib/supabase/env.ts:1` and `:11`: the error text "see "App settings on Vercel" in CLAUDE.md", which a person sees when a setting is missing;
  - `README.md:87`;
  - `docs/ARCHITECTURE.md:56` ("Layout"), `:105` ("Sign-in by email"), `:119` ("Vercel"), `:136` ("Commands"), `:141`, `:412` ("Resend"), `:457` and `:458`;
  - comments in `supabase/config.toml:118` and `:245`, and in `scripts/triad-ready.sh:20` and `:252`.

  The new CLAUDE.md names where each moved section now is, so nothing is lost meanwhile. I recommend **yes, in one small follow-up task**, after #14 is merged. It changes only text: the error message, README, ARCHITECTURE and comments.
- **CM1-D2. Add the dev.to rule?** Your decision. The task names "publishing to dev.to through its API with the key in the Keychain" as a KEEP example, but no such rule is in this CLAUDE.md or anywhere in the repository. I did not invent its wording. I recommend that **you, or Claude.ai, give the exact rule** in the task that first publishes to dev.to. It belongs with the TRIAD rules (see CM1-D5), since it is about the article, not about Feedbox.
- **CM1-D3. The report form in CLAUDE.md.** Your decision. "Reports" item 2 still says "decisions Nik must make, then Steps for Nik, then results". Every task text now asks for "Steps for Nik" with codes (`<task>-1`, …) and a Result line, and for decisions in their own section at the end, each saying "your decision" with a recommendation. I kept the old line, because the task said to keep each rule's meaning. I recommend **replacing it with the form the tasks now use**, in the follow-up task of CM1-D1.
- **CM1-D4. Fix the sign-in race in the e2e helper** (the cause of the first e2e failure)? Your decision. The fix is in `e2e/helpers.ts:54-59`: after Continue, wait until the page has left /welcome (`await expect(page).not.toHaveURL(/\/welcome/)`), or until the header shows the new name. It is test code only. I recommend **yes, in the same follow-up task as CM1-D1**: otherwise any e2e test that names a new person can fail now and then, and a rerun hides it.
- **CM1-D5. Also put the TRIAD rules that are not about Feedbox into your global CLAUDE.md on this Mac (`~/.claude/CLAUDE.md`), as Jura did?** Your decision. There is no global CLAUDE.md on this Mac now.
  - **What would go there:**
    - never print, copy or move a token;
    - never apply a change to a hosted database (Nik runs it; Claude.ai reviews);
    - never merge in a build task (merge only after your recorded "merge");
    - every SQL you run is a reviewed file run from a pinned link, starting with clearing the SQL Editor;
    - every task ends with a report (form, placeholder search, push once, hash in the closing message);
    - steps check links by clicking;
    - the dev.to rule (CM1-D2).
  - **What would stay in each project's CLAUDE.md:** the places, which differ by project. For example, Feedbox's reports go to the `cc-reports` branch of adriatic/triad-feedbox, but pact-web's go to the repository adriatic/cc-reports. Also the project's tools: `~/gh-cli` with `env -u GH_TOKEN`, the Supabase projects and the dashboards.
  - **What it would change:**
    - Claude Code would read those rules in every session on this Mac, in every project, including pact-web and any new one. So a new project is protected from its first session.
    - Each Feedbox session reads them once more, so the Feedbox CLAUDE.md would get shorter again.
    - But a rule in the global file applies where a project has not agreed to it. A difference between projects (such as the reports' place) must then be written in each project, or the global rule will be applied wrongly.
    - The global file is not in any repository. It has no review, no history and no CI, unless it is kept in one, for example as the planned `TRIAD.md` with the global file pointing to it.
  - **I recommend yes, but only for the rules that hold in every project, with no places in them.** Keep the source in the repository as `TRIAD.md` (the "Later" item), and let `~/.claude/CLAUDE.md` hold one line that tells Claude Code to read it. Do it as its own task after CM1-D1, so it is reviewed like any other change.
