# Task M20: merge of #21, then #20 brought up to date, corrected, checked and merged

Date: 2026-12-05 (Pacific), from 9:23 PM to 10:10 PM.

Why: after summary-task-P1d.md (cc-reports 3b5a215), Nik decided at 9:22 PM:
- P1d-D1 yes: merge #21;
- P1d-D2 yes: in the same task, bring #20 up to date with `main`, correct its date, wait for its own Preview visitor check to be green, then merge it.

## In short

- **#21 merged:** squash commit `b268f42c4b4bb76cfbdb6dbe99f3b3fa2061396d`, branch deleted, tag **`p1c`**.
  - Vercel Production is green.
  - CI on `main` is green after one rerun of `e2e`, which had failed on the runner itself, not on the code (below).
- **#20:**
  - rebased on `main`;
  - one small conflict with #21's docs line resolved;
  - date corrected to **9:16 PM, from a real copy, after the 7:57 PM attempt had set other clipboard text**;
  - pushed as `b9fd855`.
- **#20's own "Preview visitor check": success**, "Board, tabs, search, an idea and the changelog read as a visitor".
  - Run: https://github.com/adriatic/triad-feedbox/actions/runs/47614237550
  - The pull request started it by itself. That is the first pull request checked this way without a rerun.
- **#20 merged:** squash commit `1ec9f8c2365848f3c820f8a390c728cda6580ada`, branch deleted.
  - CI on `main` and Vercel Production are green.
  - Tagged **`p1d`**, because earlier practice tags every merged pull request (below).
- **Runner problem, twice tonight:** a CI job failed before any test ran, because Docker on GitHub's runner could not bind a port that was "already in use". A rerun of only the failed job passed both times. See decision M20-D1.
- **Not done:** no Vercel or GitHub setting, ruleset or secret changed; nothing against any hosted database. The bypass secret was not printed or used.

## Step 1: merge of #21

| Step | Result |
|---|---|
| Before | open, head `a3634767a508c3cada9af226282487435ac163ce`, CLEAN |
| `gh pr merge 21 --squash --match-head-commit a3634767a508c3cada9af226282487435ac163ce --delete-branch` | merged at 9:23 PM |
| Merge commit | `b268f42c4b4bb76cfbdb6dbe99f3b3fa2061396d` "P1c: start "Preview visitor check" on each pull request (#21)" |
| Branch `p1c-preview-fallback` | deleted on GitHub (it was already deleted on the Mac) |
| Vercel on `main` (Production) | success |
| CI on `main`, run 47612889677, attempt 1 | **failure**: `e2e` only. Lint, typecheck, unit and db passed. |
| Why | `npm run e2e:supabase` could not start local Supabase: Docker on the runner gave "failed to bind host port 0.0.0.0:55424/tcp: address already in use". No test had run. The same code had passed `e2e` twice on #21. |
| Rerun of the failed job only (`gh run rerun 47612889677 --failed`) | attempt 2: **success**, finished at 9:40 PM |
| Tag | annotated **`p1c`** on `b268f42` (tag object `1bca59e`), pushed. Message: "P1c, P1d: Preview visitor check starts on each pull request (pull request #21, task M20, merge approved by Nik 2026-12-05 9:22 PM)" |

## Step 2: #20 brought up to date and corrected

- **How:** rebase on `main`, as earlier work did (F1 design: "Rebase on `main` and confirm all checks are green"). Then a push with `--force-with-lease` against the old head `cf78dd9`, to the pull request's branch only; `main` was never force-pushed.
- **One conflict:** `docs/dashboard-settings.md`. #20's secret row sits directly above the status row that #21 had changed.
  - I kept #21's status row as it is on `main`, and #20's secret row with the corrected date.
  - Nothing else in the file differed.
- **The corrected lines** (no value anywhere):
  - `docs/ARCHITECTURE.md`, section 4, the bypass secret's row: "Created by Nik in Vercel on 2026-12-05 (task P1b). Claude Code set it in GitHub from the clipboard at 9:16 PM Pacific from a real copy (task P1d), after the 7:57 PM attempt (task P1b) had set other text from the clipboard; the value is in no file".
  - `docs/dashboard-settings.md`, the Vercel row: "created by Nik on 2026-12-05 (task P1b); Claude Code set it in GitHub from the clipboard at 9:16 PM Pacific (task P1d), never printed".
  - `docs/dashboard-settings.md`, the GitHub secret row: "set on 2026-12-05 at 9:16 PM Pacific from a real copy (task P1d), after the 7:57 PM attempt (task P1b) had set other text from the clipboard; `gh secret list` shows its name and date only".
- **The commit message** was corrected the same way. It is now "P1b, P1d: record that the Preview bypass secret exists" and gives 9:16 PM and the reason.
- **New head:** `b9fd855c00857177cc2bb85074ab89977138ad0b`, one commit on top of `b268f42`, 3 lines changed in 2 files. Pushed at 9:40 PM.

## Step 3: CI and the check on #20

| Check | Result |
|---|---|
| Vercel (Preview) | success |
| **Preview visitor check** | **success**: "Board, tabs, search, an idea and the changelog read as a visitor". Run https://github.com/adriatic/triad-feedbox/actions/runs/47614237550, started by `pull_request` (synchronize), finished about 2 minutes after the push |
| CI, pull_request run 47614237543 | **success**: lint, typecheck, unit, db, e2e |
| CI, push run 47614234231, attempt 1 | **failure**: `db` only. `npx supabase db start` gave "failed to bind host port 0.0.0.0:55422/tcp: address already in use". The same runner problem; no test had run. |
| Its rerun of the failed job only | attempt 2: **success** |

All green, so I went on to step 4.

## Step 4: merge of #20

| Step | Result |
|---|---|
| Before | open, head `b9fd855c00857177cc2bb85074ab89977138ad0b`, CLEAN |
| `gh pr merge 20 --squash --match-head-commit b9fd855c00857177cc2bb85074ab89977138ad0b --delete-branch` | merged at 9:57 PM |
| Merge commit | `1ec9f8c2365848f3c820f8a390c728cda6580ada` "P1b, P1d: record that the Preview bypass secret exists (#20)" |
| Branch `p1b-secret-recorded` | deleted on GitHub and on the Mac |
| CI on `main`, run 47615535699 | **success** (first attempt), finished at 10:07 PM |
| Vercel on `main` (Production) | success |
| Tag | annotated **`p1d`** on `1ec9f8c` (tag object `7dd0d66`), pushed. Message: "P1b, P1d: the Preview bypass secret recorded in the docs (pull request #20, task M20, merge approved by Nik 2026-12-05 9:22 PM)" |

**Why a tag for #20:**
- Earlier practice says every merged pull request gets a tag. Each of #1 to #19 and #21 has its own (`f2` … `r1`, `p1`, `p1c`), docs-only ones included: #15 `cm1a`, #16 `cm1b`.
- I named it `p1d` and not `p1b`, because tag `p1` already names P1b in its message.

## Step 5: nothing else

- No Vercel or GitHub setting, ruleset or secret was changed. The two reruns only repeated failed CI jobs.
- Nothing was run against any hosted database.
- The bypass secret's value was not printed or used.
- The local folder is on `main` (`1ec9f8c`) and clean.

## Steps for Nik

None.

## Decisions for Nik

- **M20-D1, the runner's port problem: your decision.**
  - Twice tonight a CI job failed before any test ran, because Docker on GitHub's runner found a port already in use: 55424 in `e2e`, 55422 in `db`. Each time a rerun of only that job passed.
  - My recommendation: for now, rerun such a failure and record it in the report, as here. If it happens again in the next few tasks, add a small task to make the CI start of local Supabase retry once on "address already in use". That changes no rule and no setting.
- **M20-D2, making "Preview visitor check" a required check: your decision, later.**
  - It is now green on #21 and #20.
  - My recommendation: not yet. Give it a few more pull requests. It does not run for pull requests from forks, so as a required check it would block those; decide that first.
