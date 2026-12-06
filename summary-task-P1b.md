# Task P1b: the bypass secret into GitHub, merge of #19, and the first real test of "Preview visitor check"

Date: 2026-12-05 (Pacific), from 7:57 PM to 8:27 PM.

Why: at 6:42 PM Nik decided:
- P1a-D1 yes: merge #19.
- P1a-D2 (b): the secret first, then the merge.
- P1-D2 (a): Claude Code moves the secret from the clipboard into GitHub.

## In short

- **The secret is in GitHub.**
  - `VERCEL_AUTOMATION_BYPASS_SECRET` was set at 7:57 PM Pacific from the clipboard, and the clipboard was then emptied.
  - The value was never printed, logged, stored in a file or put on a command line.
- **#19 is merged.**
  - Squash merge commit `aa3d7ab2fc6fda807c194177dd242ba7c8c6954d`; the branch is deleted.
  - CI on main is green and Vercel Production is green.
  - GitHub lists the workflow **"Preview visitor check"** (active).
  - Tag **`p1`** is pushed.
- **The test pull request is #20:** https://github.com/adriatic/triad-feedbox/pull/20.
  - It is open, and not merged as the task says.
  - Its Vercel Preview finished at 8:15 PM.
- **No "Preview visitor check" run appeared within 12 minutes.**
  - There was no status, no run and no run address.
  - Vercel's Production deployment of the merge started no run either.
  - GitHub shows **0 runs from `repository_dispatch` ever** in this repository.
  - So Vercel's event does not reach the workflow here. This is the fallback case P1a-D3: I changed nothing else, and the next step is your decision (below).
- **One interruption:** `~/gh-cli` went to the Trash at about 8:09 PM during Nik's cleanup.
  - I stopped until Nik restored it at about 8:12 PM.
  - The only thing affected was the timing of the tag.
- **Not done:** nothing against any hosted database, and no other Vercel or GitHub setting was changed.

## Step 1: Nik's steps in Vercel

- I asked Nik in the terminal to do P1b-1 and P1b-2: create the bypass secret, click its copy button, then type "copied".
- I did nothing else until he typed "Protection Bypass for Automation copied".

## Step 2: the secret into GitHub

I ran one script right away:
- It first checked that the clipboard was not empty, printing only a count: 32 characters.
- Then it ran the command from summary-task-P1.md section 5: `pbpaste | gh secret set VERCEL_AUTOMATION_BYPASS_SECRET --repo adriatic/triad-feedbox && pbcopy < /dev/null`.
- Afterwards the clipboard held 0 characters.

| Check | Result |
|---|---|
| `gh secret set` | succeeded |
| Clipboard afterwards | empty (0 characters) |
| `gh secret list` (name and date only) | `VERCEL_AUTOMATION_BYPASS_SECRET  2026-12-06T03:57:46Z` (7:57 PM Pacific) |

- The value was not tested on the Mac.
- The value appears nowhere: not in the output, a file, a command line or this report.

## Step 3: merge of #19

| Step | Result |
|---|---|
| Before the merge | open, head `c79ea244b18795db27498b0a00fd06b86f7c9a4a`, CLEAN, all checks green (lint, typecheck, unit, db, e2e, Vercel, Vercel Preview Comments) |
| `gh pr merge 19 --squash --match-head-commit c79ea244b18795db27498b0a00fd06b86f7c9a4a --delete-branch` | merged |
| Merge commit | `aa3d7ab2fc6fda807c194177dd242ba7c8c6954d` "P1a: visitor-only check of each pull request's hosted Preview (#19)" |
| Branch `p1a-preview-visitor` | deleted on GitHub and on the Mac |
| CI on main (run 47605851129) | **success**, completed 8:08 PM (lint, typecheck, unit, db, e2e) |
| Vercel on main (Production) | success |
| Workflows GitHub lists | `CI` (active), **`Preview visitor check` (active)**, id 442633884 |
| Tag | annotated **`p1`** on `aa3d7ab`, pushed (tag object `2434cfb`). Message: "P1, P1a, P1b: visitor-only check of each pull request's hosted Preview (pull request #19, task P1b, merge approved by Nik 2026-12-05 6:42 PM)" |

**The interruption:**
- While CI ran, `~/gh-cli` (the only GitHub CLI on the Mac) disappeared; Nik was clearing out files he thought unneeded.
- I stopped and asked. I used no other way into GitHub and looked for no credentials.
- Nik restored it, and I then confirmed CI and tagged.
- I saved a note so that `~/gh-cli` is named as a file to keep in any future cleanup.

## Step 4: the test pull request

**Pull request #20:** "P1b: record that the Preview bypass secret exists", https://github.com/adriatic/triad-feedbox/pull/20.
- Branch `p1b-secret-recorded`, head `cf78dd9f3f2cde04b12aff9264ac4f8762cea347`, opened at 8:15 PM.
- It changes 3 lines and contains no value:
  - `docs/ARCHITECTURE.md` section 4 now says the secret was created by Nik in Vercel and set in GitHub by Claude Code from the clipboard on 2026-12-05 at 7:57 PM Pacific, and that the value is in no file.
  - `docs/dashboard-settings.md`: the Vercel row says "created by Nik on 2026-12-05 (task P1b)", and the GitHub row says "set on 2026-12-05 at 7:57 PM Pacific (task P1b)".

I checked every 2 minutes, from 8:15 PM to 8:27 PM:

| Time | Vercel status | "Preview visitor check" status | Runs of the workflow |
|---|---|---|---|
| 8:15 | pending ("Vercel is deploying your app") | none | none |
| 8:17 | **success** ("Deployment has completed") | none | none |
| 8:19 to 8:27 | success | none | none |

- **Status of "Preview visitor check" on #20: none. There is no run, so there is no run address.**
- Vercel's inspector for the Preview: https://vercel.com/nikolaj-ivancics-projects/triad-feedbox/87qGPesDAqD6LUoTwKzJzaubwdbv
- CI on #20 is green: lint, typecheck, unit, db, e2e and Vercel Preview Comments all succeeded.

## Step 5: no run, so the fallback (P1a-D3)

What GitHub shows at 8:27 PM:
- `GET /actions/runs?event=repository_dispatch` gives **0** runs in this repository, ever. That includes the Production deployment of `aa3d7ab` at about 8:00 PM. That deployment would have made a run whose job is skipped (the job runs only for `environment == 'preview'`).
- Deployments in the repository: still 0.

What this means:
- With the workflow on `main`, Vercel's `vercel.deployment.success` event has not reached GitHub Actions for two deployments in a row.
- I do not know why. GitHub keeps no record of dispatch events that start nothing, and finding out would mean looking at Vercel or GitHub App settings, which this task does not allow.
- As the task says, I changed nothing else. The workflow stays on main and does nothing until it is started.
- The secret stays set, and #20 stays open.

## Steps for Nik

None to do now. The next step is decision P1b-D1 below.

## Decisions for Nik

- **P1b-D1, the trigger that did not fire: your decision.**
  - My recommendation: as you decided in P1-D1 and P1a-D3, go to fallback (b).
  - That is a small task to add a `pull_request` trigger that waits for the "Vercel" commit status and reads the Preview's address from it, about two hours of work.
  - The secret, the spec and the job steps from #19 stay as they are.
  - If you also want the cause of the missing dispatch looked into, that would need a separate task allowed to read the Vercel GitHub App's settings. I don't recommend it; fallback (b) does not depend on it.
- **P1b-D2, pull request #20: your decision.**
  - My recommendation: keep it open as the test pull request for the fallback task. Once fallback (b) is in, a new push to #20 should show the check.
  - Then merge it, since its 3 lines are true already.
- **P1b-D3, `~/gh-cli`: your decision.**
  - My recommendation: keep it where it is. Every GitHub step Claude Code takes on this Mac goes through it, and nothing else on the Mac can do that.
