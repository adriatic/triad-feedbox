# Task M13: merge LU1 (pull request #12, live updates)

Date: 2026-12-01 (Pacific time; GitHub records the merge as 2026-12-02T04:27:56Z). Done by Claude Code on the Mac. LU1 changes no database, so nothing was run against feedbox-prod, feedbox-preview or any hosted database. No repository file was changed. The Obsidian user's manual was not touched.

## Result

- **Merge commit: `7fb11aadc70e617e6a460419542b5871e56010af`** on `main`, titled "LU1: live updates for owners (board, Messages, header count) (#12)". Its only parent is `5b89b6c` (tag ct1).
- Pull request: https://github.com/adriatic/triad-feedbox/pull/12 (state MERGED)
- **Tag `lu1`** → `7fb11aa`. Pushed: `git ls-remote origin refs/tags/lu1` shows `7fb11aadc70e617e6a460419542b5871e56010af`.
- The branch `lu1-live-updates` is deleted on GitHub (`git fetch --prune` leaves no remote branch). Its local copy was deleted too; it pointed at `c18c0a3` when deleted.
- The files at the merge commit are **byte-for-byte those at `c18c0a3`**. `git diff --quiet c18c0a3 7fb11aa` exits with 0, and both commits have the same tree, `fa9083f45093f14bff522720e7b75f568b597592`.
- Production serves LU1 (see step 6), and `scripts/triad-ready.sh` reports **READY: all 19 checks passed**, with the Project folder on branch main.

## Step 1: before the merge

| check | expected | found |
|---|---|---|
| `origin/lu1-live-updates` | c18c0a389173daf9f60f2b563fef5ab1918f4c16 | c18c0a389173daf9f60f2b563fef5ab1918f4c16 |
| `main` and `origin/main` | at tag ct1 | both 5b89b6cbbf6d815dae71dab74f7a3389ae369ee3 = `ct1^{commit}` |
| where the LU1 branch started (merge base with main) | ct1 | 5b89b6c |
| pull request #12 | open, head c18c0a3, base main | OPEN, head c18c0a3, base main, MERGEABLE |
| local working tree | clean | clean (0 changed files) |

## Step 2: the pull request's description

I added this line at the top with `gh pr edit 12 --body-file`, leaving the rest of the description unchanged:

> Approved by Nik on 2026-12-01 at 8:26 PM (recorded in the TRIAD tracker). No database change; nothing run on feedbox-prod.

A read-back with `gh pr view 12 --json body` shows it as the first line.

## Step 3: checks before the merge (all on head c18c0a3)

`gh pr checks 12`: every check passed. The CI workflow ran twice on c18c0a3: run 46212445046 (push) and run 46212448619 (pull_request). Both runs have head_sha c18c0a389173daf9f60f2b563fef5ab1918f4c16 and both concluded with success.

| check | push run 46212445046 | pull_request run 46212448619 |
|---|---|---|
| lint | pass (1m1s) | pass (51s) |
| typecheck | pass (1m1s) | pass (1m0s) |
| unit | pass (1m6s) | pass (57s) |
| db | pass (3m45s) | pass (3m58s) |
| e2e | pass (4m13s) | pass (4m0s) |
| Vercel | pass, "Deployment has completed" | |
| Vercel Preview Comments | pass | |

## Step 4: merge, branch, tag

- `gh pr merge 12 --squash --delete-branch --match-head-commit c18c0a389173daf9f60f2b563fef5ab1918f4c16` merged at 2026-12-02T04:27:56Z, producing merge commit 7fb11aa.
- `git tag lu1 7fb11aa` and `git push origin lu1`.

## Step 5: local folder

`git checkout main` then `git pull --ff-only`: HEAD is `7fb11aadc70e617e6a460419542b5871e56010af`, `## main...origin/main`, and the working tree is clean (0 changed files).

## Step 6: Production

| check | result |
|---|---|
| Vercel's status on 7fb11aa (the Production deployment of main) | **success**, "Deployment has completed" at 2026-12-02T04:28:24Z: https://vercel.com/nikolaj-ivancics-projects/triad-feedbox/67eZSMY8iZdE26gS1mwygDvkom51 |
| CI on main for 7fb11aa (push run 46810041463) | success: lint, typecheck, unit, db and e2e all succeeded. The run for the tag push (46810066464) also succeeded. |
| https://triad-feedbox-delta.vercel.app | **HTTP 200**. Title "Feedbox", heading "What should Feedbox do next?", footer link "Contact the owner": the Feedbox board page as a visitor sees it. |
| https://triad-feedbox-delta.vercel.app/api/changes (the change-marker route), plain GET without signing in | **HTTP 401**, `content-type: application/json`, `cache-control: no-store`, answer: `{"error":"Only an owner of this board can ask for its changes. Sign in as an owner first."}` |

The 401 answer also shows that Production runs LU1's code. The route `app/api/changes` does not exist at ct1 (`git ls-tree -r ct1` has 0 such files), so before the merge this address would have answered 404. The words are LU1's `CHANGES_REFUSALS.visitor` in `lib/live/words.ts`. The Vercel CLI is not installed on the Mac, so, as in M12, the deployment was confirmed through Vercel's commit status rather than `vercel inspect`.

## Step 7: `scripts/triad-ready.sh` (reads only)

The first run came right after the merge. CI on main was still running, so that check failed: "FAIL CI on main: the latest CI run (commit 7fb11aa, …) is still in_progress", 18 of 19 passed. After the CI run finished with success, the second run gave:

```
PASS macOS version: macOS 27.2.1 (build 26B131). Information only.
PASS Claude desktop app: running (this check cannot see whether its link to Claude.ai works).
PASS Chrome: running.
PASS Claude Code: installed, version 2.1.333.
PASS Node.js: v24.15.0, the major version 24 that the project's .nvmrc asks for.
PASS Project folder: /Users/nikolajivancic/Work/triad-feedbox is a clone of adriatic/triad-feedbox, on branch main.
PASS Git working tree: clean; last commit 7fb11aa LU1: live updates for owners (board, Messages, header count) (#12). Information only.
PASS Reports folder: /Users/nikolajivancic/CC reports and tasks exists and has write permission (nothing was written); it holds feedbox-inputs and 154 summary-task reports.
PASS Obsidian vault: /Users/nikolajivancic/Obsidian/pact-web and its TRIAD folder (with TRIAD setup.md) exist.
PASS Docker: running (Docker 29.5.2). The local database itself is not looked at.
PASS GitHub sign-in: the stored GitHub sign-in is account adriatic, and it can read adriatic/triad-feedbox.
PASS git over SSH: the project folder can read branch main from GitHub over SSH (Claude Code pushes over SSH; a push was not tried).
PASS Reports branch: cc-reports exists on GitHub (latest commit 69a6600).
PASS Required checks: branch main requires lint typecheck unit db e2e Vercel before a merge.
PASS CI on main: the latest CI run passed (commit 7fb11aa, 2026-12-02T04:27:59Z).
PASS Vercel Production: https://triad-feedbox-delta.vercel.app answers HTTP 200 and the page contains the word Feedbox.
PASS Vercel build of main: Vercel's status on the latest commit of main is success.
PASS Supabase feedbox-preview: the address of project qrbeiveyomidfafivuta answers HTTP 401 and asks for a key, as expected (no key is sent; the database itself is not looked at).
PASS Supabase feedbox-prod: the address of project imlitxtkpvrcmijgdsrw answers HTTP 401 and asks for a key, as expected (no key is sent; the database itself is not looked at).
READY: all 19 checks passed.
```

## Found during this task: DV1–DV3 reports went to the wrong place

The "Reports branch" line above names 69a6600 (the LU1 report) as the latest commit on this repository's `cc-reports` branch. Reading the line, I noticed that the reports for the dev.to tasks **DV1, DV2 and DV3 (2026-11-30) are not on that branch.** I pushed them to `main` of the separate private repository `adriatic/cc-reports`, the reports place of the earlier pact-web project, not to the `cc-reports` branch of `adriatic/triad-feedbox` that this project's CLAUDE.md names.

The hashes I gave, 1d4b684 (DV1), a1169fd (DV2) and ec98a12 (DV3), are commits in `adriatic/cc-reports` (`reports/summary-task-DV1.md`, `DV2`, `DV3`). The three files are also in `/Users/nikolajivancic/CC reports and tasks/`. Their content is unaffected. I corrected my own notes so the reports of triad-feedbox tasks go to this branch from now on, and this M13 report is on it.

## Steps for Nik

None in this task.

## Decisions for Nik

1. **Copy the DV1, DV2 and DV3 reports onto the `cc-reports` branch of triad-feedbox, so every TRIAD report is in one place?** Your decision. My recommendation is yes: one commit in a small later task, with the files unchanged, saying in its message that they were first pushed to `adriatic/cc-reports` (1d4b684, a1169fd, ec98a12). I did not do it here, because M13 asked for one push of this report only.
