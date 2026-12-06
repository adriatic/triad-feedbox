-- Feedbox OSF3: a message sent twice is stored once (task OSF1, part 3;
-- decision OSF1-D3, Nik, 2026-12-06 12:57 PM).
--
-- The contact form (task MW1c) lets a person send again when no answer came
-- within 10 seconds. If the first send did reach the database, the second was
-- stored too. Now the form sends a key it made for that message
-- (crypto.randomUUID()), the same key for every retry of the same text, and
-- the database stores a key only once per person.
--
-- * A new column, never an edit of the CT1 migration: client_key, nullable.
--   Messages stored before this migration keep NULL, and so does a send
--   without a key (a page loaded before this change, or a form sent before
--   its script has started).
-- * A unique index on (author_id, client_key) for the rows that have a key:
--   the same key from the same person is refused with 23505, which the app
--   reports as "sent" (the message is already stored). Two people may use the
--   same key.
-- * Signed-in people may write the new column, as they may write board_id and
--   body; nobody reads it except the owners' functions, which do not show it.
-- * The insert policy and the rate-limit trigger are unchanged. The trigger
--   runs BEFORE INSERT, before the unique index is checked, so a retry is
--   counted against the 5 messages an hour only when it is stored; a refused
--   retry stores nothing and counts nothing afterwards.
-- * Run it on a hosted project only through the guarded copies
--   supabase/apply/preview-message-key.sql and supabase/apply/prod-message-key.sql.

alter table public.messages add column client_key uuid;

comment on column public.messages.client_key is
  'A key the contact form makes for one message (task OSF3); the same key twice from one person is stored once.';

create unique index messages_author_client_key_idx
  on public.messages (author_id, client_key)
  where client_key is not null;

grant insert (client_key) on public.messages to authenticated;
