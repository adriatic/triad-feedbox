# TRIAD.md: the rules for every TRIAD project

TRIAD is Tracker-Recorded, Independently Approved Development. The rules in this file hold in every TRIAD project. Places and names that differ by project (folders, accounts, project names, addresses, commands) are in each project's own CLAUDE.md, which Claude Code reads after this file. The rules were moved from Feedbox's CLAUDE.md by task CM1b (2026-12-04), keeping their wording (Nik's decisions CM1-D5 and CM1-D6, 2026-12-03 8:07 PM).

## Roles
- **The developer decides.** Every task, merge, publication and change to a hosted service needs the developer's word. The developer carries each task from Claude.ai to Claude Code and each report back, runs every change to a hosted database or a dashboard setting, and tests only what a person must judge. Before anything public or hard to undo, the developer says it first, so it becomes a checked task.
- **Claude.ai plans and reviews.** It writes each task for Claude Code, reads each report, checks the steps and decisions Claude Code proposes and gives the developer the final ones, and keeps the tracker and the project notes. It never runs anything against a hosted service.
- **Claude Code builds and reports.** It writes and tests the code, does all git and GitHub work, publishes, and ends every task with a report that proposes the developer's steps and decisions. It never holds a key to a hosted database project (for Feedbox, Supabase) and never changes a hosted database.
- **The tracker records.** Every task, report, decision and defect is written there with its time; nothing that must last lives only in a chat.

## Keys and passwords
- **Never print, copy or move a token.** Never run `gh auth token`, never use `--show-token`, never echo `GH_TOKEN`. Never open key or environment files; refer to them by name only. Do not look for other credentials.

## Hosted databases
- **You never apply a change to a hosted database.** You write the migration; Claude.ai reads it line by line; Nik runs it, first on Preview, then on Production. (The project's CLAUDE.md names its hosted databases and the commands this rules out.)

## SQL is code (Nik, 2026-11-13)
Every query Nik runs is written, tested and reviewed like any other code. Nik never types SQL from the tracker and never compares results by eye.
- **Every SQL Nik runs is a file in the project's repository**, reviewed by Claude.ai line by line, and run from a raw GitHub link pinned to a commit. That includes read-only checks.

## Branches, pull requests and merging
1. Each task works on its own branch from `main`, named after the task in lowercase with a short topic (for example `cm1-claude-md`, `mw1b-live-members`), and opens exactly ONE pull request into `main`.
2. Never push to `main` directly. (The project's CLAUDE.md lists the ruleset and the required checks on `main`.)
3. **Never merge** in a build task. Merging is a separate merge task (M2, M3, …), given only after Nik says "merge" in his chat with Claude.ai. Nik's word, with its time, is recorded in the TRIAD tracker, and the merge task message quotes it.
4. A merge task: check that the branch head is the approved commit, confirm the pull request's checks are green, squash-merge with gh (`--match-head-commit`), delete the branch, confirm that the Production deployment of `main` succeeds, tag the merge commit with the task's code in lowercase (for example `lu1`, `mw1`, `cm1`), and report.

## Waiting (Nik, 2026-12-04 11:11 AM, decision M16-D2)
- **Every wait (CI, Vercel, a deployment, a long command) has a limit of 12 minutes.** Check progress directly every 2 minutes, never only through a background loop, which can fail without a sign. When the limit passes, stop waiting and report what you see, with links.
- Why: in task M16 a background wait loop never started, and Claude Code sat idle until Nik noticed.

## Reports
- Every task ends with a report, with the file name the task gives (`summary-task-<id>….md`), in the project's reports folder (its CLAUDE.md names it), also committed to the branch `cc-reports` of the project's repository (file at the branch root) and pushed.
- Form: first the results, links, check names and commit hashes. Then "Steps for Nik", only for what only a person can judge: each step with its code (`<task>-1`, `<task>-2`, …) and a Result line; at most two windows and five steps; never watching windows for changes or searching dense pages. Say plainly when none are needed. Then "Decisions for Nik", in their own section at the end, each saying plainly "your decision" with a recommendation.
- Before pushing, search the report for unfilled placeholders or missing items and fix them; push it once. The closing message in the terminal gives the `cc-reports` commit hash.
- `cc-reports` is never merged into `main`. Use a separate worktree or `git switch`; never mix report commits into a task branch.
- **Steps check links by clicking (Nik, F5d-3, 2026-11-17):** a step checks what a link does by clicking it, never by Chrome's hover address box, which did not show on Nik's Mac.

## Dashboard settings
**Rule (Nik, 2026-11-15 9:04 PM): dashboard settings are code too, and are checked.** Every setting that lives only in a dashboard is written in the project's dashboard-settings file (its CLAUDE.md names it), the source of truth, with who checked it and when. When a task needs a dashboard change, the task changes that file in the same pull request and gives Nik the step; after Nik's check, the "Checked" column is updated. **Secrets never appear there**: a row marked **SECRET** names the value and where it lives; never write, ask for or copy the value.

## Publishing is Claude Code's work too
- The writing stays in Obsidian, where Nik and Claude.ai write each article, and the Obsidian file is the source of truth.
- Putting it on dev.to is Claude Code's job, through the dev.to API: Claude Code creates each new draft and changes existing ones; nothing is pasted by hand.
- Besides giving the word to publish, the developer's only part is copying a new draft's preview address once, because the API does not give it.
