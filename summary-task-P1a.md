# Task P1a: the visitor-only Preview check, built on a branch (no secret, no merge)

Date: 2026-12-05 (Pacific), 6:19-6:40 PM.

Decided by Nik on 2026-12-05 at 6:18 PM, after summary-task-P1.md (cc-reports 0a4b083):
- P1-D1 (a): start on Vercel's `repository_dispatch` `vercel.deployment.success`, with (b) as the fallback;
- P1-D2 (a): Claude Code puts the secret into GitHub from the clipboard, in the next task;
- P1-D3: build it as P1a.

## In short

- **Pull request:** **#19**, https://github.com/adriatic/triad-feedbox/pull/19, branch `p1a-preview-visitor` into `main`.
  - Head `c79ea244b18795db27498b0a00fd06b86f7c9a4a`, one commit.
  - OPEN, MERGEABLE. **Not merged.**
- **CI is green on both runs.** Every job passed on attempt 1, and Vercel passed.
  - The new spec's 5 checks passed against the local app in both `e2e` runs.
- **Proved on a real Preview, the failure path:** run from the Mac against PR #18's protected Preview with no secret, every check failed with the one designed line, "Preview is behind Vercel's sign-in: the bypass secret is missing or revoked". The status-line extraction turned that into the right description.
- **Not done, as the task says:**
  - no secret created or set (`gh secret list` is still empty);
  - no Vercel or GitHub setting changed;
  - the new status is not in the ruleset;
  - nothing run against a hosted database.
- **The new workflow cannot run yet.** GitHub runs `repository_dispatch` only from a workflow file on `main`; today GitHub lists only `CI` as a workflow. It first runs on the pull request after #19 is merged, and needs the secret for that.

## The files

| File | What it does |
|---|---|
| `.github/workflows/preview-visitor.yml` (new, 155 lines) | The job (details below). |
| `e2e-preview/visitor.spec.ts` (new, 158 lines) | The checks of P1 section 4, as 5 tests: **board**, **tabs**, **search**, **one idea**, **changelog** (details below). |
| `playwright.preview.config.ts` (new, 32 lines) | For the Preview. Address from `PREVIEW_URL`; it refuses to start without it. No web server, no local Supabase, no global setup. **`trace: "off"`, `video: "off"`, no HAR**, screenshots only on failure. Navigation 30 s, assertions 10 s, test 60 s. One worker, 1 retry. Reports to `preview-results/report.json`, files to `preview-results/artifacts/`. |
| `playwright.config.ts` (changed) | A second project, `preview-visitor-local` (testDir `e2e-preview`). The same spec runs in CI's `e2e` job against the local app with the Lumen seed. The header comment now names P1a instead of "not built". |
| `tests/preview-visitor.test.ts` (new, 78 lines, 8 tests in `unit`) | Pins the safety points (listed below). |
| `docs/ARCHITECTURE.md` (changed) | 1.6 GitHub: the check, its trigger, what it runs for, its status, the bypass, and the local proof. 4 Keys: a row for the bypass secret ("not created yet: task P1b"). 7: P1 designed, P1a built; F5-D2 marked built. |
| `docs/dashboard-settings.md` (changed) | Vercel: a **SECRET** row for Protection Bypass for Automation ("not created yet"). A new "GitHub" section: the Actions secret `VERCEL_AUTOMATION_BYPASS_SECRET` (**SECRET**, not set yet), and the status "Preview visitor check", not a required check. No value appears anywhere. |
| `.gitignore` (changed) | `/preview-results/` |

**The workflow:**
- **Starts on** `repository_dispatch` of type `vercel.deployment.success`, or by hand with `workflow_dispatch` (inputs `url` and `sha`).
- **Permissions:** `contents: read`, `statuses: write`, `pull-requests: read`.
- **Concurrency:** grouped by the branch, cancelling the older run.
- **Runs only for Previews** (`client_payload.environment == 'preview'`), with `timeout-minutes: 12`.
- **Step 1:**
  - Checks that the commit is 40 hexadecimal characters and that the address is `https://<name>.vercel.app`; it adds `https://` if Vercel left it out.
  - Asks GitHub which open pull request has that commit as its head.
  - With none, or from a fork, it ends and posts nothing.
- **Then:**
  - posts **"Preview visitor check: pending"**;
  - checks out that commit (without keeping the token);
  - `npm ci`, Playwright Chromium;
  - runs the spec with `PREVIEW_URL` and `VERCEL_AUTOMATION_BYPASS_SECRET`, the only place the secret is read.
- **Last:** posts **success**, **failure** or **error** with a one-line description and a link to the run. On failure it uploads the screenshots for 7 days.
- Values from the event reach scripts only through `env`, never through `${{ }}` inside a script.

**The spec:**
- **The header:** `x-vercel-protection-bypass` is added only to requests to the Preview's own origin.
- **Other sites:** every request to another site is blocked and reported; Vercel's toolbar `vercel.live` is blocked but not reported.
- **Console:** browser-console errors from the app fail the test.
- **Board:** heading "What should Lumen do next?", "Viewing as visitor", the four tabs with numbers, Open current, and as many rows as Open's number (or the empty text).
- **Tabs:** each other tab gives `?tab=…`, becomes current, and shows as many rows as its number.
- **Search:** the first Open idea's whole title finds that idea; a nonsense word gives "No ideas match your search."
- **One idea:** the first Open idea opens; its title heading; the comments heading ("No comments" or "N comment(s)"); "Sign in to comment"; no comment box.
- **Changelog:** heading "What shipped in Lumen", at least one release, and its first line opens an idea page.
- **No exact count or order** from the seed, since the Preview's data has changed by hand.

**`tests/preview-visitor.test.ts` pins:**
- the two triggers only (no push or pull_request);
- exactly the three permissions;
- `secrets.` used once, in the step "Read the Preview as a visitor";
- no `${{` inside any `run:` script;
- the 12-minute limit and the Preview-only condition;
- trace and video off, no HAR;
- the header used and never an address parameter or bypass cookie;
- `ci.yml` still reads no secret.

## CI on pull request #19

Head `c79ea24`. I waited as TRIAD.md asks (a check every 2 minutes, 12-minute limit). Everything had finished at the 12-minute check.

| Job | Pull-request run 47598212312 | Push run 47598197069 |
|---|---|---|
| lint | success, 59 s | success, 1 m 17 s |
| typecheck | success, 1 m 2 s | success, 1 m 0 s |
| unit | success, 1 m 17 s (255 tests, 8 of them new) | success, 1 m 0 s |
| db | success, 3 m 45 s | success, 3 m 55 s |
| e2e | success, 10 m 25 s: **47 passed, 1 skipped** (8.6 m) | success, 9 m 24 s: **47 passed, 1 skipped** (8.0 m) |
| Vercel (status) | success | – |
| Vercel Preview Comments | pass | – |

- **e2e count:** before P1a it was 42 passed and 1 skipped (M19). The 5 new tests are `[preview-visitor-local]` board, tabs, search, one idea and changelog, all passed in both runs.
- **The skipped test** is `e2e/screenshots.spec.ts`, as before.
- Links: https://github.com/adriatic/triad-feedbox/actions/runs/47598212312 and https://github.com/adriatic/triad-feedbox/actions/runs/47598197069

**On the Mac, before pushing:**
- `npm run lint`, `npm run typecheck` and `npm test` (255 passed) all passed.
- `npx playwright test --project=preview-visitor-local` gave 5 passed, against local Supabase in Docker.

**Two read-only tries against real data:**
- **The spec against PR #18's Preview, with no secret.** A visitor's GETs, as in P1.
  - All 5 failed with "Preview is behind Vercel's sign-in: the bypass secret is missing or revoked".
  - The status step's extraction gave `board: Error: Preview is behind Vercel's sign-in: …`, which the step turns into exactly that line.
- **The workflow's first step, run locally with my gh sign-in:**
  - PR #18's head (merged): "Skipped: no open pull request…", `run=false`.
  - PR #19's head: "Pull request #19…", `run=true`.
  - A bad commit, or an address that is not `*.vercel.app`: refused with an error.

## What differs from the P1 design, and why

1. **No status when skipped.** P1 said a commit without a pull request would get "a neutral status".
   - GitHub commit statuses have only four states: error, failure, pending and success. There is no neutral.
   - Posting "success" on every `cc-reports` commit and on branches without a pull request would be noise.
   - So a skipped run posts nothing, and its log says why.
2. **The idea page has no "Sign in to vote and post".** P1 section 4 named it, but that heading is on the sign-in page.
   - The idea page shows a link **"Sign in to comment"**, so the check looks for that, and for no comment box.
3. **Vercel's toolbar is allowed.**
   - Vercel adds its toolbar from `vercel.live` to Preview pages (PR #18's bot comment has "liveFeedback").
   - The spec blocks it like every other site, but does not count it as a failure.
   - Any other site still fails the check.
4. **Sign-in is detected by where the page ends up.**
   - Playwright follows Vercel's 302 without calling the route handler, so the spec checks the page's final origin and title.
   - Found when running it against PR #18's Preview. Without this, the failure also listed `vercel.com` and `accounts.google.com` as other sites.
5. **Added: `tests/preview-visitor.test.ts`.** It was not in the design. It keeps the safety points in `unit`, so a later change cannot quietly turn on traces or move the secret.
6. **Error state.** The status is **error**, not failure, when the run is cancelled (a newer Preview of the branch, or the 12-minute limit) or when setup fails. Failure is reserved for a check that failed.

Everything else is as designed: the file names, triggers, permissions, skips, status name, timeouts, header and failure line, and the local proof in `e2e`.

## Steps for Nik

None in this task. The steps below are written for the next task, P1b. **Please do not do them yet.**

**For task P1b: creating the bypass secret in Vercel**

Checked against Vercel's documentation:
- **Deployment Protection** (https://vercel.com/docs/deployment-protection, updated 2026-09-15): "From the dashboard, select the project you want to configure. Open **Settings** in the sidebar and select **Deployment Protection**".
- **Protection Bypass for Automation** (https://vercel.com/docs/deployment-protection/methods-to-bypass-deployment-protection/protection-bypass-automation, updated 2026-09-16):
  - "available on all plans";
  - needs "at least the member role" or "Project Administrator";
  - "You can create multiple bypass secrets per project";
  - each works "on all deployments in a project until the secret is revoked".
- The pages do not name the buttons in that section, and do not say whether the value can be shown again later. You will see that on the screen.

| Step | What to do |
|---|---|
| P1b-1 | In Vercel, open the project `triad-feedbox` (team `nikolaj-ivancics-projects`), then **Settings** in the sidebar, then **Deployment Protection**. Find the section **Protection Bypass for Automation**. If it offers a name or note, use `preview-visitor (GitHub Actions)`. Create the secret. |
| P1b-2 | Use the screen's copy button for the new secret. Do not paste it anywhere. Tell Claude Code "copied". Claude Code then runs one command that pipes the clipboard into `gh secret set VERCEL_AUTOMATION_BYPASS_SECRET`, prints nothing of the value, and empties the clipboard. |

Result: for Nik to write, in P1b.

**What P1b should also know:**
- Vercel says that regenerating or deleting a secret "will invalidate previous deployments", and that you redeploy "if you update the secret".
- For a newly created secret, the pages do not say whether existing Previews accept it at once. The first real run, on a new pull request after the merge, will show it.

## Decisions for Nik

- **P1a-D1, merging #19: your decision.**
  - My recommendation: merge it (a merge task, with `--match-head-commit c79ea244b18795db27498b0a00fd06b86f7c9a4a`). The workflow can only ever run from `main`.
  - It is safe before the secret exists: it is not a required check, and it ignores commits without an open pull request.
  - Until P1b, a new pull request's status would read "Preview is behind Vercel's sign-in: the bypass secret is missing or revoked", which is true and blocks nothing.
- **P1a-D2, the order of merge and secret: your decision.**
  - (a) Merge #19 first, then P1b (secret, then a small pull request to see the check run).
  - (b) P1b first, then the merge.
  - My recommendation: (b). The first pull request after the merge then shows a green "Preview visitor check" at once, rather than a red one. Either order is safe.
- **P1a-D3, if the first pull request after merge and secret shows no run: your decision when it happens.** My recommendation: as you decided in P1-D1, go to fallback (b), a small task to add a `pull_request` trigger that waits for the "Vercel" status.
