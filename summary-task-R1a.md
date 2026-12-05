# Task R1a: the corrected Roles wording and two rules, on pull request #18

Date: 2026-12-04 (Pacific). Repository adriatic/triad-feedbox, branch `r1-roles`.

Decided by Nik on 2026-12-04 at 7:45 PM: R1-D2 to R1-D6 yes, and R1-D7 (a), so the changes go on `r1-roles` and pull request #18 carries everything.

## In short

- **Pull request #18:** https://github.com/adriatic/triad-feedbox/pull/18. It is open and mergeable, with a new head, **`b0f5c2f59b243d6ed5c2331b6e9e6dd1ae62f51d`** (was `7569e28`). Not merged.
- **Changed:** TRIAD.md (the three Roles bullets, word for word, and the publishing sentence) and CLAUDE.md (the triad-ready.sh sentence). 5 lines changed; no other file.
- **Step 4:** two conflicts are left. One is in `scripts/triad-ready.sh` line 5, a file the task did not let me change. The other is the Feedbox name inside TRIAD.md, which is meant for every project. Neither was changed; each is a decision at the end. Nothing else conflicts.
- **Local checks:** lint, typecheck, unit (21 files, 247 tests) and e2e (42 passed, 1 skipped) all pass.
- **CI:** both runs on `b0f5c2f` passed every job on attempt 1: the push run 47475823492 and the pull-request run 47475829696. Vercel's Preview build succeeded.
- **triad-ready.sh:** all 19 checks passed. The folder is back on `main` and clean.
- **Not run or changed:** no database change. Nothing was run against a hosted database or a Preview.

## 1. The diff against 7569e28

This is `git diff 7569e28 b0f5c2f -- TRIAD.md CLAUDE.md`:

```diff
diff --git a/CLAUDE.md b/CLAUDE.md
index 7ef3840..8ca5a3e 100644
--- a/CLAUDE.md
+++ b/CLAUDE.md
@@ -68,7 +68,7 @@ The rule "SQL is code" is in TRIAD.md. Here, how Feedbox follows it:
 Feedbox's dashboard settings (Vercel, Supabase, Resend) are recorded in [`docs/dashboard-settings.md`](docs/dashboard-settings.md). The rule is in TRIAD.md, "Dashboard settings".
 
 ## Is TRIAD ready?
-`scripts/triad-ready.sh` (task T1; what it checks: its header, `README.md`, `tests/triad-ready.test.ts`) only reads. Nik runs it in a NEW Terminal tab, not inside Claude Code. When you add a piece to TRIAD, add its check in the script, in `README.md` and in `tests/triad-ready.test.ts`, and update the count of checks in all three.
+`scripts/triad-ready.sh` (task T1; what it checks: its header, `README.md`, `tests/triad-ready.test.ts`) only reads. Claude Code runs it at the end of a task when the task asks; Nik may run it himself in a new Terminal tab. When you add a piece to TRIAD, add its check in the script, in `README.md` and in `tests/triad-ready.test.ts`, and update the count of checks in all three.
 
 ## Later
 - Later tasks add `templates/` (at the root).
diff --git a/TRIAD.md b/TRIAD.md
index c596abd..7fd9c73 100644
--- a/TRIAD.md
+++ b/TRIAD.md
@@ -3,9 +3,9 @@
 TRIAD is Tracker-Recorded, Independently Approved Development. The rules in this file hold in every TRIAD project. Places and names that differ by project (folders, accounts, project names, addresses, commands) are in each project's own CLAUDE.md, which Claude Code reads after this file. The rules were moved from Feedbox's CLAUDE.md by task CM1b (2026-12-04), keeping their wording (Nik's decisions CM1-D5 and CM1-D6, 2026-12-03 8:07 PM).
 
 ## Roles
-- **The developer decides.** Every task, merge, publication and change to a hosted service needs the developer's word. The developer carries each task from Claude.ai to Claude Code and each report back, runs every change to a hosted service (SQL, dashboard settings), and tests only what a person must judge. Before anything public or hard to undo, the developer says it first, so it becomes a checked task.
-- **Claude.ai plans and reviews.** It writes each task for Claude Code, reads each report, writes the developer's steps and decisions, and keeps the tracker and the project notes. It never runs anything against a hosted service.
-- **Claude Code builds and reports.** It writes and tests the code, does all git and GitHub work, publishes, and ends every task with a report. It never holds a key to a hosted project and never changes a hosted database.
+- **The developer decides.** Every task, merge, publication and change to a hosted service needs the developer's word. The developer carries each task from Claude.ai to Claude Code and each report back, runs every change to a hosted database or a dashboard setting, and tests only what a person must judge. Before anything public or hard to undo, the developer says it first, so it becomes a checked task.
+- **Claude.ai plans and reviews.** It writes each task for Claude Code, reads each report, checks the steps and decisions Claude Code proposes and gives the developer the final ones, and keeps the tracker and the project notes. It never runs anything against a hosted service.
+- **Claude Code builds and reports.** It writes and tests the code, does all git and GitHub work, publishes, and ends every task with a report that proposes the developer's steps and decisions. It never holds a key to a hosted database project (for Feedbox, Supabase) and never changes a hosted database.
 - **The tracker records.** Every task, report, decision and defect is written there with its time; nothing that must last lives only in a chat.
 
 ## Keys and passwords
@@ -41,4 +41,4 @@ Every query Nik runs is written, tested and reviewed like any other code. Nik ne
 ## Publishing is Claude Code's work too
 - The writing stays in Obsidian, where Nik and Claude.ai write each article, and the Obsidian file is the source of truth.
 - Putting it on dev.to is Claude Code's job, through the dev.to API: Claude Code creates each new draft and changes existing ones; nothing is pasted by hand.
-- The developer's only part is copying a new draft's preview address once, because the API does not give it.
+- Besides giving the word to publish, the developer's only part is copying a new draft's preview address once, because the API does not give it.
```

**How the changes map to the task:**
- The three bullets are the task's text, copied. "The tracker records" is unchanged.
- The publishing sentence (TRIAD.md:44) and the CLAUDE.md sentence (line 71) are the task's text. The rest of "Is TRIAD ready?" is kept.

## 2. Step 4: both files read again against the corrected Roles section

**Resolved:** the five conflicts from R1 are gone.
1. Steps and decisions: Claude Code proposes them, and Claude.ai checks them. This now matches "Reports" (TRIAD.md:33) and CLAUDE.md:56.
2. Hosted changes: the developer runs changes to hosted databases and dashboard settings. This now matches "Hosted databases", "SQL is code" and "Dashboard settings"; git, GitHub and dev.to stay Claude Code's.
3. Publishing: line 44 now names the word to publish.
4. Keys: "a hosted database project" matches CLAUDE.md:30 ("never hold a Supabase secret key").
5. triad-ready.sh: CLAUDE.md:71 now says Claude Code runs it when a task asks.

**Left (nothing changed):**

| # | Where | What |
|---|---|---|
| A | `scripts/triad-ready.sh:5`, the script's own header, not TRIAD.md or CLAUDE.md | Still says "Run it in a NEW Terminal tab (not inside Claude Code), before a session". This now conflicts with CLAUDE.md:71. `README.md:93` ("Run it in a new Terminal tab") does not conflict, because Nik may still run it that way. |
| B | TRIAD.md:8, the new wording | Names "(for Feedbox, Supabase)", while TRIAD.md:3 says the rules hold in every TRIAD project and "Places and names that differ by project … are in each project's own CLAUDE.md". This is a small mismatch of form, not of rule: CLAUDE.md:30 already names Supabase. |

**No conflict found in:**
- TRIAD.md: "Keys and passwords", "Hosted databases", "SQL is code", "Branches, pull requests and merging", "Waiting", "Reports", "Dashboard settings".
- CLAUDE.md: the GitHub section, the ruleset, the three rules never broken, the database, SQL scripts, sign-in emails, dashboard settings.

## 3. Checks, push and CI

**Local checks:**

| Check | Result |
|---|---|
| `npm run lint` | pass (exit 0) |
| `npm run typecheck` | pass |
| `npx vitest run` (unit) | 21 files, 247 tests passed |
| `npx playwright test` (e2e) | 42 passed, 1 skipped (7.5 m) |

**Push:** `b0f5c2f` was pushed to `r1-roles`, which is now the head of #18. Then I waited as TRIAD.md, "Waiting", asks: a check every 2 minutes, with a 12-minute limit.
- The pull-request run had finished by the 10-minute check.
- The push run finished at the 12-minute check, the last one inside the limit.

| Job | Push run 47475823492 | Pull-request run 47475829696 |
|---|---|---|
| lint | success (46 s) | success (1 m 1 s) |
| typecheck | success (1 m 24 s) | success (1 m 1 s) |
| unit | success (1 m 6 s) | success (56 s) |
| db | success (4 m 5 s) | success (3 m 51 s) |
| e2e | success (42 passed, 1 skipped, 8.2 m; job 10 m 12 s) | success (42 passed, 1 skipped, 8.1 m; job 9 m 56 s) |
| attempt | 1 | 1 |

**Run links:**
- https://github.com/adriatic/triad-feedbox/actions/runs/47475823492 (push)
- https://github.com/adriatic/triad-feedbox/actions/runs/47475829696 (pull request)

**Vercel:** success, "Deployment has completed" (https://vercel.com/nikolaj-ivancics-projects/triad-feedbox/2N4gWYXJ9hvdFU1F1axeMnx2jKZL). I did not open the Preview.

**Pull request #18:** OPEN, MERGEABLE, head `b0f5c2f59b243d6ed5c2331b6e9e6dd1ae62f51d`. Not merged.

## 4. triad-ready.sh

I ran it on the branch, before switching back:

```
PASS macOS version: macOS 27.2.1 (build 26B131). Information only.
PASS Claude desktop app: running (this check cannot see whether its link to Claude.ai works).
PASS Chrome: running.
PASS Claude Code: installed, version 2.1.333.
PASS Node.js: v24.15.0, the major version 24 that the project's .nvmrc asks for.
PASS Project folder: /Users/nikolajivancic/Work/triad-feedbox is a clone of adriatic/triad-feedbox, on branch r1-roles.
PASS Git working tree: clean; last commit b0f5c2f R1a: correct the Roles wording, the publishing line and who runs triad-ready.sh. Information only.
PASS Reports folder: /Users/nikolajivancic/CC reports and tasks exists and has write permission (nothing was written); it holds feedbox-inputs and 173 summary-task reports.
PASS Obsidian vault: /Users/nikolajivancic/Obsidian/pact-web and its TRIAD folder (with TRIAD setup.md) exist.
PASS Docker: running (Docker 29.5.2). The local database itself is not looked at.
PASS GitHub sign-in: the stored GitHub sign-in is account adriatic, and it can read adriatic/triad-feedbox.
PASS git over SSH: the project folder can read branch main from GitHub over SSH (Claude Code pushes over SSH; a push was not tried).
PASS Reports branch: cc-reports exists on GitHub (latest commit 8e9542a).
PASS Required checks: branch main requires lint typecheck unit db e2e Vercel before a merge.
PASS CI on main: the latest CI run passed (commit 10be43d, 2026-12-05T02:48:40Z).
PASS Vercel Production: https://triad-feedbox-delta.vercel.app answers HTTP 200 and the page contains the word Feedbox.
PASS Vercel build of main: Vercel's status on the latest commit of main is success.
PASS Supabase feedbox-preview: the address of project qrbeiveyomidfafivuta answers HTTP 401 and asks for a key, as expected (no key is sent; the database itself is not looked at).
PASS Supabase feedbox-prod: the address of project imlitxtkpvrcmijgdsrw answers HTTP 401 and asks for a key, as expected (no key is sent; the database itself is not looked at).
READY: all 19 checks passed.
```

**Afterwards:** `git switch main`. The folder is on `main` at `10be43d`, up to date with `origin/main`, and the working tree is clean.

## Steps for Nik

None. Nothing is left that only a person can judge.

## Decisions for Nik

- **R1a-D1, the triad-ready.sh header (left conflict A): your decision.**
  - My recommendation: change line 5 of `scripts/triad-ready.sh` to "Claude Code runs it at the end of a task when the task asks; you may run it yourself in a new Terminal tab", matching CLAUDE.md:71.
  - It is a comment line only; the script and its tests do not change. Put it on `r1-roles` (a task R1b) so #18 still carries everything, then one merge.
- **R1a-D2, "(for Feedbox, Supabase)" in TRIAD.md (left conflict B): your decision.**
  - My recommendation: keep it as it is for now. It is your approved wording, it helps the reader, and CLAUDE.md:30 says the same.
  - When a second project uses TRIAD.md, move the example to that project's CLAUDE.md.
- **R1a-D3, merging #18: your decision.**
  - My recommendation: after R1a-D1, give a merge task for #18 at its head at that time. That is `b0f5c2f` if R1a-D1 is no; otherwise the head after task R1b. Both CI runs on `b0f5c2f` are already green.
