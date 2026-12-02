# Task MW1: a Preview for the several-members check (no code change)

Date: 2026-12-02. Done by Claude Code on the Mac, following Nik's decisions MW1-D1 (8:18 AM), MW1-D2 and MW1-D3 (8:31 AM). Nothing was run against a hosted database, and no dashboard setting was changed. No pull request was opened and nothing was merged. The local folder is back on `main` at 7fb11aa and clean.

## Summary

- Branch **`mw1-check`** is at **`4563ab2e7bd59871f1d038ec3b50db4d6b9a5c9e`**: one empty commit on `main` (tag lu1, 7fb11aa), with no file changes. It is pushed.
- Vercel's Preview is **Ready**. Branch address: **https://triad-feedbox-git-mw1-check-nikolaj-ivancics-projects.vercel.app**. Vercel's own page for the deployment: https://vercel.com/nikolaj-ivancics-projects/triad-feedbox/ALXyzZMdPuUYAWK4udiyw2k2p5yb
- **I could not get the deployment address** (the `triad-feedbox-<code>-nikolaj-ivancics-projects.vercel.app` one). GitHub has no deployment record for this commit, there is no pull request for Vercel's bot to comment on, and the Vercel CLI is not installed. Getting it any other way needs a Vercel sign-in, and CLAUDE.md forbids looking for other credentials. It is shown on the Vercel page linked above.
- **I could not fetch the Preview's pages, so I could not read the Supabase address out of them.** Vercel answers every request with a 302 to its sign-in (Standard Protection). What the repository records, and what Nik will see, is in step 4.
- The four-window check can work. The main risks are below under "What could make the four-window check fail or confuse": the sign-in emails, which window each link is opened in, the board not showing who posted what, an idea's own page not updating, and Chrome possibly pausing a covered owner window.

## Step 1: before

`main`, `origin/main` and `lu1^{commit}` are all `7fb11aadc70e617e6a460419542b5871e56010af`. The local folder was on `main`, level with `origin/main`, with 0 changed files.

## Step 2: the branch

`git switch -c mw1-check`, then one `git commit --allow-empty` with the message "MW1: Preview for the several-members check (no code change)", then `git push -u origin mw1-check`. `git ls-remote origin mw1-check` gives `4563ab2e7bd59871f1d038ec3b50db4d6b9a5c9e`. `git diff --stat main mw1-check` is empty. No pull request was opened.

CI also ran on the branch push (run 46926660148) and succeeded (see "CI on the branch" below).

## Step 3: the Preview

| item | result |
|---|---|
| Vercel's status on 4563ab2 | **success**, "Deployment has completed" at 2026-12-02T16:34:19Z (pending since 16:33:58Z) |
| Branch address | https://triad-feedbox-git-mw1-check-nikolaj-ivancics-projects.vercel.app. A plain request answers **302** to `https://vercel.com/sso-api?...`, which is Vercel's sign-in. This is as expected for a Preview (Standard Protection). |
| Deployment address | **not available to me** (see Summary). It is on https://vercel.com/nikolaj-ivancics-projects/triad-feedbox/ALXyzZMdPuUYAWK4udiyw2k2p5yb under "Domains". |

## Step 4: feedbox-preview, not feedbox-prod

What I could show without signing in to anything:

- **The record (CLAUDE.md, "App settings on Vercel"):** for the environment **Preview**, `NEXT_PUBLIC_SUPABASE_URL` is feedbox-preview's Project URL, `https://qrbeiveyomidfafivuta.supabase.co`, and `FEEDBOX_BOARD_SLUG` is `lumen`. For **Production** they are feedbox-prod (`https://imlitxtkpvrcmijgdsrw.supabase.co`) and `feedbox`. Nik added both on 2026-11-15 at 6:39 PM.
- **This build is a Preview, not Production:** Vercel builds Production only from `main`, and `mw1-check` is a different branch. The address also has the Preview form `triad-feedbox-git-<branch>-…`, not `triad-feedbox-delta.vercel.app`.
- **Both public project addresses answer** (`triad-ready.sh`, step 6): `qrbeiveyomidfafivuta` (feedbox-preview) and `imlitxtkpvrcmijgdsrw` (feedbox-prod) each answer HTTP 401 without a key.
- **What I could not show:** the address actually built into this Preview. Reading it from the Preview's pages needs the Vercel sign-in (or the shareable link), which I do not have. No key of any kind was read or printed.
- **How Nik will see it on screen:** the Preview shows the board **Lumen** ("What should Lumen do next?"). Lumen exists only in feedbox-preview (`supabase/seed.sql`); feedbox-prod holds the board **Feedbox**. A window showing "What should Feedbox do next?" is Production.

## Step 5: answers from the repository

**a. Can a new email address sign in to feedbox-preview and become a member, and what does it see the first time?**
Yes. In the record, feedbox-preview has "Allow new users to sign up" on and "Confirm email" on, and `app/sign-in/actions.ts` calls `signInWithOtp` with `shouldCreateUser: true`. This is what a new address sees:

1. It gets the email **"Your first Feedbox sign-in link"** (template `confirmation.html`): "This is your first sign-in, so this link also confirms your email address… It works once and expires in 15 minutes." Later sign-ins get "Your Feedbox sign-in link".
2. The link opens `/auth/confirm` on the address the person signed in from (`lib/supabase/site.ts`: a Preview has no `NEXT_PUBLIC_SITE_URL`, so it uses the address in use). The sign-in completes only when the button there is pressed.
3. `proxy.ts` then sends a person without a name to **`/welcome`**: heading "Welcome to Lumen", "One thing before you start: the name people see next to your ideas and comments.", a field **"Name shown with your ideas"** (2 to 40 characters, "Your email address is never shown.") and a button.

The page is called "Name shown with your ideas", not "Name shown to others". Posting needs that name (`has_display_name()` in the policies).

Both addresses fit feedbox-preview's Redirect URLs pattern `https://triad-feedbox-*-nikolaj-ivancics-projects.vercel.app/**`: the branch address and the deployment address.

**b. How many sign-in emails per hour?**
From the record (checked by Nik 2026-11-16 9:13 PM): **30 emails per hour** for the whole project, and **60 seconds minimum** between two emails to the same address. Sign-ins for four people take about 4 to 8 emails (a first sign-in plus maybe one retry each), well under 30. Asking twice for the same address within 60 seconds is refused. Each link works once and expires after 15 minutes (OTP expiration 900 seconds).

**c. Which owner pages update without a reload, for which member actions, and how often?**
`lib/live/words.ts`: `LIVE_PATHS = ["/", "/messages"]`. `components/Header.tsx` mounts `LiveUpdates` only for an owner on those two pages. When the change marker differs, it calls `router.refresh()`.

| member action | board `/` | Messages `/messages` | header "Messages (n)" |
|---|---|---|---|
| new idea | yes: the row appears and the tab count goes up | refreshes, nothing visible changes | no change |
| vote | yes: the idea's count goes up | — | — |
| vote taken back | yes: the count goes down | — | — |
| comment | yes: the row's "n comments" goes up | — | — |
| message | refreshes; no message is shown on the board | yes: the message appears | yes: the unread count goes up (on `/` and `/messages`) |

- **How often** (`lib/live/poller.ts`): while the tab is visible, it asks at once, then **5 seconds after each answer**, so a change shows within about 5 to 6 seconds. While the tab is hidden it sends no requests, and it asks at once when the tab is shown again. After 3 failed requests in a row it shows one line: "Live updates are paused. They start again on their own when Feedbox can be reached."
- **Not live:** an idea's own page `/ideas/<id>` (comments, "Posted by", owner tools), `/changelog` and every other page update only on a reload or when opened again.
- One case the marker does not show (`lib/live/marker.ts`): one person takes back a vote and another votes on the same idea within the same 5 seconds. The count is unchanged, so nothing on the page changes.

**d. Can the owner tell the three members apart on those pages?**
- **Board `/`: no.** A row shows the vote count, title, status, the first line of the text and "n comments", but no author name (`app/page.tsx`).
- **Messages `/messages`: yes.** Each message shows the sender's name **and** the email address they sign in with.
- **An idea's own page: yes**, "Posted by <name>" and each comment's author name. But that page is not live: the owner must reload it.
- **Votes: never.** The owner cannot read other people's votes (policy `votes_read_own`), only the counts.
- **Names are not unique** (the only rule is 2 to 40 characters), so two members may pick the same name.

## Step 6: `scripts/triad-ready.sh` (reads only)

This ran on branch `mw1-check`, before switching back:

```
PASS macOS version: macOS 27.2.1 (build 26B131). Information only.
PASS Claude desktop app: running (this check cannot see whether its link to Claude.ai works).
PASS Chrome: running.
PASS Claude Code: installed, version 2.1.333.
PASS Node.js: v24.15.0, the major version 24 that the project's .nvmrc asks for.
PASS Project folder: /Users/nikolajivancic/Work/triad-feedbox is a clone of adriatic/triad-feedbox, on branch mw1-check.
PASS Git working tree: clean; last commit 4563ab2 MW1: Preview for the several-members check (no code change). Information only.
PASS Reports folder: /Users/nikolajivancic/CC reports and tasks exists and has write permission (nothing was written); it holds feedbox-inputs and 156 summary-task reports.
PASS Obsidian vault: /Users/nikolajivancic/Obsidian/pact-web and its TRIAD folder (with TRIAD setup.md) exist.
PASS Docker: running (Docker 29.5.2). The local database itself is not looked at.
PASS GitHub sign-in: the stored GitHub sign-in is account adriatic, and it can read adriatic/triad-feedbox.
PASS git over SSH: the project folder can read branch main from GitHub over SSH (Claude Code pushes over SSH; a push was not tried).
PASS Reports branch: cc-reports exists on GitHub (latest commit e1d1d69).
PASS Required checks: branch main requires lint typecheck unit db e2e Vercel before a merge.
PASS CI on main: the latest CI run passed (commit 7fb11aa, 2026-12-02T04:27:59Z).
PASS Vercel Production: https://triad-feedbox-delta.vercel.app answers HTTP 200 and the page contains the word Feedbox.
PASS Vercel build of main: Vercel's status on the latest commit of main is success.
PASS Supabase feedbox-preview: the address of project qrbeiveyomidfafivuta answers HTTP 401 and asks for a key, as expected (no key is sent; the database itself is not looked at).
PASS Supabase feedbox-prod: the address of project imlitxtkpvrcmijgdsrw answers HTTP 401 and asks for a key, as expected (no key is sent; the database itself is not looked at).
READY: all 19 checks passed.
```

Afterwards: `git switch main`. The folder is on `main` at `7fb11aadc70e617e6a460419542b5871e56010af`, `## main...origin/main`, with 0 changed files.

## CI on the branch

The push run 46926660148 on 4563ab2 completed with **success**: lint, typecheck, unit, db and e2e all succeeded. That is expected, since the files are identical to `main`.

## What could make the four-window check fail or confuse

1. **Opening a sign-in link in the wrong window.** A person is signed in in the Chrome profile where the email's link is opened and its button pressed. If the mailbox for member-1 and member-2 is open in another profile (for example the owner's), the member is signed in there instead. Copy each link into the address bar of that member's own profile.
2. **The Vercel wall in the members' profiles.** The shareable link (MW1-D2) lets a profile past Vercel's sign-in for the address it was made for. The sign-in email links back to the same address the person signed in from, so each member should open the shareable link first, then sign in from that same address, in that same profile. A link opened in a profile that has not opened the shareable link lands on Vercel's sign-in page. I have not seen a Vercel shareable link here, so I cannot say whether it is made for the branch address or the deployment address. Either one works with Supabase's Redirect URLs.
3. **Email timing.** There is a 60-second minimum between two emails to the same address, so a quick second "send again" is refused. A link expires after 15 minutes and works once. The project allows 30 emails per hour, which is plenty for four people.
4. **The board does not say who did what.** To see that a given member acted, use Messages (name and email) or open the idea's own page. That page does not update by itself: reload it.
5. **The owner window may pause when covered.** Updates stop while Chrome reports the tab as hidden, and resume at once when it is visible again. Chrome on macOS may report a window as hidden when other windows cover it completely. **I have not verified this.** If the owner's window sits fully behind three member windows, a change may only show when it comes to the front. Keep part of the owner's window uncovered.
6. **Up to about 5 seconds' delay** before a change shows on the owner's board or Messages.
7. **Similar names.** member@congral.us is already "Fred J." (as stated in the task; I did not look at the database). Names are not unique, so give member-1 and member-2 clearly different names.
8. **Posting limits per member per hour:** 5 ideas, 30 comments, 100 votes, 5 messages (migrations `feedbox_v1` and `messages`). A sixth idea or message within the hour is refused.
9. **Voting:** a member can vote on any idea that is not hidden and not merged (`canVoteOn`), including their own.

## Steps for Nik

None in this task.

## Decisions for Nik

1. **The deployment address and a direct check of the database the Preview uses.** Your decision: either accept the record plus the board name "Lumen" on screen as proof that the Preview uses feedbox-preview, or have a later task check it directly. A direct check needs the shareable link of MW1-D2: Claude Code could open it read-only and find `qrbeiveyomidfafivuta` in the page's code. My recommendation: accept "Lumen" on screen. Only feedbox-preview has that board, so a wrong database would show "Feedbox" instead and be obvious at once.
2. **Delete the branch `mw1-check` after the check?** Your decision. My recommendation: yes, in the task that follows the check. It holds only an empty commit, and no pull request should come from it.
