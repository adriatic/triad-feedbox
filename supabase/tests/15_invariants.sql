-- The rules in docs/INVARIANTS.md that no other test proved (task OSF4).
-- Rule 2: nothing is lost in a merge, not even a comment an owner has hidden;
-- rule 3: undoing the merge gives it back as it was, still hidden.
begin;
\ir _helpers.psql
select no_plan();

select tests.board('b1');
select tests.person('ana', 'Ana');
select tests.person('sam', 'Sam');
select tests.person('kim', 'Kim');
insert into public.board_owners (board_id, user_id) values (tests.board_id('b1'), tests.id('ana'));

select tests.idea('b1', 'sam', 'Source with a hidden comment');
select tests.idea('b1', 'kim', 'Target idea');
insert into public.comments (idea_id, author_id, body) values
  (tests.idea_id('Source with a hidden comment'), tests.id('kim'), 'A visible comment.'),
  (tests.idea_id('Source with a hidden comment'), tests.id('sam'), 'A hidden comment.');
update public.comments set hidden_at = now() where body = 'A hidden comment.';

-- The merge moves every comment of the source, the hidden one too, and keeps it hidden.
select tests.as_person('ana');
select lives_ok($$ select public.merge_ideas(tests.idea_id('Source with a hidden comment'), tests.idea_id('Target idea')) $$,
  'the owner merges the idea with a hidden comment');
reset role;
select results_eq($$ select body, hidden_at is not null, moved_from_idea_id from public.comments where idea_id = tests.idea_id('Target idea') order by id $$,
  $$ values ('A visible comment.', false, tests.idea_id('Source with a hidden comment')),
            ('A hidden comment.', true, tests.idea_id('Source with a hidden comment')) $$,
  'both comments are on the target, the hidden one still hidden');
select is_empty($$ select 1 from public.comments where idea_id = tests.idea_id('Source with a hidden comment') $$,
  'no comment is left behind on the merged idea');
select results_eq($$ select comment_count from public.ideas where id = tests.idea_id('Target idea') $$,
  $$ values (1) $$, 'the target counts only the visible comment');

-- Undoing the merge gives both back to the source, the hidden one still hidden.
select tests.as_person('ana');
select lives_ok($$ select public.undo_merge((select m.id from public.idea_merges m where m.source_id = tests.idea_id('Source with a hidden comment'))) $$,
  'the owner undoes the merge');
reset role;
select results_eq($$ select body, hidden_at is not null from public.comments where idea_id = tests.idea_id('Source with a hidden comment') order by id $$,
  $$ values ('A visible comment.', false), ('A hidden comment.', true) $$,
  'after the undo both comments are back on the source, the hidden one still hidden');

select * from finish();
rollback;
