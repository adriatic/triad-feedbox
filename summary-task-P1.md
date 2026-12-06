# Task P1: a visitor-only check of each pull request's hosted Preview (findings and proposal; nothing changed)

Date: 2026-12-05 (Pacific), 6:08-6:20 PM.

Decided by Nik on 2026-11-18 at 3:30 PM (F5-D2). He chose to start it on 2026-12-05 at 6:08 PM.

The idea is a GitHub Actions job that:
- waits for Vercel's Preview of each pull request;
- reads the board, tabs, search, an idea and the changelog with Playwright, as a visitor;
- writes nothing, and is not a required check.

## In short

- **Workflows today:** one, `.github/workflows/ci.yml`. It runs lint, typecheck, unit, db and e2e on every push and every pull request, all against a local Supabase on the runner. Nothing in it touches a Preview.
- **Previews are protected.** A plain GET of PR #18's Preview answers **302** to `vercel.com/sso-api`, which ends at **"Login – Vercel"**. So a bypass secret **is needed**.
- **Vercel does not create GitHub Deployments for this repository.** The repository has **0 deployments**, so a `deployment_status` trigger would never fire. Vercel does post a commit status named "Vercel", and its documentation describes `repository_dispatch` events with the Preview's exact address.
  - **Proposed trigger:** `repository_dispatch` of type `vercel.deployment.success`.
  - **The catch:** GitHub runs such a workflow only from `main`, so the job can first be seen working on the first pull request after it is merged.
- **Visitor pages need no sign-in.** The board, tabs, search, an idea and the changelog all work signed out. That is what the local e2e test "a visitor reads the board…" (`e2e/screens.spec.ts:20`) already does.
  - The Preview shows the board `lumen`, from the Lumen seed.
  - Its data has been changed by hand on the Preview since 2026-11-13, so the check must not expect exact counts or orders.
- **The secret's path to GitHub:**
  1. You create and copy the secret in Vercel.
  2. One command pipes the clipboard into `gh secret set`, which reads stdin and prints nothing of the value.
  3. The clipboard is then emptied.
  - The secret never enters the chat, a file or a command line.
- **Estimate:** one build task of about half a day of Claude Code time, plus your 5 minutes for the secret. Then one pull request to see it run.
- **Nothing was changed:** no branch, file, setting or secret. I made only read requests: GitHub's API, one plain GET of a Preview, and public documentation pages.

## 1. The workflows now in `.github/workflows`

**Source:** `.github/workflows/ci.yml` on `main` at `a125361`, the only file in the folder.

| | |
|---|---|
| Name | `CI` |
| When | `on: push` (every branch and tag) and `on: pull_request` |
| Permissions | `contents: read` |
| Concurrency | `ci-<workflow>-<event>-<ref>`, cancelling an older run of the same ref |
| Secrets | none (no `secrets.` line; `gh secret list` shows no repository secret) |

| Job | Timeout | What it runs |
|---|---|---|
| lint | 10 min | `npm ci`, `npm run lint` |
| typecheck | 10 min | `npm run typecheck` |
| unit | 10 min | `npm test` (vitest) |
| db | 15 min | `npx supabase db start`, `supabase test db`, `npm run test:checks`, `npm run test:races`: a local database in Docker |
| e2e | 20 min | Playwright Chromium; `npm run e2e:supabase` (local Supabase), then `npm run test:e2e`, which builds the app and runs `e2e/*.spec.ts` against 127.0.0.1:3000; on failure it uploads `playwright-report/` and `test-results/` for 7 days |

**Other settings that matter here** (GitHub API, read only):
- the default branch is `main` and the repository is public;
- the default workflow permission is `read`;
- the one ruleset, `main` (active), requires lint, typecheck, unit, db, e2e and Vercel (M19).

**Where P1 is mentioned in the code:**
- `playwright.config.ts:4-7` says a runner against the hosted Preview is not built (F5-D2).
- `docs/ARCHITECTURE.md:475` and `:479` name it task P1.

## 2. Are the Previews protected?

**The request:** a plain `curl` GET, with no secret, no cookie and no sign-in, of PR #18's Preview. The address comes from the Vercel bot's comment on PR #18, the most recent pull request (merged): `https://triad-feedbox-git-r1-roles-nikolaj-ivancics-projects.vercel.app/`.

| Step | Answer |
|---|---|
| First answer | **HTTP 302**, `server: Vercel`, `location: https://vercel.com/sso-api?url=…triad-feedbox-git-r1-roles…&nonce=…`. It sets a cookie `_vercel_sso_nonce`. |
| After following redirects (2) | **HTTP 200 at `https://vercel.com/login?next=/sso-api…`**. The page title is "Login – Vercel", with "Log in to Vercel", "Continue with GitHub" and "Continue with Email". |
| The app's text "What should … do next?" | not on the page |
| Production, for comparison | `https://triad-feedbox-delta.vercel.app/` answers 200 |

**So the Previews are protected by Vercel Authentication.** This matches:
- `docs/dashboard-settings.md:24`: "Deployment Protection, Vercel Authentication | Standard Protection (Previews need a Vercel sign-in; Production is public)".
- Vercel's documentation (https://vercel.com/docs/deployment-protection): "Standard Protection … Protects all deployments except production domains".

A visitor-only job therefore **needs the bypass secret** (Protection Bypass for Automation). Without it, every page would be Vercel's sign-in page.

## 3. How the job learns the Preview's address and when it is ready

**What Vercel sends this repository today** (GitHub API, read only):

| Signal | Present? | Source |
|---|---|---|
| GitHub Deployments, and so `deployment_status` events | **No.** `GET /repos/adriatic/triad-feedbox/deployments` returns `[]`, and the repository has 0 environments. | GitHub API |
| Commit status, context `Vercel` | **Yes.** Example on PR #18's head `8141fc7`: pending at 18:32:27 UTC, then success "Deployment has completed" at 18:32:41 UTC. Its `target_url` is Vercel's inspector page (`vercel.com/…/4WRaCR4doPk3PeZRiiWKenfUSZRk`), **not the Preview's address**. | `GET /repos/…/commits/8141fc7…/statuses` |
| The Vercel bot's PR comment | **Yes.** It holds `previewUrl: triad-feedbox-git-r1-roles-nikolaj-ivancics-projects.vercel.app`. That is the **branch** address, which always moves to the branch's latest commit. | `GET /repos/…/issues/18/comments` |
| `repository_dispatch` from Vercel | Cannot be seen from outside. GitHub keeps no record of dispatch events unless a workflow on `main` listens for them. | – |

**What the documentation offers:**

- **`deployment_status`** (https://vercel.com/docs/git/vercel-for-github):
  - "By default, Vercel notifies GitHub of deployments using … the `deployment_status` webhook event."
  - It can be turned off with the "`deployment_status` Events" toggle in the project's Git settings.
  - Here no deployment exists, so it is off or not delivered. **A trigger on it would never run.**
- **`repository_dispatch`** (same page, and Vercel's source https://github.com/vercel/repository-dispatch, `packages/repository-dispatch/src/types.ts` and `src/data/*.ts`, commit `bad8e8a` of 2026-10-08):
  - **Event types:** `vercel.deployment.success`, `.error`, `.canceled`, `.ignored`, `.skipped`, `.pending`, `.failed` and `.promoted`. The page also names `.ready`.
  - **Payload (`github.event.client_payload`):** `url` (this deployment's own address), `id`, `alias[]`, `state`, `environment` (`preview` or `production`), `project {name,id}`, and `git {ref, sha, shortSha}`.
  - **The default-branch rule:** "This event will only trigger a workflow run if the workflow file exists on the default branch (e.g. `main`)." GitHub's page says the same (https://docs.github.com/en/actions/writing-workflows/choosing-when-your-workflow-runs/events-that-trigger-workflows, `repository_dispatch`).
  - **Deployment protection:** the Vercel page says such end-to-end tests "need Protection Bypass for Automation to reach the deployment".
- **`status`** (GitHub, same events page):
  - It runs when a commit status changes, also from `main`.
  - It would see "Vercel: success", but not the Preview's address. The job would have to build the branch address, and that address may already point to a newer commit.

**Ready:** a `vercel.deployment.success` event is sent when the deployment is ready, so no waiting loop is needed. `client_payload.url` is the address of **that commit's** deployment, not of the branch, so the check reads exactly the commit it reports on.

**What a pull request will see:**
- A `repository_dispatch` run is not linked to a pull request by itself.
- The job therefore posts its own commit status, context **`Preview visitor check`**, on `client_payload.git.sha`, using `GITHUB_TOKEN` with `statuses: write`.
- The status appears in the PR's checks list next to "Vercel".
- It is not added to the ruleset, so it never blocks a merge.

## 4. Pages and checks, as a visitor

**No page needs a signed-in user.** The local test `e2e/screens.spec.ts:20-129`, "a visitor reads the board: tabs, search, sort, an idea and the changelog", does all of it signed out, with "Viewing as visitor" shown.
- `proxy.ts` only refreshes a session and sends a signed-in person without a name to /welcome. A visitor passes straight through.
- A visitor makes no write: there is no vote, comment or sign-in, and reading `/api/changes` for live updates is a GET.

**Which data:**
- The Preview's database is feedbox-preview with the board `lumen` (`docs/dashboard-settings.md:15`, `FEEDBOX_BOARD_SLUG = lumen`).
- It was filled by `supabase/seed.sql`, the Lumen seed, on 2026-11-13 (`supabase/checks/preview-seed.sql`: 10 ideas, 2 published changelog entries).
- Since then Nik has run owner, merge-and-undo and messages scripts on it (`supabase/preview/`, `supabase/apply/preview-*.sql`), and people have voted and commented there.
- **So exact counts and orders from the seed cannot be relied on.** The check uses only what any normal state shows.

| Page | Check (read only) |
|---|---|
| `/` (board) | answers 200; heading "What should Lumen do next?"; "Viewing as visitor"; navigation "Ideas by status" with Open, Planned, Building, Shipped, each with a number; Open current; at least one idea row, or the empty-tab text |
| Tabs | clicking each tab gives `?tab=<name>`, marks it current, and shows as many rows as its number (or the empty text when 0) |
| Search | type a word taken from the first visible title into "Search ideas"; the address gets `?q=…` and that idea is among the results; a nonsense word gives "No ideas match your search." |
| One idea | open the first row's link; the idea page has a level-1 heading equal to that title, its comments heading, and "Sign in to vote and post" |
| `/changelog` | heading "What shipped in Lumen"; at least one entry; its first item links to an idea page that opens |
| Everywhere | no Vercel sign-in page; no error page; no console error; the browser makes no request to any other site than the Preview |

## 5. Getting the secret to GitHub without the chat or a file

**Vercel side** (https://vercel.com/docs/deployment-protection/methods-to-bypass-deployment-protection/protection-bypass-automation):
- **Who can create it:** "Team members with at least the member role" or a "Project Administrator".
- **Scope:** "You can use each available secret to bypass Deployment Protection on all deployments in a project until the secret is revoked."
- **How it is sent:** "an HTTP header or a query parameter named `x-vercel-protection-bypass`"; the header is recommended.
- **Environment variable:** "Vercel automatically sets one secret as the `VERCEL_AUTOMATION_BYPASS_SECRET` system environment variable in your deployments." Changing or deleting it "will invalidate previous deployments".
- **Not stated:** the page gives no exact menu path or button names, and does not say whether the value can be shown again later. You will see the screen.

**GitHub side:**
- `gh secret set NAME` reads the value from standard input when `--body` is not given. The gh manual (https://cli.github.com/manual/gh_secret_set) says of `-b, --body`: "reads from standard input if not specified".
- GitHub's secrets page (https://docs.github.com/en/actions/security-for-github-actions/security-guides/using-secrets-in-github-actions):
  - The screen: Settings → "Secrets and variables" → Actions → "New repository secret".
  - "Avoid passing secrets between processes from the command line".
  - Secrets are not passed to runs triggered from forks or by Dependabot.

**Proposed steps** (in the build task):

1. **Nik, in Vercel:** project `triad-feedbox` → Settings → Deployment Protection → Protection Bypass for Automation → create a secret, then use its copy button. Do not paste it anywhere.
2. **Claude Code, at once,** in one command that prints nothing of the value:
   `pbpaste | env -u GH_TOKEN ~/gh-cli secret set VERCEL_AUTOMATION_BYPASS_SECRET --repo adriatic/triad-feedbox && pbcopy < /dev/null`
   - The value goes from the clipboard straight to gh's standard input, never onto a command line, into a file or into the chat. The clipboard is then emptied.
   - `gh secret list` then shows the name and date only.
3. **Claude Code** checks that the bypass works with one request whose answer is only a status code: a HEAD of a Preview with the header, read from the secret in a workflow run, not on the Mac. That is the first run of the job. The secret is never on the Mac except for the moment it passes through the clipboard.

If you prefer, step 2 can be done by you on GitHub's screen instead (Settings → Secrets and variables → Actions → New repository secret, name `VERCEL_AUTOMATION_BYPASS_SECRET`, paste, Add secret). That is equally safe. Decision P1-D2.

## Proposed design

**Files (all new, except the two docs):**

| File | What |
|---|---|
| `.github/workflows/preview-visitor.yml` | the job |
| `e2e-preview/visitor.spec.ts` | the checks of section 4. It is in its own folder, so the normal `npm run test:e2e` (testDir `e2e`) does not pick it up. |
| `playwright.preview.config.ts` | baseURL from `PREVIEW_URL`; no webServer, no globalSetup, no local Supabase; `trace: "off"`, `video: "off"`, screenshots only on failure; timezone Pacific; one worker; retries 1 |
| `docs/ARCHITECTURE.md`, `docs/dashboard-settings.md` | the check and the bypass secret (where it lives, who made it and when), the way the other settings are listed |

**The workflow:**

```yaml
on:
  repository_dispatch:
    types: [vercel.deployment.success]
  workflow_dispatch:            # by hand, for a given Preview address and commit
    inputs: { url: …, sha: … }
permissions: { contents: read, statuses: write, pull-requests: read }
concurrency: { group: preview-visitor-${{ github.event.client_payload.git.ref || inputs.sha }}, cancel-in-progress: true }
jobs:
  visitor:
    timeout-minutes: 12
    if: github.event_name == 'workflow_dispatch' || github.event.client_payload.environment == 'preview'
```

**Steps:**
1. **Only pull requests:** ask GitHub which open pull request has this commit as its head (`GET /repos/…/commits/{sha}/pulls`).
   - If there is none, the run ends at once as "skipped: no open pull request". That covers a branch without a PR and every `cc-reports` push, whose Vercel builds fail anyway.
   - If the PR comes from a fork, the run also ends ("not run for forks"), because the job holds a secret.
2. Post the status `Preview visitor check: pending` on the commit.
3. Check out **that commit**, so a PR that changes a page can change the check with it. `npm ci`, then Playwright Chromium.
4. Run `npx playwright test -c playwright.preview.config.ts` with `PREVIEW_URL` from `client_payload.url` and the secret in the environment.
   - The spec adds the header `x-vercel-protection-bypass` only to requests whose host is the Preview's host, through `page.route`. The secret never goes to another site.
   - It is never put in an address, so it cannot show in a log, a screenshot or a report.
   - **No trace or HAR**, because Playwright traces record request headers.
5. Post the status `success` or `failure` with a one-line description, linking to the run.

**Timeouts:**
- the job: 12 minutes;
- each navigation: 30 s, so a cold Preview is allowed for;
- each assertion: 10 s.

**How a failure reads** (the status description and the first line of the log):
- `Preview is behind Vercel's sign-in: the bypass secret is missing or revoked` (the page is "Login – Vercel");
- `Board did not load: <check that failed>` and the like, one per page: Playwright's own message, plus a screenshot uploaded as an artifact for 7 days;
- `No pull request for <sha>: skipped`, a neutral status, not a failure.

It is not in the ruleset, so a failure is visible on the PR but never blocks a merge.

**Before the first real run:**
- The workflow can only start from `main` (section 3), so the first PR after the merge is its first real test.
- To lower that risk, the build task also runs `e2e-preview/visitor.spec.ts` in the existing e2e job against the local app, which has the same Lumen seed. That proves the spec itself before the merge; only the trigger and the bypass remain to be seen.

**Estimate:**
- Building: one task, about half a day of Claude Code time. That is the workflow (~80 lines), the config (~30), the spec (~150), the docs, and the local run in CI.
- Nik: about 5 minutes for the secret.
- Then the merge, and a small pull request (for example a docs line) to see the status appear.
- If Vercel turns out not to send `repository_dispatch` here, the fallback is decision P1-D1 (b): about two more hours.

## Steps for Nik

None in this task. Creating the secret in Vercel's dashboard is a step only you can do, but it belongs to the build task (section 5, step 1), if you decide to build it.

## Decisions for Nik

- **P1-D1, how the job is started: your decision.**
  - (a) **`repository_dispatch` from Vercel (recommended).**
    - For: Vercel documents it for exactly this, and it gives the exact address of the commit's deployment.
    - Against: it can be seen working only after the merge.
  - (b) A `pull_request` job that waits, at most 12 minutes with a check every 2 minutes, for the "Vercel" status to succeed, then reads the **branch** address (`triad-feedbox-git-<branch>-nikolaj-ivancics-projects.vercel.app`).
    - For: it can be tried on its own pull request before the merge.
    - Against: the branch address can already show a newer commit. Long or unusual branch names are shortened by Vercel in ways that are not documented here.
  - (c) Ask Vercel's REST API for the deployment of a commit. This needs a second secret, a Vercel token, with wider access. Not recommended.
  - My recommendation: (a), with (b) as the fallback if the first PR after the merge shows no run.
- **P1-D2, who puts the secret into GitHub: your decision.**
  - (a) Claude Code, with `pbpaste | gh secret set …` right after you copy it, and the clipboard emptied (recommended: one step for you).
  - (b) You, on GitHub's screen "New repository secret".
  - Both keep the secret out of the chat and out of any file. My recommendation: (a).
- **P1-D3, start the build task: your decision.**
  - My recommendation: yes, as one task P1a following the design above, built on a branch with a pull request, not merged without your word.
