-- A message sent twice is stored once (task OSF3): the key the contact form
-- sends with a message, its unique index per person, and how a retry meets the
-- insert policy and the rate limit.
begin;
\ir _helpers.psql
select no_plan();

select tests.board('b1');
select tests.person('ana', 'Ana');   -- owner of b1
select tests.person('sam', 'Sam');   -- member
select tests.person('kim', 'Kim');   -- member
insert into public.board_owners (board_id, user_id) values (tests.board_id('b1'), tests.id('ana'));

create function tests.with_key(p_key uuid) returns bigint language sql stable security definer as $$
  select count(*) from public.messages m where m.client_key = p_key;
$$;
create function tests.with_body(p_body text) returns bigint language sql stable security definer as $$
  select count(*) from public.messages m where m.body = p_body;
$$;
grant execute on function tests.with_key(uuid), tests.with_body(text) to anon, authenticated;

-- ---------------------------------------------------------------------------
-- 1. The column and the index
-- ---------------------------------------------------------------------------
select has_column('public', 'messages', 'client_key', 'messages have a client_key column');
select col_type_is('public', 'messages', 'client_key', 'uuid', 'client_key is a uuid');
select col_is_null('public', 'messages', 'client_key', 'client_key may be empty (old rows, and sends without a key)');
select is(
  (select indexdef from pg_indexes where schemaname = 'public' and indexname = 'messages_author_client_key_idx'),
  'CREATE UNIQUE INDEX messages_author_client_key_idx ON public.messages USING btree (author_id, client_key) WHERE (client_key IS NOT NULL)',
  'one key per person, only for rows that have a key');

-- ---------------------------------------------------------------------------
-- 2. The same key twice from the same person: one row
-- ---------------------------------------------------------------------------
select tests.as_person('sam');
select lives_ok($$ insert into public.messages (board_id, body, client_key)
                   values (tests.board_id('b1'), 'Sam, sent once', '11111111-1111-4111-8111-111111111111') $$,
  'a member sends a message with a key');
select throws_ok($$ insert into public.messages (board_id, body, client_key)
                    values (tests.board_id('b1'), 'Sam, sent once', '11111111-1111-4111-8111-111111111111') $$,
  '23505', null, 'the same key again from the same person is refused as a duplicate (23505)');
reset role;
select is(tests.with_body('Sam, sent once'), 1::bigint, 'so the message is stored once');

-- A retry with the same key and a changed text is refused too: the form makes a new key when the text changes.
select tests.as_person('sam');
select throws_ok($$ insert into public.messages (board_id, body, client_key)
                    values (tests.board_id('b1'), 'Sam, a different text', '11111111-1111-4111-8111-111111111111') $$,
  '23505', null, 'a key is used once per person, whatever the text');
reset role;

-- ---------------------------------------------------------------------------
-- 3. Two people may use the same key; sends without a key are not limited by it
-- ---------------------------------------------------------------------------
select tests.as_person('kim');
select lives_ok($$ insert into public.messages (board_id, body, client_key)
                   values (tests.board_id('b1'), 'Kim, same key as Sam', '11111111-1111-4111-8111-111111111111') $$,
  'another person may use the same key');
select lives_ok($$ insert into public.messages (board_id, body) values (tests.board_id('b1'), 'Kim without a key') $$,
  'a message without a key is stored, as before');
select lives_ok($$ insert into public.messages (board_id, body) values (tests.board_id('b1'), 'Kim without a key') $$,
  'and a second one without a key too (no key, no duplicate check: as before OSF3)');
reset role;
select is(tests.with_key('11111111-1111-4111-8111-111111111111'), 2::bigint, 'one row for Sam and one for Kim with that key');
select is(tests.with_body('Kim without a key'), 2::bigint, 'both keyless messages are stored');

-- ---------------------------------------------------------------------------
-- 4. The insert policy still holds for the key
-- ---------------------------------------------------------------------------
select tests.as_person('sam');
select throws_ok($$ insert into public.messages (board_id, author_id, body, client_key)
                    values (tests.board_id('b1'), tests.id('kim'), 'Sam as Kim', '22222222-2222-4222-8222-222222222222') $$,
  '42501', null, 'a key does not let anyone send as someone else');
reset role;
select tests.as_visitor();
select throws_ok($$ insert into public.messages (board_id, body, client_key)
                    values (tests.board_id('b1'), 'From a visitor', '33333333-3333-4333-8333-333333333333') $$,
  '42501', null, 'a visitor still cannot send, with or without a key');
reset role;

-- Nobody but the database owner reads the key directly: members read no messages at all.
select tests.as_person('sam');
select is((select count(*) from public.messages), 0::bigint, 'a member still reads no messages, keys included');
reset role;

-- ---------------------------------------------------------------------------
-- 5. A retry and the rate limit (5 messages per person per hour)
-- ---------------------------------------------------------------------------
-- The rate-limit trigger runs BEFORE INSERT, before the unique index. A retry
-- of a message that is stored is refused as a duplicate while the person is
-- under the limit; when that message was their fifth in the hour, the retry
-- meets the limit first. Either way only one row is stored.
select tests.person('lee', 'Lee');
select tests.as_person('lee');
select lives_ok(format($$ insert into public.messages (board_id, body, client_key)
                          values (tests.board_id('b1'), 'Lee %s', md5('lee-%s')::uuid) $$, n, n),
  format('Lee''s message %s of 5 in the hour, with its own key', n))
from generate_series(1, 4) n;
select throws_ok($$ insert into public.messages (board_id, body, client_key)
                    values (tests.board_id('b1'), 'Lee 4', md5('lee-4')::uuid) $$,
  '23505', null, 'a retry of the fourth message (under the limit) is a duplicate, not a new message');
select lives_ok($$ insert into public.messages (board_id, body, client_key)
                   values (tests.board_id('b1'), 'Lee 5', md5('lee-5')::uuid) $$,
  'the refused retry did not count: the fifth message goes through');
select throws_ok($$ insert into public.messages (board_id, body, client_key)
                    values (tests.board_id('b1'), 'Lee 5', md5('lee-5')::uuid) $$,
  'P0001', 'You are posting quickly. Try again in a few minutes.',
  'a retry of the fifth message meets the rate limit first (the message itself is stored)');
reset role;
select is(tests.with_body('Lee 5'), 1::bigint, 'the fifth message is stored once');
select is((select count(*) from public.messages where author_id = tests.id('lee')), 5::bigint, 'Lee has exactly 5 messages');

select * from finish();
rollback;
