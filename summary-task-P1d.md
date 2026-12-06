# Task P1d: the real bypass secret into GitHub, and the Preview visitor check rerun on #21

Date: 2026-12-05 (Pacific), from 9:05 PM to 9:20 PM.

Why: in summary-task-P1c.md (cc-reports 7c46660), the check ran on #21 but met Vercel's sign-in. At 8:57 PM Nik saw exactly one saved bypass secret in Vercel. At 9:01 PM he said he had not copied it at 7:57 PM: the value set in GitHub then was other text from the clipboard.

## In short

- **The real secret is now in GitHub:** `VERCEL_AUTOMATION_BYPASS_SECRET`, set at **9:16 PM Pacific** (2026-12-06T05:16:44Z).
  - The clipboard was checked without showing it, then emptied.
  - The value was never printed, logged, stored or put on a command line, and it is not in this report.
- **The check on #21 is green.**
  - Status `success`: "Board, tabs, search, an idea and the changelog read as a visitor".
  - Run: https://github.com/adriatic/triad-feedbox/actions/runs/47609222376 (attempt 2).
  - All 5 checks passed on the hosted Preview in 10.6 seconds.
- **This is the first time the whole design works end to end:**
  - the pull request starts the check;
  - the check waits for Vercel and takes the address from the bot's comment;
  - it gets past Vercel's sign-in with the secret, reads the Preview as a visitor, and posts the result.
- **Not done:** nothing merged; #20 not touched; no other Vercel or GitHub setting changed; nothing against any hosted database; nothing in the repository changed.

## Step 1: Nik copies the secret

- I asked Nik in the terminal to do step P1d-1: show the secret with the eye icon, copy it, hide it again, then type only **copied**.
- I waited, and he typed `copied`.

## Step 2: the clipboard, checked without showing it

A short Python script read the clipboard and printed only these facts:

| Check | Result |
|---|---|
| Length | 32 characters |
| Leading or trailing whitespace | no |
| Line break | no |
| Only letters and digits | yes |
| Both letters and digits | yes |
| Both upper and lower case | yes |
| A run of dots or bullets (a hidden value) | no |
| Distinct characters | 25 of 32 |

- So it looked like a random secret, not plain text.
- The 7:57 PM text was also 32 characters. I could not compare the two, since GitHub never gives a secret back.
- The check in step 4 shows that this time it was the real secret.

## Step 3: the secret into GitHub

- The same one command as in P1b: `pbpaste | gh secret set VERCEL_AUTOMATION_BYPASS_SECRET --repo adriatic/triad-feedbox && pbcopy < /dev/null`.

| Check | Result |
|---|---|
| `gh secret set` | succeeded |
| Clipboard afterwards | empty (0 characters) |
| `gh secret list` (name and date only) | `VERCEL_AUTOMATION_BYPASS_SECRET  2026-12-06T05:16:44Z` (9:16 PM Pacific; it was 03:57:46Z) |

## Step 4: the check rerun on #21

- I ran `gh run rerun 47609222376` at 9:16 PM. A rerun reads the secrets as they are when it starts, so no fresh run was needed.
- #21 is unchanged: open, head `a3634767a508c3cada9af226282487435ac163ce`.

| Item | Result |
|---|---|
| Run | https://github.com/adriatic/triad-feedbox/actions/runs/47609222376, attempt 2, 05:16:49Z to 05:18:34Z (9:16 to 9:18 PM Pacific) |
| Job | https://github.com/adriatic/triad-feedbox/actions/runs/47609222376/job/145964469720 |
| Wait for Vercel's Preview | success; address from the bot's comment: `https://triad-feedbox-git-p1c-preview-577d51-nikolaj-ivancics-projects.vercel.app` |
| Read the Preview as a visitor | success: board (2.2 s), tabs (1.2 s), search (2.0 s), one idea (1.3 s), changelog (1.3 s); **5 passed (10.6 s)**, no retry needed |
| **Status "Preview visitor check" on `a363476`** | **success**: "Board, tabs, search, an idea and the changelog read as a visitor" (posted 05:18:31Z) |
| Screenshots upload | skipped (only on failure) |

- Attempt 1 (8:38 PM, the wrong value) stays in the run's history as a failure. The commit's newest status is now success.

## Step 5: nothing failed

The check is green, so there was nothing to fall back on. The value was not tested on the Mac.

## Steps for Nik

None. The secret is set and proved by the check itself.

## Decisions for Nik

- **P1d-D1, merging #21: your decision.**
  - My recommendation: merge it now, in a merge task, with `--match-head-commit a3634767a508c3cada9af226282487435ac163ce`.
  - Its CI is green (summary-task-P1c.md), and the new check is now green on it.
  - Tag it as earlier merges were.
- **P1d-D2, #20 after #21: your decision.**
  - My recommendation: in the same merge task, bring #20 up to date with `main` and wait for its own "Preview visitor check" to be green.
  - In that update, also change its date: the secret it records was set again at 9:16 PM (not 7:57 PM), from a real copy.
  - Then merge it.
- **P1d-D3, making "Preview visitor check" a required check: your decision, later.**
  - My recommendation: not yet. Wait until it has been green on a few more pull requests.
  - It does not run for pull requests from forks, so as a required check it would block them. Decide about that first.
