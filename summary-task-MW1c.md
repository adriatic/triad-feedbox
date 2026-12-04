# Task MW1c: the three silent losses from MW1b, fixed in one pull request

Date: 2026-12-03 (Pacific). Repository adriatic/triad-feedbox, branch `mw1b-live-members`.

## In short

- **Fixed.** The three ways MW1b proved a person's action could be lost with no error are fixed:
  - **V6:** a vote clicked before the page has started is now stored once.
  - **V8:** a vote waiting behind an unanswered request now says so in words after 10 seconds, and the count goes back.
  - **M5:** a message with no answer now says so in words after 10 seconds; the text is kept and Send works again.
- **A later answer still counts.** In V8 and M5, the tests then let the stalled request through. The answer that arrives late still sets the button right (V8) or shows "sent" (M5).
- **No database change.** Next.js's experimental `concurrentRouterQueue` is not used.
- **Commit and CI.** Commit `b526f94d878e277f443812233c2b57897994d28a`. CI run 47236570216 passed every job: lint, typecheck, unit, db and e2e (41 passed, 0 failed). Vercel: success.
- **Pull request:** https://github.com/adriatic/triad-feedbox/pull/13 (open, not merged).
- **This branch's Preview:** https://triad-feedbox-git-mw1b-live-members-nikolaj-ivancics-projects.vercel.app
  - Vercel status: Ready.
  - Vercel's page for the deployment: https://vercel.com/nikolaj-ivancics-projects/triad-feedbox/9u1AmZMoDPucrVqjHat3mqhvxY8g
  - I did not open the Preview. The address comes from Vercel's comment on pull request #13.
- **`mw1-check`:** deleted on GitHub after this Preview was Ready.
- **triad-ready.sh:** all 19 checks passed. The local folder is back on `main`.
- **A flaw in MW1b's V6 test, corrected.** When the search listed several ideas, the target button could be below the visible window, and MW1b's raw mouse click landed beside it. I corrected the test, then ran it against the old code: still 15 of 15 votes lost, with no request sent. So MW1b's finding stands.

## What changed (files and lines, at b526f94)

| File | Lines | What |
|---|---|---|
| `components/VoteButton.tsx` | 28-34, 52-53, 68-93 | The button is now the submit button of a small form `<form id="idea-<id>" action={voteFromForm}>`. The form carries three hidden fields: `idea`, `want` ("vote" or "take-back") and `back` (this page's path and search). `onClick` cancels the form post after the page has started and calls `toggle` as before. So today's behaviour is unchanged: the count changes at once, one request goes per click, and the database's answer sets the button. |
| `components/vote-action.ts` | 2-3, 14-30 | New server action `voteFromForm(form)`. It calls `setMyVote` and then redirects to `back#idea-<id>`. `back` passes through `safeNextPath`, so it can only be a path on this site. It runs only for the browser's own form post, before the page has started. |
| `components/useVote.ts` | 3, 17-22, 36-38, 41, 44-61, 63 | Uses `withTimeLimit`. With no answer in 10 s, the button shows the words and goes back to the last confirmed state (`failed`). If the answer comes later, it sets the button and clears the words, but only if this was the person's latest click (`latest` ref). |
| `lib/feedbox/time-limit.ts` | 1-19 (new) | `ANSWER_TIME_LIMIT_MS = 10_000` and `withTimeLimit(promise)`, which gives the answer, or "late" when the time limit passes first. |
| `lib/feedbox/time-limit.test.ts` | 1-30 (new) | 4 unit tests: the limit is 10 s; an answer within the limit is passed on; with no answer it gives "late" and the answer can still come afterwards; a failure within the limit is passed on as a failure. |
| `lib/feedbox/votes.ts` | 49-51 | `VOTE_NOT_REACHED` = "Your vote has not reached Feedbox yet. Check the connection and try again." |
| `lib/messages/core.ts` | 24-25 | `MESSAGE_WORDS.notSent` = "Your message has not been sent yet. Check the connection and try again; your text is kept." |
| `app/contact/ContactForm.tsx` | 4, 7-13, 16-24, 27, 30-42, 46, 64, 69-78 | Each Send after the page has started is numbered (`onSubmit`) and starts a 10 s timer. If that Send is still waiting when the timer ends, the form shows the words, Send works again, and the text stays in the box. If the answer comes later, it still shows "sent" and empties the box. The form's action is still `useActionState`'s, so a Send before the page has started is still posted by the browser (M3). |
| `app/globals.css` | 370-371 | `scroll-margin-top: 24px` on `.vote-wrap`, so the row a vote returns to (`#idea-<id>`) is not tight against the top edge. |
| `lib/feedbox/index.ts` | 13 | Exports `time-limit`. |
| `e2e/members-live.spec.ts` | 20-24, 29-31, 435, 438, 460-540, 589, 611-668 | See "The tests" below. |
| `CLAUDE.md` | 203 | The note "three of them fail on purpose until the fix" now reads: since MW1c all pass, with the two fixes in one line. |

## V6, V8 and M5: before and after

The "before" counts are MW1b's run on 39c6644, except V6. For V6, I reran the old code with the corrected click (the button scrolled into view first; see the next section).

| Variant | Before (old code) | After (b526f94, locally and in CI) |
|---|---|---|
| **V6**: a vote clicked with the mouse as soon as the board shows, before its scripts have started (15 tries) | **15 of 15 lost**: no request, no error, the button still "Vote, 0 votes" | **15 of 15 stored once.** Each is one form post (answered 303), back on the same page (`/?q=…`, same search) at `#idea-<id>`. The button shows "Remove your vote, 1 vote" and is in the visible window. |
| **V8**: a vote while an earlier vote's request in the same window has no answer (5 tries) | **5 of 5 lost**: shown as counted and busy, never sent | **5 of 5 say so in words after 10.4 s**: "Vote, 0 votes; error: Your vote has not reached Feedbox yet. Check the connection and try again." No request was sent, nothing was stored, and the count is not shown as counted. **Then the test lets the earlier request through.** The waiting vote is sent, its late answer sets the button to "Remove your vote, 1 vote" and clears the words, and it is stored once (5 of 5). |
| **M5**: a message whose own request has no answer (4 tries) | **4 of 4 lost**: Send greyed out, no words, the box still full | **4 of 4 say so in words after about 10 s**: "Your message has not been sent yet. Check the connection and try again; your text is kept." The text stays in the box, and Send works again. **Then the test lets the request through.** "Your message was sent to the owner." appears, the box empties, and the message is stored once (4 of 4). |

All the other variants stayed as in MW1b:

| Variant | Attempts | Stored once | Lost silently |
|---|---|---|---|
| V1 vote at once after the last keystroke | 15 | 15 | 0 |
| V2 vote while the list is drawn again | 15 | 15 | 0 |
| V3 as V1, page requests slowed 1.5 s | 15 | 15 | 0 |
| V4 as V2, page requests slowed 1.5 s | 15 | 15 | 0 |
| V5 Nik's way (type, vote as soon as shown, slowed) | 15 | 15 | 0 |
| V7 as V6, but after the page has loaded (one request per click, answered 200) | 15 | 15 | 0 |
| M1 send at once after /contact opens | 10 | 10 | 0 |
| M2 send right after a vote in the same window (the vote also stored: 10 of 10) | 10 | 10 | 0 |
| M3 as M1, before the page's scripts have started | 10 | 10 | 0 |
| M4 as M2, page requests slowed 1.5 s | 10 | 10 | 0 |

**Over all variants:** no attempt was lost silently. The counts are the same locally and in CI.

**The MW1 repeat (MW1-18 to MW1-27)** still passes:
- every action was stored exactly once;
- the owner saw each change within 2.8 to 5.3 s;
- the owner's tabs had 0 page loads.

## The tests

- **V6** (lines 507-540). After the click, the test waits for `#idea-<id>` in the address. It then expects:
  - the same path and search;
  - "Remove your vote, 1 vote", with the button in the visible window;
  - the vote stored once.

  **Correction to MW1b.** The search "…idea 1" also lists ideas 10 to 15. So for some tries, MW1b's raw mouse click went to the button's position below the visible window and hit nothing. The test now scrolls the button into the middle of the window first, with the browser's own scroll. Playwright's scroll waits, and by then the page would have started. I reran the MW1b code (39c6644) with only this correction: **15 of 15 still lost, no request sent.** So MW1b's cause (a plain button does nothing before the page has started) is confirmed with the button in view.
- **V8** (lines 460-506). The stalled request is now held and released later, not dropped. The test expects:
  - exactly the words, after at least 9.5 s;
  - "Vote, 0 votes";
  - no request sent, nothing stored.

  After the release, it expects "Remove your vote, 1 vote", no alert, and one vote stored.
- **M5** (lines 618-631 and 652-668). The stalled request is held and released the same way. The test expects:
  - exactly the words, after at least 9.5 s;
  - the text still in the box, Send usable.

  After the release, it expects "Your message was sent to the owner.", the box empty, and one message stored.
- Every other e2e test and the MW1 repeat are unchanged. **Unit tests:** 243 passed in 21 files: the 239 from before, plus the 4 new ones.

## CI result (run 47236570216, commit b526f94)

| Job | Result | Time (UTC, 2026-12-04) |
|---|---|---|
| lint | success | 00:29:18 to 00:29:38 |
| typecheck | success | 00:29:18 to 00:29:46 |
| unit | success | 00:29:19 to 00:30:07 |
| db | success | 00:29:19 to 00:32:30 |
| e2e | success: **41 passed** (8.6 min), 0 failed | 00:29:18 to 00:39:33 |
| Vercel (commit status) | success; Preview Ready at 00:40 UTC | |

The run as a whole: **success**. The earlier run on 39c6644 (47217562140) failed on V6, V8 and M5, as intended.

## Pull request, Preview, mw1-check

- **Pull request:** https://github.com/adriatic/triad-feedbox/pull/13, from `mw1b-live-members` to `main`. It is open and **not merged**. It also brings to `main` MW1b's test file and the MW1a script fix (`supabase/checks/preview-mw1a-votes-messages.sql`).
- **This branch's Preview, branch address:** https://triad-feedbox-git-mw1b-live-members-nikolaj-ivancics-projects.vercel.app
  - It is behind Vercel's sign-in, as every Preview is. I made no request to it.
- **`mw1-check`:** deleted on GitHub after this branch's Preview was Ready. GitHub now answers "Branch not found", and the branch had no pull request.
  - It held two commits not on `main`: 4563ab2 (MW1, a Preview with no code change) and 64226b4 (MW1a, the first version of the check script). Its corrected copy is on this branch, pinned at 39c6644.
  - The local folder still has a branch named `mw1-check`; I did not touch it.
  - I did not touch the Vercel dashboard. Its shareable link is Nik's to revoke.

## Step 8: triad-ready.sh (run on mw1b-live-members at b526f94)

```
PASS macOS version: macOS 27.2.1 (build 26B131). Information only.
PASS Claude desktop app: running (this check cannot see whether its link to Claude.ai works).
PASS Chrome: running.
PASS Claude Code: installed, version 2.1.333.
PASS Node.js: v24.15.0, the major version 24 that the project's .nvmrc asks for.
PASS Project folder: /Users/nikolajivancic/Work/triad-feedbox is a clone of adriatic/triad-feedbox, on branch mw1b-live-members.
PASS Git working tree: clean; last commit b526f94 MW1c: fix the three silent losses found in MW1b (V6, V8, M5). Information only.
PASS Reports folder: /Users/nikolajivancic/CC reports and tasks exists and has write permission (nothing was written); it holds feedbox-inputs and 159 summary-task reports.
PASS Obsidian vault: /Users/nikolajivancic/Obsidian/pact-web and its TRIAD folder (with TRIAD setup.md) exist.
PASS Docker: running (Docker 29.5.2). The local database itself is not looked at.
PASS GitHub sign-in: the stored GitHub sign-in is account adriatic, and it can read adriatic/triad-feedbox.
PASS git over SSH: the project folder can read branch main from GitHub over SSH (Claude Code pushes over SSH; a push was not tried).
PASS Reports branch: cc-reports exists on GitHub (latest commit 4290d1e).
PASS Required checks: branch main requires lint typecheck unit db e2e Vercel before a merge.
PASS CI on main: the latest CI run passed (commit 7fb11aa, 2026-12-02T04:27:59Z).
PASS Vercel Production: https://triad-feedbox-delta.vercel.app answers HTTP 200 and the page contains the word Feedbox.
PASS Vercel build of main: Vercel's status on the latest commit of main is success.
PASS Supabase feedbox-preview: the address of project qrbeiveyomidfafivuta answers HTTP 401 and asks for a key, as expected (no key is sent; the database itself is not looked at).
PASS Supabase feedbox-prod: the address of project imlitxtkpvrcmijgdsrw answers HTTP 401 and asks for a key, as expected (no key is sent; the database itself is not looked at).
READY: all 19 checks passed.
```

Afterwards the local folder was switched back to `main` (7fb11aa, clean, up to date with GitHub).

## What the fixes do not cover (said plainly)

1. **A vote refused before the page has started has no words.** This covers a session that has ended, or the limit of 100 votes an hour. The browser's form post has no page state to show words in. The person comes back to the row, and the count shows the vote did not count. This is rare, since it needs both a click before the page has started and a refusal.
2. **A second try in the same window can still wait.** After the V8 words, a new vote in the same window waits behind the unanswered request, until the browser gives up on that request or the page is reloaded. The words ("Check the connection and try again") fit that, and a reload clears it. Next.js offers no supported way to skip the queue, and the experimental `concurrentRouterQueue` was ruled out.
3. **A message sent again after the words can be stored twice.** This happens if the first request did reach the server and only its answer was late. Votes cannot double (the database allows one vote per person per idea), but messages can. See decision MW1c-D2.

## Steps for Nik

Optional; one window, three steps. Only a person can judge how the jump back to the row looks on the hosted Preview, over a slow connection. If you skip them, the tests above still stand.

- **MW1c-1.** Use Chrome, signed in to Vercel and to Feedbox, in a profile that can open https://triad-feedbox-git-mw1b-live-members-nikolaj-ivancics-projects.vercel.app (owner or member). Open DevTools → Network, and set throttling to "Slow 4G".
  Result:
- **MW1c-2.** Reload the board. As soon as the list shows, click the vote button of an idea lower down the list.
  Result (expected: the page comes back to that idea's row, with your vote counted; is the jump acceptable to you?):
- **MW1c-3.** Set throttling back to "No throttling", and click the same button again to take the vote back.
  Result (expected: the count goes down at once, with no page jump):

## Decisions for Nik

- **MW1c-D1. Merge pull request #13?** Your decision. I recommend **yes**, in a merge task:
  - every check is green;
  - it brings the fixes, the four-person test and the MW1a script fix to `main`;
  - Production then gets the vote form and the time limits.
- **MW1c-D2. A message sent twice after the words (limitation 3): accept, or prevent?** Your decision. I recommend **accepting it for now**:
  - it needs a stalled connection where the request arrived but its answer did not, and then a second Send;
  - the owner would see two identical messages, which is harmless;
  - preventing it needs a database change (a one-time key per message, refused if seen twice), which this task was told not to make.
- **MW1c-D3. Delete the local `mw1-check` branch in the Mac folder?** Your decision. I recommend **yes**, in the next task. Its commits are not needed, and the corrected script is on `mw1b-live-members` (and on `main` once #13 is merged). The GitHub branch is already gone. Keep `mw1b-live-members` until #13 is merged.
