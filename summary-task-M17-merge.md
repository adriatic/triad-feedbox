# Task M17: merge CM1b (pull request #16)

Date: 2026-12-04 (Pacific). Merged at 2026-12-05 00:18:14 UTC (4:18 PM Pacific). Repository adriatic/triad-feedbox.

## In short

- **Pull request:** https://github.com/adriatic/triad-feedbox/pull/16, squash-merged with the head pinned to `0d616fb`.
- **Merge commit:** `d75b06e3d02b4e66945305ec5d1c127230881401`. Its parent is `bab1713` (tag `cm1a`).
- **Tag:** `cm1b` (annotated, object `6531c2cb9b50ab4b060a91eb3652e15b161b546e`) points to the merge commit and is pushed.
- **Same files:** the files at the merge commit are byte for byte the files at the approved head `0d616fb`. Both have the git tree `00c9ccf86c0740584e44b59d92de1e891d788bb2`, and `git diff 0d616fb d75b06e` is empty.
- **Branches deleted:** `cm1b-triad-md` is gone on GitHub (it answers 404 "Branch not found") and locally (it was at 0d616fb). The local branches left are `cc-reports` and `main`.
- **CI on main:** run 47453373348 passed every job on attempt 1. No rerun was needed, and the live-updates test passed.
- **Production:** Vercel succeeded, and the site serves the Feedbox board page.
- **Step 5:** the global `~/.claude/CLAUDE.md` still holds its one line, and the `TRIAD.md` it names now exists on `main` in the local folder.
- **triad-ready.sh:** all 19 checks passed, on branch `main`. The folder is clean.
- **Not run or changed:** no other change, no database change, nothing run on a hosted database.

## Step 1: before the merge

| Check | Expected | Found |
|---|---|---|
| Pull request #16 | open, `cm1b-triad-md` → `main` | OPEN, `cm1b-triad-md` → `main`, MERGEABLE ✔ |
| Head | `0d616fb9e7155fd810a4da0529c3917ea9daa830` | `0d616fb9e7155fd810a4da0529c3917ea9daa830` ✔ |
| `origin/main` | tag `cm1a` (bab1713) | `bab1713148b807a46323c0916aed352bb089d0cd` = `cm1a` ✔ |

Required checks on the head:

| Check | Run 47430839281 (push) | Run 47432519722 (pull request) |
|---|---|---|
| lint | pass (47 s) | pass (1 m 10 s) |
| typecheck | pass (1 m 0 s) | pass (42 s) |
| unit | pass (1 m 1 s) | pass (1 m 4 s) |
| db | pass (4 m 4 s) | pass (3 m 58 s) |
| e2e | pass (9 m 26 s) | pass (10 m 5 s; attempt 2, after the live-updates race on attempt 1, as reported in CM1b) |
| Vercel | pass: Deployment has completed | (same commit) |

## Step 2: the merge

- **Command:** `gh pr merge 16 --repo adriatic/triad-feedbox --squash --match-head-commit 0d616fb9e7155fd810a4da0529c3917ea9daa830`.
- **Result:** MERGED at 2026-12-05T00:18:14Z. The merge commit is `d75b06e3d02b4e66945305ec5d1c127230881401`, "CM1b: TRIAD.md with the rules for every TRIAD project; CLAUDE.md keeps what is Feedbox's (#16)".

## Step 3: the tag and the branches

- **Tag `cm1b`:** `git ls-remote` shows `refs/tags/cm1b` = `6531c2c…`, which points to `d75b06e3d02b4e66945305ec5d1c127230881401`.
- **`cm1b-triad-md` on GitHub:** deleted. `gh api …/branches/cm1b-triad-md` answers 404 "Branch not found".
- **`cm1b-triad-md` locally:** deleted (it was at 0d616fb).

## Step 4: CI on main and Production (under the waiting rule)

A monitor checked the run and Vercel directly every 2 minutes, with a 12-minute limit:
- at 2 minutes, Vercel had succeeded, along with lint, typecheck and unit;
- at 4 minutes, db had succeeded;
- at the 10-minute check, e2e had succeeded and the run was complete.

CI run 47453373348 on `main` (commit d75b06e): https://github.com/adriatic/triad-feedbox/actions/runs/47453373348. It succeeded on attempt 1.

| Job | Result | Started (UTC) | Finished (UTC) |
|---|---|---|---|
| lint | success | 00:18:19 | 00:19:07 |
| typecheck | success | 00:18:18 | 00:19:30 |
| unit | success | 00:18:19 | 00:19:21 |
| db | success | 00:18:19 | 00:21:59 |
| e2e | success (41 passed, 1 skipped, 8.1 m) | 00:18:18 | 00:27:53 |

**The live-updates test** (`e2e/live.spec.ts`) passed on the first attempt, so the one allowed rerun was not used.

| Production check | Status |
|---|---|
| Vercel deployment of main | **Succeeded.** Vercel's status on d75b06e is "success: Deployment has completed" (https://vercel.com/nikolaj-ivancics-projects/triad-feedbox/5TnuaVpwmyZAFfev6gcndz3CzaBZ). |
| https://triad-feedbox-delta.vercel.app | **Answers.** It returns HTTP 200 (text/html) with the title "Feedbox", the heading "What should Feedbox do next?" and the footer link "Contact the owner". This was a plain GET request, as a visitor. |

## Step 5: the global CLAUDE.md and TRIAD.md

- **`/Users/nikolajivancic/.claude/CLAUDE.md`:** still 1 line, 112 bytes, last changed 2026-12-04 13:32 (when CM1b created it), md5 `ba051902da2d27e95e5caf5df39580b0`. Its content is:

```
For TRIAD work, read TRIAD.md in the project folder, for now /Users/nikolajivancic/Work/triad-feedbox/TRIAD.md.
```

- **`/Users/nikolajivancic/Work/triad-feedbox/TRIAD.md`:**
  - it exists on `main` in the local folder and is tracked by git (`git ls-files` lists it);
  - the last commit to change it is `d75b06e`;
  - it has 38 lines and 827 words;
  - CLAUDE.md on `main` starts with "**Read [TRIAD.md](TRIAD.md) first; it holds the rules for every TRIAD project.**".

## Step 6: triad-ready.sh

```
PASS macOS version: macOS 27.2.1 (build 26B131). Information only.
PASS Claude desktop app: running (this check cannot see whether its link to Claude.ai works).
PASS Chrome: running.
PASS Claude Code: installed, version 2.1.333.
PASS Node.js: v24.15.0, the major version 24 that the project's .nvmrc asks for.
PASS Project folder: /Users/nikolajivancic/Work/triad-feedbox is a clone of adriatic/triad-feedbox, on branch main.
PASS Git working tree: clean; last commit d75b06e CM1b: TRIAD.md with the rules for every TRIAD project; CLAUDE.md keeps what is Feedbox's (#16). Information only.
PASS Reports folder: /Users/nikolajivancic/CC reports and tasks exists and has write permission (nothing was written); it holds feedbox-inputs and 169 summary-task reports.
PASS Obsidian vault: /Users/nikolajivancic/Obsidian/pact-web and its TRIAD folder (with TRIAD setup.md) exist.
PASS Docker: running (Docker 29.5.2). The local database itself is not looked at.
PASS GitHub sign-in: the stored GitHub sign-in is account adriatic, and it can read adriatic/triad-feedbox.
PASS git over SSH: the project folder can read branch main from GitHub over SSH (Claude Code pushes over SSH; a push was not tried).
PASS Reports branch: cc-reports exists on GitHub (latest commit 1d8ad50).
PASS Required checks: branch main requires lint typecheck unit db e2e Vercel before a merge.
PASS CI on main: the latest CI run passed (commit d75b06e, 2026-12-05T00:18:16Z).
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

- **M17-D1, the live-updates fix (LU2):** your decision. The race found in CM1b (`e2e/live.spec.ts:182`, and the page's first marker) is now on `main`, and it did not fail in this run. **My recommendation:** give task LU2 next, as planned. Until then, any CI run can fail on that one test, and each merge task needs the rerun allowance.
