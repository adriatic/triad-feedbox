#!/usr/bin/env bash
# Tests the SQL scripts Nik pastes (task F3c), against the LOCAL Supabase
# database in Docker only (container supabase_db_triad-feedbox). Never a
# hosted project. Used by `npm run test:checks` and by the CI job `db`.
#
# Each script is sent the way the Supabase SQL Editor sends a pasted query:
# the whole text as ONE query string (psql -c), so all its statements run in
# one transaction. "Pasted twice" means the file's text twice in one query.
#
# It walks the database through the real states (Lumen preview, empty prod,
# prod after the migration, prod with its board, prod with Nik as its owner,
# then the O2 migration on prod and on preview, then the F6a migration (the
# merge log and undo_merge) on prod and on preview, then the CT1 migration
# (messages to the owner) on prod and on preview, then the OSF3 migration (a
# key per message) on prod and on preview), runs every check where it
# should PASS and where it should FAIL, and every changing script where it
# should refuse, and confirms that a refusal changed nothing.
# It resets the local database at the start and at the end.
set -uo pipefail

cd "$(dirname "$0")/.."
CONTAINER=supabase_db_triad-feedbox
FAILURES=0
CHECKS=0

sql() { # one query string, as the SQL Editor sends it
  docker exec -i "$CONTAINER" psql -U postgres -d postgres -X -q -At -F'|' -v ON_ERROR_STOP=1 -c "$1" 2>&1
}
twice() { cat "$1" "$1"; }

ok()   { CHECKS=$((CHECKS + 1)); echo "  ok   $1"; }
bad()  { CHECKS=$((CHECKS + 1)); FAILURES=$((FAILURES + 1)); echo "  FAIL $1"; }

# expect_check <check file> <PASS|FAIL> [sql to run first, in the same rolled-back transaction]
expect_check() {
  local file="supabase/checks/$1.sql" want="$2" setup="${3:-}" out overall
  if [[ -n "$setup" ]]; then
    out=$(sql "begin; $setup; $(cat "$file") rollback;")
  else
    out=$(sql "$(cat "$file")")
  fi
  overall=$(printf '%s\n' "$out" | grep '^0|overall|' | cut -d'|' -f3)
  if [[ "$overall" == "$want" ]]; then
    ok "$1 -> $want${setup:+ (after: $setup)}"
  else
    bad "$1 -> expected $want, got '${overall:-an error}'"
  fi
  # Show the overall row and every failing row, so the log explains a FAIL.
  printf '%s\n' "$out" | grep -E '^0\||\|FAIL\||ERROR' | grep -v 'not checked, because check 1' | sed 's/^/         /'
}

# digest: what a refusal must leave unchanged. It reads triad.project and the
# Feedbox tables only through guarded query_to_xml, so it works in every state.
digest() {
  sql "select concat_ws(' ',
    'marker=' || coalesce(case when to_regclass('triad.project') is not null then
        (xpath('/table/row/name/text()', query_to_xml('select name from triad.project', false, false, '')))[1]::text end, 'none'),
    'boards_table=' || coalesce(to_regclass('public.boards')::text, 'none'),
    'private=' || coalesce(to_regnamespace('private')::text, 'none'),
    'people=' || (select count(*) from auth.users),
    'functions=' || (select count(*) from pg_proc where pronamespace = 'public'::regnamespace),
    'rows=' || coalesce(case when to_regclass('public.boards') is not null then
        (xpath('/table/row/n/text()', query_to_xml(
          'select (select count(*) from public.boards) + (select count(*) from public.ideas)
                + (select count(*) from public.votes) + (select count(*) from public.comments)
                + (select count(*) from public.profiles) + (select count(*) from public.board_owners) as n',
          false, false, '')))[1]::text end, 'none'))"
}

# expect_refusal <label> <sql text> <phrase in the error message>
expect_refusal() {
  local label="$1" text="$2" phrase="$3" before after out
  before=$(digest)
  out=$(sql "$text")
  after=$(digest)
  if printf '%s' "$out" | grep -q "ERROR:.*$phrase" && [[ "$before" == "$after" ]]; then
    ok "$label -> refused with an error, nothing changed"
  else
    bad "$label -> expected a refusal containing '$phrase' and no change"
    echo "         before: $before"; echo "         after:  $after"
  fi
  printf '%s\n' "$out" | grep -o 'ERROR:.*' | head -1 | sed 's/^/         /'
}

# expect_success <label> <sql text>
expect_success() {
  local out
  out=$(sql "$2")
  if printf '%s' "$out" | grep -q 'ERROR'; then
    bad "$1 -> expected success"; printf '%s\n' "$out" | sed 's/^/         /'
  else
    ok "$1 -> success"
  fi
}

reset() { npx supabase db reset "$@" >/dev/null 2>&1 || { echo "db reset failed"; exit 1; }; }
# The states before task O2 have only the Feedbox v1 migration.
V1=20261113000000
reset_v1() { reset --version "$V1" "$@"; }
# The states before task F6a have the Feedbox v1 and O2 migrations only.
O2=20261118000000
reset_o2() { reset --version "$O2" "$@"; }
# The states before task CT1 have the Feedbox v1, O2 and F6a migrations only.
F6A=20261118120000
reset_f6a() { reset --version "$F6A" "$@"; }
# The states before task OSF3 have the Feedbox v1, O2, F6a and CT1 migrations only.
CT1=20261119120000
# act_as <person handle>: the rest of the query runs as that test person (auth.uid()).
act_as() {
  printf '%s' "select set_config('request.jwt.claims', json_build_object('sub', (select id from auth.users where email = '$1@feedbox.test'))::text, true);"
}

# person <name>: one signed-up person, the way Supabase Auth adds one (the
# trigger on auth.users creates the profile, with no display name yet).
person() {
  printf '%s' "insert into auth.users (instance_id, id, aud, role, email, email_confirmed_at,
    raw_app_meta_data, raw_user_meta_data, created_at, updated_at, confirmation_token, recovery_token,
    email_change_token_new, email_change, email_change_token_current, reauthentication_token,
    phone_change, phone_change_token)
  values ('00000000-0000-0000-0000-000000000000', gen_random_uuid(), 'authenticated', 'authenticated',
    '$1@feedbox.test', now(), '{}'::jsonb, '{}'::jsonb, now(), now(),
    '', '', '', '', '', '', '', '')"
}
OWNER=supabase/production/owner-nik.sql
APPLY_PREVIEW=supabase/apply/preview-board-owner-ids.sql
APPLY_PROD=supabase/apply/prod-board-owner-ids.sql
APPLY6A_PREVIEW=supabase/apply/preview-merge-undo.sql
APPLY6A_PROD=supabase/apply/prod-merge-undo.sql
APPLYCT1_PREVIEW=supabase/apply/preview-messages.sql
APPLYCT1_PROD=supabase/apply/prod-messages.sql
APPLYK_PREVIEW=supabase/apply/preview-message-key.sql
APPLYK_PROD=supabase/apply/prod-message-key.sql

echo "== A. Local database with the Lumen seed (marker: local), Feedbox v1 migration only"
reset_v1
expect_check preview-seed FAIL
echo "   Marking it as feedbox-preview (test only), so it looks like feedbox-preview tonight:"
sql "update triad.project set name = 'feedbox-preview'" >/dev/null
expect_check preview-seed PASS
expect_check preview-seed FAIL "delete from public.votes where ctid = (select ctid from public.votes limit 1)"
expect_check preview-seed FAIL "grant insert on public.ideas to anon"
expect_check prod-before-migration FAIL
expect_check prod-after-migration FAIL
expect_check prod-ready-for-board FAIL
expect_check prod-board FAIL
expect_refusal "seed again" "$(cat supabase/seed.sql)" "already exists"
expect_refusal "seed pasted twice" "$(twice supabase/seed.sql)" "pasted twice"
expect_refusal "migration again" "$(cat supabase/migrations/20261113000000_feedbox_v1.sql)" "already exists"
expect_refusal "marker feedbox-preview again" "$(cat supabase/marker/feedbox-preview.sql)" "already marked as feedbox-preview"
expect_refusal "marker feedbox-prod in preview" "$(cat supabase/marker/feedbox-prod.sql)" "already marked as feedbox-preview"
expect_refusal "board script in preview" "$(cat supabase/production/board-feedbox.sql)" "marked feedbox-preview"
expect_refusal "undo in preview" "$(cat supabase/production/undo-feedbox-v1.sql)" "has rows"
expect_check prod-owner FAIL
expect_refusal "owner script in preview" "$(cat $OWNER)" "marked feedbox-preview"

echo "== B. An empty project, like feedbox-prod tonight (migration undone, no marker)"
reset_v1 --no-seed
expect_success "undo on the empty migration" "$(cat supabase/production/undo-feedbox-v1.sql)"
expect_check prod-before-migration FAIL
expect_refusal "marker feedbox-preview in prod" "$(cat supabase/marker/feedbox-preview.sql)" "no Feedbox tables"
expect_refusal "seed in prod (no Feedbox tables)" "$(cat supabase/seed.sql)" "does not exist"
expect_refusal "marker feedbox-prod pasted twice" "$(twice supabase/marker/feedbox-prod.sql)" "pasted twice"
expect_success "marker feedbox-prod" "$(cat supabase/marker/feedbox-prod.sql)"
expect_refusal "marker feedbox-prod again" "$(cat supabase/marker/feedbox-prod.sql)" "already marked as feedbox-prod"
expect_check prod-before-migration PASS
expect_check prod-before-migration FAIL "create table public.boards (id int)"
expect_check prod-after-migration FAIL
expect_check prod-ready-for-board FAIL
expect_check prod-board FAIL
expect_check preview-seed FAIL
expect_refusal "board script before the migration" "$(cat supabase/production/board-feedbox.sql)" "not applied"
expect_refusal "undo when already undone" "$(cat supabase/production/undo-feedbox-v1.sql)" "already run"

echo "== C. feedbox-prod after the migration (M3)"
expect_refusal "migration pasted twice (no guard in the migration: Postgres's own error)" "$(twice supabase/migrations/20261113000000_feedbox_v1.sql)" "already exists"
expect_check prod-before-migration PASS
expect_success "migration" "$(cat supabase/migrations/20261113000000_feedbox_v1.sql)"
expect_check prod-after-migration PASS
expect_check prod-ready-for-board PASS
expect_refusal "seed pasted twice into one query, on a fresh migration" "$(twice supabase/seed.sql)" "pasted twice into one query. Nothing was changed: the whole query is undone"
expect_check prod-ready-for-board PASS
expect_check prod-after-migration FAIL "grant update (status) on public.ideas to authenticated"
expect_check prod-after-migration FAIL "alter table public.votes disable row level security"
expect_check prod-after-migration FAIL "create or replace function public.has_display_name() returns boolean language sql set search_path = '' as \$f\$ select true \$f\$"
expect_check prod-before-migration FAIL
expect_check prod-board FAIL
expect_check preview-seed FAIL
expect_refusal "migration again" "$(cat supabase/migrations/20261113000000_feedbox_v1.sql)" "already exists"
expect_refusal "undo pasted twice" "$(twice supabase/production/undo-feedbox-v1.sql)" "pasted twice"
expect_check prod-after-migration PASS

echo "== D. feedbox-prod with its board (M3)"
expect_refusal "board script pasted twice" "$(twice supabase/production/board-feedbox.sql)" "pasted twice"
expect_check prod-ready-for-board PASS
expect_success "board script" "$(cat supabase/production/board-feedbox.sql)"
expect_check prod-board PASS
expect_check prod-board FAIL "update public.boards set tagline = 'Something else'"
expect_check prod-board FAIL "insert into public.boards (slug, name) values ('other', 'Other')"
expect_check prod-ready-for-board FAIL
expect_check prod-after-migration FAIL
expect_refusal "board script again" "$(cat supabase/production/board-feedbox.sql)" "already has a board"
expect_refusal "undo with the board" "$(cat supabase/production/undo-feedbox-v1.sql)" "has rows"

echo "== F. feedbox-prod with its board: Nik signs in, then becomes its owner (O1)"
expect_check prod-owner FAIL
expect_refusal "owner script with no person" "$(cat $OWNER)" "no person yet"
expect_success "Nik signs in for the first time (test person, no display name yet)" "$(person o1-nik)"
expect_refusal "owner script before the display name is set" "$(cat $OWNER)" "(none yet)"
expect_success "Nik sets his display name" "update public.profiles set display_name = 'Nikolaj Ivancic'"
expect_check prod-owner FAIL
expect_refusal "owner script, project marked feedbox-preview" "update triad.project set name = 'feedbox-preview'; $(cat $OWNER)" "marked feedbox-preview"
expect_refusal "owner script, migration changed" "grant insert on public.ideas to anon; $(cat $OWNER)" "does not match the reviewed Feedbox v1 migration"
expect_refusal "owner script, no board" "delete from public.boards; $(cat $OWNER)" "no board"
expect_refusal "owner script, two people" "$(person o1-other); $(cat $OWNER)" "has 2 people"
expect_refusal "owner script, another display name" "update public.profiles set display_name = 'Someone Else'; $(cat $OWNER)" "Someone Else"
expect_refusal "owner script pasted twice" "$(twice $OWNER)" "pasted twice into one query. Nothing was changed: the whole query is undone"
expect_check prod-owner FAIL
expect_success "owner script" "$(cat $OWNER)"
expect_check prod-owner PASS
expect_check prod-owner FAIL "update public.profiles set display_name = 'Someone Else'"
expect_check prod-owner FAIL "$(person o1-other); insert into public.board_owners (board_id, user_id) select b.id, u.id from public.boards b, auth.users u where u.email = 'o1-other@feedbox.test'"
expect_check prod-owner FAIL "delete from public.board_owners"
expect_check prod-owner FAIL "update triad.project set name = 'feedbox-preview'"
expect_check prod-owner FAIL "grant insert on public.ideas to anon"
expect_check prod-board PASS
expect_refusal "owner script again" "$(cat $OWNER)" "already an owner"

echo "== G. feedbox-prod with Nik as owner: the O2 migration (board_owner_ids)"
expect_check prod-board-owner-ids FAIL
expect_refusal "O2 preview script in prod" "$(cat $APPLY_PREVIEW)" "only for feedbox-preview"
expect_refusal "O2 prod script, migration changed" "grant insert on public.ideas to anon; $(cat $APPLY_PROD)" "does not match the reviewed Feedbox v1 migration"
expect_refusal "O2 prod script, no Feedbox tables" "drop table public.changelog_items, public.changelog_entries, public.comments, public.votes, public.ideas, public.board_owners, public.profiles, public.boards cascade; $(cat $APPLY_PROD)" "not applied"
expect_refusal "O2 prod script pasted twice" "$(twice $APPLY_PROD)" "pasted twice into one query. Nothing was changed: the whole query is undone"
expect_check prod-owner PASS
expect_success "O2 prod script" "$(cat $APPLY_PROD)"
expect_check prod-board-owner-ids PASS
expect_check preview-board-owner-ids FAIL
expect_check prod-board-owner-ids FAIL "update triad.project set name = 'feedbox-preview'"
expect_check prod-board-owner-ids FAIL "grant execute on function public.board_owner_ids(uuid) to public"
expect_check prod-board-owner-ids FAIL "revoke execute on function public.board_owner_ids(uuid) from anon"
expect_check prod-board-owner-ids FAIL "alter function public.board_owner_ids(uuid) reset search_path"
expect_check prod-board-owner-ids FAIL "alter function public.board_owner_ids(uuid) security invoker"
expect_check prod-board-owner-ids FAIL "delete from public.board_owners"
expect_check prod-board-owner-ids FAIL "create or replace function public.board_owner_ids(p_board_id uuid) returns setof uuid language sql stable security definer set search_path = '' as \$f\$ select o.user_id from public.board_owners o \$f\$"
expect_check prod-board-owner-ids FAIL "grant insert on public.ideas to anon"
expect_check prod-board-owner-ids FAIL "drop function public.board_owner_ids(uuid)"
expect_refusal "O2 prod script again" "$(cat $APPLY_PROD)" "already exists"
expect_refusal "O2 prod script, function dropped and project marked feedbox-preview" "drop function public.board_owner_ids(uuid); update triad.project set name = 'feedbox-preview'; $(cat $APPLY_PROD)" "only for feedbox-prod"
expect_check prod-board-owner-ids PASS

echo "== G2. feedbox-prod: the F6a migration (the merge log and undo_merge)"
expect_check prod-merge-undo FAIL
expect_refusal "F6a preview script in prod" "$(cat $APPLY6A_PREVIEW)" "only for feedbox-preview"
expect_refusal "F6a prod script, migration changed" "grant insert on public.ideas to anon; $(cat $APPLY6A_PROD)" "does not match the reviewed Feedbox v1 and O2 migrations"
expect_refusal "F6a prod script without the O2 migration" "drop function public.board_owner_ids(uuid); $(cat $APPLY6A_PROD)" "does not match the reviewed Feedbox v1 and O2 migrations"
expect_refusal "F6a prod script, no marker" "drop table triad.project; $(cat $APPLY6A_PROD)" "no project marker"
expect_refusal "F6a prod script pasted twice" "$(twice $APPLY6A_PROD)" "pasted twice into one query. Nothing was changed: the whole query is undone"
expect_success "F6a prod script" "$(cat $APPLY6A_PROD)"
expect_check prod-merge-undo PASS
expect_check preview-merge-undo FAIL
expect_check prod-merge-undo FAIL "update triad.project set name = 'feedbox-preview'"
expect_check prod-merge-undo FAIL "grant select on public.idea_merge_votes to authenticated"
expect_check prod-merge-undo FAIL "grant select on public.idea_merges to anon"
expect_check prod-merge-undo FAIL "grant insert on public.idea_merges to authenticated"
expect_check prod-merge-undo FAIL "alter table public.idea_merges disable row level security"
expect_check prod-merge-undo FAIL "drop policy idea_merges_read_owner on public.idea_merges"
expect_check prod-merge-undo FAIL "create policy everyone_reads on public.idea_merge_votes for select to authenticated using (true)"
expect_check prod-merge-undo FAIL "grant execute on function public.undo_merge(bigint) to anon"
expect_check prod-merge-undo FAIL "alter function public.undo_merge(bigint) reset search_path"
expect_check prod-merge-undo FAIL "alter function public.merge_ideas(bigint, bigint) security invoker"
expect_check prod-merge-undo FAIL "alter table public.votes disable trigger votes_refuse_merged"
expect_check prod-merge-undo FAIL "grant delete on public.votes to authenticated"
expect_check prod-merge-undo FAIL "revoke execute on function public.remove_my_vote(bigint) from authenticated"
expect_check prod-merge-undo FAIL "drop function public.undo_merge(bigint)"
expect_check prod-merge-undo FAIL "grant insert on public.ideas to anon"
expect_refusal "F6a prod script again" "$(cat $APPLY6A_PROD)" "already exists"
expect_check prod-merge-undo PASS
echo "   After F6a the older prod check no longer matches (the fingerprint now includes the merge log):"
expect_check prod-board-owner-ids FAIL

echo "== G3. feedbox-prod: the CT1 migration (messages to the owner)"
expect_check prod-messages FAIL
expect_refusal "CT1 preview script in prod" "$(cat $APPLYCT1_PREVIEW)" "only for feedbox-preview"
expect_refusal "CT1 prod script, migration changed" "grant insert on public.ideas to anon; $(cat $APPLYCT1_PROD)" "does not match the reviewed Feedbox v1, O2 and F6a migrations"
expect_refusal "CT1 prod script without the F6a migration" "drop function public.undo_merge(bigint); $(cat $APPLYCT1_PROD)" "does not match the reviewed Feedbox v1, O2 and F6a migrations"
expect_refusal "CT1 prod script, no marker" "drop table triad.project; $(cat $APPLYCT1_PROD)" "no project marker"
expect_refusal "CT1 prod script pasted twice" "$(twice $APPLYCT1_PROD)" "pasted twice into one query. Nothing was changed: the whole query is undone"
expect_success "CT1 prod script" "$(cat $APPLYCT1_PROD)"
expect_check prod-messages PASS
expect_check preview-messages FAIL
expect_check prod-messages FAIL "update triad.project set name = 'feedbox-preview'"
expect_check prod-messages FAIL "alter table public.messages disable row level security"
expect_check prod-messages FAIL "grant select on public.messages to anon"
expect_check prod-messages FAIL "grant update on public.messages to authenticated"
expect_check prod-messages FAIL "grant insert (author_id) on public.messages to authenticated"
expect_check prod-messages FAIL "drop policy messages_read_owner on public.messages"
expect_check prod-messages FAIL "alter policy messages_read_owner on public.messages using (true)"
expect_check prod-messages FAIL "create policy everyone_deletes on public.messages for delete to authenticated using (true)"
expect_check prod-messages FAIL "grant execute on function public.board_messages(uuid) to anon"
expect_check prod-messages FAIL "alter function public.board_messages(uuid) reset search_path"
expect_check prod-messages FAIL "alter function public.set_message_read(bigint, boolean) security invoker"
expect_check prod-messages FAIL "drop function public.set_message_read(bigint, boolean)"
expect_check prod-messages FAIL "alter table public.messages disable trigger messages_rate_limit"
expect_check prod-messages FAIL "alter policy messages_insert_own on public.messages with check (true)"
expect_check prod-messages FAIL "delete from public.board_owners; insert into public.messages (board_id, author_id, body) select b.id, p.id, 'G3 message' from public.boards b, public.profiles p limit 1"
expect_check prod-messages FAIL "grant insert on public.ideas to anon"
expect_refusal "CT1 prod script again" "$(cat $APPLYCT1_PROD)" "already exists"
expect_check prod-messages PASS
echo "   After CT1 the older prod check no longer matches (the fingerprint now includes the messages):"
expect_check prod-merge-undo FAIL

echo "== G4. feedbox-prod: the OSF3 migration (a message sent twice is stored once)"
expect_check prod-message-key-before PASS
expect_check prod-message-key FAIL
expect_check prod-message-key-before FAIL "update triad.project set name = 'feedbox-preview'"
expect_check prod-message-key-before FAIL "grant insert on public.ideas to anon"
expect_refusal "OSF3 preview script in prod" "$(cat $APPLYK_PREVIEW)" "only for feedbox-preview"
expect_refusal "OSF3 prod script, migration changed" "grant insert on public.ideas to anon; $(cat $APPLYK_PROD)" "does not match the reviewed Feedbox v1, O2, F6a and CT1 migrations"
expect_refusal "OSF3 prod script, no marker" "drop table triad.project; $(cat $APPLYK_PROD)" "no project marker"
expect_refusal "OSF3 prod script pasted twice" "$(twice $APPLYK_PROD)" "pasted twice into one query. Nothing was changed: the whole query is undone"
expect_check prod-message-key-before PASS
expect_success "OSF3 prod script" "$(cat $APPLYK_PROD)"
expect_check prod-message-key PASS
expect_check prod-message-key-before FAIL
expect_check preview-message-key FAIL
expect_check prod-message-key FAIL "update triad.project set name = 'feedbox-preview'"
expect_check prod-message-key FAIL "drop index public.messages_author_client_key_idx"
expect_check prod-message-key FAIL "revoke insert (client_key) on public.messages from authenticated"
expect_check prod-message-key FAIL "grant insert (author_id) on public.messages to authenticated"
expect_check prod-message-key FAIL "alter policy messages_insert_own on public.messages with check (true)"
expect_check prod-message-key FAIL "alter table public.messages disable trigger messages_rate_limit"
expect_check prod-message-key FAIL "grant insert on public.ideas to anon"
expect_refusal "OSF3 prod script again" "$(cat $APPLYK_PROD)" "already exists"
expect_check prod-message-key PASS
echo "   After OSF3 the older prod check no longer matches (the fingerprint now includes the message key):"
expect_check prod-messages FAIL

echo "== H. feedbox-preview (Lumen) before and after the O2 migration"
reset_v1
sql "update triad.project set name = 'feedbox-preview'" >/dev/null
expect_check preview-seed PASS
expect_check preview-board-owner-ids FAIL
expect_refusal "O2 prod script in preview" "$(cat $APPLY_PROD)" "only for feedbox-prod"
expect_refusal "O2 preview script pasted twice" "$(twice $APPLY_PREVIEW)" "pasted twice into one query. Nothing was changed: the whole query is undone"
expect_success "O2 preview script" "$(cat $APPLY_PREVIEW)"
expect_check preview-board-owner-ids PASS
expect_check prod-board-owner-ids FAIL
expect_check preview-board-owner-ids FAIL "revoke execute on function public.board_owner_ids(uuid) from authenticated"
expect_check preview-board-owner-ids FAIL "grant insert on public.ideas to anon"
expect_refusal "O2 preview script again" "$(cat $APPLY_PREVIEW)" "already exists"
echo "   After O2 the older checks no longer match (the fingerprint now includes board_owner_ids):"
expect_check preview-seed FAIL

echo "== I. The local database as supabase db reset builds it up to the O2 migration (feedbox-preview before task F6a)"
reset_o2
sql "update triad.project set name = 'feedbox-preview'" >/dev/null
echo "   The migration file gives the same database as the pasted script:"
expect_check preview-board-owner-ids PASS
expect_refusal "O2 preview script on the full local database" "$(cat $APPLY_PREVIEW)" "already exists"

echo "== J. feedbox-preview: Nik becomes an owner of lumen (task F6)"
NIK=supabase/preview/owner-nik.sql
expect_check preview-owner-nik FAIL
expect_refusal "preview owner script with no Nik I." "$(cat $NIK)" "no person outside the Lumen people"
expect_success "Nik signs in on the Preview (test person)" "$(person j-nik)"
expect_success "Nik sets his display name" "update public.profiles set display_name = 'Nik I.' where id = (select id from auth.users where email = 'j-nik@feedbox.test')"
expect_refusal "preview owner script, a Lumen person named Nik I. does not count twice" "update public.profiles set display_name = 'Nik I.' where id = (select id from auth.users where email like '%@lumen.example' order by email limit 1); update public.profiles set display_name = 'Nik J.' where id = (select id from auth.users where email = 'j-nik@feedbox.test'); $(cat $NIK)" "no person outside the Lumen people"
expect_refusal "preview owner script, project marked feedbox-prod" "update triad.project set name = 'feedbox-prod'; $(cat $NIK)" "only for feedbox-preview"
expect_refusal "preview owner script, migration changed" "grant insert on public.ideas to anon; $(cat $NIK)" "does not match the reviewed Feedbox v1 and O2 migrations"
expect_refusal "preview owner script, no board lumen" "update public.boards set slug = 'other' where slug = 'lumen'; $(cat $NIK)" "no board"
expect_refusal "preview owner script, two people named Nik I." "$(person j-nik2); update public.profiles set display_name = 'Nik I.' where id = (select id from auth.users where email = 'j-nik2@feedbox.test'); $(cat $NIK)" "2 people outside the Lumen people"
expect_refusal "preview owner script pasted twice" "$(twice $NIK)" "pasted twice into one query. Nothing was changed: the whole query is undone"
expect_check preview-owner-nik FAIL
expect_success "preview owner script" "$(cat $NIK)"
expect_check preview-owner-nik PASS
expect_check preview-owner-nik FAIL "update triad.project set name = 'feedbox-prod'"
expect_check preview-owner-nik FAIL "delete from public.board_owners where user_id = (select id from auth.users where email = 'j-nik@feedbox.test')"
expect_check preview-owner-nik FAIL "update public.profiles set display_name = 'Nik J.' where id = (select id from auth.users where email = 'j-nik@feedbox.test')"
expect_check preview-owner-nik FAIL "insert into public.board_owners (board_id, user_id) select b.id, u.id from public.boards b, auth.users u where b.slug = 'lumen' and u.email = 'sam@lumen.example'"
expect_check preview-owner-nik FAIL "grant insert on public.ideas to anon"
expect_check preview-board-owner-ids PASS
expect_refusal "preview owner script again" "$(cat $NIK)" "already an owner"

echo "== L. feedbox-preview with Nik as owner: the F6a migration (the merge log and undo_merge)"
expect_check preview-merge-undo FAIL
expect_refusal "F6a prod script in preview" "$(cat $APPLY6A_PROD)" "only for feedbox-prod"
expect_refusal "F6a preview script, migration changed" "grant insert on public.ideas to anon; $(cat $APPLY6A_PREVIEW)" "does not match the reviewed Feedbox v1 and O2 migrations"
expect_refusal "F6a preview script pasted twice" "$(twice $APPLY6A_PREVIEW)" "pasted twice into one query. Nothing was changed: the whole query is undone"
expect_success "F6a preview script" "$(cat $APPLY6A_PREVIEW)"
expect_check preview-merge-undo PASS
expect_check prod-merge-undo FAIL
expect_check preview-merge-undo FAIL "update triad.project set name = 'feedbox-prod'"
expect_check preview-merge-undo FAIL "revoke execute on function public.undo_merge(bigint) from authenticated"
expect_check preview-merge-undo FAIL "drop trigger comments_refuse_merged on public.comments"
expect_check preview-merge-undo FAIL "insert into public.idea_merges (board_id, source_id, target_id) select i.board_id, i.id, j.id from public.ideas i, public.ideas j where i.title = 'Share a note by link' and j.title = 'Tag notes by colour'"
expect_refusal "F6a preview script again" "$(cat $APPLY6A_PREVIEW)" "already exists"
echo "   The pasted functions work: Nik merges two Lumen-like test ideas and undoes it."
expect_success "Nik posts two test ideas" "insert into public.ideas (board_id, author_id, title) select b.id, u.id, t from public.boards b, auth.users u, unnest(array['L target', 'L source']) t where b.slug = 'lumen' and u.email = 'j-nik@feedbox.test'"
expect_success "Nik merges them" "$(act_as j-nik) select public.merge_ideas((select id from public.ideas where title = 'L source'), (select id from public.ideas where title = 'L target'))"
expect_check preview-merge-undo PASS
expect_success "Nik undoes the merge" "$(act_as j-nik) select public.undo_merge((select max(id) from public.idea_merges))"
L_STATE=$(sql "select string_agg(title || '=' || vote_count || '/' || coalesce(merged_into_id::text, '-'), ' ' order by title) from public.ideas where title in ('L source', 'L target')")
if [[ "$L_STATE" == "L source=1/- L target=1/-" ]]; then
  ok "after the undo both ideas are back as before: $L_STATE"
else
  bad "after the undo: $L_STATE (expected L source=1/- L target=1/-)"
fi
expect_success "a member signs in (test person)" "$(person l-member)"
expect_refusal "a member cannot undo a merge" "$(act_as l-member) select public.undo_merge((select max(id) from public.idea_merges))" "Only an owner"
expect_check preview-merge-undo PASS
echo "   After F6a the older preview checks no longer match (the fingerprint now includes the merge log):"
expect_check preview-board-owner-ids FAIL
expect_check preview-owner-nik FAIL

echo "== N. feedbox-preview with Nik as owner: the CT1 migration (messages to the owner)"
expect_check preview-messages FAIL
expect_refusal "CT1 prod script in preview" "$(cat $APPLYCT1_PROD)" "only for feedbox-prod"
expect_refusal "CT1 preview script, migration changed" "grant insert on public.ideas to anon; $(cat $APPLYCT1_PREVIEW)" "does not match the reviewed Feedbox v1, O2 and F6a migrations"
expect_refusal "CT1 preview script pasted twice" "$(twice $APPLYCT1_PREVIEW)" "pasted twice into one query. Nothing was changed: the whole query is undone"
expect_success "CT1 preview script" "$(cat $APPLYCT1_PREVIEW)"
expect_check preview-messages PASS
expect_check prod-messages FAIL
expect_check preview-messages FAIL "update triad.project set name = 'feedbox-prod'"
expect_check preview-messages FAIL "revoke execute on function public.board_messages(uuid) from authenticated"
expect_check preview-messages FAIL "grant insert on public.ideas to anon"
expect_refusal "CT1 preview script again" "$(cat $APPLYCT1_PREVIEW)" "already exists"
echo "   The pasted functions work: a member sends a message; Nik reads it with the sender's email and marks it read."
expect_success "a member signs in and sets a name (test person)" "$(person n-member); update public.profiles set display_name = 'Nel M.' where id = (select id from auth.users where email = 'n-member@feedbox.test')"
expect_success "the member sends a message" "$(act_as n-member) set local role authenticated; insert into public.messages (board_id, body) select id, 'N hello owner' from public.boards where slug = 'lumen'"
N_READ=$(sql "begin; $(act_as j-nik) set local role authenticated; select sender_name || ' ' || sender_email || ' ' || (read_at is null) from public.board_messages((select id from public.boards where slug = 'lumen')) where body = 'N hello owner'; rollback;" | tail -1)
if [[ "$N_READ" == "Nel M. n-member@feedbox.test true" ]]; then
  ok "Nik reads the message with the sender's name and email: $N_READ"
else
  bad "Nik reads: '$N_READ' (expected 'Nel M. n-member@feedbox.test true')"
fi
expect_refusal "the member cannot read the messages with emails" "$(act_as n-member) set local role authenticated; select * from public.board_messages((select id from public.boards where slug = 'lumen'))" "Only an owner of this board can read its messages"
expect_success "Nik marks it read" "$(act_as j-nik) set local role authenticated; select public.set_message_read((select id from public.messages where body = 'N hello owner'), true)"
N_STATE=$(sql "select (read_at is not null)::text from public.messages where body = 'N hello owner'")
if [[ "$N_STATE" == "true" ]]; then ok "the message is marked read"; else bad "the message read: '$N_STATE' (expected true)"; fi
expect_check preview-messages PASS
echo "   After CT1 the older preview check no longer matches (the fingerprint now includes the messages):"
expect_check preview-merge-undo FAIL

echo "== K. Removing a person on request (task F6): the template, and a copy for one request"
REMOVE=supabase/people/remove-person.sql
COPIES=$(mktemp -d)
trap 'rm -rf "$COPIES" supabase/checks/zz-person-removal-test.sql' EXIT
OFFLINE_BASE=$(sql "select vote_count || '/' || comment_count from public.ideas where title = 'Offline mode'")
# A copy for one request: only the two values in the block "request" change (tests/sql-files.test.ts).
copy_for() { # <template> <project> <person id> <out>
  sed -e "s/'none'/'$2'/" -e "s/'00000000-0000-0000-0000-000000000000'/'$3'/" "$1" > "$4"
}
expect_success "Del signs in and writes (test person)" "$(person k-del); update public.profiles set display_name = 'Del E.' where id = (select id from auth.users where email = 'k-del@feedbox.test');
  insert into public.ideas (board_id, author_id, title) select b.id, u.id, 'K idea by Del' from public.boards b, auth.users u where b.slug = 'lumen' and u.email = 'k-del@feedbox.test';
  insert into public.votes (idea_id, user_id) select i.id, u.id from public.ideas i, auth.users u where i.title = 'Offline mode' and u.email = 'k-del@feedbox.test';
  insert into public.comments (idea_id, author_id, body) select i.id, u.id, 'K comment by Del' from public.ideas i, auth.users u where i.title = 'Offline mode' and u.email = 'k-del@feedbox.test';
  insert into public.comments (idea_id, author_id, body) select i.id, u.id, 'K comment by Nik on Del''s idea' from public.ideas i, auth.users u where i.title = 'K idea by Del' and u.email = 'j-nik@feedbox.test';
  insert into public.messages (board_id, author_id, body) select b.id, u.id, 'K message by Del' from public.boards b, auth.users u where b.slug = 'lumen' and u.email = 'k-del@feedbox.test'"
expect_success "Del votes for an idea that Nik then merges (Del's vote is in the merge log)" "insert into public.ideas (board_id, author_id, title) select b.id, u.id, t from public.boards b, auth.users u, unnest(array['K merge target', 'K merge source']) t where b.slug = 'lumen' and u.email = 'j-nik@feedbox.test';
  insert into public.votes (idea_id, user_id) select i.id, u.id from public.ideas i, auth.users u where i.title = 'K merge source' and u.email = 'k-del@feedbox.test';
  $(act_as j-nik) select public.merge_ideas((select id from public.ideas where title = 'K merge source'), (select id from public.ideas where title = 'K merge target'))"
DEL=$(sql "select id from auth.users where email = 'k-del@feedbox.test'")
copy_for "$REMOVE" feedbox-preview "$DEL" "$COPIES/remove.sql"
copy_for supabase/checks/person-removal.sql feedbox-preview "$DEL" supabase/checks/zz-person-removal-test.sql
copy_for "$REMOVE" feedbox-prod "$DEL" "$COPIES/remove-prod.sql"
expect_refusal "removal template as it is" "$(cat $REMOVE)" "this is the template"
expect_check person-removal FAIL
echo "   Before the removal, the copy of the check says what is still there:"
expect_check zz-person-removal-test FAIL
expect_refusal "removal copy for feedbox-prod, run in feedbox-preview" "$(cat $COPIES/remove-prod.sql)" "only for feedbox-prod"
expect_refusal "removal copy, migration changed" "grant insert on public.ideas to anon; $(cat $COPIES/remove.sql)" "does not match the reviewed Feedbox v1, O2, F6a and CT1 migrations"
expect_refusal "removal copy, the person owns a board" "insert into public.board_owners (board_id, user_id) select b.id, '$DEL' from public.boards b where b.slug = 'lumen'; $(cat $COPIES/remove.sql)" "owns 1 board"
expect_refusal "removal copy, another idea was merged into the person's idea" "insert into public.ideas (board_id, author_id, title) select b.id, u.id, 'K merged into Del' from public.boards b, auth.users u where b.slug = 'lumen' and u.email = 'j-nik@feedbox.test'; update public.ideas set merged_into_id = (select id from public.ideas where title = 'K idea by Del') where title = 'K merged into Del'; $(cat $COPIES/remove.sql)" "merged into ideas by this person"
expect_refusal "removal copy pasted twice" "$(twice $COPIES/remove.sql)" "pasted twice into one query: then nothing was changed"
expect_success "removal copy" "$(cat $COPIES/remove.sql)"
expect_check zz-person-removal-test PASS
OFFLINE_AFTER=$(sql "select vote_count || '/' || comment_count from public.ideas where title = 'Offline mode'")
if [[ -n "$OFFLINE_BASE" && "$OFFLINE_AFTER" == "$OFFLINE_BASE" ]]; then
  ok "the counts follow: Offline mode is back to $OFFLINE_BASE votes/comments without Del's vote and comment"
else
  bad "the counts on Offline mode: $OFFLINE_AFTER after the removal (expected $OFFLINE_BASE, as before Del)"
fi
expect_check zz-person-removal-test FAIL "update triad.project set name = 'feedbox-prod'"
MERGE_LEFT=$(sql "select count(*) from public.idea_merge_votes mv join public.idea_merges m on m.id = mv.merge_id join public.ideas s on s.id = m.source_id where s.title = 'K merge source'")
if [[ "$MERGE_LEFT" == "1" ]]; then
  ok "the merge log keeps Nik's own vote on the merged idea, and Del's is gone"
else
  bad "votes left in the merge log of 'K merge source': $MERGE_LEFT (expected 1, Nik's own)"
fi
MSG_LEFT=$(sql "select count(*) from public.messages where body = 'K message by Del'")
if [[ "$MSG_LEFT" == "0" ]]; then ok "Del's message to the owner is gone"; else bad "Del's messages left: $MSG_LEFT (expected 0)"; fi
expect_check preview-messages PASS
expect_refusal "removal copy again" "$(cat $COPIES/remove.sql)" "no person with the id"

echo "== N2. feedbox-preview: the OSF3 migration (a message sent twice is stored once)"
expect_check preview-message-key-before PASS
expect_check preview-message-key FAIL
expect_refusal "OSF3 prod script in preview" "$(cat $APPLYK_PROD)" "only for feedbox-prod"
expect_refusal "OSF3 preview script pasted twice" "$(twice $APPLYK_PREVIEW)" "pasted twice into one query. Nothing was changed: the whole query is undone"
expect_success "OSF3 preview script" "$(cat $APPLYK_PREVIEW)"
expect_check preview-message-key PASS
expect_check prod-message-key FAIL
expect_check preview-message-key-before FAIL
expect_refusal "OSF3 preview script again" "$(cat $APPLYK_PREVIEW)" "already exists"
echo "   The key works on the pasted migration: the same key twice from one person is one message."
expect_success "a member signs in and sets a name (test person)" "$(person n2-member); update public.profiles set display_name = 'Noa K.' where id = (select id from auth.users where email = 'n2-member@feedbox.test')"
expect_success "the member sends a message with a key" "$(act_as n2-member) set local role authenticated; insert into public.messages (board_id, body, client_key) select id, 'N2 sent twice', '0f8fad5b-d9cb-469f-a165-70867728950e' from public.boards where slug = 'lumen'"
expect_refusal "the same key again from the same member" "$(act_as n2-member) set local role authenticated; insert into public.messages (board_id, body, client_key) select id, 'N2 sent twice', '0f8fad5b-d9cb-469f-a165-70867728950e' from public.boards where slug = 'lumen'" "messages_author_client_key_idx"
N2_COUNT=$(sql "select count(*) from public.messages where body = 'N2 sent twice'")
if [[ "$N2_COUNT" == "1" ]]; then ok "the message is stored once"; else bad "'N2 sent twice' stored $N2_COUNT times (expected 1)"; fi
echo "   Removing a person still works after OSF3 (the template accepts both fingerprints):"
N2=$(sql "select id from auth.users where email = 'n2-member@feedbox.test'")
copy_for "$REMOVE" feedbox-preview "$N2" "$COPIES/remove-n2.sql"
copy_for supabase/checks/person-removal.sql feedbox-preview "$N2" supabase/checks/zz-person-removal-test.sql
expect_check zz-person-removal-test FAIL
expect_success "removal copy after OSF3" "$(cat $COPIES/remove-n2.sql)"
expect_check zz-person-removal-test PASS
N2_LEFT=$(sql "select count(*) from public.messages where body = 'N2 sent twice'")
if [[ "$N2_LEFT" == "0" ]]; then ok "the person's message, with its key, is gone"; else bad "messages left: $N2_LEFT (expected 0)"; fi
expect_check preview-message-key PASS
echo "   After OSF3 the older preview check no longer matches (the fingerprint now includes the message key):"
expect_check preview-messages FAIL
rm -rf "$COPIES" supabase/checks/zz-person-removal-test.sql

echo "== M. The local database as supabase db reset builds it up to the F6a migration (feedbox-preview before task CT1)"
reset_f6a
sql "update triad.project set name = 'feedbox-preview'" >/dev/null
echo "   The migration files give the same database as the pasted scripts:"
expect_check preview-merge-undo PASS
expect_refusal "F6a preview script on the local database up to F6a" "$(cat $APPLY6A_PREVIEW)" "already exists"

echo "== M2. The local database as supabase db reset builds it up to the CT1 migration (feedbox-preview before task OSF3)"
reset --version "$CT1"
sql "update triad.project set name = 'feedbox-preview'" >/dev/null
echo "   The migration files give the same database as the pasted scripts:"
expect_check preview-messages PASS
expect_check preview-message-key-before PASS
expect_refusal "CT1 preview script on the local database up to CT1" "$(cat $APPLYCT1_PREVIEW)" "already exists"

echo "== M3. The local database as supabase db reset builds it (all five migrations)"
reset
sql "update triad.project set name = 'feedbox-preview'" >/dev/null
echo "   The migration files give the same database as the pasted scripts:"
expect_check preview-message-key PASS
expect_check preview-message-key-before FAIL
expect_refusal "OSF3 preview script on the full local database" "$(cat $APPLYK_PREVIEW)" "already exists"

echo "== E. Back to the normal local database"
reset
echo
if [[ $FAILURES -eq 0 ]]; then
  echo "SQL checks: all $CHECKS expectations met."
else
  echo "SQL checks: $FAILURES of $CHECKS expectations NOT met."
  exit 1
fi
