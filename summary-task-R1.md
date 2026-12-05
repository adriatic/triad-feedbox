# Task R1: a "Roles" section in TRIAD.md

Date: 2026-12-04 (Pacific). Repository adriatic/triad-feedbox, branch `r1-roles`, commit `7569e28d2058c75d71c011e7265f85a94a51c0ae` (from `main` at `10be43d`, tag `lu2`).

## In short

- **Pull request:** https://github.com/adriatic/triad-feedbox/pull/18, open, not merged.
- **The change:** TRIAD.md gets the section "Roles", word for word as approved on 2026-12-04 at 7:18 PM (R1-D1). It is the first section, right after the opening paragraph. 6 lines are added and none removed; no other file changed.
- **Step 2:** five existing rules in TRIAD.md and CLAUDE.md read differently from the new section. **None was changed.** Each is a decision for Nik at the end (R1-D2 to R1-D6).
- **Local checks:** lint, typecheck, unit (21 files, 247 tests) and e2e (42 passed, 1 skipped) all pass. No test reads TRIAD.md.
- **CI:** run 47473461196 passed every job on attempt 1. Vercel's Preview build succeeded.
- **triad-ready.sh:** all 19 checks passed. The folder is back on `main` and clean.
- **Not run or changed:** no database change. Nothing was run against a hosted database or a Preview.

## 1. The diff of TRIAD.md

```diff
@@ -2,6 +2,12 @@
 
 TRIAD is Tracker-Recorded, Independently Approved Development. The rules in this file hold in every TRIAD project. Places and names that differ by project (folders, accounts, project names, addresses, commands) are in each project's own CLAUDE.md, which Claude Code reads after this file. The rules were moved from Feedbox's CLAUDE.md by task CM1b (2026-12-04), keeping their wording (Nik's decisions CM1-D5 and CM1-D6, 2026-12-03 8:07 PM).
 
+## Roles
+- **The developer decides.** Every task, merge, publication and change to a hosted service needs the developer's word. The developer carries each task from Claude.ai to Claude Code and each report back, runs every change to a hosted service (SQL, dashboard settings), and tests only what a person must judge. Before anything public or hard to undo, the developer says it first, so it becomes a checked task.
+- **Claude.ai plans and reviews.** It writes each task for Claude Code, reads each report, writes the developer's steps and decisions, and keeps the tracker and the project notes. It never runs anything against a hosted service.
+- **Claude Code builds and reports.** It writes and tests the code, does all git and GitHub work, publishes, and ends every task with a report. It never holds a key to a hosted project and never changes a hosted database.
+- **The tracker records.** Every task, report, decision and defect is written there with its time; nothing that must last lives only in a chat.
+
 ## Keys and passwords
```

The four bullets are copied from the task text. In the new file, "Roles" is at lines 5-9 and "Keys and passwords" moves from line 5 to line 11.

## 2. Contradictions with existing rules (nothing changed)

I read every rule in TRIAD.md and CLAUDE.md against the new section. Line numbers are those on `r1-roles`. These five read differently:

| # | The new section says | An existing rule says |
|---|---|---|
| 1 | Claude.ai "writes the developer's steps and decisions" (TRIAD.md:7). | Claude Code's report ends with "Steps for Nik" and "Decisions for Nik", each decision with a recommendation (TRIAD.md:33, "Reports"). CLAUDE.md:56 tells Claude Code how Steps for Nik with SQL start. |
| 2 | The developer "runs every change to a hosted service (SQL, dashboard settings)" (TRIAD.md:6). | Claude Code "does all git and GitHub work, publishes" (TRIAD.md:8), and creates and changes dev.to drafts through the API (TRIAD.md:43). GitHub and dev.to are hosted services, and pushes, merges, tags and dev.to updates change them. The parenthesis suggests only SQL and dashboard settings are meant, but the sentence says "every". |
| 3 | "Every … publication … needs the developer's word" (TRIAD.md:6). | "The developer's only part is copying a new draft's preview address once" (TRIAD.md:44, "Publishing"). |
| 4 | Claude Code "never holds a key to a hosted project" (TRIAD.md:8). | The specific rule is about Supabase only: "You never hold a Supabase secret key" (CLAUDE.md:30). Claude Code does use other stored keys: the SSH key for github.com (CLAUDE.md:18), gh's stored sign-in in the macOS keychain (CLAUDE.md:19), and the dev.to key from the Keychain (task PUB1b). It never prints or copies them. |
| 5 | The developer "tests only what a person must judge" (TRIAD.md:6). | "Nik runs it [`scripts/triad-ready.sh`] in a NEW Terminal tab, not inside Claude Code" (CLAUDE.md:71). Recent tasks have Claude Code run it instead, as LU2, M18 and this task asked. |

I found no contradiction in:
- "Hosted databases" and "SQL is code" (Nik runs SQL; Claude.ai reviews it).
- "Branches, pull requests and merging" (a merge only after Nik's word).
- "Waiting", "Dashboard settings", "Keys and passwords".
- The rest of CLAUDE.md.

The new section says "the developer" while the older rules say "Nik". That is a choice of words, not a contradiction, so it is not listed as a decision.

## 3. Checks, push, CI and the pull request

**Local checks:**

| Check | Result |
|---|---|
| `npm run lint` | pass |
| `npm run typecheck` | pass |
| `npx vitest run` (unit) | 21 files, 247 tests passed |
| `npx playwright test` (e2e) | 42 passed, 1 skipped (7.4 m) |

**Push:** `r1-roles` was pushed at `7569e28`. Then I waited as TRIAD.md, "Waiting", asks: a check every 2 minutes, with a 12-minute limit. The run finished at the 10-minute check.

**CI run 47473461196** (https://github.com/adriatic/triad-feedbox/actions/runs/47473461196), attempt 1:

| Job | Result | Time |
|---|---|---|
| lint | success | 1 m 20 s |
| typecheck | success | 1 m 15 s |
| unit | success | 52 s |
| db | success | 3 m 54 s |
| e2e | success (42 passed, 1 skipped, 8.2 m) | 10 m 5 s |

The skipped test is `e2e/screenshots.spec.ts`, which runs only when asked for.

**Vercel:** success, "Deployment has completed" (https://vercel.com/nikolaj-ivancics-projects/triad-feedbox/3ajoRhygUqLw7SnAVGvhjv3kvLGF). I did not open the Preview.

**Pull request:** https://github.com/adriatic/triad-feedbox/pull/18, from `r1-roles` to `main`. I opened it after CI and Vercel were green. It is not merged, and its own CI run starts on opening.

## 4. triad-ready.sh

I ran it on the branch, before switching back:

```
PASS macOS version: macOS 27.2.1 (build 26B131). Information only.
PASS Claude desktop app: running (this check cannot see whether its link to Claude.ai works).
PASS Chrome: running.
PASS Claude Code: installed, version 2.1.333.
PASS Node.js: v24.15.0, the major version 24 that the project's .nvmrc asks for.
PASS Project folder: /Users/nikolajivancic/Work/triad-feedbox is a clone of adriatic/triad-feedbox, on branch r1-roles.
PASS Git working tree: clean; last commit 7569e28 R1: add a "Roles" section to TRIAD.md. Information only.
PASS Reports folder: /Users/nikolajivancic/CC reports and tasks exists and has write permission (nothing was written); it holds feedbox-inputs and 172 summary-task reports.
PASS Obsidian vault: /Users/nikolajivancic/Obsidian/pact-web and its TRIAD folder (with TRIAD setup.md) exist.
PASS Docker: running (Docker 29.5.2). The local database itself is not looked at.
PASS GitHub sign-in: the stored GitHub sign-in is account adriatic, and it can read adriatic/triad-feedbox.
PASS git over SSH: the project folder can read branch main from GitHub over SSH (Claude Code pushes over SSH; a push was not tried).
PASS Reports branch: cc-reports exists on GitHub (latest commit e5bca94).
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

None. The wording was approved before this task, and the contradictions are decisions, below.

## Decisions for Nik

- **R1-D2, who writes the developer's steps and decisions (contradiction 1): your decision.**
  - My recommendation: change the Roles line to say that Claude Code proposes them in its report, and Claude.ai checks them and gives the developer the final ones.
  - That is how every task so far has worked, and "Reports" can stay as it is.
- **R1-D3, what "every change to a hosted service" covers (contradiction 2): your decision.**
  - My recommendation: change it to "runs every change to a hosted database or a dashboard setting".
  - Git, GitHub and dev.to work stays with Claude Code, inside a task the developer has given.
- **R1-D4, publishing (contradiction 3): your decision.**
  - My recommendation: change TRIAD.md:44 to "Besides giving the word to publish, the developer's only part is copying a new draft's preview address once, because the API does not give it."
- **R1-D5, "a key to a hosted project" (contradiction 4): your decision.**
  - My recommendation: change it to "never holds a key to a hosted database project (for Feedbox, Supabase)".
  - Claude Code must keep its GitHub sign-in, SSH key and dev.to key to do its work. The rule that it never prints or copies them stays in "Keys and passwords".
- **R1-D6, who runs triad-ready.sh (contradiction 5): your decision.**
  - My recommendation: change CLAUDE.md:71 to "Claude Code runs it at the end of a task when the task asks; Nik may run it himself in a new Terminal tab".
  - That matches what tasks now ask, and keeps Nik's way of checking the Mac.
- **R1-D7, merging #18: your decision.**
  - My recommendation: decide R1-D2 to R1-D6 first.
  - If any wording changes, it can go into this pull request (a follow-up task R1a on `r1-roles`), or into a new pull request after #18 is merged. Either way, give a merge task for #18 once its pull-request CI run is green.
