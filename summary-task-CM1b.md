# Task CM1b: TRIAD.md, a one-line global CLAUDE.md, and two rule changes

Date: 2026-12-04 (Pacific). Repository adriatic/triad-feedbox, branch `cm1b-triad-md` from `main` (tag `cm1a`, bab1713).

## In short

- **Pull request:** https://github.com/adriatic/triad-feedbox/pull/16. It is open and not merged.
- **Commit:** `0d616fb9e7155fd810a4da0529c3917ea9daa830`. It changes 6 files (+61 / −30): `TRIAD.md` (new), `CLAUDE.md`, `README.md`, `docs/ARCHITECTURE.md`, `docs/dashboard-settings.md` and `scripts/triad-ready.sh` (one comment line).
- **Local checks:** lint, typecheck and unit (243 tests) pass. e2e: 41 passed, 1 skipped (7.4 m).
- **CI:**
  - push run 47430839281 passed all five jobs;
  - pull-request run 47432519722 passed after one rerun of its e2e job (see "CI" below);
  - Vercel: success.
  - The waits followed the new 12-minute rule, with a direct check every 2 minutes. The push run finished at the 10-minute check.
- **Global `~/.claude/CLAUDE.md`:** it did not exist before. It now holds the one line.
- **triad-ready.sh:** all 19 checks passed, on branch `cm1b-triad-md`. The folder is back on `main` and clean.
- **Not changed:** no code, no database, nothing run on a hosted database or a Preview.

## Line and word counts

| File | Lines | Words |
|---|---|---|
| `CLAUDE.md` before (tag `cm1a`) | 81 | 1,800 |
| `CLAUDE.md` after | 74 | 1,327 |
| `TRIAD.md` (new) | 38 | 827 |

(`wc -l -w`. TRIAD.md's count includes its two new rules and its short opening paragraph.)

## Which rules moved to TRIAD.md and which stayed, by section of the old CLAUDE.md

| Old CLAUDE.md section | Moved to TRIAD.md | Stayed in CLAUDE.md |
|---|---|---|
| (top) | the name "TRIAD is Tracker-Recorded, Independently Approved Development", in TRIAD.md's opening | the title and the "Only what the repository cannot show" line. **New first line:** "**Read [TRIAD.md](TRIAD.md) first; it holds the rules for every TRIAD project.** This file holds only what is specific to Feedbox." |
| Where things are | nothing | all: the folder, the reports folder, Vercel and Supabase names, and the "worked example … Nothing from pact-web" paragraph. **Added** here: "Reports branch: `cc-reports` of `adriatic/triad-feedbox` (not the repository `adriatic/cc-reports`)", taken from the old report rule |
| GitHub account and how to push | "**Never print, copy or move a token.** …", unchanged, as the section "Keys and passwords" | the account `adriatic`, the `--show-toplevel` check, SSH, `~/gh-cli` with `env -u GH_TOKEN` and its commands, and CI and the Preview address |
| Branches, pull requests and merging | items 1, 3 and 4 unchanged; item 2 as "Never push to `main` directly. (The project's CLAUDE.md lists the ruleset and the required checks on `main`.)" | the ruleset sentence, as the new section "The ruleset on `main`" |
| Three rules that are never broken | rule 2's principle, as "Hosted databases": "**You never apply a change to a hosted database.** You write the migration; Claude.ai reads it line by line; Nik runs it, first on Preview, then on Production." | rules 1 and 3 in full. Rule 2 keeps its Feedbox part, "No `supabase login`, no `supabase db push`, no SQL against `feedbox-preview` or `feedbox-prod`. Local Supabase in Docker (colima) for tests is fine.", and points to TRIAD.md |
| Reports | the file-name bullet (changed, see below), Form, "Before pushing … push it once", "`cc-reports` is never merged", and "Steps check links by clicking" | "Architecture description (task A1)", now its own section, because it names `docs/ARCHITECTURE.md` |
| Database | nothing | all (Supabase-specific) |
| SQL is code (Nik, 2026-11-13) | the opening paragraph and "Every SQL Nik runs is a file in the project's repository …" (was "this repository") | everything else, under the new name "SQL scripts in this project": the project marker, check scripts, changing scripts, header and footer, tests, and the SQL Editor clearing step |
| Sign-in emails | nothing | all |
| Dashboard settings | the rule, with "(Vercel, Supabase, Resend)" and the file path replaced by "the project's dashboard-settings file (its CLAUDE.md names it)" | the pointer: "Feedbox's dashboard settings (Vercel, Supabase, Resend) are recorded in `docs/dashboard-settings.md`. The rule is in TRIAD.md, "Dashboard settings"." |
| Is TRIAD ready? | nothing | all |
| Later | "`TRIAD.md`" removed (it now exists) | "Later tasks add `templates/` (at the root)." |

**Wording:** the moved text is word for word, except for these changes:
- "this repository" became "the project's repository";
- the places that name a Feedbox file became "the project's CLAUDE.md names it";
- item 2 of the branch rules was split;
- each moved rule that keeps a Feedbox part has a pointer.

**About "the three roles and that Nik decides":** CLAUDE.md had no section of its own for the roles. They appear only inside the moved rules (Nik decides and runs SQL, Claude.ai reviews, Claude Code builds, the TRIAD tracker records Nik's word), so they moved with those rules. I did not write a new roles section; see decision CM1b-D2.

## The new and changed rules, as written in TRIAD.md

**Waiting (M16-D2), TRIAD.md lines 21-23:**

> ## Waiting (Nik, 2026-12-04 11:11 AM, decision M16-D2)
> - **Every wait (CI, Vercel, a deployment, a long command) has a limit of 12 minutes.** Check progress directly every 2 minutes, never only through a background loop, which can fail without a sign. When the limit passes, stop waiting and report what you see, with links.
> - Why: in task M16 a background wait loop never started, and Claude Code sat idle until Nik noticed.

**Publishing, TRIAD.md lines 35-38:**

> ## Publishing is Claude Code's work too
> - The writing stays in Obsidian, where Nik and Claude.ai write each article, and the Obsidian file is the source of truth.
> - Putting it on dev.to is Claude Code's job, through the dev.to API: Claude Code creates each new draft and changes existing ones; nothing is pasted by hand.
> - The developer's only part is copying a new draft's preview address once, because the API does not give it.

**Report file name (CM1a-D2), TRIAD.md line 26:**

> - Every task ends with a report, with the file name the task gives (`summary-task-<id>….md`), in the project's reports folder (its CLAUDE.md names it), also committed to the branch `cc-reports` of the project's repository (file at the branch root) and pushed.

The old line said: "Every task ends with a report `summary-task-<id>-<topic>.md` in `/Users/nikolajivancic/CC reports and tasks/`, also committed to the branch `cc-reports` of `adriatic/triad-feedbox` (file at the branch root; not the repository `adriatic/cc-reports`) and pushed." The folder and the repository are now in CLAUDE.md's "Where things are".

## The global CLAUDE.md (`/Users/nikolajivancic/.claude/CLAUDE.md`, outside the repository)

- **Before:** the file did not exist (`ls: /Users/nikolajivancic/.claude/CLAUDE.md: No such file or directory`), so there was nothing to keep.
- **After** (1 line):

```
For TRIAD work, read TRIAD.md in the project folder, for now /Users/nikolajivancic/Work/triad-feedbox/TRIAD.md.
```

## Pointers changed

| File:line | Old | New |
|---|---|---|
| `README.md:64` | ("SQL is code" in [CLAUDE.md](CLAUDE.md)) | ("SQL is code" in [TRIAD.md](TRIAD.md)) |
| `README.md:87` | (the rule is in the section "Dashboard settings" of [CLAUDE.md](CLAUDE.md)) | (the rule is in the section "Dashboard settings" of [TRIAD.md](TRIAD.md)) |
| `docs/ARCHITECTURE.md:94` | (CLAUDE.md, "SQL is code"; `supabase/marker/*.sql`) | (CLAUDE.md, "SQL scripts in this project"; `supabase/marker/*.sql`) |
| `docs/ARCHITECTURE.md:123` | (CLAUDE.md, "Branches, pull requests and merging") | (TRIAD.md, "Branches, pull requests and merging") |
| `docs/ARCHITECTURE.md:128` | (CLAUDE.md, item 2 of the branch rules; | (CLAUDE.md, "The ruleset on `main`"; |
| `docs/ARCHITECTURE.md:130` | (CLAUDE.md, "Reports") | (TRIAD.md, "Reports") |
| `docs/ARCHITECTURE.md:442` | CLAUDE.md, "Three rules" 2 | TRIAD.md, "Hosted databases"; CLAUDE.md, "Three rules" 2 |
| `docs/ARCHITECTURE.md:453` | (the rule: CLAUDE.md, "Dashboard settings") | (the rule: TRIAD.md, "Dashboard settings") |
| `docs/ARCHITECTURE.md:459` | (CLAUDE.md, "SQL is code") | (TRIAD.md, "SQL is code"; CLAUDE.md, "SQL scripts in this project") |
| `docs/dashboard-settings.md:3` | The rule is in CLAUDE.md, section "Dashboard settings": | The rule is in TRIAD.md, section "Dashboard settings": |
| `scripts/triad-ready.sh:252` (comment) | (extra: from CLAUDE.md, "Branches"; the ruleset since M5) | (extra: from CLAUDE.md, "The ruleset on main"; the ruleset since M5), with the dashes shortened to keep the line's width |

**Checked and left as they are,** because they name sections that stayed in CLAUDE.md:
- `.gitignore:16` (rule 3);
- `docs/ARCHITECTURE.md:12` (architecture description), `:99` and `:287`, `:435` (Sign-in emails), `:428` (Three rules 1 and 3);
- `docs/dashboard-settings.md:5` (history), `:40` (Sign-in emails), `:80` (Three rules);
- `scripts/triad-ready.sh:20` and `:104` (the gh sign-in).

## CI

| Check | Push run 47430839281 (0d616fb) | Pull-request run |
|---|---|---|
| lint | pass (47 s) | pass (1 m 10 s) |
| typecheck | pass (1 m) | pass (42 s) |
| unit | pass (1 m 1 s) | pass (1 m 4 s) |
| db | pass (4 m 4 s) | pass (3 m 58 s) |
| e2e | pass (9 m 26 s; 41 passed, 1 skipped) | **attempt 1 failed** (1 failed, 40 passed, 1 skipped), **attempt 2 passed** (10 m 5 s; 41 passed, 1 skipped) |
| Vercel | pass: Deployment has completed (https://vercel.com/nikolaj-ivancics-projects/triad-feedbox/397xRYAkHUBXH8CFZdGnedRmdR27) | (same commit) |

- Push run: https://github.com/adriatic/triad-feedbox/actions/runs/47430839281
- Pull-request run: https://github.com/adriatic/triad-feedbox/actions/runs/47432519722 (failed attempt 1: https://github.com/adriatic/triad-feedbox/actions/runs/47432519722/job/145389195488)

**Waits under the new rule:** every wait was watched by a monitor that checked the run directly every 2 minutes and stopped at 12 minutes.
- Push run: green at the 10-minute check.
- Pull-request run: failed at the 12-minute check.
- The rerun: green at the 12-minute check.

### The one failure, and why it is not caused by CM1b

**Test:** `e2e/live.spec.ts:182`, "a hidden tab asks nothing; shown again it asks at once and shows what changed (task LU1)". At line 208 the owner's count stayed `49` when `50` was expected.

CM1b changes no code and no test. The same commit `0d616fb` passed this test in the push run, and locally.

**What the trace shows** (downloaded from the run's `playwright-report` artifact; times are UTC on 2026-12-04):
1. The owner's sign-in ends on `/`, and that page asks `/api/changes` at 21:53:36.580. The test's `firstMarker` (line 52) waits for any answer from `/api/changes`, so it is satisfied by this request.
2. The test then opens `/` again (21:53:36.600) and hides the tab, before the new page has asked for its own marker.
3. The member votes (server action at 21:53:37.315, answer 200).
4. The tab is shown again. The new page asks for the first time at 21:53:49.368, and that marker already includes the vote.
5. `lib/live/poller.ts:14` says "The first answer is only remembered", so there is no refresh. The later answers (21:53:54.422 and 21:53:59.476) are the same, and the count stays 49.

So the test has a race: whether the page opened by `goto` asks before the tab is hidden depends on timing. The same rule shows a small gap in the app itself: a board opened in a background tab misses whatever changes before its first answer, until the next change. Neither is in CM1b's scope (no other change), so I did not touch them; see decision CM1b-D3.

## Step 8: triad-ready.sh (on branch cm1b-triad-md)

```
PASS macOS version: macOS 27.2.1 (build 26B131). Information only.
PASS Claude desktop app: running (this check cannot see whether its link to Claude.ai works).
PASS Chrome: running.
PASS Claude Code: installed, version 2.1.333.
PASS Node.js: v24.15.0, the major version 24 that the project's .nvmrc asks for.
PASS Project folder: /Users/nikolajivancic/Work/triad-feedbox is a clone of adriatic/triad-feedbox, on branch cm1b-triad-md.
PASS Git working tree: clean; last commit 0d616fb CM1b: TRIAD.md with the rules for every TRIAD project; CLAUDE.md keeps what is Feedbox's. Information only.
PASS Reports folder: /Users/nikolajivancic/CC reports and tasks exists and has write permission (nothing was written); it holds feedbox-inputs and 166 summary-task reports.
PASS Obsidian vault: /Users/nikolajivancic/Obsidian/pact-web and its TRIAD folder (with TRIAD setup.md) exist.
PASS Docker: running (Docker 29.5.2). The local database itself is not looked at.
PASS GitHub sign-in: the stored GitHub sign-in is account adriatic, and it can read adriatic/triad-feedbox.
PASS git over SSH: the project folder can read branch main from GitHub over SSH (Claude Code pushes over SSH; a push was not tried).
PASS Reports branch: cc-reports exists on GitHub (latest commit d420490).
PASS Required checks: branch main requires lint typecheck unit db e2e Vercel before a merge.
PASS CI on main: the latest CI run passed (commit bab1713, 2026-12-04T17:21:05Z).
PASS Vercel Production: https://triad-feedbox-delta.vercel.app answers HTTP 200 and the page contains the word Feedbox.
PASS Vercel build of main: Vercel's status on the latest commit of main is success.
PASS Supabase feedbox-preview: the address of project qrbeiveyomidfafivuta answers HTTP 401 and asks for a key, as expected (no key is sent; the database itself is not looked at).
PASS Supabase feedbox-prod: the address of project imlitxtkpvrcmijgdsrw answers HTTP 401 and asks for a key, as expected (no key is sent; the database itself is not looked at).
READY: all 19 checks passed.
```

After that, `git switch main`: the folder is on `main` (bab1713), and the working tree is clean.

## Steps for Nik

None are needed.

## Decisions for Nik

- **CM1b-D1, merge pull request #16:** your decision. **My recommendation:** yes, in a merge task. After the merge, this Mac's global `~/.claude/CLAUDE.md` points to a TRIAD.md that exists on `main`. Until then, that file exists only on the branch.
- **CM1b-D2, a roles section in TRIAD.md:** your decision. CLAUDE.md had no section that names the three roles (Nik decides and runs; Claude.ai writes tasks and reviews; Claude Code builds and reports). They appear only inside the moved rules, and I did not write new wording, because the task said "move, do not rewrite". **My recommendation:** have Claude.ai write a short "Roles" section with you and add it in the next task that edits TRIAD.md, since a new TRIAD project starts from that file.
- **CM1b-D3, the LU1 test race and the "first answer" gap:** your decision. **My recommendation:** a small task in two parts:
  - fix the test: wait for the marker request of the page opened by `goto`, not any marker request;
  - make the page's first marker come from the time the page was drawn (for example, the server puts the marker into the page), so a change made before the first answer is not missed.
  
  Until then, this e2e test can fail now and then, as it did once here.
- **CM1b-D4, the global CLAUDE.md path "for now":** your decision. The line names `/Users/nikolajivancic/Work/triad-feedbox/TRIAD.md`, which works only on this Mac and only for Feedbox. **My recommendation:** keep it until a second TRIAD project exists. Then move TRIAD.md to one shared place (for example a small `adriatic/triad` repository), and point the global line there.
