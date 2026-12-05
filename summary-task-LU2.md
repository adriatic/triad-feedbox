# Task LU2: the live-updates race in the test and the "first answer" gap in the app

Date: 2026-12-04 (Pacific). Repository adriatic/triad-feedbox, branch `lu2-live-race`, commit `1cd5bb4f57e88a728c44999b2eb95d1b88db6de4` (from `main` at `d75b06e`, tag `cm1b`).

## In short

- **Pull request:** https://github.com/adriatic/triad-feedbox/pull/17, open, not merged.
- **The app:** live updates now start from the marker the page was drawn with. Before, they started from the page's first answer. A change made after the page was drawn and before its first answer now shows at that first answer.
- **The test:** `e2e/live.spec.ts` now waits for the marker answer of the page it just opened. An answer to the page before it no longer counts.
- **New tests:**
  - A new e2e test reproduces the gap. It fails without the app change (the count stays at 41 for 10 seconds) and passes with it.
  - Four new unit tests cover the drawn marker; two of them fail without the change.
- **Repeats:** `e2e/live.spec.ts` ran 20 times as separate runs, and all 20 passed all 7 tests: 140 passed, 0 failed, 0 flaky.
- **Local results:** lint, typecheck, unit (247 tests) and the full e2e suite (42 passed, 1 skipped) all pass.
- **CI:** run 47467667777 on the push passed every job on attempt 1. Vercel's Preview build succeeded.
- **triad-ready.sh:** all 19 checks passed. The folder is back on `main` and clean.
- **Not run or changed:** no database change. Nothing was run against a hosted database or a Preview. No other file was changed.

## 1. The app change

**How it works:**
- The server reads the board's change marker when it draws an owner's page, before anything else the page shows.
- The page hands that marker to `LiveUpdates`.
- The poller compares the first answer of `GET /api/changes` with it, so a change made in between triggers `router.refresh()` at once.
- Every answer after that works as before (task LU1). Asks every 5 seconds while visible, nothing while hidden, at once when shown, quiet failures, the paused line after 3 failures in a row.

| File | Lines | What changed |
|---|---|---|
| `lib/live/data.ts` | 61-78 | New `drawnMarker(boardId)`: the marker, read once per request (React `cache`), or `null` when it cannot be read. The page is still drawn in that case. |
| `app/layout.tsx` | 31-35, 41 | For owners, reads the drawn marker before `countUnread`, and passes it to the header. |
| `app/page.tsx` | 38-39 | For owners, reads the drawn marker before `getIdeas` and the search. |
| `app/messages/page.tsx` | 18-19 | Reads the drawn marker before `getInbox`. |
| `components/Header.tsx` | 27-40, 93 | New prop `liveMarker`, passed on as `<LiveUpdates drawnMarker={liveMarker} />`. |
| `components/LiveUpdates.tsx` | 26-53 | Takes `drawnMarker` and keeps the value from when it was mounted (`useState`). It passes that value to the poller. |
| `lib/live/poller.ts` | 14-19, 39-40, 72 | New option `drawnMarker`. The last marker starts from it, instead of `null`. |

Excerpts:

```ts
// lib/live/poller.ts:72
let last: string | null = options.drawnMarker ?? null;
```

```ts
// lib/live/data.ts:71-78
export const drawnMarker = cache(async (boardId: string): Promise<string | null> => {
  try {
    return await boardChangeMarker(boardId);
  } catch (e) {
    console.error(`Feedbox: ${e instanceof Error ? e.message : String(e)}`);
    return null;
  }
});
```

```ts
// app/layout.tsx:31-35
const owner = board !== null && viewer.role === "owner";
// Task LU2: an owner's live updates start from the marker read before
// anything the page shows (the page reads it first too; once per request).
const marker = owner ? await drawnMarker(board.id) : null;
```

```ts
// app/page.tsx:38-40
// Task LU2: an owner's page is never older than the marker its live updates start from.
if (includeHidden) await drawnMarker(board.id);
const [ideas, matchIds] = await Promise.all([getIdeas(board.id), ...
```

**Why the marker is read first:**
- The layout and the page are drawn at the same time. Both wait for the same cached marker before their own reads, so nothing the page shows is older than the marker.
- A change between the marker read and the page reads can only make the page newer than the marker. That costs one extra refresh and never loses a change.

**`docs/ARCHITECTURE.md`:**
- Section 3.12, point 4 (the timing) describes the drawn marker.
- Point 6 (cost) says that every page drawn for an owner also reads the marker once. The layout cannot tell which page it draws, so this includes owner pages without live updates. See decision LU2-D2.
- Point 7 (guarded by) names the new tests.
- New line "Changed in task LU2" under "Built in task LU1", and the line-number note at the top names LU2.

## 2. The test change

**`e2e/live.spec.ts:53-80`:** `openAndWaitForMarker(page, open)` replaces `firstMarker`, which any `/api/changes` answer satisfied, including one from the page before `goto`.
- It tags each `/api/changes` request with the number of main-frame navigations seen when the request was sent.
- It counts only answers to requests sent after the first navigation of `open()`.

```ts
const answered = page.waitForResponse((r) => isChanges(r.request()) && r.ok() && (sentAfter.get(r.request()) ?? 0) > 0);
await open();
await answered;
```

**Where it is used:**
- Line 133: the owner's sign-in in the board test.
- Lines 182-183: the board and Messages tabs.
- Line 209: the hidden-tab test, the one that failed in CI before.
- Line 280: the failures test.

**New test, `e2e/live.spec.ts:237`:** "a change made after the page is drawn and before its first answer shows at that answer (task LU2)".
1. The owner leaves the board for `/changelog`, which does not ask for the marker.
2. The test holds every `/api/changes` request with `context.route`.
3. The owner opens `/`. The page is drawn and sends its first request, which is held.
4. The test reads the vote count of "Tag notes by colour".
5. The member votes, and the owner's count is checked to still be the old one.
6. The request is released, so its answer already holds the vote.
7. The owner's count must show +1 within 10 seconds.

**Before and after:**

| Run | Result |
|---|---|
| Without the app change (app files set aside with `git stash`, new test only) | **Failed.** `Expected: "42"`, `Received: "41"`, 24 times over the 10-second timeout, at `e2e/live.spec.ts:272`. |
| With the app change | **Passed** (0.7 s). |

**Unit tests, `lib/live/poller.test.ts`:** four new tests.
- With a drawn marker, a first answer that differs refreshes at once.
- A first answer that is the same does not refresh.
- Opened hidden: the first answer when shown is compared with the drawn marker.
- No drawn marker: the first answer is only remembered, as in LU1.

With the poller of `main`, the first and third fail ("2 failed | 14 passed"). With the change, all 16 pass.

## 3. The race is gone: 20 runs

**How the runs were done:**
- One local build of the branch, started the way `playwright.config.ts` does: local Supabase in Docker, board `lumen`.
- `npx playwright test e2e/live.spec.ts` ran 20 times, each as its own run, so each run has new test people and a new idea title.

| Runs | Result per run | Total |
|---|---|---|
| 1-20 | 7 passed (1.2 m each) | 140 passed, 0 failed, 0 flaky, 0 retries (`retries: 0`) |

The full suite ran once before the 20 runs and passed: 42 passed, 1 skipped (`e2e/screenshots.spec.ts`, which runs only when asked for), 7.4 m.

## 4. Local checks, push, CI and Vercel

**Local checks:**

| Check | Result |
|---|---|
| `npm run lint` | pass |
| `npm run typecheck` | pass |
| `npx vitest run` (unit) | 21 files, 247 tests passed |
| `npx playwright test` (e2e) | 42 passed, 1 skipped |

**Push:** `lu2-live-race` was pushed at `1cd5bb4`. Then I waited as TRIAD.md, "Waiting", asks: a check every 2 minutes, with a 12-minute limit. The run finished at the 10-minute check.

**CI run 47467667777** (https://github.com/adriatic/triad-feedbox/actions/runs/47467667777), attempt 1:

| Job | Result | Time |
|---|---|---|
| lint | success | 1 m 0 s |
| typecheck | success | 1 m 12 s |
| unit | success | 1 m 3 s |
| db | success | 3 m 22 s |
| e2e | success (42 passed, 1 skipped, 8.0 m) | 9 m 25 s |

**Vercel:** success, "Deployment has completed" (https://vercel.com/nikolaj-ivancics-projects/triad-feedbox/82gv5RYSWsYkYAK93K9nvjVJRY5j). I did not open the Preview.

**Pull request:** https://github.com/adriatic/triad-feedbox/pull/17, from `lu2-live-race` to `main`.
- Opened after CI and Vercel were green. Not merged.
- Its own CI run, 47468714231, had started when this report was written. The merge task should check it.

## 5. triad-ready.sh

I ran it on the branch, before switching back:

```
PASS macOS version: macOS 27.2.1 (build 26B131). Information only.
PASS Claude desktop app: running (this check cannot see whether its link to Claude.ai works).
PASS Chrome: running.
PASS Claude Code: installed, version 2.1.333.
PASS Node.js: v24.15.0, the major version 24 that the project's .nvmrc asks for.
PASS Project folder: /Users/nikolajivancic/Work/triad-feedbox is a clone of adriatic/triad-feedbox, on branch lu2-live-race.
PASS Git working tree: clean; last commit 1cd5bb4 LU2: live updates start from the marker the page was drawn with; the e2e waits for its own page's answer. Information only.
PASS Reports folder: /Users/nikolajivancic/CC reports and tasks exists and has write permission (nothing was written); it holds feedbox-inputs and 170 summary-task reports.
PASS Obsidian vault: /Users/nikolajivancic/Obsidian/pact-web and its TRIAD folder (with TRIAD setup.md) exist.
PASS Docker: running (Docker 29.5.2). The local database itself is not looked at.
PASS GitHub sign-in: the stored GitHub sign-in is account adriatic, and it can read adriatic/triad-feedbox.
PASS git over SSH: the project folder can read branch main from GitHub over SSH (Claude Code pushes over SSH; a push was not tried).
PASS Reports branch: cc-reports exists on GitHub (latest commit 1a7d073).
PASS Required checks: branch main requires lint typecheck unit db e2e Vercel before a merge.
PASS CI on main: the latest CI run passed (commit d75b06e, 2026-12-05T00:18:16Z).
PASS Vercel Production: https://triad-feedbox-delta.vercel.app answers HTTP 200 and the page contains the word Feedbox.
PASS Vercel build of main: Vercel's status on the latest commit of main is success.
PASS Supabase feedbox-preview: the address of project qrbeiveyomidfafivuta answers HTTP 401 and asks for a key, as expected (no key is sent; the database itself is not looked at).
PASS Supabase feedbox-prod: the address of project imlitxtkpvrcmijgdsrw answers HTTP 401 and asks for a key, as expected (no key is sent; the database itself is not looked at).
READY: all 19 checks passed.
```

**Afterwards:** `git switch main`. The folder is on `main` at `d75b06e`, up to date with `origin/main`, and the working tree is clean.

## Steps for Nik

None. Nothing is left that only a person can judge: the tests show the change working.

## Decisions for Nik

- **LU2-D1, merging #17: your decision.**
  - My recommendation: give a merge task (M18) for pull request #17 at head `1cd5bb4`, after its pull-request CI run 47468714231 is green.
- **LU2-D2, the extra marker read on every page drawn for an owner: your decision.**
  - The layout cannot tell which page it draws, so an owner's idea pages, Changelog and the rest also read the marker once per page, though they have no live updates.
  - Owners are few, and the read is the same one `GET /api/changes` makes every 5 seconds.
  - My recommendation: keep it as it is. If owner pages ever feel slow, a later task can have `proxy.ts` pass the path to the layout, so only `/` and `/messages` read it.
