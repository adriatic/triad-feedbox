# Task M14: merge MW1 (pull request #13)

Date: 2026-12-03 (Pacific), merged at 2026-12-04 02:44:52 UTC (6:44 PM Pacific). Repository adriatic/triad-feedbox.

## In short

- **Pull request:** https://github.com/adriatic/triad-feedbox/pull/13, squash-merged. **Merge commit:** `71ce6c5e907c836b67424e6c11570d7764d26ebe`, whose parent is `7fb11aa` (tag `lu1`).
- **Tag:** `mw1` (annotated, object `ae9737fed45dbade07a6aa7ad0163969e6108d9d`) points to the merge commit and is pushed.
- **Same files:** the files at the merge commit are byte-for-byte those at the approved head `b526f94`. Both have the same git tree, `ba7069ac551d64311ca4ecf518b5c0ebc001ab22`, and `git diff b526f94 71ce6c5` is empty.
- **Branches:** `mw1b-live-members` is deleted on GitHub. Locally, `mw1-check` and `mw1b-live-members` are deleted; `main` and `cc-reports` are left.
- **Production:** deployed. The board answers, the scripts carry the MW1c change, and the change-marker route still refuses a visitor in plain words.
  - A visitor's board HTML cannot show the vote forms. The Production board has 0 ideas, and a visitor's vote button is a sign-in link, not a form. See step 6.
- **triad-ready.sh:** all 19 checks passed, on branch `main`.
- **Not run or changed:** no database change, nothing run on feedbox-prod or any hosted database, no file in the repository changed, and the Obsidian manual not touched.

## Step 1: before the merge

| Check | Expected | Found |
|---|---|---|
| `origin/mw1b-live-members` | `b526f94d878e277f443812233c2b57897994d28a` | `b526f94d878e277f443812233c2b57897994d28a` ✔ |
| `origin/main` | tag `lu1` (7fb11aa) | `7fb11aadc70e617e6a460419542b5871e56010af` = `lu1` ✔ |
| Pull request #13 | open, head as approved | OPEN, head `b526f94…`, MERGEABLE ✔ |

## Step 2: the approval line

I added this as the first line of #13's description; the rest of the description is unchanged:

> Approved by Nik on 2026-12-03 at 6:41 PM (recorded in the TRIAD tracker). No database change; nothing run on feedbox-prod.

## Step 3: the checks (all green before the merge)

| Check | Run 47236570216 (push of b526f94) | Run 47238382085 (pull request) |
|---|---|---|
| lint | pass (20 s) | pass (4 m 27 s) |
| typecheck | pass (28 s) | pass (33 s) |
| unit | pass (48 s) | pass (1 m 58 s) |
| db | pass (3 m 11 s) | pass (5 m 43 s) |
| e2e | pass (10 m 15 s) | pass (10 m 28 s) |
| Vercel | pass: Deployment has completed | (same deployment) |

After the merge, CI run 47253973357 on `main` (commit 71ce6c5) passed lint, typecheck, unit, db and e2e. Vercel's status on 71ce6c5 is success.

## Step 4: the merge, branch and tag

- Command: `gh pr merge 13 --squash --match-head-commit b526f94d878e277f443812233c2b57897994d28a`.
  - The merge was tied to the approved head, so nothing pushed after the approval could have been merged.
  - Result: MERGED at 2026-12-04T02:44:52Z.
  - Merge commit: `71ce6c5e907c836b67424e6c11570d7764d26ebe`, "MW1c: fix the three silent losses (vote before start, vote and message with no answer) (#13)".
- **Same files as approved:** the tree of `b526f94` and the tree of `71ce6c5` are both `ba7069ac551d64311ca4ecf518b5c0ebc001ab22`, and `git diff --stat b526f94 71ce6c5` prints nothing.
- **`mw1b-live-members` on GitHub:** deleted. GitHub now answers "Branch not found".
- **Tag `mw1`:** annotated, pushed. `git ls-remote` shows `refs/tags/mw1` = `ae9737f…`, which points to `71ce6c5e907c836b67424e6c11570d7764d26ebe`.

## Step 5: the local folder

- **Folder state:** on `main` at `71ce6c5e907c836b67424e6c11570d7764d26ebe` after `git pull --ff-only`. The working tree is clean.
- **Deleted (MW1c-D3):** `mw1-check` (was 64226b4) and `mw1b-live-members` (was b526f94).
- **Local branches left:** `cc-reports` and `main`.

## Step 6: Production

| Check | Status |
|---|---|
| Production deployment of main | **Succeeded.** Vercel's status on 71ce6c5 is "success: Deployment has completed" (https://vercel.com/nikolaj-ivancics-projects/triad-feedbox/9myAYd2e12cD8amFcmbVE8SisXgw). CI on main is also green. |
| https://triad-feedbox-delta.vercel.app answers with the board page | **Yes.** It answers HTTP 200, text/html, with the title "Feedbox" and the board's heading "What should Feedbox do next?". It also shows the tabs (Open 0, Planned 0, Building 0, Shipped 0), the search box, the sort menu, "No Open ideas yet." and the footer link "Contact the owner". |
| Vote buttons inside forms, as far as a visitor's page shows them | **The HTML cannot show them, for two reasons.** First, the Production board has **0 ideas**, so the page has no vote buttons at all. Second, even with ideas, a visitor's vote button is a link to sign-in. The form is only drawn for a signed-in person, before and after MW1c. **The scripts the page loads carry the MW1c change:** chunk `0go8ptqab8ozm.js` contains the words "Your vote has not reached Feedbox yet", the form's class `vote-wrap`, the value `take-back` and the anchor `idea-`; chunk `1tmjydgkme7d3.js` contains "has not been sent yet" (the Contact form's new words). |
| `/api/changes` without signing in is refused in plain words | **Yes.** It answers HTTP 401, application/json: `{"error":"Only an owner of this board can ask for its changes. Sign in as an owner first."}` |

All four were plain GET requests to the public address, as a visitor, with no key and no sign-in.

## Step 7: triad-ready.sh

The first run, a few minutes after the merge, failed one check, "CI on main", because CI on 71ce6c5 was still running. I waited for that run (47253973357) to pass, then ran the script again:

```
PASS macOS version: macOS 27.2.1 (build 26B131). Information only.
PASS Claude desktop app: running (this check cannot see whether its link to Claude.ai works).
PASS Chrome: running.
PASS Claude Code: installed, version 2.1.333.
PASS Node.js: v24.15.0, the major version 24 that the project's .nvmrc asks for.
PASS Project folder: /Users/nikolajivancic/Work/triad-feedbox is a clone of adriatic/triad-feedbox, on branch main.
PASS Git working tree: clean; last commit 71ce6c5 MW1c: fix the three silent losses (vote before start, vote and message with no answer) (#13). Information only.
PASS Reports folder: /Users/nikolajivancic/CC reports and tasks exists and has write permission (nothing was written); it holds feedbox-inputs and 160 summary-task reports.
PASS Obsidian vault: /Users/nikolajivancic/Obsidian/pact-web and its TRIAD folder (with TRIAD setup.md) exist.
PASS Docker: running (Docker 29.5.2). The local database itself is not looked at.
PASS GitHub sign-in: the stored GitHub sign-in is account adriatic, and it can read adriatic/triad-feedbox.
PASS git over SSH: the project folder can read branch main from GitHub over SSH (Claude Code pushes over SSH; a push was not tried).
PASS Reports branch: cc-reports exists on GitHub (latest commit 5394fcb).
PASS Required checks: branch main requires lint typecheck unit db e2e Vercel before a merge.
PASS CI on main: the latest CI run passed (commit 71ce6c5, 2026-12-04T02:44:55Z).
PASS Vercel Production: https://triad-feedbox-delta.vercel.app answers HTTP 200 and the page contains the word Feedbox.
PASS Vercel build of main: Vercel's status on the latest commit of main is success.
PASS Supabase feedbox-preview: the address of project qrbeiveyomidfafivuta answers HTTP 401 and asks for a key, as expected (no key is sent; the database itself is not looked at).
PASS Supabase feedbox-prod: the address of project imlitxtkpvrcmijgdsrw answers HTTP 401 and asks for a key, as expected (no key is sent; the database itself is not looked at).
READY: all 19 checks passed.
```

The Project folder line says **branch main**.

## Steps for Nik

None are needed.

## Decisions for Nik

- **M14-D1. Seeing the vote forms on Production.** A visitor's page cannot show them (see step 6), so the evidence that Production has MW1c is the deployed scripts, plus the tests on the same files. Your decision whether that is enough. I recommend **yes, it is enough**. A visible check would need a signed-in person and an idea on the Production board, which means writing to Production's data. You skipped the similar hand steps for the Preview (MW1c-D4).
