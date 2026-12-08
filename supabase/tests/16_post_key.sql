-- An idea or a comment posted twice is stored once (task OSF4c, as task OSF3
-- for messages): the key the forms send, its unique index per person, the
-- right to write it, and how a retry meets the triggers and the rate limit.
begin;
\ir _helpers.psql
select no_plan();

select tests.board('b1');
select tests.person('ana', 'Ana');
select tests.person('sam', 'Sam');
select tests.person('kim', 'Kim');
insert into public.board_owners (board_id, user_id) values (tests.board_id('b1'), tests.id('ana'));
select tests.idea('b1', 'ana', 'An idea to comment on');

create function tests.ideas_titled(p_title text) returns bigint language sql stable security definer as $$
  select count(*) from public.ideas where title = p_title;
$$;
create function tests.comments_saying(p_body text) returns bigint language sql stable security definer as $$
  select count(*) from public.comments where body = p_body;
$$;
grant execute on all functions in schema tests to anon, authenticated;

-- ---------------------------------------------------------------------------
-- 1. The columns, the indexes and the right to write them
-- ---------------------------------------------------------------------------
select has_column('public', 'ideas', 'client_key', 'ideas have a client_key column');
select col_type_is('public', 'ideas', 'client_key', 'uuid', 'ideas.client_key is a uuid');
select col_is_null('public', 'ideas', 'client_key', 'ideas.client_key may be empty (old rows, and posts without a key)');
select has_column('public', 'comments', 'client_key', 'comments have a client_key column');
select col_type_is('public', 'comments', 'client_key', 'uuid', 'comments.client_key is a uuid');
select col_is_null('public', 'comments', 'client_key', 'comments.client_key may be empty');
select is((select indexdef from pg_indexes where schemaname = 'public' and indexname = 'ideas_author_client_key_idx'),
  'CREATE UNIQUE INDEX ideas_author_client_key_idx ON public.ideas USING btree (author_id, client_key) WHERE (client_key IS NOT NULL)',
  'one idea key per person: a unique index on (author_id, client_key) for rows with a key');
select is((select indexdef from pg_indexes where schemaname = 'public' and indexname = 'comments_author_client_key_idx'),
  'CREATE UNIQUE INDEX comments_author_client_key_idx ON public.comments USING btree (author_id, client_key) WHERE (client_key IS NOT NULL)',
  'one comment key per person: a unique index on (author_id, client_key) for rows with a key');
select ok(has_column_privilege('authenticated', 'public.ideas', 'client_key', 'INSERT'), 'a signed-in person may write ideas.client_key');
select ok(has_column_privilege('authenticated', 'public.comments', 'client_key', 'INSERT'), 'a signed-in person may write comments.client_key');
select ok(not has_column_privilege('anon', 'public.ideas', 'client_key', 'INSERT'), 'a visitor may not write ideas.client_key');
select ok(not has_column_privilege('anon', 'public.comments', 'client_key', 'INSERT'), 'a visitor may not write comments.client_key');

-- ---------------------------------------------------------------------------
-- 2. The same key twice from the same person: one idea, one vote
-- ---------------------------------------------------------------------------
select tests.as_person('sam');
select lives_ok($$ insert into public.ideas (board_id, title, client_key) values (tests.board_id('b1'), 'Sam posts once', '0f8fad5b-d9cb-469f-a165-70867728950e') $$,
  'Sam posts an idea with a key');
select throws_ok($$ insert into public.ideas (board_id, title, client_key) values (tests.board_id('b1'), 'Sam posts once', '0f8fad5b-d9cb-469f-a165-70867728950e') $$,
  '23505', null, 'the same key again from Sam is refused (the app reports it as posted)');
select results_eq($$ select id from public.ideas where author_id = tests.id('sam') and client_key = '0f8fad5b-d9cb-469f-a165-70867728950e' $$,
  $$ select id from public.ideas where title = 'Sam posts once' $$, 'Sam finds the stored idea by its key (the app goes to its page)');
reset role;
select is(tests.ideas_titled('Sam posts once'), 1::bigint, 'so the idea is stored once');
select results_eq($$ select vote_count from public.ideas where title = 'Sam posts once' $$, $$ values (1) $$,
  'and it has one vote, its author''s: the refused retry cast no second vote');

-- ---------------------------------------------------------------------------
-- 3. The same key twice from the same person: one comment
-- ---------------------------------------------------------------------------
select tests.as_person('sam');
select lives_ok($$ insert into public.comments (idea_id, body, client_key) values (tests.idea_id('An idea to comment on'), 'Sam comments once', '7c9e6679-7425-40de-944b-e07fc1f90ae7') $$,
  'Sam comments with a key');
select throws_ok($$ insert into public.comments (idea_id, body, client_key) values (tests.idea_id('An idea to comment on'), 'Sam comments once', '7c9e6679-7425-40de-944b-e07fc1f90ae7') $$,
  '23505', null, 'the same key again from Sam is refused (the app reports it as posted)');
reset role;
select is(tests.comments_saying('Sam comments once'), 1::bigint, 'so the comment is stored once');
select results_eq($$ select comment_count from public.ideas where title = 'An idea to comment on' $$, $$ values (1) $$,
  'and the idea counts it once');

-- ---------------------------------------------------------------------------
-- 4. Two people may use the same key; posts without a key are not limited by it
-- ---------------------------------------------------------------------------
select tests.as_person('kim');
select lives_ok($$ insert into public.ideas (board_id, title, client_key) values (tests.board_id('b1'), 'Kim with Sam''s key', '0f8fad5b-d9cb-469f-a165-70867728950e') $$,
  'Kim may use the key Sam used, for an idea');
select lives_ok($$ insert into public.comments (idea_id, body, client_key) values (tests.idea_id('An idea to comment on'), 'Kim with Sam''s key', '7c9e6679-7425-40de-944b-e07fc1f90ae7') $$,
  'and for a comment');
select lives_ok($$ insert into public.comments (idea_id, body) values (tests.idea_id('An idea to comment on'), 'Kim without a key') $$,
  'Kim comments without a key');
select lives_ok($$ insert into public.comments (idea_id, body) values (tests.idea_id('An idea to comment on'), 'Kim without a key') $$,
  'and again without a key: a post without a key is stored as before OSF4c');
reset role;
select is(tests.comments_saying('Kim without a key'), 2::bigint, 'both keyless comments are stored');

-- ---------------------------------------------------------------------------
-- 5. The other rules still hold for a post with a key
-- ---------------------------------------------------------------------------
select tests.as_person('sam');
select throws_ok($$ insert into public.ideas (board_id, title, author_id, client_key) values (tests.board_id('b1'), 'As Kim', tests.id('kim'), '3f333df6-90a4-4fda-8dd3-9485d27cee36') $$,
  '42501', null, 'a key does not let anyone post as someone else');
reset role;
select tests.as_visitor();
select throws_ok($$ insert into public.comments (idea_id, body, client_key) values (tests.idea_id('An idea to comment on'), 'A visitor', '3f333df6-90a4-4fda-8dd3-9485d27cee36') $$,
  '42501', null, 'a visitor cannot comment, with or without a key');
reset role;

-- ---------------------------------------------------------------------------
-- 6. A retry and the rate limit (5 ideas per person per hour)
-- ---------------------------------------------------------------------------
-- The rate-limit trigger runs BEFORE INSERT, before the unique index. A retry
-- of an idea that is stored is refused as a duplicate while the person is
-- under the limit; when that idea was their fifth in the hour, the retry
-- meets the limit first. Either way only one row is stored.
select tests.as_person('kim');
select lives_ok($$ insert into public.ideas (board_id, title) values (tests.board_id('b1'), 'Kim 2'), (tests.board_id('b1'), 'Kim 3'), (tests.board_id('b1'), 'Kim 4') $$,
  'Kim posts three more ideas (four in the hour)');
select lives_ok($$ insert into public.ideas (board_id, title, client_key) values (tests.board_id('b1'), 'Kim 5', '9b2d1ca5-4f45-4d33-9c9b-2c4ad1d2b3a4') $$,
  'Kim posts a fifth idea, with a key');
select throws_ok($$ insert into public.ideas (board_id, title, client_key) values (tests.board_id('b1'), 'Kim 5', '9b2d1ca5-4f45-4d33-9c9b-2c4ad1d2b3a4') $$,
  'P0001', null, 'its retry meets the rate limit first');
reset role;
select is(tests.ideas_titled('Kim 5'), 1::bigint, 'the fifth idea is stored once');

select * from finish();
rollback;
