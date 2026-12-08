-- Feedbox OSF4c: an idea or a comment posted twice is stored once (task OSF4b,
-- decision OSF4b-D1 (A), Nik, 2026-12-08 11:57 AM). The same as OSF3 did for
-- messages (20261206130000_message_key.sql).
--
-- The idea and comment forms now stop waiting after 10 seconds and let a
-- person post again. If the first post did reach the database, the second
-- would be stored too (task OSF4b showed it for comments). Now each form sends
-- a key it made for that text (crypto.randomUUID()), the same key for every
-- retry of the same text, and the database stores a key only once per person.
--
-- * New columns, never an edit of an earlier migration: ideas.client_key and
--   comments.client_key, nullable. Rows stored before this migration keep
--   NULL, and so does a post without a key (a page loaded before this change,
--   or a form sent before its script has started).
-- * A unique index on (author_id, client_key) on each table, for the rows that
--   have a key: the same key from the same person is refused with 23505, which
--   the app reports as posted (the idea or comment is already stored). Two
--   people may use the same key.
-- * Signed-in people may write the new columns, as they may write the other
--   columns they post. Everyone could already read every column of ideas and
--   comments (table-wide select, Feedbox v1), so the keys are readable too: a
--   key is a random number that says nothing, and nobody can post as another
--   person with it.
-- * Policies and triggers are unchanged. The rate-limit triggers run BEFORE
--   INSERT, before the unique index is checked, so a retry is counted against
--   the limit only when it is stored; posting an idea casts the author's vote
--   (AFTER INSERT), so a refused retry casts no second vote.
-- * Run it on a hosted project only through the guarded copies
--   supabase/history/nik/apply/preview-post-key.sql and
--   supabase/history/nik/apply/prod-post-key.sql.

alter table public.ideas add column client_key uuid;
alter table public.comments add column client_key uuid;

comment on column public.ideas.client_key is
  'A key the Post idea form makes for one idea (task OSF4c); the same key twice from one person is stored once.';
comment on column public.comments.client_key is
  'A key the comment form makes for one comment (task OSF4c); the same key twice from one person is stored once.';

create unique index ideas_author_client_key_idx
  on public.ideas (author_id, client_key)
  where client_key is not null;
create unique index comments_author_client_key_idx
  on public.comments (author_id, client_key)
  where client_key is not null;

grant insert (client_key) on public.ideas to authenticated;
grant insert (client_key) on public.comments to authenticated;
