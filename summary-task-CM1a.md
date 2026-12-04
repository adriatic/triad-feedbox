# Task CM1a: pointers to moved sections, the report and branch rules, and the sign-in race in the e2e helper

Date: 2026-12-03 (Pacific). Repository adriatic/triad-feedbox, branch `cm1a-follow-up` from `main` (tag `cm1`, 4786f8a).

## In short

- **Pointers (CM1-D2).** Every file that named a CLAUDE.md section that moved to `docs/dashboard-settings.md`, or was dropped, now points to its new place: 16 lines in 5 files. That includes the error text a person sees when a setting is missing, which a unit test now checks. CLAUDE.md's temporary list of moved sections, added in CM1, is removed.
- **Rules (CM1-D3).** Two CLAUDE.md rules now say what the tasks ask: the report form, and branch and tag names.
- **Sign-in race (CM1-D4).** `e2e/helpers.ts` `signIn` now waits after Continue until the page has left /welcome and the header shows the name.
  - **Repeat runs:** 20 local rounds of the tests that name new people passed. That is 340 test runs and 220 people named, with **0 failures**.
- **Changed files:** 8 files, 30 lines added and 23 removed. No database change.
- **Commit:** `bb668ce15a18f9807935d93cb8ae98713b87187a`.
- **Local checks:** lint, typecheck, unit (243 tests in 21 files) and e2e (41 passed, 1 skipped) pass.
- **CI:** green on both runs, on the first try, with no rerun. Vercel: success.
- **Pull request:** https://github.com/adriatic/triad-feedbox/pull/15 (open, **not merged**).
- **triad-ready.sh:** all 19 checks passed. The local folder is back on `main`.

## 1. Pointers changed (CM1-D2)

**How I searched:** `git grep -n "CLAUDE.md"` over the whole repository, excluding CLAUDE.md itself. I also searched for the names of every section that moved or was dropped:
- "App settings on Vercel", "Vercel", "Sign-in by email", "Resend", "URL Configuration";
- "Local Supabase … against these settings", "Chosen at project creation";
- "Dashboard settings", "Commands", "Layout".

Each change kept its line number, so each line is the same before and after.

| File:line | Old | New |
|---|---|---|
| `lib/supabase/env.ts:1` (comment) | `CLAUDE.md "App settings on Vercel"` | `docs/dashboard-settings.md, "App settings on Vercel"` |
| `lib/supabase/env.ts:11` (**the error a person sees**) | `… build again; see "App settings on Vercel" in CLAUDE.md.` | `… build again; see "App settings on Vercel" in docs/dashboard-settings.md.` |
| `lib/supabase/env.test.ts:20-21` (test) | checked only `Missing environment variable <NAME>.` | also checks `see "App settings on Vercel" in docs/dashboard-settings.md.`, for each of the three settings |
| `README.md:87` | `… in the section "Dashboard settings" of [CLAUDE.md](CLAUDE.md).` | `… in [docs/dashboard-settings.md](docs/dashboard-settings.md) (the rule is in the section "Dashboard settings" of [CLAUDE.md](CLAUDE.md)).` |
| `docs/ARCHITECTURE.md:56` | `(CLAUDE.md, Layout)` | `` (`eslint.config.mjs`, `no-restricted-imports`) `` |
| `docs/ARCHITECTURE.md:105` | `(CLAUDE.md, "Sign-in by email")` | `(docs/dashboard-settings.md, "Sign-in by email")` |
| `docs/ARCHITECTURE.md:119` | `Source: CLAUDE.md, "Vercel".` | `Source: docs/dashboard-settings.md, "Vercel".` |
| `docs/ARCHITECTURE.md:136` | `(CLAUDE.md, Commands)` | `` (`package.json`, `README.md`) `` |
| `docs/ARCHITECTURE.md:141` | `(CLAUDE.md, "Local Supabase against these settings")` | ``(docs/dashboard-settings.md, "Local Supabase (`supabase/config.toml`) against these settings")``, the heading's exact name |
| `docs/ARCHITECTURE.md:409` | `(CLAUDE.md, "App settings on Vercel")` | `(docs/dashboard-settings.md, "App settings on Vercel")` |
| `docs/ARCHITECTURE.md:412` | `(CLAUDE.md, Resend)` | `(docs/dashboard-settings.md, "Resend")` |
| `docs/ARCHITECTURE.md:453` | `CLAUDE.md, section "Dashboard settings". It is the source of truth, …` | `docs/dashboard-settings.md (the rule: CLAUDE.md, "Dashboard settings"). It is the source of truth, …` |
| `docs/ARCHITECTURE.md:457` | `(CLAUDE.md, "App settings on Vercel")` | `(docs/dashboard-settings.md, "App settings on Vercel")` |
| `docs/ARCHITECTURE.md:458` | `(CLAUDE.md, "Local Supabase against these settings")` | ``(docs/dashboard-settings.md, "Local Supabase (`supabase/config.toml`) against these settings")`` |
| `supabase/config.toml:118-119` (comment) | `see CLAUDE.md` / `"Dashboard settings")` | `see` / `docs/dashboard-settings.md)` |
| `supabase/config.toml:245` (comment) | `(CLAUDE.md "Dashboard settings")` | `(docs/dashboard-settings.md)` |
| `scripts/triad-ready.sh:252` (comment) | `(extra: from CLAUDE.md, the ruleset since M5)` | `(extra: from CLAUDE.md, "Branches"; the ruleset since M5)`. CLAUDE.md was right, but it no longer has the history, so the comment now names the section |
| `CLAUDE.md` (the paragraph under "Dashboard settings") | "Other files still name sections that moved there in task CM1: … ("Commands" and "Layout" were dropped: …)" | removed: no file names a moved section any more |

**Checked and left alone,** because each still points to a CLAUDE.md section that is there:
- `.gitignore:16` ("rule 3", of the "Three rules")
- `README.md:64` ("SQL is code")
- `docs/ARCHITECTURE.md:12` (the ARCHITECTURE rule), `:94` ("SQL is code"), `:99` ("Sign-in emails"), `:123` ("Branches, pull requests and merging"), `:128` (item 2 of the branch rules), `:130` ("Reports"), `:287` ("Sign-in emails"), `:428` ("Three rules" 1 and 3), `:435` ("Sign-in emails"), `:442` ("Three rules" 2), `:459` ("SQL is code")
- `docs/dashboard-settings.md:3, 5, 40, 80`
- `scripts/triad-ready.sh:20` and `:104` (CLAUDE.md as a whole, and the gh sign-in rule)

A repeat search after the changes finds no mention of "Layout", "Commands", or a moved section name followed by CLAUDE.md.

## 2. The two rules (CM1-D3), before and after

**a. Reports** (CLAUDE.md, "Reports")

Before:
> - Order: decisions Nik must make, then Steps for Nik (complete, numbered), then results, links, check names and commit hashes.
> - Before sending, search the report for unfilled placeholders or missing items and fix them.

After:
> - Form: first the results, links, check names and commit hashes. Then "Steps for Nik", only for what only a person can judge: each step with its code (`<task>-1`, `<task>-2`, …) and a Result line; at most two windows and five steps; never watching windows for changes or searching dense pages. Say plainly when none are needed. Then "Decisions for Nik", in their own section at the end, each saying plainly "your decision" with a recommendation.
> - Before pushing, search the report for unfilled placeholders or missing items and fix them; push it once. The closing message in the terminal gives the `cc-reports` commit hash.

**b. Branches and tags** (CLAUDE.md, "Branches, pull requests and merging", items 1 and 4)

Before:
> 1. Each task works on its own branch from `main`, named `f<n>-<topic>` (for example `f2-core`), and opens exactly ONE pull request into `main`.
>
> 4. … confirm that the Production deployment of `main` succeeds, tag the merge commit `f<n>`, and report.

After:
> 1. Each task works on its own branch from `main`, named after the task in lowercase with a short topic (for example `cm1-claude-md`, `mw1b-live-members`), and opens exactly ONE pull request into `main`.
>
> 4. … confirm that the Production deployment of `main` succeeds, tag the merge commit with the task's code in lowercase (for example `lu1`, `mw1`, `cm1`), and report.

CLAUDE.md is now 81 lines and 1,800 words; it was 83 lines and 1,753 words. The report rule is longer, and the temporary paragraph is gone.

## 3. The sign-in helper (CM1-D4)

`e2e/helpers.ts`, function `signIn`, after the Continue click on /welcome (new lines 58-64):

```ts
    await page.getByRole("button", { name: "Continue" }).click();
    // Task CM1a: wait until the name is saved and the page has left /welcome.
    // The header already reads "Signed in" on /welcome, so the check below
    // alone let a test go on (and cut the save short) before the name was stored.
    await expect(page).not.toHaveURL(/\/welcome(\?|$)/);
    // (An owner's header reads "Signed in as owner" instead of the name.)
    const named = displayName.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
    await expect(viewerState(page)).toHaveText(new RegExp(`^Signed in as (${named}|owner)$`));
  }
  await expect(viewerState(page)).not.toHaveText("Viewing as visitor");
```

- **Before:** the only check after Continue was the last line. It passes on /welcome too, because the header there already reads "Signed in". So a test could go on before the name was saved. That is the CI failure of M2 in CM1: the test's next page load cancelled the save, and the person was sent back to "Welcome to Lumen".
- **After:** the helper returns only once the page has left /welcome, which happens after the name is saved, and the header names the person.
- **Owners:** an owner's header reads "Signed in as owner" instead of the name, so the check accepts both.

**Repeat runs, locally.** I built the app once and ran it with the local Supabase settings. Then I ran this selection 20 times, each round a fresh Playwright run with new test people:
- `e2e/messages.spec.ts`, `e2e/owner.spec.ts` and `e2e/screens.spec.ts`;
- from `e2e/members-live.spec.ts`, test M2: the one that failed in CI.

Each round names **11 new people** on "Welcome to Lumen":
- messages: 2; owner: 2; screens: 3;
- members-live: 2 set up for the file, and M2's 2 senders.

Several of these sign-ins close their browser window right after `signIn` returns. Those are where the race would show.

| Rounds | Test runs | Passed | Failed | People named |
|---|---|---|---|---|
| 20 | 340 (17 per round) | **340** | **0** | 220 |

Every round passed its 17 tests, in 22.0 to 23.3 s.

**Not repeated:** `e2e/auth.spec.ts`. Three of its tests send real sign-in emails, and the local limit of 60 emails an hour would refuse them over 20 rounds. It ran in the full local e2e run and in both CI runs.

**The full local e2e run** with the fix: 41 passed, 1 skipped, 0 failed (7.3 min).

I did not reproduce the old failure locally. It showed once in CI (CM1, run 47256458395, attempt 1). The fix removes the gap it came from, and the repeat runs show the new waits hold.

## CI result

| Run | Trigger | lint | typecheck | unit | db | e2e |
|---|---|---|---|---|---|---|
| 47268180806 | push of bb668ce | success | success | success | success | success: 41 passed, 1 skipped (8.1 min) |
| 47269400188 | pull request #15 | success | success | success | success | success: 41 passed, 1 skipped (8.0 min) |

- **Vercel** on bb668ce: success.
- **No rerun.** The skipped test is `e2e/screenshots.spec.ts`, which runs only when asked for.

## Pull request

https://github.com/adriatic/triad-feedbox/pull/15, from `cm1a-follow-up` to `main`, head `bb668ce15a18f9807935d93cb8ae98713b87187a`. Open, **not merged**.

## Step 5: triad-ready.sh (run on cm1a-follow-up at bb668ce)

```
PASS macOS version: macOS 27.2.1 (build 26B131). Information only.
PASS Claude desktop app: running (this check cannot see whether its link to Claude.ai works).
PASS Chrome: running.
PASS Claude Code: installed, version 2.1.333.
PASS Node.js: v24.15.0, the major version 24 that the project's .nvmrc asks for.
PASS Project folder: /Users/nikolajivancic/Work/triad-feedbox is a clone of adriatic/triad-feedbox, on branch cm1a-follow-up.
PASS Git working tree: clean; last commit bb668ce CM1a: pointers to moved sections, the report and branch rules, the sign-in race. Information only.
PASS Reports folder: /Users/nikolajivancic/CC reports and tasks exists and has write permission (nothing was written); it holds feedbox-inputs and 163 summary-task reports.
PASS Obsidian vault: /Users/nikolajivancic/Obsidian/pact-web and its TRIAD folder (with TRIAD setup.md) exist.
PASS Docker: running (Docker 29.5.2). The local database itself is not looked at.
PASS GitHub sign-in: the stored GitHub sign-in is account adriatic, and it can read adriatic/triad-feedbox.
PASS git over SSH: the project folder can read branch main from GitHub over SSH (Claude Code pushes over SSH; a push was not tried).
PASS Reports branch: cc-reports exists on GitHub (latest commit 3af893c).
PASS Required checks: branch main requires lint typecheck unit db e2e Vercel before a merge.
PASS CI on main: the latest CI run passed (commit 4786f8a, 2026-12-04T04:09:15Z).
PASS Vercel Production: https://triad-feedbox-delta.vercel.app answers HTTP 200 and the page contains the word Feedbox.
PASS Vercel build of main: Vercel's status on the latest commit of main is success.
PASS Supabase feedbox-preview: the address of project qrbeiveyomidfafivuta answers HTTP 401 and asks for a key, as expected (no key is sent; the database itself is not looked at).
PASS Supabase feedbox-prod: the address of project imlitxtkpvrcmijgdsrw answers HTTP 401 and asks for a key, as expected (no key is sent; the database itself is not looked at).
READY: all 19 checks passed.
```

Afterwards the local folder was switched back to `main` (4786f8a, clean).

## Steps for Nik

None are needed. Nothing here needs a person's judgement on a hosted page.

## Decisions for Nik

- **CM1a-D1. Merge pull request #15?** Your decision. I recommend **yes**, in a merge task:
  - every check is green on both runs;
  - it changes text, one test assertion and one test helper, with no database change;
  - until it is merged, the error a person sees for a missing setting still points to a CLAUDE.md section that no longer exists.
- **CM1a-D2. The report file name in CLAUDE.md.** Your decision. "Reports" still says `summary-task-<id>-<topic>.md`, but the tasks name the file themselves, for example `summary-task-CM1a.md` and `summary-task-M15-merge.md`. I recommend **changing it to "the file name the task gives (`summary-task-<id>….md`)"** the next time CLAUDE.md is touched; it is too small for a task of its own.
