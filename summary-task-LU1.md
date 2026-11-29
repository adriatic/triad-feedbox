# Task LU1: live updates (the owner sees new ideas, votes, comments and messages without a reload)

Claude Code, 2026-11-28. Repository `adriatic/triad-feedbox`, branch `lu1-live-updates`, started from `main` at tag `ct1` (`5b89b6c`, the merge of pull request #11). `main` had not moved past `ct1`.

## Summary

- An owner who has the board or the Messages page open in a visible tab now sees a member's new idea, vote, vote taken back, comment and message within about 5 seconds, without a reload. The count in "Messages (n)" follows as well.
- The page asks the Feedbox server, never Supabase, for a small change marker every 5 seconds. It asks nothing while the tab is hidden, and asks at once when the tab is shown again.
- A refresh keeps what the owner is typing and the scroll position, and a single failed request shows nothing. After 3 failures in a row, one quiet line says updates are paused, and it goes away when they work again.
- Members' and visitors' pages do not change.
- No database change, no Supabase Realtime, and no new key, secret or account.
- Pull request: https://github.com/adriatic/triad-feedbox/pull/12, head commit `c18c0a389173daf9f60f2b563fef5ab1918f4c16`. All six required checks (`lint`, `typecheck`, `unit`, `db`, `e2e`, `Vercel`) are green.
- Preview: https://triad-feedbox-git-lu1-live-updates-nikolaj-ivancics-projects.vercel.app

## What was built, file by file

| File | What it is |
|---|---|
| `app/api/changes/route.ts` (new) | `GET /api/changes`. It reads the board and the viewer (`getBoard`, `getViewer`). For an owner of the board it answers `{"marker": "<64 hexadecimal characters>"}` with `Cache-Control: no-store`, and no content. Anyone else gets a refusal in words: 401 for a visitor ("Only an owner of this board can ask for its changes. Sign in as an owner first."), 403 for a signed-in non-owner ("… You are signed in, but you are not an owner of this board."), 404 without a board, and 500 if a read fails ("Feedbox could not read the board's changes just now. The page asks again on its own."). |
| `lib/live/marker.ts` (new) | The change marker: the sha256 of one line per row (ideas, comments, messages), sorted by id. It is pure apart from Node's `crypto`. |
| `lib/live/data.ts` (new) | Reads the marker's rows on the server with the owner's own session, so row-level security decides. Each read is in pages of 1000 ordered by id, because the Data API returns at most 1000 rows per request. `readAll` does the paging. |
| `lib/live/poller.ts` (new) | The timing, as pure TypeScript with no React, Next or Supabase import: every 5 s while the tab is visible, never two requests at once, none while hidden, at once when shown again, and quiet failures with "paused" after 3 in a row. It also holds the words of the paused line. |
| `lib/live/words.ts` (new) | The route's address, the refusal words, and the pages that ask (`/` and `/messages`). |
| `components/LiveUpdates.tsx` (new) | The browser part. It runs the poller with `document.visibilityState` and the `visibilitychange` event, calls `router.refresh()` when the marker changes, and shows the quiet line while updates are paused. |
| `components/Header.tsx` | Mounts `LiveUpdates` only when the viewer is an owner and the page is `/` or `/messages`. |
| `components/useVote.ts` | The vote button now takes the count from the server when a refresh brings a new one, unless the owner's own click is still on its way. Without this, a refresh does not change the numbers shown. I checked this by undoing the fix: the e2e test then failed with "Expected: 59, Received: 58". |
| `app/globals.css` | The style of the quiet line (`.live-paused`, 13 px, muted, under the header). |
| `lib/live/poller.test.ts` (new) | 12 unit tests of the timing: visible, hidden, visible again, failures, never two requests at once, stop. |
| `lib/live/marker.test.ts` (new) | 7 unit tests showing the marker changes when an idea, vote, comment or message is added, changed or removed. |
| `lib/live/data.test.ts` (new) | 3 unit tests of the paging (more than 1000 rows, a full last page, and a failed read in words). |
| `e2e/live.spec.ts` (new) | 6 end-to-end tests with two browser sessions (owner and member); see "Check results". |
| `docs/ARCHITECTURE.md` | Updated as the CLAUDE.md rule requires: 1.1 (browser code, server files), 1.2 (route handlers, server access), 2 (the diagram and its words), a new **3.12 Live updates for owners**, rule 1 (now also `live.spec.ts`), a new rule 23, and section 7 ("Built in task LU1"). |
| `README.md` | "Owners" has a new item "see changes as they happen". "Privacy" now says what the 5-second request carries: the session cookies only, and the answer holds no content. |
| `CLAUDE.md` | Layout section only: the route `/api/changes`, `e2e/live.spec.ts` and `lib/live/`. |

The user's manual in Obsidian was not edited.

## How the change marker works, and why it catches removals

1. On each request, the server reads three sets of rows that an owner of the board may read:
   - every idea: id, status, vote count, comment count, merged into, hidden, and `updated_at`, which follows changes of the title, text, status, merge and hiding;
   - every comment on the board's ideas: id, idea and hidden;
   - every message to the board: id and read.
2. It writes one line per row, sorted by id, and answers with the sha256 of those lines. That is 64 hexadecimal characters, and it says nothing about the content.
3. The page remembers the first marker. When a later one differs, it refreshes.

**Why removals change it.** The marker is a fingerprint of the whole current set of rows, not a "latest change" time, which a removal could never move.
- A removed comment, message or idea takes its line out of the set.
- A vote taken back goes through `remove_my_vote`, which deletes the vote row. The trigger `votes_after_change` (migration lines 380-398) then lowers the idea's `vote_count`, so the idea's line changes. The same is true of every added vote.
- Hiding a comment changes its line and its idea's comment count. A merge changes `merged_into_id`, the moved comments' idea, and the counts. Marking a message read changes its line.
- The unit tests show each case, including a removal and an addition together.
- The e2e test shows the owner's count going from 1 to 0 when the member takes their vote back.

**The one thing it cannot see.** Owners may not read other people's votes (policy `votes_read_own`). So if one person takes a vote back and another person votes for the same idea within the same 5 seconds, the count stays the same. The marker and everything the pages show stay the same too, so there is nothing to show. See decision LU1-D2.

**Why there is no database change.** Every column the marker uses could already be read by owners. Votes reach the pages only as `vote_count`, which the database already keeps in step on every added and removed vote.

**Rate limits.** The route only reads. The posting rate limits (trigger 5b and the CT1 rate limit) count inserted ideas, comments, votes and messages, so the route never counts against them.

## Database change

**None.** No migration, no apply script and no check script, so there is no SQL for Nik to run in this task and no new fingerprint. `scripts/test-sql-checks.sh` is unchanged.

## Pull request and checks

- Pull request: https://github.com/adriatic/triad-feedbox/pull/12 (open, into `main`; not merged)
- Head commit: `c18c0a389173daf9f60f2b563fef5ab1918f4c16`
- Required checks on the pull request, all **pass**. Each CI check ran twice, once for the branch push and once for the pull request, and both passed:
  - `lint`: pass (https://github.com/adriatic/triad-feedbox/actions/runs/46212445046/job/141188936446)
  - `typecheck`: pass (https://github.com/adriatic/triad-feedbox/actions/runs/46212445046/job/141188936444)
  - `unit`: pass (https://github.com/adriatic/triad-feedbox/actions/runs/46212445046/job/141188936509)
  - `db`: pass (https://github.com/adriatic/triad-feedbox/actions/runs/46212445046/job/141188936213)
  - `e2e`: pass (https://github.com/adriatic/triad-feedbox/actions/runs/46212445046/job/141188936481)
  - `Vercel`: pass, "Deployment has completed" (https://vercel.com/nikolaj-ivancics-projects/triad-feedbox/4X6ZUuaKqqQUe2Q6ddtcB2hf64vU)

## Check results (local, on the Mac, against local Supabase only)

- `npm run lint`: no problems.
- `npm run typecheck`: no errors.
- `npm test`: 20 files, 237 tests passed. Of these, 22 are new: 12 timing, 7 marker and 3 paging.
- `npx playwright test`: 27 passed and 1 skipped. The skipped one is `screenshots.spec.ts`, which runs only with `npm run screenshots`. The 6 new tests in `e2e/live.spec.ts`:
  1. Only an owner gets the change marker. A visitor gets 401 and a member 403, each with the refusal in words. The owner's answer holds only the key `marker`, and asking twice with nothing changed gives the same marker.
  2. Members and visitors never ask for changes: no request in 6 seconds.
  3. The owner's open board, with the owner scrolled down and searching. Each of these shows within 10 s without a reload: a member's vote on a seeded idea, the member's new idea, the vote taken back (1 to 0) and a comment ("1 comment"). The scroll position stays the same and the search box keeps its text.
  4. A member's message shows on the owner's open Messages page (on top, marked New) and in the header count "Messages (n+1)" in a second owner tab, within 10 s. When the message is marked read on Messages, the other tab's count goes back down.
  5. A hidden tab asks nothing for 12 s, even though the member votes meanwhile, and the owner's count stays the same. Shown again, it asks within 2 s and the vote shows.
  6. One failed request shows nothing. After several, the one quiet line "Live updates are paused. They start again on their own when Feedbox can be reached." appears, and it goes away when requests work again.
- Every e2e test imports `test` from `e2e/fixtures.ts`, so the browser was blocked from Supabase and any attempt would have failed the test. None did.
- **Proof that the vote fix is needed:** with `components/useVote.ts` put back as it was on `main`, test 3 failed ("Expected: 59, Received: 58"). With the fix it passes.
- Nothing was run against a hosted database.

## Preview address

https://triad-feedbox-git-lu1-live-updates-nikolaj-ivancics-projects.vercel.app

It answers 302 to Vercel's sign-in (Standard Protection), as every Preview does. The Preview uses feedbox-preview and the board `lumen`.

## Steps for Nik on the Preview (draft)

No SQL is needed. The steps assume Nik is an owner of `lumen` on feedbox-preview (`supabase/preview/owner-nik.sql`) and that the CT1 migration has run there (it was needed for CT1's own Preview steps). The owner uses a normal Chrome window on the Mac. The member uses a Chrome Incognito window beside it, signed in with a second email address of Nik's. Each step has one action and one expected result. Write your result on the empty line after it.

**LU1-1.** In a normal Chrome window, open https://triad-feedbox-git-lu1-live-updates-nikolaj-ivancics-projects.vercel.app (sign in to Vercel, and then to Feedbox with your owner email, if asked).
Expected: the board "What should Lumen do next?" with the Open tab, and the header reads "Signed in as owner" with "Messages" or "Messages (n)".

**LU1-2.** Open a Chrome Incognito window (File, New Incognito Window), place it beside the first window, and open the same Preview address in it.
Expected: Vercel's sign-in page. After you sign in to Vercel, the Lumen board appears with "Viewing as visitor" in the header.

**LU1-3.** In the Incognito window, click **Sign in**, type your second email address, and click the button that sends the link.
Expected: the page says a sign-in link was sent to that address.

**LU1-4.** In the email "Your first Feedbox sign-in link", Control-click the button, choose **Copy Link**, paste the link into the Incognito window's address bar, and press Return. (Do not click the button itself: that would open the link in the owner's window.)
Expected: the Incognito window shows the page with **Finish signing in**.

**LU1-5.** In the Incognito window, click **Finish signing in**, type the name `LU1 Tester` on the welcome page, and click **Continue**.
Expected: the board, with "Signed in as LU1 Tester" in the Incognito window's header. The owner's window still reads "Signed in as owner".

**LU1-6.** In the Incognito window (the member), click the vote button of "Search inside attachments". Then watch the owner's window, and do not reload it.
Expected: within about 5 seconds, the vote count of "Search inside attachments" in the owner's window goes up by one.

**LU1-7.** In the member's window, click **Post an idea**, type the title `LU1 live check` and click **Post idea**. Then watch the owner's window.
Expected: within about 5 seconds, "LU1 live check" appears in the Open list in the owner's window, with 1 vote.

**LU1-8.** In the member's window, which is now on the idea's page, click the vote button of "LU1 live check" to take the vote back. Then watch the owner's window.
Expected: within about 5 seconds, the count of "LU1 live check" in the owner's window goes down to 0.

**LU1-9.** In the owner's window, type `LU1 live` in the board's search box and wait until the list shows only "LU1 live check".
Expected: the list shows "LU1 live check" and the search box holds "LU1 live".

**LU1-10.** In the member's window, type `First live comment` in **Add a comment** and click **Post comment**. Then watch the owner's window.
Expected: within about 5 seconds, "LU1 live check" in the owner's window reads "1 comment", and the search box still holds "LU1 live".

**LU1-11.** In the member's window, click **Contact the owner** at the bottom of the page, type `LU1 live message` and click **Send message**. Then watch the owner's window.
Expected: within about 5 seconds, the owner's header count goes up by one (for example from "Messages" to "Messages (1)").

**LU1-12.** In the owner's window, click **Messages** in the header.
Expected: the Messages page, with "LU1 live message" from LU1 Tester at the top, marked "New".

**LU1-13.** In the member's window, type `Second live message` in the box on the same page and click **Send message**. Then watch the owner's Messages page.
Expected: within about 5 seconds, "Second live message" appears at the top of the owner's Messages page, marked "New".

**LU1-14.** In the owner's window, click the board's name at the top left to go back to the board, and clear the search box.
Expected: the full Open list, including "Share a note by link" with its vote count.

**LU1-15.** In the owner's window, press Command-T to open a new, empty tab, so the Feedbox tab is hidden. In the member's window, click the vote button of "Share a note by link". Wait 10 seconds, then click the Feedbox tab in the owner's window to show it again.
Expected: about a second after the Feedbox tab is shown, the count of "Share a note by link" goes up by one. It did not wait 5 seconds, and you did not reload.

**LU1-16.** Look under the owner's header after all the steps above.
Expected: no line saying live updates are paused, and no error anywhere on the owner's pages.

**LU1-17.** In the member's window, click **Sign out**, then close the Incognito window.
Expected: the owner's window is unchanged and still reads "Signed in as owner". The test idea, comment and messages stay on the Preview board; you may hide "LU1 live check" from its page with the Owner tools.

## Links

- Pull request #12: https://github.com/adriatic/triad-feedbox/pull/12
- Head commit: https://github.com/adriatic/triad-feedbox/commit/c18c0a389173daf9f60f2b563fef5ab1918f4c16
- Architecture, section 3.12: https://github.com/adriatic/triad-feedbox/blob/c18c0a389173daf9f60f2b563fef5ab1918f4c16/docs/ARCHITECTURE.md#312-live-updates-for-owners-task-lu1
- CI run (pull request): https://github.com/adriatic/triad-feedbox/actions/runs/46212445046

## Decisions for Nik

**LU1-D1: should the header count follow on every owner page, not only on the board and Messages?** Your decision.
- As built, an owner's tab asks for changes on `/` and `/messages`, as the task says. On an idea page, the changelog or Contact the owner, the header count updates at the next page load.
- Turning it on everywhere is a one-line change (`LIVE_PATHS` in `lib/live/words.ts`) plus tests. It would also refresh the idea page while an owner uses the Owner tools there.
- My recommendation: keep it as built, and decide after the Preview steps above.

**LU1-D2: is it acceptable that a vote taken back and another vote added on the same idea within one 5-second interval are not seen?** Your decision.
- The count, and so everything the owner sees, is the same before and after.
- Seeing it would need a database change: an owner-only function that reads the vote rows, with a migration and its scripts for both projects.
- My recommendation: accept it, with no database change.

**LU1-D3: is the cost acceptable as boards grow?** Your decision.
- Each request reads every idea, comment and message of the board (paged), for each owner's visible tab every 5 seconds. For Lumen and the Feedbox board this is small.
- If a board grows to many thousands of comments, the marker can move into one database function that answers with a single value. That would be a migration for a later task.
- My recommendation: no change now; revisit if a board passes about 5,000 comments.

**LU1-D4: should "paused" show after 3 failed requests in a row (about 15 seconds)?** Your decision.
- With 3, a single failure, or two, shows nothing, and a real outage shows within about 15 seconds.
- My recommendation: keep 3.
