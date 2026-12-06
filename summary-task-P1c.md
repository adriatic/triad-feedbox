# Task P1c: "Preview visitor check" now starts on each pull request

Date: 2026-12-05 (Pacific), from 8:35 PM to 8:52 PM.

Why: summary-task-P1b.md (cc-reports 7653dac) found that Vercel's `repository_dispatch` event never reaches GitHub Actions here. At 8:34 PM Nik decided:
- P1b-D1 yes: the fallback he chose in P1-D1;
- P1b-D2 yes: keep #20 open to try it on, and merge it afterwards;
- P1b-D3 yes: `/Users/nikolajivancic/gh-cli` stays where it is.

## In short

- **The new start works.**
  - Pull request **#21** (https://github.com/adriatic/triad-feedbox/pull/21) started its own "Preview visitor check" run with no help.
  - The run waited for Vercel's ready mark and took the Preview's address from the Vercel bot's comment.
  - It posted the status, 1 minute 50 seconds after the push.
- **CI on #21 is green:** lint, typecheck, unit, db and e2e, for both the pull request run and the branch-push run.
- **The check's status on #21 is `failure`:** "Preview is behind Vercel's sign-in: the bypass secret is missing or revoked".
  - Run: https://github.com/adriatic/triad-feedbox/actions/runs/47609222376
  - The secret **was** passed to the step (the log shows it masked as `***`), and the spec **does** send it as the header.
  - I proved the header part on the Mac with a dummy value against a local server; the real secret was never used there.
  - So Vercel did not accept the value that GitHub holds. Why is for Nik to look at in Vercel (Steps for Nik).
- **#20 is not touched.** Its branch does not have the new start. It can only be tried after #21 is merged and #20 is brought up to date with `main` (next task).
- **Not done:** nothing merged; no Vercel or GitHub setting, ruleset or secret changed; nothing against any hosted database. The bypass secret's value was never printed, logged, stored or put on a command line.

## What changed in each file (branch `p1c-preview-fallback`, commit `a3634767a508c3cada9af226282487435ac163ce`)

### `.github/workflows/preview-visitor.yml`

- **Trigger:** `pull_request` with types `[opened, synchronize, reopened]` is added. `repository_dispatch` (`vercel.deployment.success`) and `workflow_dispatch` are unchanged.
  - It is not `pull_request_target`, which would hand the secret to forks; a unit test forbids that.
- **The job's `if`:** it also allows `github.event_name == 'pull_request'`.
- **The job's env:**
  - `EVENT_SHA` falls back to `github.event.pull_request.head.sha`, so the check is on the pull request's head commit, not the merge commit.
  - The new `EVENT_NAME` holds the event's name.
- **Step "Only the head of an open pull request from this repository"** (id `pr`), for `pull_request` runs:
  - It validates the commit (40 hexadecimal characters) as before.
  - **It skips a fork at once:** `PR_FROM` (the head's repository) must be `adriatic/triad-feedbox`, otherwise `run=false` and nothing is posted.
  - It writes `number` for the next step. The `repository_dispatch` and `workflow_dispatch` paths are unchanged.
- **New step "Wait for Vercel's Preview of this commit"** (id `preview`, only for `pull_request` runs). It runs after `npm ci` and the Chromium install, so the setup happens while Vercel builds.
  - **It waits for Vercel:** every 30 seconds, for at most 10 minutes, it reads the newest `Vercel` status of the head commit.
  - If that status is `failure` or `error`, it gives the error "Vercel's build of this commit did not succeed (…), so there is no Preview to read".
  - If the status never turns success, it gives the error "Vercel did not mark this commit's Preview ready within 10 minutes".
  - **The address** does not come from the `Vercel` status, whose link goes to Vercel's inspector (summary-task-P1.md section 3). It comes from the Vercel bot's comment on the pull request:
    - The comment's first line is `[vc]: #<hash>:<base64 JSON>`.
    - The step decodes it and takes `previewUrl` **only from the project entry whose `inspectorUrl` is the link in this commit's `Vercel` status**, so a comment about another deployment is never used.
    - If no such comment arrives within the same 10 minutes, it gives the error "No Vercel bot comment on pull request #N gives this commit's Preview address".
  - **The address is validated** as `https://<name>.vercel.app`, by the same rule the job already used. Otherwise the error is "The Vercel bot's comment does not give a Vercel deployment address".
  - Each error is written to the step's output `error`, and the step stops the job.
- **Step "Read the Preview as a visitor":** only `PREVIEW_URL` changed, to `steps.preview.outputs.url || steps.pr.outputs.url`. The secret is still read here and nowhere else.
- **Step "Status success, failure or error":**
  - When the wait step gave an `error`, it posts the status **`error`** with that plain description.
  - Before this, such a case would have read "The check could not run (setup failed)".
- **Concurrency:** the group is now `preview-visitor-${{ github.event.client_payload.git.ref || github.head_ref || inputs.sha }}`, still with cancel-in-progress. So a `pull_request` run and a dispatch run of the same branch share one group.
- **Unchanged:**
  - the spec;
  - the status name "Preview visitor check";
  - the permissions (contents read, statuses write, pull-requests read);
  - the secret read in one step only;
  - no trace, HAR or video;
  - the job's 12-minute limit;
  - no `${{ }}` inside a script; every event value goes through env.

### `tests/preview-visitor.test.ts`

13 tests now; 6 are new and 1 is changed:
- **Changed:** the start is Vercel's event, `pull_request` (opened, synchronize, reopened) and by hand. Never `push` or `pull_request_target`.
- **New:**
  - forks are skipped;
  - the wait is 30 seconds and at most 10 minutes, on the `Vercel` context, with its plain error;
  - the address comes from `vercel[bot]` through the `inspectorUrl` match, never from `target_url`, and both ways in validate the same `^https://[a-z0-9-]+\.vercel\.app$`;
  - a wait or address problem becomes `state=error` with its description;
  - one run per branch (the concurrency group, cancel in progress).
- **Extended:** there is exactly one `timeout-minutes`.

### `docs/ARCHITECTURE.md`

Section 1.6 now says:
- the check starts on each pull request (P1c), and why (P1b);
- the wait for Vercel;
- where the address comes from, and why not from the status;
- that the address is the branch's, and how the concurrency rule limits that;
- that forks are never checked.

The rows about the secret (section 4) are **not** changed here: #20 changes them, and touching them here would make the two pull requests conflict.

### `docs/dashboard-settings.md`

- The row "The status "Preview visitor check"" now says it is posted on the head commit of each pull request from this repository once Vercel marks its Preview ready (task P1c), and is still not a required check.
- The secret rows are left to #20, as above.

## The branch address, and how the concurrency rule limits it

- `previewUrl` in the Vercel bot's comment is the **branch** address, for example `https://triad-feedbox-git-p1c-preview-577d51-nikolaj-ivancics-projects.vercel.app`. That address always shows the branch's **newest** Preview.
- If a new commit is pushed while the check reads, the branch address can move to the newer commit's Preview. The check could then report on a newer commit than the one it posts the status on.
- **What limits this:**
  1. The step takes the address only once Vercel marks **this** commit ready, and only from the comment entry for this commit's deployment (the `inspectorUrl` match).
  2. Runs are grouped by branch, with cancel in progress. A newer push starts a new run in the same group, which **cancels** the older one. The cancelled run posts `error` "Cancelled: a newer Preview of this branch is being checked, or the 12-minute limit passed" on the older commit, and only the newest commit gets a real result.
- **What remains:** the few seconds between Vercel moving the alias to a newer commit and GitHub starting that commit's run. In that window, an older run that is already reading may see the newer Preview. It is then cancelled within seconds, so its result is never posted as success or failure.

## Checks before the pull request

- **The new step, run on the Mac against GitHub (read only, no secret, no Preview):**

  | Case | Result |
  |---|---|
  | #20's head `cf78dd9` | exit 0, `url=https://triad-feedbox-git-p1b-secret-recorded-nikolaj-ivancics-projects.vercel.app` |
  | The right commit, the wrong pull request (#19), deadline 0 | exit 1, `error=No Vercel bot comment on pull request #19 gives this commit's Preview address` |
  | A commit whose `Vercel` status is failure (a `cc-reports` commit), deadline 0 | exit 1, `error=Vercel's build of this commit did not succeed (failure), so there is no Preview to read` |
  | A commit GitHub doesn't know, deadline 0 | exit 1, `error=Vercel did not mark this commit's Preview ready within 10 minutes` |

- **Lint, typecheck and all 260 unit tests:** pass on the Mac.
- **A mistake of mine, fixed:** the first body of #21 was garbled, because the shell expanded its backticks.
  - The stray words ran as commands and found nothing; the working tree stayed clean.
  - I replaced the body with `gh pr edit 21 --body-file`. The commit message had no backticks and is intact.

## Pull request #21

**#21:** "P1c: start "Preview visitor check" on each pull request (fallback)", https://github.com/adriatic/triad-feedbox/pull/21. Opened at 8:38 PM, head `a3634767a508c3cada9af226282487435ac163ce`, not merged.

| Check | Result |
|---|---|
| CI, pull_request run 47609222144 | **success**: lint, typecheck, unit, db, e2e |
| CI, push run 47609218403 | **success**: lint, typecheck, unit, db, e2e |
| Vercel | success ("Deployment has completed") |
| **Preview visitor check** | **failure**: "Preview is behind Vercel's sign-in: the bypass secret is missing or revoked" |
| Its run | https://github.com/adriatic/triad-feedbox/actions/runs/47609222376 (4:38:43 to 4:40:33 UTC, 8:38 to 8:40 PM Pacific) |

The run's steps:
- "Only the head of an open pull request from this repository": success. Not a fork; #21.
- Status pending: success.
- Checkout, Node, `npm ci`, Chromium: success.
- **"Wait for Vercel's Preview of this commit": success.**
  - Vercel was already ready.
  - The address came from the bot's comment: `https://triad-feedbox-git-p1c-preview-577d51-nikolaj-ivancics-projects.vercel.app`.
- "Read the Preview as a visitor": **failure**.
  - `VERCEL_AUTOMATION_BYPASS_SECRET: ***` in the log, so the secret was present and masked.
  - All 5 checks (board, tabs, search, one idea, changelog) and their retries ended on Vercel's sign-in.
- "Status success, failure or error": posted the failure above.
- Screenshots uploaded (7 days): they show Vercel's sign-in page.

### Why it failed: what I could and could not check

- **The start, the wait and the address:** all worked as designed (above).
- **The secret reached the step:** yes, shown as `***`.
- **The spec sends the header on the first page load:** yes.
  - I proved this on the Mac with the spec itself. `PREVIEW_URL` pointed at a small local server on 127.0.0.1, with a **dummy** value `dummy-not-a-secret`, not the secret.
  - The server logged only whether the header came and matched the dummy: `/ header=present matches_dummy=True`.
- **So Vercel did not accept the value that GitHub holds.** I cannot test the value itself; the task forbids it, and I do not hold it. The possible causes are all on Vercel's side, and only Nik can see them:
  1. The secret was not saved in Vercel, for example if the dialog needed a final Save after the copy.
  2. The copy button copied something other than the secret. The clipboard held 32 characters.
  3. The secret was regenerated or revoked after the copy.

## Pull request #20 is not touched

- Its branch, `p1b-secret-recorded`, was made before this change, so its workflow file has no `pull_request` start.
- A `pull_request` workflow runs from the pull request's own files, so #20 cannot start the check until #21 is merged and #20 is brought up to date with `main`. That is the next task.

## Steps for Nik

1. **Look in Vercel:** project `triad-feedbox` → Settings → Deployment Protection → **Protection Bypass for Automation**.
   - Is a secret listed there, saved, with the note you gave it?
   - Tell Claude.ai what you see (do not paste the secret anywhere).
2. If **no secret is listed**, or you are not sure it was the secret that was copied:
   - create it, or click to copy it again;
   - type **copied** in the terminal in a new task.
   - Claude Code will set the GitHub secret again from the clipboard, as in P1b. Then `gh run rerun 47609222376` gives #21 a new result without a new push.

## Decisions for Nik

- **P1c-D1, merging #21: your decision.**
  - My recommendation: merge it **after** step 1 above has fixed the secret and a rerun of the check on #21 shows `success`.
  - Its CI is green and the start works, but a merge now would leave every pull request with a red "Preview visitor check" until the secret is fixed. It is not a required check, so a red one blocks nothing; it would only be noise.
  - If you would rather merge now, nothing breaks.
- **P1c-D2, #20 after #21: your decision.**
  - My recommendation: once #21 is merged, bring #20 up to date with `main` in a small task, see its check, and merge it.
  - Its three lines only say the secret exists. If step 1 shows that the secret was set again, update its date in the same task.
- **P1c-D3, making "Preview visitor check" a required check: your decision, later.**
  - My recommendation: not yet. Let it be green on a few pull requests first. Until then, keep it out of the ruleset, as P1a decided.
