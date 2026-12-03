# Task MW1b: an automated four-person live check, and the lost clicks

Date: 2026-12-03. Done by Claude Code on the Mac, following Nik's decision of 2026-12-03 at 2:03 PM that the whole check is repeated by a test, not by a person.

Branch `mw1b-live-members` from `main` (7fb11aa), one commit: `39c6644be0ea109c5b30e1b75a39b6f957fc6769`, pushed. No pull request was opened and nothing was merged. Nothing was run against a hosted database or a Preview; every run used the local Supabase in Docker. The local folder is back on `main` at 7fb11aa and clean.

## In short

- **The MW1 check itself passes, locally and in CI.** Four browser sessions repeat MW1-18 to MW1-27: the owner, Fred (already named), and Bea and Cal (both name themselves on "Welcome to Lumen"). Every action reached the server and was stored exactly once. Each one showed on the owner's board, header count and Messages page within 2.8 to 5.3 seconds, and neither owner tab was ever reloaded.
- **A vote can be lost without an error, in two ways. Both are proven by failing tests.**
  1. **A click before the page's scripts have started is lost (V6, 15 of 15).** The vote button is a plain button whose only behaviour is a React click handler. Until React has started the page (hydration), a click does nothing: no request, no change, no error. The button looks ready the whole time. This matches Cal's MW1-19 exactly: the list was on screen, the click sent nothing, and no error showed.
  2. **A vote clicked while an earlier server action from the same window has no answer is never sent (V8, 5 of 5).** Next.js runs server actions one at a time per window, and a later one waits behind the first. The button meanwhile shows the vote as counted ("Remove your vote, 1 vote") and stays busy, with no error.
- **The message was not lost by anything in the code locally (M1 to M4, 40 of 40 stored).** The Contact form even works before the page's scripts have started: the browser sends the form itself, and the message is stored. The only silent loss found is when the message's own request gets no answer (M5, 4 of 4). Then the page shows nothing but a greyed-out Send button, for ever. On the hosted Preview that means the request between the browser and Vercel stalled. A local run cannot reproduce or rule that out (see "What the local run cannot cover").
- **CI result:** `lint`, `typecheck`, `unit`, `db` pass, and Vercel built the Preview (success). `e2e` fails, on purpose, on exactly the three tests that show the causes (V6, V8, M5); its other 38 tests pass. This is the task's "failing test". No fix was made (step 3: "propose the fix, but do not make it").
- **MW1a script fixed** on this branch: it now finds the idea in any capitals ("MW1 Idea from Bea").

## 1. The test: `e2e/members-live.spec.ts` (624 lines)

It runs in the existing e2e suite (Playwright, local Supabase only). The browser never calls Supabase: every context this file opens blocks the local Supabase API and fails the run on any attempt, as `e2e/fixtures.ts` does.

**Setup:**
- **The owner:** one session with two tabs. The board is sorted Newest (`/?sort=new`) and Messages is in the second tab. From the first answer of `/api/changes` on, the test counts page loads in both tabs, and the count must stay 0.
- **The members:**
  - Fred J. signs up and names himself in `beforeAll`, then signs in again for the run.
  - Bea K. and Cal T. sign in for the first time through the real sign-in flow ("Finish signing in"). The test checks the heading "Welcome to Lumen" before they type their names.
  - The members' boards keep the default sort (Most votes).
- **What each window sends:** every server action (a POST with `Next-Action`) and every browser form POST, with the status of its answer.
- **What is stored:** read from the local database after each step.

### Every action of the MW1 repeat (CI run 47217562140)

The owner column gives the time from the member's screen settling to the owner's page showing the change, with no reload. The owner's tabs ask every 5 seconds, so up to about 5 s is expected.

| Step | Who | What | Reached the server | Stored | What the person saw | What the owner saw, and when |
|---|---|---|---|---|---|---|
| MW1-18 | Bea | posts "Wombat… idea from Bea" | 1 server action | 1 idea, 1 vote by Bea (her own) | the idea's page | the idea first on the board, 1 vote, after 2.8 s |
| MW1-19 | Cal | types the search on his board (Most votes) and votes as soon as the list shows the idea | server action, answered 200 | 1 vote by Cal | "Remove your vote, 2 votes" | 2 votes, after 2.8 s |
| MW1-20 | Fred | votes from his board | server action, answered 200 | 1 vote by Fred | "Remove your vote, 3 votes" | 3 votes, after 4.3 s |
| MW1-21 | Cal | clicks again to take his vote back | server action, answered 200 | Cal's vote removed (0 left) | "Vote, 2 votes" | 2 votes, after 4.8 s |
| MW1-22 | Fred | comments on the idea | server action, answered 200 | 1 comment | the comment under the idea | "1 comment" on the row, after 4.3 s |
| MW1-23 | Bea | comments on the idea | server action, answered 200 | 1 comment | the comment under the idea | "2 comments" on the row, after 4.8 s |
| MW1-24 | Bea | Contact the owner (footer link), sends a message | server action, answered 200 | 1 message | "Your message was sent to the owner." | header "Messages (3)", first on Messages, after 4.9 s |
| MW1-25 | Cal | from his board, Contact the owner by the footer link, sends a message | server action, answered 200 | 1 message | "Your message was sent to the owner." | header "Messages (4)", first on Messages, after 4.9 s |
| MW1-26/27 | owner | reads the board and Messages | (no reload: 0 page loads) | - | - | 2 votes and 2 comments on the row; Messages lists Cal's, then Bea's, both "New" |

At the end the database holds, for the idea:
- 2 vote rows (Bea and Fred), with `vote_count` 2;
- each comment and each message exactly once.

The local run (before CI) gave the same table, with owner times of 2.8 to 5.3 s.

## 2. Variants aimed at the lost clicks

Each variant repeats one kind of attempt and records the same four things for each: whether it reached the server, what the server answered, whether it was stored, and what the person saw. An attempt counts as **lost** when it was not stored and no error was shown.

Some variants slow the app down to look like a hosted Preview:
- **"page requests slowed"** delays each of the router's page requests (search results, moving between pages) by 1.5 s;
- **"scripts slowed"** delays the page's JavaScript by 1.5 s, so the page shows before it has started.

**Clicks:**
- Variants V1 to V5 and M2/M4 use Playwright's own click, which waits until the element can be clicked.
- V6, M1 and M3 use the mouse and the keyboard directly, as a person does as soon as the button or box shows.

The first time, V6 and M3 also used Playwright's own click. All their attempts were then stored, because Playwright held the click back until the page had started. So they did not test an early click, and I changed them to the mouse.

| Variant | Attempts | Reached the server | Stored once | Lost, no error | Error shown | Result |
|---|---|---|---|---|---|---|
| V1 vote at once after the last keystroke in the search box (no wait) | 15 | 15 | 15 | 0 | 0 | pass |
| V2 vote while the list is drawn again (its page request on the way) | 15 | 15 | 15 | 0 | 0 | pass |
| V3 as V1, page requests slowed by 1.5 s | 15 | 15 | 15 | 0 | 0 | pass |
| V4 as V2, page requests slowed by 1.5 s | 15 | 15 | 15 | 0 | 0 | pass |
| V5 Nik's way: from the board, type the search, vote as soon as the list shows the idea; page requests slowed by 1.5 s | 15 | 15 | 15 | 0 | 0 | pass |
| **V6 vote with the mouse as soon as the board shows, before its scripts have started** (scripts slowed by 1.5 s) | 15 | **0** | **0** | **15** | 0 | **fails** |
| V7 as V6, but voting after the page has finished loading | 15 | 15 | 15 | 0 | 0 | pass |
| **V8 vote while an earlier vote's request in the same window has no answer** | 5 | **0** | **0** | **5** | 0 | **fails** |
| M1 Contact: type and send at once as the box shows (mouse and keyboard) | 10 | 10 | 10 | 0 | 0 | pass |
| M2 Contact right after a vote in the same window (footer link at once, then type and send) | 10 | 10 | 10 | 0 | 0 | pass |
| M3 as M1, before the page's scripts have started (scripts slowed by 1.5 s) | 10 | 10 (the browser's own form POST) | 10 | 0 | 0 | pass |
| M4 as M2, page requests slowed by 1.5 s | 10 | 10 | 10 | 0 | 0 | pass |
| **M5 send when the message's own request gets no answer** | 4 | 4 (sent, never answered) | **0** | **4** | 0 | **fails** |

What the person saw in the failing ones:
- **V6:** the button still reads "Vote, 0 votes". The click left no trace at all.
- **V8:** the button reads "Remove your vote, 1 vote" and stays busy. It looks like success, and nothing was sent.
- **M5:** no line under the form, the Send button is greyed out, and the text stays in the box.

In M2 and M4, every vote clicked just before leaving for Contact was also stored (20 of 20).

The local runs and CI gave the same counts. The runs were:
- the full file twice (the second time with V6 to V8 and M5 added);
- once only the new early variants, before V6 used the mouse;
- once M1 and M3 again, after they were changed to the mouse and keyboard.

## 3. The causes (no fix made)

### Cause 1: a vote clicked before the page has started does nothing (V6)

- `components/VoteButton.tsx:59-70` renders a plain `<button type="button">` whose only behaviour is `onClick={toggle}` (line 66). The server's HTML has the button enabled and looking ready, but the handler exists only once React has started the page in the browser (hydration). A click before that has nowhere to go: no request, no busy state, no error.
- The other controls do not have this problem, because they are forms the browser can send by itself:
  - the search box is a GET form (`components/SearchBox.tsx:27`), and Enter loads the searched board;
  - the Contact form is a form with a server action (`app/contact/ContactForm.tsx:18`), which Next.js also accepts as a plain browser POST (M3: 10 of 10 stored).
- **How it fits MW1-19.** Supabase's log shows Cal's window loading the search twice (17:15:11 and 17:15:15) and then no vote request at all. A click that lands while a freshly loaded board is still starting gives exactly that. Pressing Enter in the search box, or opening the board, loads a whole page, which then has to start again. On the Preview this takes longer than on the Mac:
  - each member's Chrome profile was new, so the scripts came cold from Vercel;
  - four profiles were running on one Mac.
- **Proposed fix (not made):** make the vote button work before the page has started, the way the Contact form does. Render it as a small `<form action={…}>` around a submit button, carrying the idea and "vote" or "take back", with the server action `components/vote-action.ts` as the form's action. A click before hydration is then sent by the browser itself, and after hydration nothing changes for the person. A smaller alternative: render the button disabled until the page has started, so an early click at least visibly does nothing. I recommend the form (decision 1).

### Cause 2: a vote waits behind an earlier unanswered request, shown as counted (V8)

- `components/useVote.ts:30-47` shows the click at once (optimistic, line 32), then awaits the server action (line 36) with no time limit. `toggle` (lines 50-58) ignores further clicks on the same button while one is on its way.
- In Next.js 16.4.6, every server action of a window goes into one queue. In `node_modules/next/dist/client/components/app-router-instance.js:142-171`, a new action is added behind the one in progress, and only a navigation jumps the queue.
- So when one request from the window gets no answer, every later vote in that window waits:
  - it shows as counted and busy, with no error;
  - it is sent only after the person moves to another page.
- The probe behind V8 showed the queued vote being sent once the person moved to `/contact`.
- **Proposed fix (not made):** a time limit in `useVote` and in the Contact form. After about 10 seconds without an answer, the screen should say so in words, for example "Your vote has not reached Feedbox yet. Check the connection and try again." The vote goes back to what the database last said. The database answer that may still arrive later then sets the button right (`useVote.ts:45` already does this). Next.js also has an experimental setting, `experimental.concurrentRouterQueue` (`node_modules/next/dist/client/app-call-server.js`), that stops actions waiting behind each other. I do not recommend it: it is experimental, and the time limit covers both causes of waiting.

### Cause 3, for the message: only a request with no answer loses it silently (M5)

- `app/contact/ContactForm.tsx:8` uses `useActionState`, and line 50 greys out Send while the action is pending. There is no time limit and no words while it waits. If the request never gets an answer, the page stays like that for ever.
- Every other way of sending stored the message: at once, right after a vote, and before the page had started (40 of 40).
- **How it fits MW1-25.** Supabase saw no message from Cal between 20:05 and 20:15. In the code, the only silent path is a request that left Cal's browser and got no answer: it stalled on the way to Vercel, or Vercel never passed it on. Vercel's logs for that time are probably gone. Whether Cal's Send button stayed greyed out would tell (decision 3).
- **Proposed fix (not made):** the same time limit, with words: "Your message has not been sent yet. Check the connection and try again; your text is kept."

## 4. What the local run cannot cover

On the Mac and in CI, the browser, the app and Supabase are on one machine, and nothing sits between them. The hosted Preview adds the following, which no local test reproduces:
- **Vercel's network and servers:** the request travels from the browser to Vercel, and a server function starts there (sometimes cold, with a time limit). Supabase is then reached from Vercel's region over the internet. A stalled or dropped connection anywhere on that path is cause 3, and can start cause 2.
- **The shareable link's protection (Standard Protection):** each request needs the cookie the shareable link set for that address. A request without it gets Vercel's sign-in page instead of the app. In the code, a server action that gets a page instead of an answer throws ("An unexpected response was received from the server") and should show an error, not silence. I could not test this against Vercel, because no Preview was used.
- **Real timing:** cold scripts from Vercel's CDN, four Chrome profiles on one Mac, and the network. The test imitates this with fixed delays of 1.5 s, which is not the real distribution.
- **What Cal's window actually showed:** the test proves that both vote causes are possible. Only Nik knows whether Cal's button changed (cause 2) or not (cause 1).

## 5. The MW1a script, fixed on this branch

`supabase/checks/preview-mw1a-votes-messages.sql` came onto this branch from `mw1-check` (64226b4). The changes:
- The idea is now found with `lower(btrim(i.title)) = 'mw1 idea from bea'` instead of an exact match, so "MW1 Idea from Bea" is found.
- Row 300 shows the idea's title as stored.
- The header comment says why.
- `npm run sql:headers` set the header to 341 lines.

On the local database, marked feedbox-preview inside a transaction that was rolled back, with an idea titled "MW1 Idea from Bea", it showed rows 0 to 2 PASS, the idea in row 300, its vote in row 301, and "they agree" in row 401. The unit tests pass (239 of 239, including `tests/sql-files.test.ts`).

- First line: `-- supabase/checks/preview-mw1a-votes-messages.sql | 341 lines | last line: -- end of preview-mw1a-votes-messages.sql`
- Last line: `-- end of preview-mw1a-votes-messages.sql`
- Pinned link (only if it is ever run again): https://raw.githubusercontent.com/adriatic/triad-feedbox/39c6644be0ea109c5b30e1b75a39b6f957fc6769/supabase/checks/preview-mw1a-votes-messages.sql

The copy on `mw1-check` (64226b4) is unchanged.

## 6. The commit and CI

- Commit `39c6644be0ea109c5b30e1b75a39b6f957fc6769` on `mw1b-live-members`. It contains `e2e/members-live.spec.ts` (new), `supabase/checks/preview-mw1a-votes-messages.sql` (the fixed copy) and `CLAUDE.md` (the new spec in the e2e list, with a note that three of its tests fail on purpose until the fix). `docs/ARCHITECTURE.md` is unchanged: no part connects differently.
- Before pushing: `npm run lint`, `npm run typecheck` and `npm test` (239 of 239) passed on the Mac.
- CI run 47217562140 (https://github.com/adriatic/triad-feedbox/actions/runs/47217562140): `lint` success, `typecheck` success, `unit` success, `db` success, and `e2e` failure. The e2e job had 38 passed and 3 failed (V6, V8, M5) and took 8.8 minutes, within its 20-minute limit. Vercel's status on the commit: success.

## 7. triad-ready.sh (run on the branch, after the push)

```
PASS macOS version: macOS 27.2.1 (build 26B131). Information only.
PASS Claude desktop app: running (this check cannot see whether its link to Claude.ai works).
PASS Chrome: running.
PASS Claude Code: installed, version 2.1.333.
PASS Node.js: v24.15.0, the major version 24 that the project's .nvmrc asks for.
PASS Project folder: /Users/nikolajivancic/Work/triad-feedbox is a clone of adriatic/triad-feedbox, on branch mw1b-live-members.
PASS Git working tree: clean; last commit 39c6644 MW1b: Nik's MW1 check as a four-person e2e test, and the lost clicks. Information only.
PASS Reports folder: /Users/nikolajivancic/CC reports and tasks exists and has write permission (nothing was written); it holds feedbox-inputs and 158 summary-task reports.
PASS Obsidian vault: /Users/nikolajivancic/Obsidian/pact-web and its TRIAD folder (with TRIAD setup.md) exist.
PASS Docker: running (Docker 29.5.2). The local database itself is not looked at.
PASS GitHub sign-in: the stored GitHub sign-in is account adriatic, and it can read adriatic/triad-feedbox.
PASS git over SSH: the project folder can read branch main from GitHub over SSH (Claude Code pushes over SSH; a push was not tried).
PASS Reports branch: cc-reports exists on GitHub (latest commit db2c523).
PASS Required checks: branch main requires lint typecheck unit db e2e Vercel before a merge.
PASS CI on main: the latest CI run passed (commit 7fb11aa, 2026-12-02T04:27:59Z).
PASS Vercel Production: https://triad-feedbox-delta.vercel.app answers HTTP 200 and the page contains the word Feedbox.
PASS Vercel build of main: Vercel's status on the latest commit of main is success.
PASS Supabase feedbox-preview: the address of project qrbeiveyomidfafivuta answers HTTP 401 and asks for a key, as expected (no key is sent; the database itself is not looked at).
PASS Supabase feedbox-prod: the address of project imlitxtkpvrcmijgdsrw answers HTTP 401 and asks for a key, as expected (no key is sent; the database itself is not looked at).
READY: all 19 checks passed.
```

Afterwards the local folder was switched back to `main` (7fb11aa, clean).

## Steps for Nik

None. Nothing is left that only a person can check. The one thing only Nik can answer, what Cal's window showed, is decision 3 below, and it is optional.

## Decisions for Nik

1. **Which fixes the next task makes.** Your decision. My recommendation, all three in one task:
   - the vote button as a form that works before the page has started (cause 1);
   - a time limit of about 10 seconds, with words, on a pending vote (cause 2);
   - the same time limit on a pending message (cause 3).

   The task should build on `mw1b-live-members`, so that V6, V8 and M5 turn from failing to passing in the same pull request. For V8 and M5, the tests then expect the words rather than a stored row. I recommend against Next.js's experimental `concurrentRouterQueue`.
2. **The branch's CI stays red until then.** Your decision whether that is acceptable. My recommendation: yes. The branch is not merged and has no pull request. The three failing tests are the record of the causes, and the fix task turns them green. The other option is to mark them as "expected to fail" now, so CI is green. I recommend against it, because it hides the evidence from the run.
3. **Optional: what did Cal's window show at MW1-19 and MW1-25?** Your decision whether to look back.
   - At MW1-19, a vote button that changed to 2 votes and stayed busy points to cause 2; one that never changed points to cause 1.
   - At MW1-25, a Send button that stayed greyed out points to cause 3.

   My recommendation: do not spend time on it. The proposed fixes cover all three, and the tests prove each one.
4. **The branches `mw1-check` and `mw1b-live-members`.** Your decision. My recommendation: keep `mw1b-live-members` for the fix task, and delete `mw1-check` (still open from the MW1 report) once you no longer need its pinned script link. The fixed copy of the script is on `mw1b-live-members` (pinned link above).
