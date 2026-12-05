# Task M18: merge LU2 (pull request #17)

Date: 2026-12-04 (Pacific), merged at 2026-12-05 02:48:36 UTC (6:48 PM Pacific). Repository adriatic/triad-feedbox.

Decided by Nik on 2026-12-04 at 6:41 PM: LU2-D1 yes (merge #17 after its own CI run is green), LU2-D2 yes (keep the extra marker read).

## In short

- **Pull request:** https://github.com/adriatic/triad-feedbox/pull/17, squash-merged.
- **Its own CI run:** 47468714231 passed every job on attempt 1. Vercel passed too.
- **Merge commit:** `10be43deb990d027269eda49975c4f2d5defce85`, whose parent is `d75b06e` (tag `cm1b`).
- **Same files as approved:** the merge commit and the approved head `1cd5bb4` have the same git tree, `b0014cf1b8922695a6151c587fec0d82db3df681`, and `git diff --stat 1cd5bb4 10be43d` prints nothing.
- **Tag:** `lu2` (annotated, object `e756389f6e0bb167be73b78bac0c273838ef9962`) points to the merge commit and is pushed.
- **Branches:** `lu2-live-race` is deleted on GitHub and locally. The local branches left are `cc-reports` and `main`.
- **CI on main:** run 47469701881 passed every job on attempt 1, so no rerun was needed.
- **Production:** Vercel's status on `10be43d` is success, and https://triad-feedbox-delta.vercel.app answers HTTP 200 with the board page.
- **triad-ready.sh:** all 19 checks passed, on branch `main`. The folder is clean.
- **Not run or changed:** no database change, and nothing run against a hosted database. No file was changed.

## Step 1: before the merge

| Check | Expected | Found |
|---|---|---|
| Pull request #17 | open, `lu2-live-race` to `main` | OPEN, `lu2-live-race` to `main`, MERGEABLE ✔ |
| Head | `1cd5bb4f57e88a728c44999b2eb95d1b88db6de4` | `1cd5bb4f57e88a728c44999b2eb95d1b88db6de4` ✔, also checked at the 4-minute check and again just before the merge |
| The pull request's own CI run 47468714231 | green | success on attempt 1 ✔ (see the table below) |
| Vercel on that head | green | pass: "Deployment has completed" ✔ |

**Waiting:** at 02:44 UTC the run's e2e job was still running. I waited as TRIAD.md, "Waiting", asks: a check every 2 minutes, with a 12-minute limit. The run had finished by the 4-minute check.

**Run 47468714231** (https://github.com/adriatic/triad-feedbox/actions/runs/47468714231), event `pull_request`, attempt 1:

| Job | Result | Time |
|---|---|---|
| lint | success | 1 m 1 s |
| typecheck | success | 1 m 6 s |
| unit | success | 45 s |
| db | success | 4 m 2 s |
| e2e | success (42 passed, 1 skipped, 8.0 m) | 9 m 25 s |

The skipped test is `e2e/screenshots.spec.ts`, which runs only when asked for. The run on the branch push, 47467667777 (task LU2), had also passed on attempt 1.

## Step 2: the merge

- Command: `gh pr merge 17 --squash --match-head-commit 1cd5bb4f57e88a728c44999b2eb95d1b88db6de4`.
- Result: MERGED at 2026-12-05T02:48:36Z.
- Merge commit: `10be43deb990d027269eda49975c4f2d5defce85`, "LU2: live updates start from the marker the page was drawn with; the e2e waits for its own page's answer (#17)". Parent: `d75b06e3d02b4e66945305ec5d1c127230881401`.
- Same files as approved: both trees are `b0014cf1b8922695a6151c587fec0d82db3df681`, and the diff is empty.

## Step 3: tag and branches

- **Tag `lu2`:** annotated and pushed. `git ls-remote` shows `refs/tags/lu2` = `e756389…`, which points to `10be43deb990d027269eda49975c4f2d5defce85`.
- **`lu2-live-race` on GitHub:** deleted. GitHub now answers "Branch not found" (HTTP 404).
- **`lu2-live-race` locally:** deleted (was 1cd5bb4).

## Step 4: CI on main and Production

**Waiting:** I followed the same waiting rule. Vercel had succeeded at the 2-minute check, and CI had finished by the 10-minute check.

**CI run 47469701881** (https://github.com/adriatic/triad-feedbox/actions/runs/47469701881), event `push`, branch `main`, commit `10be43d`, attempt 1:

| Job | Result | Time |
|---|---|---|
| lint | success | 1 m 13 s |
| typecheck | success | 1 m 9 s |
| unit | success | 55 s |
| db | success | 3 m 57 s |
| e2e | success (42 passed, 1 skipped, 8.3 m) | 10 m 4 s |

No check failed, so nothing was rerun. The live-updates tests passed on the first attempt, including the new LU2 test.

**Production:**

| Check | Status |
|---|---|
| Vercel deployment of `main` at `10be43d` | **Succeeded.** "Deployment has completed" (https://vercel.com/nikolaj-ivancics-projects/triad-feedbox/AZ1Woj15vEPWPcuFsyEdvAHye2jA). |
| https://triad-feedbox-delta.vercel.app answers with the board page | **Yes.** HTTP 200, text/html, the title "Feedbox", the heading "What should Feedbox do next?" and the footer link "Contact the owner". It was a plain GET request, as a visitor. |

## Step 5: triad-ready.sh

```
PASS macOS version: macOS 27.2.1 (build 26B131). Information only.
PASS Claude desktop app: running (this check cannot see whether its link to Claude.ai works).
PASS Chrome: running.
PASS Claude Code: installed, version 2.1.333.
PASS Node.js: v24.15.0, the major version 24 that the project's .nvmrc asks for.
PASS Project folder: /Users/nikolajivancic/Work/triad-feedbox is a clone of adriatic/triad-feedbox, on branch main.
PASS Git working tree: clean; last commit 10be43d LU2: live updates start from the marker the page was drawn with; the e2e waits for its own page's answer (#17). Information only.
PASS Reports folder: /Users/nikolajivancic/CC reports and tasks exists and has write permission (nothing was written); it holds feedbox-inputs and 171 summary-task reports.
PASS Obsidian vault: /Users/nikolajivancic/Obsidian/pact-web and its TRIAD folder (with TRIAD setup.md) exist.
PASS Docker: running (Docker 29.5.2). The local database itself is not looked at.
PASS GitHub sign-in: the stored GitHub sign-in is account adriatic, and it can read adriatic/triad-feedbox.
PASS git over SSH: the project folder can read branch main from GitHub over SSH (Claude Code pushes over SSH; a push was not tried).
PASS Reports branch: cc-reports exists on GitHub (latest commit ebc8177).
PASS Required checks: branch main requires lint typecheck unit db e2e Vercel before a merge.
PASS CI on main: the latest CI run passed (commit 10be43d, 2026-12-05T02:48:40Z).
PASS Vercel Production: https://triad-feedbox-delta.vercel.app answers HTTP 200 and the page contains the word Feedbox.
PASS Vercel build of main: Vercel's status on the latest commit of main is success.
PASS Supabase feedbox-preview: the address of project qrbeiveyomidfafivuta answers HTTP 401 and asks for a key, as expected (no key is sent; the database itself is not looked at).
PASS Supabase feedbox-prod: the address of project imlitxtkpvrcmijgdsrw answers HTTP 401 and asks for a key, as expected (no key is sent; the database itself is not looked at).
READY: all 19 checks passed.
```

The local folder is on `main` at `10be43d`, up to date with `origin/main`, and the working tree is clean.

## Steps for Nik

None. Nothing is left that only a person can judge.

## Decisions for Nik

- **M18-D1, what comes next: your decision.**
  - My recommendation: nothing more is needed for live updates.
  - The CI failure traced in CM1b has not come back: the hidden-tab test passed in all 20 local runs and in the three CI runs of LU2 (branch push, pull request, and main).
  - If it ever fails again, give a short task to look at that run's trace, rather than changing the test in advance.
