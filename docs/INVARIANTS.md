# What Feedbox always keeps

These are the promises Feedbox makes to the people who use it. Each one is kept by the database or the app, and each is proved by a test that runs in CI on every push. A change that touches one of these rules keeps this file true and its tests passing ([CLAUDE.md](../CLAUDE.md)).

Rules 1 to 9 were asked for in task OSF4. Rules 10 to 12 are further rules the code keeps and people rely on (proposed in task OSF4). Rule 13 came with editing ideas (task EDIT1, decision EDIT1-D1). How each part works is in [ARCHITECTURE.md](ARCHITECTURE.md).

The test suites:
- **db:** pgTAP tests in [`supabase/tests/`](../supabase/tests/), plus [`scripts/test-races.sh`](../scripts/test-races.sh) and [`scripts/test-sql-checks.sh`](../scripts/test-sql-checks.sh).
- **e2e:** Playwright tests in [`e2e/`](../e2e/).
- **unit:** Vitest tests beside the code in `lib/`.

## 1. One vote per person per idea

A person has at most one vote on an idea; a double click, a second tab or a merge never counts them twice.

- **Kept by:**
  - the primary key of `votes` ([v1 migration, lines 98-103](../supabase/migrations/20261113000000_feedbox_v1.sql#L98-L103));
  - `merge_ideas`, which adds a vote on the kept idea only for people who have none there ([merge-undo migration, lines 251-259](../supabase/migrations/20261118120000_merge_undo.sql#L251-L259)).
- **Tests:**
  - db: [`04_votes.sql`](../supabase/tests/04_votes.sql) ("the same person cannot vote twice on one idea"); [`07_merge.sql`](../supabase/tests/07_merge.sql) ("every person who voted on either idea has exactly one vote on the target");
  - e2e: [`screens.spec.ts`](../e2e/screens.spec.ts#L235) ("vote twice gives one vote");
  - unit: [`lib/feedbox/merge.test.ts`](../lib/feedbox/merge.test.ts) ("moves votes so that every person is counted once").

## 2. Nothing is lost when two ideas are merged

When an owner merges an idea into another:
- every vote moves to the kept idea;
- every comment moves too, hidden ones included, and each says where it came from;
- ideas merged earlier into it now point to the kept idea;
- the merged idea stays in the database, and its address leads to the kept idea.

Every merge is written in the merge log, so it can be undone (rule 3).

- **Kept by:** `merge_ideas` ([merge-undo migration, lines 187-274](../supabase/migrations/20261118120000_merge_undo.sql#L187-L274)). It refuses to merge an idea that is in a changelog entry.
- **Tests:**
  - db: [`07_merge.sql`](../supabase/tests/07_merge.sql) ("The merge"); [`12_merge_undo.sql`](../supabase/tests/12_merge_undo.sql) (the log); [`15_invariants.sql`](../supabase/tests/15_invariants.sql) (a hidden comment moves too, still hidden; added in task OSF4); [`08_changelog.sql`](../supabase/tests/08_changelog.sql) ("an idea in a changelog entry cannot be merged away");
  - e2e: [`owner.spec.ts`](../e2e/owner.spec.ts#L67) ("an owner changes the status, merges two ideas and reads the counts").

## 3. Undoing a merge keeps what happened after it

An owner can undo any merge. The merged idea comes back as it was, with its votes and comments. Votes and comments made on the kept idea after the merge stay where they were made. A vote someone took back in the meantime is not given back.

- **Kept by:**
  - `undo_merge` ([merge-undo migration, lines 293-404](../supabase/migrations/20261118120000_merge_undo.sql#L293-L404));
  - `remove_my_vote`, which notes in the merge log a vote taken back after a merge ([lines 139-180](../supabase/migrations/20261118120000_merge_undo.sql#L139-L180)).
- **Tests:**
  - db: [`12_merge_undo.sql`](../supabase/tests/12_merge_undo.sql#L100) (section 1, "In between", and section 2, two merges into one target); [`15_invariants.sql`](../supabase/tests/15_invariants.sql) (a hidden comment comes back, still hidden; added in task OSF4); [`scripts/test-races.sh`](../scripts/test-races.sh) (cases c1 to c5: votes and comments while an undo runs);
  - e2e: [`owner.spec.ts`](../e2e/owner.spec.ts#L218) ("an owner merges and undoes the merge").

## 4. A sign-in link works only once

A sign-in link from the email signs in once. Used again, it says "This sign-in link has expired or was already used. Ask for a new one." Opening the link does not use it up: only pressing **Finish signing in** does. So an email scanner that opens links cannot spend it.

- **Kept by:** Supabase Auth, which spends the token in `verifyOtp` ([`app/auth/confirm/actions.ts`, lines 23-28](../app/auth/confirm/actions.ts#L23-L28)). The page does not sign in on load ([`app/auth/confirm/page.tsx`](../app/auth/confirm/page.tsx)).
- **Tests:** e2e: [`auth.spec.ts`](../e2e/auth.spec.ts#L48) (step 2, "Opening it does NOT sign in"; step 9, "A link works once").

## 5. Nobody becomes an owner from the app

No person can make themselves, or anyone else, an owner through Feedbox. Owners are added only with reviewed SQL in the database:
- a board's first owner with [`supabase/setup/first-owner.sql`](../supabase/setup/first-owner.sql), which refuses when the board already has an owner;
- a further owner with a reviewed script of its own ([README](../README.md#owners)).

- **Kept by:** the table `board_owners` grants app users only reading ([v1 migration, line 764](../supabase/migrations/20261113000000_feedbox_v1.sql#L764)), with a read policy and no other ([lines 828-832](../supabase/migrations/20261113000000_feedbox_v1.sql#L828-L832)).
- **Tests:**
  - db: [`02_boards_profiles_owners.sql`](../supabase/tests/02_boards_profiles_owners.sql#L69-L70) ("a person can never make themselves an owner"); [`01_structure.sql`](../supabase/tests/01_structure.sql) (the exact privileges of every table); [`scripts/test-sql-checks.sh`](../scripts/test-sql-checks.sh) (section S: `first-owner.sql` refuses a second owner and a double paste).

## 6. A message to the owner is read only by the board's owners

A message sent with **Contact the owner** is read only by the owners of the board. Nobody else can read it, not even the person who sent it. The sender's email address is shown only to those owners, next to that person's messages.

- **Kept by:**
  - row-level security on `messages` ([messages migration, lines 202-223](../supabase/migrations/20261119120000_messages.sql#L202-L223));
  - `board_messages`, for owners only ([lines 136-167](../supabase/migrations/20261119120000_messages.sql#L136-L167)).
- **Tests:**
  - db: [`13_messages.sql`](../supabase/tests/13_messages.sql#L85) (section 3, "a member reads no messages, not even their own", "a visitor cannot read messages");
  - e2e: [`messages.spec.ts`](../e2e/messages.spec.ts#L64) (a visitor never reaches Messages) and [line 195](../e2e/messages.spec.ts#L195) (the owner reads the message with the sender's name and email).

## 7. An idea in a changelog entry stays Shipped

Once an idea is listed in a changelog entry, its status stays Shipped. To move it back, an owner first removes it from the entry. Otherwise an owner may move an idea back from Shipped, to correct a mistake.

- **Kept by:** the trigger `ideas_before_update` ([v1 migration, lines 326-356](../supabase/migrations/20261113000000_feedbox_v1.sql#L326-L356)), which holds even for SQL run directly in the database.
- **Tests:**
  - db: [`08_changelog.sql`](../supabase/tests/08_changelog.sql#L109) ("an idea in a changelog entry stays Shipped", "the rule holds even for a direct SQL update by the database owner"); [`06_owner_functions.sql`](../supabase/tests/06_owner_functions.sql#L47) ("the owner may move an idea back, to correct a mistake");
  - unit: [`lib/feedbox/status.test.ts`](../lib/feedbox/status.test.ts#L43).

## 8. A person's text is kept when it was not sent

When Feedbox cannot confirm that a message, an idea or a comment was sent, the text stays in its box and the button can be pressed again, with words that say so. That covers:
- no answer within 10 seconds;
- a broken connection;
- a refusal.

- **Kept by:**
  - [`app/contact/ContactForm.tsx`](../app/contact/ContactForm.tsx), [`app/ideas/new/PostIdeaForm.tsx`](../app/ideas/new/PostIdeaForm.tsx) and [`app/ideas/[id]/CommentForm.tsx`](../app/ideas/%5Bid%5D/CommentForm.tsx), with the 10-second limit of [`lib/feedbox/time-limit.ts`](../lib/feedbox/time-limit.ts);
  - [`components/useAnswerTimeLimit.ts`](../components/useAnswerTimeLimit.ts) (the idea and comment forms' limit, since task OSF4c, and the Edit idea form's, since task EDIT1);
  - each idea and comment form catches a failed request and keeps the text, instead of showing an error page (task OSF4c); so does the Edit idea form, [`app/ideas/[id]/EditIdea.tsx`](../app/ideas/%5Bid%5D/EditIdea.tsx) (task EDIT1).
- **Tests:** e2e:
  - [`messages.spec.ts`](../e2e/messages.spec.ts#L128) (a late answer: the text is kept); [line 81](../e2e/messages.spec.ts#L81) (a refused message is kept);
  - [`members-live.spec.ts`](../e2e/members-live.spec.ts#L597) ("lost messages");
  - [`posts.spec.ts`](../e2e/posts.spec.ts#L52) (an idea: a late answer, line 52; a broken connection, [line 83](../e2e/posts.spec.ts#L83)) and the same for a comment ([line 108](../e2e/posts.spec.ts#L108), [line 147](../e2e/posts.spec.ts#L147)), added in task OSF4c;
  - [`screens.spec.ts`](../e2e/screens.spec.ts#L320) (a refused idea, and a refused comment);
  - [`edit.spec.ts`](../e2e/edit.spec.ts) (an edit: a late answer, and a refusal, keep the text; task EDIT1).

## 9. A message, an idea or a comment sent twice is stored once

If the button is pressed again for the same text, the message, idea or comment is stored once. That happens when the first answer was late, when the connection broke after the post arrived, or with a second click. A changed text is a new post; so is the next comment after one is posted, even with the same words.

- **Kept by:**
  - the form's key per text: [`app/contact/ContactForm.tsx`, line 57](../app/contact/ContactForm.tsx#L57), and `keyFor` in [`components/useAnswerTimeLimit.ts`](../components/useAnswerTimeLimit.ts) for the idea and comment forms;
  - a unique index on (author, key) for each table: [message-key migration, lines 32-36](../supabase/migrations/20261206130000_message_key.sql#L32-L36) and [post-key migration](../supabase/migrations/20261208120000_post_key.sql) (ideas and comments, task OSF4c);
  - `sendMessage` ([`lib/messages/data.ts`, lines 41-42 and 70](../lib/messages/data.ts#L41-L70)), and `insertIdea` and `insertComment` ([`lib/supabase/post-key.ts`](../lib/supabase/post-key.ts)). Each reports a duplicate as sent; a duplicate idea goes to the stored idea's page.
- **Tests:**
  - db: [`14_message_key.sql`](../supabase/tests/14_message_key.sql); [`16_post_key.sql`](../supabase/tests/16_post_key.sql) (ideas and comments; no second vote for a refused idea);
  - unit: [`lib/messages/data.test.ts`](../lib/messages/data.test.ts#L34); [`tests/post-actions.test.ts`](../tests/post-actions.test.ts) (`postIdea` and `addComment` treat a duplicate as posted);
  - e2e: [`messages.spec.ts`](../e2e/messages.spec.ts#L128) ("a Send whose answer is late, then Send again: the message is stored once"); [`posts.spec.ts`](../e2e/posts.spec.ts) (an idea and a comment, each stored once after a late answer or a broken connection and a second press).

## 10. An idea's vote count is always its number of votes (proposed)

The number shown on an idea is always the number of votes it has. Nobody can write the number directly.

- **Kept by:**
  - the trigger `votes_after_change` ([v1 migration, lines 380-398](../supabase/migrations/20261113000000_feedbox_v1.sql#L380-L398));
  - the column grants, which leave `vote_count` out.
- **Tests:** db: [`04_votes.sql`](../supabase/tests/04_votes.sql#L89) ("the count always equals the number of vote rows"); [`03_ideas.sql`](../supabase/tests/03_ideas.sql) ("What nobody writes directly"); [`07_merge.sql`](../supabase/tests/07_merge.sql).

## 11. Who voted for what is private (proposed)

A person sees only their own votes. Nobody else sees them, not even an owner, and not through the merge log either.

- **Kept by:**
  - the policy `votes_read_own` ([v1 migration, lines 846-848](../supabase/migrations/20261113000000_feedbox_v1.sql#L846-L848));
  - `idea_merge_votes`, which has row-level security and no policy ([merge-undo migration](../supabase/migrations/20261118120000_merge_undo.sql)).
- **Tests:** db: [`04_votes.sql`](../supabase/tests/04_votes.sql#L67) ("a person sees only their own votes"); [`12_merge_undo.sql`](../supabase/tests/12_merge_undo.sql#L244) (section 4, "a member cannot read the votes in the log").

## 12. Hidden ideas and comments are seen only by owners (proposed)

An idea or comment an owner hides disappears for everyone else, its author included. It is not counted, and it is not found by search.

- **Kept by:** the policies `ideas_read` and `comments_read` ([v1 migration, lines 836-838 and 866-874](../supabase/migrations/20261113000000_feedbox_v1.sql#L836-L874)).
- **Tests:**
  - db: [`06_owner_functions.sql`](../supabase/tests/06_owner_functions.sql#L73) ("a hidden idea vanishes for visitors", "even for its author"); [`05_comments.sql`](../supabase/tests/05_comments.sql) ("a hidden comment is invisible to others, including its writer"); [`10_similar_ideas.sql`](../supabase/tests/10_similar_ideas.sql) ("hidden ideas are never suggested");
  - e2e: [`owner.spec.ts`](../e2e/owner.spec.ts#L115) ("members and visitors never see them").

## 13. Only an owner, or the author of an Open idea, can change an idea's words

An idea's title and details can be changed only by:
- an owner of its board, at any time;
- its author, while the idea is Open, not merged into another idea and not hidden.

Nobody else can, and an edit changes nothing but the title, the details and the edit time: votes, comments, stage, merge and author stay as they are. Every edit is shown: the idea's page says **Edited** and the date. Comments and changelog entries cannot be edited in the app.

- **Kept by:**
  - the function `edit_idea` ([EDIT1 migration](../supabase/migrations/20261209180000_edit_idea.sql)), security definer, which checks the caller and the limits, and writes only `title`, `body` and `edited_at`;
  - no update right on `ideas` for signed-in people or visitors (the v1 migration's grants, unchanged), so the function is the only way;
  - the Edit idea button only for those allowed (`canEditIdea`, [`lib/feedbox/permissions.ts`](../lib/feedbox/permissions.ts)).
- **Tests:**
  - db: [`17_edit_idea.sql`](../supabase/tests/17_edit_idea.sql) (the owner on every stage, merged and hidden; the author on Open; the author refused on Planned, Building, Shipped, merged and hidden; another member, a visitor and an owner of another board refused; the limits; nothing else changes); [`01_structure.sql`](../supabase/tests/01_structure.sql) (who may call `edit_idea`); [`scripts/test-sql-checks.sh`](../scripts/test-sql-checks.sh) (sections G6 and N4);
  - unit: [`lib/feedbox/permissions.test.ts`](../lib/feedbox/permissions.test.ts) (`canEditIdea`); [`tests/edit-actions.test.ts`](../tests/edit-actions.test.ts) (`editIdea`);
  - e2e: [`edit.spec.ts`](../e2e/edit.spec.ts) (the owner and the author edit; another member and a visitor see no button, and the database refuses the member).
