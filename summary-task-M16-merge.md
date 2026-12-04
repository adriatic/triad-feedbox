# Task M16: merge CM1a (pull request #15)

Date: 2026-12-04 (Pacific), merged at 2026-12-04 17:21:01 UTC (9:21 AM Pacific). Repository adriatic/triad-feedbox.

## In short

- **Pull request:** https://github.com/adriatic/triad-feedbox/pull/15, squash-merged with the head pinned to `bb668ce`.
- **Merge commit:** `bab1713148b807a46323c0916aed352bb089d0cd`. Its parent is `4786f8a` (tag `cm1`).
- **Tag:** `cm1a` (annotated, object `b7209e19d235536d423e523651470d4ce63dfe32`) points to the merge commit and is pushed.
- **Same files:** the files at the merge commit are byte-for-byte the files at the approved head `bb668ce`. Both have the git tree `4310848d3e1bd21caef7018186a5c3a7eb0c72e3`, and `git diff bb668ce bab1713` is empty.
- **Branches deleted:** `cm1a-follow-up` is gone on GitHub (GitHub answers "Branch not found") and locally (it was at bb668ce). The local branches left are `cc-reports` and `main`.
- **CI on main:** run 47386046933 passed every job, with no rerun.
- **Production:** Vercel succeeded, and the site serves the Feedbox board page.
- **triad-ready.sh:** all 19 checks passed, on branch `main`. The folder is clean.
- **Not run or changed:** no database change, and nothing run on any hosted database. No file was changed, and the description of pull request #15 was not edited.

## Step 1: before the merge

| Check | Expected | Found |
|---|---|---|
| Pull request #15 | open, `cm1a-follow-up` → `main` | OPEN, `cm1a-follow-up` → `main`, MERGEABLE ✔ |
| Head | `bb668ce15a18f9807935d93cb8ae98713b87187a` | `bb668ce15a18f9807935d93cb8ae98713b87187a` ✔ |
| `origin/main` | tag `cm1` (4786f8a) | `4786f8a2e25c27412d4b6b222d2aae5a83a761fc` = `cm1` ✔ |

Required checks on the head:

| Check | Run 47268180806 (push) | Run 47269400188 (pull request) |
|---|---|---|
| lint | pass (21 s) | pass (19 s) |
| typecheck | pass (39 s) | pass (28 s) |
| unit | pass (24 s) | pass (18 s) |
| db | pass (3 m 3 s) | pass (3 m 18 s) |
| e2e | pass (9 m 18 s) | pass (8 m 59 s) |
| Vercel | pass: Deployment has completed | (same commit) |

## Step 2: the merge

- **Command:** `gh pr merge 15 --squash --match-head-commit bb668ce15a18f9807935d93cb8ae98713b87187a`.
- **Result:** MERGED at 2026-12-04T17:21:01Z. The merge commit is `bab1713148b807a46323c0916aed352bb089d0cd`, "CM1a: pointers to moved sections, the report and branch rules, the sign-in race (#15)".

## Step 3: the tag and the branches

- **Tag `cm1a`:** `git ls-remote` shows `refs/tags/cm1a` = `b7209e1…`, which points to `bab1713148b807a46323c0916aed352bb089d0cd`.
- **`cm1a-follow-up` on GitHub:** deleted. `gh api …/branches/cm1a-follow-up` answers 404 "Branch not found".
- **`cm1a-follow-up` locally:** deleted (it was at bb668ce).

## Step 4: CI on main and Production

CI run 47386046933 on `main` (commit bab1713): https://github.com/adriatic/triad-feedbox/actions/runs/47386046933. It succeeded on its first attempt.

| Job | Result | Started (UTC) | Finished (UTC) |
|---|---|---|---|
| lint | success | 17:21:07 | 17:22:09 |
| typecheck | success | 17:21:07 | 17:22:17 |
| unit | success | 17:21:07 | 17:22:18 |
| db | success | 17:21:07 | 17:25:04 |
| e2e | success | 17:21:07 | 17:30:26 |

| Production check | Status |
|---|---|
| Vercel deployment of main | **Succeeded.** Vercel's status on bab1713 is "success: Deployment has completed" (https://vercel.com/nikolaj-ivancics-projects/triad-feedbox/J3MABJvkB2Hap2FPvNWYtoSrev9H). |
| https://triad-feedbox-delta.vercel.app | **Answers.** It returns HTTP 200 (text/html) with the title "Feedbox", the heading "What should Feedbox do next?" and the footer link "Contact the owner". This was a plain GET request, as a visitor. |

A note on the waiting: my first background wait loop was written wrongly and never managed to start gh, so I stopped it. I then checked the run and Vercel directly; both had already finished with success. Nothing was rerun.

## Step 5: triad-ready.sh

```
PASS macOS version: macOS 27.2.1 (build 26B131). Information only.
PASS Claude desktop app: running (this check cannot see whether its link to Claude.ai works).
PASS Chrome: running.
PASS Claude Code: installed, version 2.1.333.
PASS Node.js: v24.15.0, the major version 24 that the project's .nvmrc asks for.
PASS Project folder: /Users/nikolajivancic/Work/triad-feedbox is a clone of adriatic/triad-feedbox, on branch main.
PASS Git working tree: clean; last commit bab1713 CM1a: pointers to moved sections, the report and branch rules, the sign-in race (#15). Information only.
PASS Reports folder: /Users/nikolajivancic/CC reports and tasks exists and has write permission (nothing was written); it holds feedbox-inputs and 164 summary-task reports.
PASS Obsidian vault: /Users/nikolajivancic/Obsidian/pact-web and its TRIAD folder (with TRIAD setup.md) exist.
PASS Docker: running (Docker 29.5.2). The local database itself is not looked at.
PASS GitHub sign-in: the stored GitHub sign-in is account adriatic, and it can read adriatic/triad-feedbox.
PASS git over SSH: the project folder can read branch main from GitHub over SSH (Claude Code pushes over SSH; a push was not tried).
PASS Reports branch: cc-reports exists on GitHub (latest commit a83e402).
PASS Required checks: branch main requires lint typecheck unit db e2e Vercel before a merge.
PASS CI on main: the latest CI run passed (commit bab1713, 2026-12-04T17:21:05Z).
PASS Vercel Production: https://triad-feedbox-delta.vercel.app answers HTTP 200 and the page contains the word Feedbox.
PASS Vercel build of main: Vercel's status on the latest commit of main is success.
PASS Supabase feedbox-preview: the address of project qrbeiveyomidfafivuta answers HTTP 401 and asks for a key, as expected (no key is sent; the database itself is not looked at).
PASS Supabase feedbox-prod: the address of project imlitxtkpvrcmijgdsrw answers HTTP 401 and asks for a key, as expected (no key is sent; the database itself is not looked at).
READY: all 19 checks passed.
```

The Project folder line says **branch main**, and `git status` shows the working tree clean.

## Steps for Nik

None are needed.

## Decisions for Nik

- **M16-D1, the report file name wording in CLAUDE.md (CM1a-D2, still open):** your decision. CLAUDE.md on main still says `summary-task-<id>-<topic>.md`, but the tasks name the report file themselves. I recommend changing it to "the file name the task gives" the next time a task edits CLAUDE.md, rather than opening a pull request just for this.
