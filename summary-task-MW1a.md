# Task MW1a: why a vote and a message seem lost in Nik's MW1 run (reading, and one read-only SQL script)

Date: 2026-12-02. Done by Claude Code on the Mac. Nothing was run against a hosted database. The only repository change is one new file on branch `mw1-check` (commit `64226b4`). No pull request was opened and nothing was merged. No fix is proposed. The local folder is back on `main` at 7fb11aa and clean.

## Summary

- **Votes: the code makes reading (a), "the owner's count is one change late", unlikely.** The owner's page re-reads the same database column the marker is made from, and it reads it after the marker has changed. A vote can show up to about 5 seconds late, but never stays one change behind. Details are in "Is the owner's count one change late?" below.
- **Reading (b), "Cal's first click was never stored", has a silent path in the code.** The server ignores a duplicate vote, and taking back a vote that does not exist returns "nothing removed" without an error. In both cases the button simply shows what the database says. A click does what the person's *own button* believed (vote or take back), not what they intended.
- **The code points to a third reading, (c): Cal's first click went to a different idea.** A member's board sorts by **Top** unless they choose otherwise (`lib/feedbox/list.ts:11-13`). The search box shows up to 20 *similar* ideas, matching titles and details, not just exact matches (`lib/supabase/data.ts:229-240`, `lib/feedbox/screens.ts:17`). With "MW1 idea" typed, Cal's list probably held older MW1/LU1 test ideas ranked above "MW1 idea from Bea", which had 1 vote. Nik's owner window was sorted Newest, so its rows sat in a different order from Cal's. A vote on the wrong row is stored and shown correctly, but on another idea. This fits every count Nik recorded (worked through below). The script settles it: its part **e** lists every vote each member made that day, on any idea.
- **Message: the code has no path where a send is lost and nothing is shown.** Every refusal comes back in words under the button, and success shows "Your message was sent to the owner." Messages are listed newest first and nothing hides one. So if "Message from Cal" had been stored on Lumen, it would have been at the top, above Bea's. Nik's two observations do not fit together without the data: the header count went up for Cal, yet the page lists 4 unread. The script shows every message of that day with times, whether each has been read, and every message Cal ever stored on any board.
- **The script:** `supabase/checks/preview-mw1a-votes-messages.sql`, 338 lines, one read-only SELECT, for feedbox-preview only. Pinned link: https://raw.githubusercontent.com/adriatic/triad-feedbox/64226b46b136d79234ae32b7fe8cd6c7a4dd2699/supabase/checks/preview-mw1a-votes-messages.sql

## Step 1: findings in the code

### Voting: how a click travels

1. `components/VoteButton.tsx:59-70`: the button calls `toggle` from `useVote`. It is `disabled` when `canVote` is false, that is, for a hidden or merged idea (`lib/feedbox/permissions.ts:44-46`).
2. `components/useVote.ts:50-58`: `toggle` sends **`want = !button.shown.voted`** (line 54). So the button decides "vote" or "take back" from what *this* window shows. A second click while one is on its way is ignored (lines 27-28 and 51).
3. `components/useVote.ts:30-47` and `lib/feedbox/votes.ts:35-47`: the count changes at once (optimistic, "click"). It is then replaced by the database's answer ("confirmed"), or rolled back with an error shown under the button ("failed", `VoteButton.tsx:71-75`).
4. `components/vote-action.ts:9-11`: a server action that calls `setMyVote`.
5. `lib/supabase/data.ts:280-299` (`setMyVote`):
   - a vote is a row insert into `votes` (line 287);
   - taking it back calls `remove_my_vote` (line 288);
   - **an error with code 23505 (duplicate) is ignored** (line 289, `lib/feedbox/screens.ts:88-90`), and so is **`remove_my_vote` answering `false`** ("there was no vote to remove": migration `20261118120000_merge_undo.sql:165-177`);
   - it then reads back `vote_count` and the person's own vote (lines 292-298), and the button shows that.
6. The database:
   - `votes` has one row per person per idea, primary key `(idea_id, user_id)`: `20261113000000_feedbox_v1.sql:98-103`;
   - `vote_count` follows the rows through the trigger `votes_after_change`, in the same transaction: lines 380-398;
   - posting an idea also casts the author's vote (lines 359-377), which is why Bea's idea began at 1;
   - insert rule: `votes_insert_own` (lines 849-858, changed by `merge_undo.sql:117-122`) requires a display name and a visible idea;
   - rate limit: 100 votes an hour, `feedbox_v1.sql:257-300`;
   - a merged idea is refused: `merge_undo.sql:78-110`.
7. **Taking a vote back leaves no trace.** `remove_my_vote` deletes the row (`merge_undo.sql:165`). The only note of a removal is `idea_merge_votes.target_vote_removed_at`, and only after a merge.

### Voting: every way a click can end without the intended change and without an error

| # | Way | Where | Is anything shown? |
|---|---|---|---|
| V1 | **The click lands on a different idea's button.** On a member's board sorted Top and filtered by a similar-ideas search, the intended idea may not be the row clicked. | `app/page.tsx:33-44`, `lib/feedbox/list.ts:11-13`, `lib/supabase/data.ts:229-240` | No error: the vote is stored, correctly, on the other idea. |
| V2 | **The window believes the opposite of the truth.** A click then does the opposite (`useVote.ts:54`). Example: a button shown pressed although no vote is stored sends "take back"; `remove_my_vote` returns false, nothing changes, and the button settles on not pressed with the true count. The next click then votes. | `useVote.ts:54`, `data.ts:288-289`, `merge_undo.sql:177` | No error, and the count does not move. |
| V3 | **A vote that already exists** (23505) is ignored and reported as success. | `data.ts:289` | No error: the button shows pressed. |
| V4 | **A second click before the first is answered** is ignored. | `useVote.ts:27-28, 51` | Nothing at all. |
| V5 | **The button is disabled** (hidden or merged idea). | `VoteButton.tsx:65`, `permissions.ts:44-46` | The button does not react. |
| V6 | **Refusals** (no display name, rate limit, merged, session ended, network): each comes back as `ok: false` with words, and the count rolls back. | `data.ts:281-291, 296-297`, `useVote.ts:37-43` | **Yes**, a line under the button, and the count goes back. |

A new member who signed in that day meets no extra condition. Without a display name `proxy.ts` sends them to `/welcome` first, and with one the rules are the same as for everyone. Their per-hour counts start at 0.

### Voting: is the owner's count one change late?

**Short answer: not by design, and not for longer than about 5 seconds.**

The owner's page asks `/api/changes` every 5 seconds while visible (`lib/live/poller.ts`, `components/LiveUpdates.tsx`). That route builds the marker from `ideas.vote_count` and the other columns (`lib/live/data.ts`, `lib/live/marker.ts`). When the marker differs, the page calls `router.refresh()`, which renders the board again from the database. The owner's `VoteButton` takes the new count through `useVote.ts:21-26`.

- A vote is stored in one transaction: the row and the `vote_count` update by the trigger commit together, before the member's request returns.
- The marker can be read before that commit, if a poll comes in the same moment. That poll then sees the old marker, and the **next** poll, 5 seconds later, sees the new one and refreshes.
- The refresh happens **after** the new marker is seen, so it reads at least that state.
- No cache stands in between: the board page reads with the person's cookies, `next.config.ts` sets no caching, and the code has no `use cache` or `unstable_cache`.

So a count can lag by one poll, but it cannot stay one *change* behind until the next change.

**The counts Nik saw fit reading (c) or reading (b). They fit (a) only with a permanent lag, which the code does not allow.**

| step | Nik saw | (b) or (c): stored | 
|---|---|---|
| MW1-18 Bea posts | 1 | Bea's own vote: 1 |
| MW1-19 Cal clicks | "did not become 2" | (c) Cal's vote went to another idea, or (b) his click stored nothing: still 1 |
| MW1-20 Fred votes | 2 | 2 |
| MW1-21 Cal clicks "to take back" | 3 | Cal's click **added** a vote on this idea (his button there was not pressed): 3 |

The script's part **a** settles it. If Cal has a vote on "MW1 idea from Bea" now, made at the time of MW1-21, reading (a) is ruled out. If part **e** also shows a vote by Cal at the time of MW1-19 on another idea, it is reading (c).

### Contact the owner: how a send travels

1. `app/contact/ContactForm.tsx:7-12, 18, 50`: a form with `useActionState`. The button is disabled while sending. After a success the form is drawn again with "Your message was sent to the owner." (lines 36-40). An error is shown in words (lines 41-45).
2. `app/contact/actions.ts:12-19`: finds the board, calls `sendMessage`, and returns "sent" or "error".
3. `lib/messages/data.ts:35-44`:
   - it checks the text first (`checkMessage`);
   - "Your session has ended…" if there is no user;
   - it inserts into `messages` with `board_id` and `body`;
   - any error comes back in words (`sendRefusal`).
4. The database (`20261119120000_messages.sql`):
   - table at lines 40-52;
   - insert rule `messages_insert_own`, which requires a display name and the person themselves: lines 213-219;
   - rate limit of 5 messages an hour: lines 60-130;
   - `board_messages`, the Messages page's list, newest first: lines 136-163, with an inner join on `profiles`, which every author has through the foreign key, so it hides no message.

### Contact: every way a send can end without being stored and without an error

| # | Way | Where | Is anything shown? |
|---|---|---|---|
| M1 | Refusals: empty or too long text, no session, no display name, sixth message in an hour, board missing | `lib/messages/data.ts:36-42`, `app/contact/actions.ts:15-17` | **Yes**, in words under the box, and the text is kept |
| M2 | A second press while sending | `ContactForm.tsx:50` (`disabled={pending}`) | the button is greyed out |
| M3 | An empty box: the browser's `required` stops the form (`ContactForm.tsx:26`) | browser | a short browser tooltip that disappears quickly |
| M4 | **The form was never sent**: typed, but Send not pressed, or pressed in another window or profile | — | nothing (no "sent" line appears either) |
| M5 | **Sent from another place**: a window on another deployment (another board or database) or signed in as another person | — | "sent" is shown, but the message is stored elsewhere or under another name |

The code has no path that drops an error. It does have one path that hides a failure quietly, but on the owner's side: **the header count** (`lib/messages/data.ts:53-65`). If the unread count cannot be read, it shows no number and writes the reason only to the server log.

### The message numbers do not add up without the data

Before the run the header read "Messages (3)", meaning 3 unread. Bea made it 4. If Cal's message had been stored, there would be 5 unread, and the Messages page would list it first. The page instead read "5 messages, 4 not read yet" with Bea's on top.

That fits **no message from Cal**, with the board holding one message already read before the run. It does not fit the header going up a second time at MW1-25. Possible explanations I cannot tell apart from code:
- Bea's message reached the owner's header only on the next poll, so the +1 for Bea arrived around MW1-25;
- the count was misread;
- something else changed the unread count.

The script gives the totals, every message of that day with its time and read state, and every message stored for member3 on any board.

## Step 2: the script

`supabase/checks/preview-mw1a-votes-messages.sql`: **338 lines**, sha256 `5d1b67f7a9b04a858937d3debb2f3e1c465364f2b9811e0227345220a566ac77`.

- First line: `-- supabase/checks/preview-mw1a-votes-messages.sql | 338 lines | last line: -- end of preview-mw1a-votes-messages.sql`
- Last line: `-- end of preview-mw1a-votes-messages.sql`

It is built like the other checks:
- one read-only SELECT, with no `$` and one `;`;
- the shared blocks `project`, `fingerprint`, `counts` and `result`, word for word;
- row 1 checks the project marker; anywhere but feedbox-preview every other row reads "not checked, because check 1 (project) failed", so nothing is shown;
- row 2 checks the migrations fingerprint `f48a2386ba60d5b8353cc684891bdc25` (v1, O2, F6a and CT1; LU1 changed no database).

From row 300 on, every row is a listing, and "PASS" there means only "listed". Times are Pacific, and "2026-12-02" means that Pacific day. The rows:

- **a** (300-390): the idea; every vote on it (name, email, time); what is kept about votes taken back (none, unless a merge);
- **b** (40x): stored `vote_count` next to the number of vote rows;
- **c** (500-590): the board's total and unread messages; every message of 2026-12-02 (name, email, time, read or not, first 80 characters); every message member3@congral.us ever stored, on any board;
- **d** (600-609): that **no refused attempt is recorded anywhere**, because the limits count stored rows and a refused insert leaves nothing; then Bea's and Cal's counts that day against the limits;
- **e** (700-7xx): every vote still in place that a congral.us person made that day, on any idea, with the idea's title;
- **f** (80x): the congral.us people with their names, sign-up and last sign-in times. This shows which address has which name, in case two profiles were mixed up.

How I tested it, on the **local** database only:
- `tests/sql-files.test.ts` passed 83 of 83, including this file's header, footer, shared blocks and read-only rule;
- with the local marker, row 0 read "FAIL: 9 of 9 checks failed", and row 1 read "this project is marked local; this script is for feedbox-preview only, so it showed nothing.";
- with the marker set to feedbox-prod, the same refusal;
- marked feedbox-preview with no MW1 data: PASS, and "NO idea titled "MW1 idea from Bea"…";
- marked feedbox-preview with made-up MW1 data (four congral.us people, Bea's idea, votes by Fred and Cal, one vote by Cal on another idea, Bea's message): every row as expected;
- pasted twice: the same result.

Every change for these tests was inside a transaction that was rolled back. The marker is `local` again, and no congral.us person is left in the local database.

## Step 3: commit and link

- Branch `mw1-check`, commit **`64226b46b136d79234ae32b7fe8cd6c7a4dd2699`**, "MW1a: read-only listing of the MW1 votes and messages on feedbox-preview". One file added, nothing else. Pushed; `origin/mw1-check` is 64226b4.
- **Pinned link:** https://raw.githubusercontent.com/adriatic/triad-feedbox/64226b46b136d79234ae32b7fe8cd6c7a4dd2699/supabase/checks/preview-mw1a-votes-messages.sql. It answers 200 and is byte-for-byte the committed file.
- The push makes Vercel build a new Preview of `mw1-check`, with the same app code. The branch address now points to it.

## Step 4: `scripts/triad-ready.sh` (reads only, run on `mw1-check`)

```
PASS macOS version: macOS 27.2.1 (build 26B131). Information only.
PASS Claude desktop app: running (this check cannot see whether its link to Claude.ai works).
PASS Chrome: running.
PASS Claude Code: installed, version 2.1.333.
PASS Node.js: v24.15.0, the major version 24 that the project's .nvmrc asks for.
PASS Project folder: /Users/nikolajivancic/Work/triad-feedbox is a clone of adriatic/triad-feedbox, on branch mw1-check.
PASS Git working tree: clean; last commit 64226b4 MW1a: read-only listing of the MW1 votes and messages on feedbox-preview. Information only.
PASS Reports folder: /Users/nikolajivancic/CC reports and tasks exists and has write permission (nothing was written); it holds feedbox-inputs and 157 summary-task reports.
PASS Obsidian vault: /Users/nikolajivancic/Obsidian/pact-web and its TRIAD folder (with TRIAD setup.md) exist.
PASS Docker: running (Docker 29.5.2). The local database itself is not looked at.
PASS GitHub sign-in: the stored GitHub sign-in is account adriatic, and it can read adriatic/triad-feedbox.
PASS git over SSH: the project folder can read branch main from GitHub over SSH (Claude Code pushes over SSH; a push was not tried).
PASS Reports branch: cc-reports exists on GitHub (latest commit 0f3d0f9).
PASS Required checks: branch main requires lint typecheck unit db e2e Vercel before a merge.
PASS CI on main: the latest CI run passed (commit 7fb11aa, 2026-12-02T04:27:59Z).
PASS Vercel Production: https://triad-feedbox-delta.vercel.app answers HTTP 200 and the page contains the word Feedbox.
PASS Vercel build of main: Vercel's status on the latest commit of main is success.
PASS Supabase feedbox-preview: the address of project qrbeiveyomidfafivuta answers HTTP 401 and asks for a key, as expected (no key is sent; the database itself is not looked at).
PASS Supabase feedbox-prod: the address of project imlitxtkpvrcmijgdsrw answers HTTP 401 and asks for a key, as expected (no key is sent; the database itself is not looked at).
READY: all 19 checks passed.
```

Afterwards: `git switch main`. The folder is on `main` at `7fb11aadc70e617e6a460419542b5871e56010af`, `## main...origin/main`, with 0 changed files.

## Steps for Nik

All are read-only: nothing in the database changes.

**MW1a-1** On the Mac, in Chrome (your owner profile), open a new tab (⌘T) and go to https://supabase.com/dashboard/project/qrbeiveyomidfafivuta/sql/new
Expected: the Supabase SQL Editor opens. The project name at the top of the page reads **feedbox-preview**, and the address bar contains `qrbeiveyomidfafivuta` (feedbox-prod would be `imlitxtkpvrcmijgdsrw`). If it does not read feedbox-preview, stop here.

Result

**MW1a-2** In the same tab, clear every existing query: click an "Untitled query" tab at the top of the SQL Editor, so its orange dot turns into an ×, and click the ×, which deletes that query. Repeat until no query tab is left.
Expected: no query tab is left, and the top of the page still reads **feedbox-preview**.

Result

**MW1a-3** Open a new tab (⌘T) and go to this pinned link:
https://raw.githubusercontent.com/adriatic/triad-feedbox/64226b46b136d79234ae32b7fe8cd6c7a4dd2699/supabase/checks/preview-mw1a-votes-messages.sql
Expected: a plain text page whose first line is `-- supabase/checks/preview-mw1a-votes-messages.sql | 338 lines | last line: -- end of preview-mw1a-votes-messages.sql`.

Result

**MW1a-4** On that text page press ⌘A and ⌘C. Switch to the Supabase tab (feedbox-preview), click **+ New query**, click into the empty editor and press ⌘V.
Expected: line 1 is `-- supabase/checks/preview-mw1a-votes-messages.sql | 338 lines | last line: -- end of preview-mw1a-votes-messages.sql`, and, scrolled to the end, line 338 is `-- end of preview-mw1a-votes-messages.sql`. If either does not match, close that query tab with its × and do this step again.

Result

**MW1a-5** (read-only.) In the same Supabase tab, click **Run**.
Expected: row 0 reads **"PASS: all N checks passed."**, where N is the number of rows after row 0. Row 1 reads "PASS: this project is marked feedbox-preview, as expected.", and row 2 names the fingerprint `f48a2386ba60d5b8353cc684891bdc25`. Rows 300 onwards are the listing. If row 0 says FAIL, stop and send all rows to Claude.ai.

Result

**MW1a-6** Send every row to Claude.ai, with the full text of the `message` column; the rows are long. If the results area offers an export such as "Copy as markdown" or "Download CSV", use it and paste the result into the tracker. I have not seen that menu, so I cannot name the exact button. Otherwise, take screenshots (⌘⇧4, drag over the rows), scrolling until the last row, and click any cell whose text is cut off to see all of it.
Expected: rows 0, 1, 2, then 300 onwards up to the "f. person" rows.

Result

## Decisions for Nik

1. **Look at feedbox-preview's API logs for Cal's requests before they expire.** Your decision. The database keeps no record of a refused or lost request, but Supabase's own request logs (dashboard, Logs) show each request to `/rest/v1/votes`, `/rest/v1/rpc/remove_my_vote` and `/rest/v1/messages` with its time and status code. They are kept only for a limited time, which depends on the plan; I have not checked feedbox-preview's plan or how long it keeps them. My recommendation: yes, today, as a read-only step in the next task. Claude.ai can write the exact clicks once the script's result is in. Vercel's request logs for the Preview are probably already gone (Vercel keeps them only briefly, depending on the plan).
2. **Run the script only as is, or also repeat steps MW1-19 to MW1-21 with the members' boards sorted Newest?** Your decision. My recommendation: first the script. If part **e** shows Cal's first vote on another idea, the repeat is not needed. If it shows no such vote, a short repeat with Cal sorted Newest, and a screenshot of Cal's list before he clicks, separates reading (b) from (c).
