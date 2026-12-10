-- Editing an idea (task EDIT1): who may (an owner always; the author only
-- while the idea is Open, not merged and not hidden), the limits, what
-- changes (only the title, the details and the edit time), and that the
-- live-updates marker and the similar-ideas search notice an edit.
begin;
\ir _helpers.psql
select no_plan();

select tests.board('e1');
select tests.board('e2');
select tests.person('own', 'Owen');
select tests.person('ana', 'Ana');
select tests.person('sam', 'Sam');
insert into public.board_owners (board_id, user_id) values (tests.board_id('e1'), tests.id('own'));
select tests.idea('e1', 'ana', 'Ana open idea');
select tests.idea('e1', 'ana', 'Ana planned idea', 'planned');
select tests.idea('e1', 'ana', 'Ana building idea', 'building');
select tests.idea('e1', 'ana', 'Ana shipped idea', 'shipped');
select tests.idea('e1', 'ana', 'Ana duplicate idea');
select tests.idea('e1', 'sam', 'Sam original idea');
select tests.idea('e1', 'ana', 'Ana hidden idea');
select tests.idea('e2', 'ana', 'Ana idea on another board');
insert into public.votes (idea_id, user_id) values (tests.idea_id('Ana open idea'), tests.id('sam'));
insert into public.comments (idea_id, author_id, body) values (tests.idea_id('Ana open idea'), tests.id('sam'), 'A comment stays');

-- Everything of an idea except what an edit may change, to compare before and after.
create function tests.idea_rest(p_title text) returns jsonb language sql stable security definer as $$
  select to_jsonb(i) - 'title' - 'body' - 'edited_at' - 'updated_at' from public.ideas i where i.id = tests.idea_id(p_title);
$$;
create function tests.idea_row(p_id bigint) returns public.ideas language sql stable security definer as $$
  select * from public.ideas where id = p_id;
$$;
grant execute on all functions in schema tests to anon, authenticated;

-- A merged and a hidden idea, made by the owner.
select tests.as_person('own');
select public.merge_ideas(tests.idea_id('Ana duplicate idea'), tests.idea_id('Sam original idea'));
select public.hide_idea(tests.idea_id('Ana hidden idea'));
reset role;

-- ---------------------------------------------------------------------------
-- 1. The column, the function and who may call it
-- ---------------------------------------------------------------------------
select has_column('public', 'ideas', 'edited_at', 'ideas have an edited_at column');
select col_type_is('public', 'ideas', 'edited_at', 'timestamp with time zone', 'ideas.edited_at is a time');
select col_is_null('public', 'ideas', 'edited_at', 'ideas.edited_at may be empty (never edited)');
select is((select count(*)::int from public.ideas where edited_at is not null), 0, 'no idea starts as edited');
select function_returns('public', 'edit_idea', array['bigint', 'text', 'text'], 'timestamp with time zone', 'edit_idea(id, title, details) returns the edit time');
select is_definer('public', 'edit_idea', array['bigint', 'text', 'text'], 'edit_idea is security definer');
select ok(has_function_privilege('authenticated', 'public.edit_idea(bigint, text, text)', 'EXECUTE'), 'a signed-in person may call edit_idea');
select ok(not has_function_privilege('anon', 'public.edit_idea(bigint, text, text)', 'EXECUTE'), 'a visitor may not call edit_idea');
select ok(not has_table_privilege('authenticated', 'public.ideas', 'UPDATE'), 'signed-in people still have no update right on ideas');
select ok(not has_any_column_privilege('authenticated', 'public.ideas', 'UPDATE'), 'not on any column of ideas either');

-- ---------------------------------------------------------------------------
-- 2. The author, on their own Open idea
-- ---------------------------------------------------------------------------
select tests.idea_rest('Ana open idea') as before_rest \gset
select tests.as_person('ana');
select isnt((select public.edit_idea(tests.idea_id('Ana open idea'), '  Ana   edited   idea ', 'New details.')), null,
  'the author edits their own Open idea and gets the edit time');
reset role;
select is((select title from public.ideas where id = tests.idea_id('Ana edited idea')), 'Ana edited idea',
  'the title is stored on one line, single spaces, trimmed');
select is((select body from public.ideas where title = 'Ana edited idea'), 'New details.', 'the details are stored');
select isnt((select edited_at from public.ideas where title = 'Ana edited idea'), null, 'edited_at is set');
select is(tests.idea_rest('Ana edited idea'), :'before_rest'::jsonb,
  'nothing else changed: status, votes, comments, author, board, merge, hiding, times and key are as before');
select is((select vote_count from public.ideas where title = 'Ana edited idea'), 2, 'the votes are untouched (the author''s and Sam''s)');
select is((select count(*)::int from public.comments where idea_id = tests.idea_id('Ana edited idea')), 1, 'the comment is untouched');

-- The same text again changes nothing: a retry does no harm.
select (select edited_at from public.ideas where title = 'Ana edited idea') as first_edit \gset
select tests.as_person('ana');
select is((select public.edit_idea(tests.idea_id('Ana edited idea'), 'Ana edited idea', 'New details.')), :'first_edit'::timestamptz,
  'the same text again returns the same edit time');
reset role;
select is((select edited_at from public.ideas where title = 'Ana edited idea'), :'first_edit'::timestamptz, 'and edited_at is unchanged');

-- On an idea never edited, the same text leaves it never edited.
select tests.as_person('sam');
select is((select public.edit_idea(tests.idea_id('Sam original idea'), 'Sam original idea', '')), null::timestamptz,
  'the same text on a never-edited idea returns no edit time');
reset role;
select is((select edited_at from public.ideas where title = 'Sam original idea'), null, 'and it stays not edited');

-- ---------------------------------------------------------------------------
-- 3. The author is refused once the idea is not Open, is merged or is hidden
-- ---------------------------------------------------------------------------
select tests.as_person('ana');
select throws_ok($$ select public.edit_idea(tests.idea_id('Ana planned idea'), 'Ana planned changed', '') $$,
  '42501', 'This idea is no longer Open, so only an owner can edit it now.', 'the author is refused on a Planned idea');
select throws_ok($$ select public.edit_idea(tests.idea_id('Ana building idea'), 'Ana building changed', '') $$,
  '42501', 'This idea is no longer Open, so only an owner can edit it now.', 'the author is refused on a Building idea');
select throws_ok($$ select public.edit_idea(tests.idea_id('Ana shipped idea'), 'Ana shipped changed', '') $$,
  '42501', 'This idea is no longer Open, so only an owner can edit it now.', 'the author is refused on a Shipped idea');
select throws_ok($$ select public.edit_idea(tests.idea_id('Ana duplicate idea'), 'Ana duplicate changed', '') $$,
  '42501', 'This idea has been merged into another idea, so only an owner can edit it now.', 'the author is refused on a merged idea');
select throws_ok($$ select public.edit_idea(tests.idea_id('Ana hidden idea'), 'Ana hidden changed', '') $$,
  'P0002', 'This idea no longer exists.', 'the author is refused on a hidden idea (it is not shown to them)');
reset role;
select is((select count(*)::int from public.ideas where title like 'Ana % changed'), 0, 'none of the refused edits changed a title');

-- ---------------------------------------------------------------------------
-- 4. Another member, a visitor, an owner of another board
-- ---------------------------------------------------------------------------
select tests.as_person('sam');
select throws_ok($$ select public.edit_idea(tests.idea_id('Ana edited idea'), 'Sam changed it', '') $$,
  '42501', 'Only the idea''s author or an owner of this board can edit it.', 'another member is refused');
reset role;
select tests.as_visitor();
select throws_ok($$ select public.edit_idea(tests.idea_id('Ana edited idea'), 'A visitor changed it', '') $$,
  '42501', null, 'a visitor is refused (no right to call the function)');
reset role;
select tests.as_person('own');
select throws_ok($$ select public.edit_idea(tests.idea_id('Ana idea on another board'), 'Owen changed it', '') $$,
  '42501', 'Only the idea''s author or an owner of this board can edit it.', 'an owner of one board cannot edit an idea of another board');
select throws_ok($$ select public.edit_idea(999999999, 'No such idea', '') $$,
  'P0002', 'This idea no longer exists.', 'an idea that does not exist');
reset role;
select is((select count(*)::int from public.ideas where title in ('Sam changed it', 'A visitor changed it', 'Owen changed it')), 0,
  'none of these changed a title');

-- ---------------------------------------------------------------------------
-- 5. An owner, on any stage, merged or hidden
-- ---------------------------------------------------------------------------
select tests.as_person('own');
select lives_ok($$ select public.edit_idea(tests.idea_id('Ana planned idea'), 'Owner edits planned', 'by the owner') $$, 'an owner edits a Planned idea');
select lives_ok($$ select public.edit_idea(tests.idea_id('Ana building idea'), 'Owner edits building', '') $$, 'an owner edits a Building idea');
select lives_ok($$ select public.edit_idea(tests.idea_id('Ana shipped idea'), 'Owner edits shipped', '') $$, 'an owner edits a Shipped idea');
select lives_ok($$ select public.edit_idea(tests.idea_id('Ana duplicate idea'), 'Owner edits merged', '') $$, 'an owner edits a merged idea');
select lives_ok($$ select public.edit_idea(tests.idea_id('Ana hidden idea'), 'Owner edits hidden', '') $$, 'an owner edits a hidden idea');
select lives_ok($$ select public.edit_idea(tests.idea_id('Ana edited idea'), 'Owner edits open', 'Owner details.') $$, 'an owner edits an Open idea');
reset role;
select results_eq(
  $$ select title, status::text, merged_into_id is not null, hidden_at is not null, author_id = tests.id('ana')
     from public.ideas where title like 'Owner edits %' order by title $$,
  $$ values ('Owner edits building', 'building', false, false, true),
            ('Owner edits hidden', 'open', false, true, true),
            ('Owner edits merged', 'open', true, false, true),
            ('Owner edits open', 'open', false, false, true),
            ('Owner edits planned', 'planned', false, false, true),
            ('Owner edits shipped', 'shipped', false, false, true) $$,
  'each owner edit changed the title only: stage, merge, hiding and author are as before');

-- ---------------------------------------------------------------------------
-- 6. The limits, the same as posting
-- ---------------------------------------------------------------------------
select tests.as_person('own');
select throws_ok($$ select public.edit_idea(tests.idea_id('Owner edits open'), '  abc ', '') $$,
  '23514', 'The title needs at least 4 characters.', 'a title under 4 characters is refused');
select throws_ok($$ select public.edit_idea(tests.idea_id('Owner edits open'), repeat('x', 121), '') $$,
  '23514', 'The title can have at most 120 characters (now 121).', 'a title over 120 characters is refused');
select throws_ok($$ select public.edit_idea(tests.idea_id('Owner edits open'), 'Owner edits open', repeat('d', 4001)) $$,
  '23514', 'The details can have at most 4000 characters (now 4001).', 'details over 4,000 characters are refused');
select lives_ok($$ select public.edit_idea(tests.idea_id('Owner edits open'), repeat('y', 120), repeat('d', 4000)) $$,
  'a title of 120 and details of 4,000 characters are accepted');
select lives_ok($$ select public.edit_idea(tests.idea_id(repeat('y', 120)), 'Owner edits open', null) $$,
  'no details (null) are stored as empty details');
reset role;
select is((select body from public.ideas where title = 'Owner edits open'), '', 'empty details');

-- ---------------------------------------------------------------------------
-- 7. Live updates and the similar-ideas search notice an edit
-- ---------------------------------------------------------------------------
select (select updated_at from public.ideas where title = 'Owner edits open') as updated_before \gset
update public.ideas set updated_at = updated_at - interval '1 minute' where title = 'Owner edits open';
select tests.as_person('own');
select public.edit_idea(tests.idea_id('Owner edits open'), 'Calendar sync for teams', '');
reset role;
select ok((select updated_at from public.ideas where title = 'Calendar sync for teams') > :'updated_before'::timestamptz - interval '1 minute',
  'updated_at moves with an edit, so the live-updates marker changes');
select tests.as_visitor();
select ok(exists (select 1 from public.similar_ideas(tests.board_id('e1'), 'calendar sync', 5, false) where title = 'Calendar sync for teams'),
  'the similar-ideas search finds the new title');
select ok(not exists (select 1 from public.similar_ideas(tests.board_id('e1'), 'owner edits open', 5, false) where title = 'Owner edits open'),
  'and no longer the old one');
reset role;

select * from finish();
rollback;
