#!/usr/bin/env bash
# Tests the SQL scripts pasted into the Supabase SQL Editor (task F3c): Nik's,
# in supabase/history/nik/, and the general set-up scripts in supabase/setup/
# (task OSF2, section S), against the LOCAL Supabase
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
# key per message) on prod and on preview, then the OSF4c migration (a key per
# idea and per comment) on prod and on preview; then, in section S, a new
# installer's project through the four set-up steps), runs every check where it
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

# check_file <name or path>: a path is used as it is; a name is looked up in the
# set-up checks (supabase/setup) and in Nik's checks (supabase/history/nik/checks, task OSF2).
check_file() {
  if [[ "$1" == */* ]]; then echo "$1"
  elif [[ -f "supabase/setup/$1.sql" ]]; then echo "supabase/setup/$1.sql"
  else echo "supabase/history/nik/checks/$1.sql"; fi
}

# expect_check <check name or file> <PASS|FAIL> [sql to run first, in the same rolled-back transaction]
expect_check() {
  local file want="$2" setup="${3:-}" out overall
  file=$(check_file "$1")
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
# The states before task OSF4c have the Feedbox v1, O2, F6a, CT1 and OSF3 migrations only.
OSF3=20261206130000
# The states before task EDIT1 have every migration up to OSF4c.
OSF4C=20261208120000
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
OWNER=supabase/history/nik/production/owner-nik.sql
APPLY_PREVIEW=supabase/history/nik/apply/preview-board-owner-ids.sql
APPLY_PROD=supabase/history/nik/apply/prod-board-owner-ids.sql
APPLY6A_PREVIEW=supabase/history/nik/apply/preview-merge-undo.sql
APPLY6A_PROD=supabase/history/nik/apply/prod-merge-undo.sql
APPLYCT1_PREVIEW=supabase/history/nik/apply/preview-messages.sql
APPLYCT1_PROD=supabase/history/nik/apply/prod-messages.sql
APPLYK_PREVIEW=supabase/history/nik/apply/preview-message-key.sql
APPLYK_PROD=supabase/history/nik/apply/prod-message-key.sql
APPLYP_PREVIEW=supabase/history/nik/apply/preview-post-key.sql
APPLYP_PROD=supabase/history/nik/apply/prod-post-key.sql
APPLYE_PREVIEW=supabase/history/nik/apply/preview-edit-idea.sql
APPLYE_PROD=supabase/history/nik/apply/prod-edit-idea.sql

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
expect_refusal "marker feedbox-preview again" "$(cat supabase/history/nik/marker/feedbox-preview.sql)" "already marked as feedbox-preview"
expect_refusal "marker feedbox-prod in preview" "$(cat supabase/history/nik/marker/feedbox-prod.sql)" "already marked as feedbox-preview"
expect_refusal "board script in preview" "$(cat supabase/history/nik/production/board-feedbox.sql)" "marked feedbox-preview"
expect_refusal "undo in preview" "$(cat supabase/history/nik/production/undo-feedbox-v1.sql)" "has rows"
expect_check prod-owner FAIL
expect_refusal "owner script in preview" "$(cat $OWNER)" "marked feedbox-preview"

echo "== B. An empty project, like feedbox-prod tonight (migration undone, no marker)"
reset_v1 --no-seed
expect_success "undo on the empty migration" "$(cat supabase/history/nik/production/undo-feedbox-v1.sql)"
expect_check prod-before-migration FAIL
expect_refusal "marker feedbox-preview in prod" "$(cat supabase/history/nik/marker/feedbox-preview.sql)" "no Feedbox tables"
expect_refusal "seed in prod (no Feedbox tables)" "$(cat supabase/seed.sql)" "does not exist"
expect_refusal "marker feedbox-prod pasted twice" "$(twice supabase/history/nik/marker/feedbox-prod.sql)" "pasted twice"
expect_success "marker feedbox-prod" "$(cat supabase/history/nik/marker/feedbox-prod.sql)"
expect_refusal "marker feedbox-prod again" "$(cat supabase/history/nik/marker/feedbox-prod.sql)" "already marked as feedbox-prod"
expect_check prod-before-migration PASS
expect_check prod-before-migration FAIL "create table public.boards (id int)"
expect_check prod-after-migration FAIL
expect_check prod-ready-for-board FAIL
expect_check prod-board FAIL
expect_check preview-seed FAIL
expect_refusal "board script before the migration" "$(cat supabase/history/nik/production/board-feedbox.sql)" "not applied"
expect_refusal "undo when already undone" "$(cat supabase/history/nik/production/undo-feedbox-v1.sql)" "already run"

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
expect_refusal "undo pasted twice" "$(twice supabase/history/nik/production/undo-feedbox-v1.sql)" "pasted twice"
expect_check prod-after-migration PASS

echo "== D. feedbox-prod with its board (M3)"
expect_refusal "board script pasted twice" "$(twice supabase/history/nik/production/board-feedbox.sql)" "pasted twice"
expect_check prod-ready-for-board PASS
expect_success "board script" "$(cat supabase/history/nik/production/board-feedbox.sql)"
expect_check prod-board PASS
expect_check prod-board FAIL "update public.boards set tagline = 'Something else'"
expect_check prod-board FAIL "insert into public.boards (slug, name) values ('other', 'Other')"
expect_check prod-ready-for-board FAIL
expect_check prod-after-migration FAIL
expect_refusal "board script again" "$(cat supabase/history/nik/production/board-feedbox.sql)" "already has a board"
expect_refusal "undo with the board" "$(cat supabase/history/nik/production/undo-feedbox-v1.sql)" "has rows"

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

echo "== G5. feedbox-prod: the OSF4c migration (an idea or a comment posted twice is stored once)"
expect_check prod-post-key FAIL
expect_refusal "OSF4c preview script in prod" "$(cat $APPLYP_PREVIEW)" "only for feedbox-preview"
expect_refusal "OSF4c prod script, migration changed" "grant insert on public.ideas to anon; $(cat $APPLYP_PROD)" "does not match the reviewed Feedbox v1, O2, F6a, CT1 and OSF3 migrations"
expect_refusal "OSF4c prod script, no marker" "drop table triad.project; $(cat $APPLYP_PROD)" "no project marker"
expect_refusal "OSF4c prod script pasted twice" "$(twice $APPLYP_PROD)" "pasted twice into one query. Nothing was changed: the whole query is undone"
expect_check prod-message-key PASS
expect_success "OSF4c prod script" "$(cat $APPLYP_PROD)"
expect_check prod-post-key PASS
expect_check preview-post-key FAIL
expect_check prod-post-key FAIL "update triad.project set name = 'feedbox-preview'"
expect_check prod-post-key FAIL "drop index public.ideas_author_client_key_idx"
expect_check prod-post-key FAIL "drop index public.comments_author_client_key_idx"
expect_check prod-post-key FAIL "revoke insert (client_key) on public.ideas from authenticated"
expect_check prod-post-key FAIL "revoke insert (client_key) on public.comments from authenticated"
expect_check prod-post-key FAIL "grant insert (author_id) on public.comments to authenticated"
expect_check prod-post-key FAIL "alter policy ideas_insert_own on public.ideas with check (true)"
expect_check prod-post-key FAIL "alter table public.comments disable trigger comments_rate_limit"
expect_check prod-post-key FAIL "grant insert on public.ideas to anon"
expect_refusal "OSF4c prod script again" "$(cat $APPLYP_PROD)" "already exists"
expect_check prod-post-key PASS
echo "   After OSF4c the older prod check no longer matches (the fingerprint now includes the post keys):"
expect_check prod-message-key FAIL

echo "== G6. feedbox-prod: the EDIT1 migration (an idea's title and details can be edited)"
expect_check prod-edit-idea FAIL
expect_refusal "EDIT1 preview script in prod" "$(cat $APPLYE_PREVIEW)" "only for feedbox-preview"
expect_refusal "EDIT1 prod script, migration changed" "grant insert on public.ideas to anon; $(cat $APPLYE_PROD)" "does not match the reviewed Feedbox v1, O2, F6a, CT1, OSF3 and OSF4c migrations"
expect_refusal "EDIT1 prod script, no marker" "drop table triad.project; $(cat $APPLYE_PROD)" "no project marker"
expect_refusal "EDIT1 prod script pasted twice" "$(twice $APPLYE_PROD)" "pasted twice into one query. Nothing was changed: the whole query is undone"
expect_check prod-post-key PASS
expect_success "EDIT1 prod script" "$(cat $APPLYE_PROD)"
expect_check prod-edit-idea PASS
expect_check preview-edit-idea FAIL
expect_check prod-edit-idea FAIL "update triad.project set name = 'feedbox-preview'"
expect_check prod-edit-idea FAIL "alter table public.ideas alter column edited_at set not null"
expect_check prod-edit-idea FAIL "alter function public.edit_idea(bigint, text, text) security invoker"
expect_check prod-edit-idea FAIL "alter function public.edit_idea(bigint, text, text) reset search_path"
expect_check prod-edit-idea FAIL "grant execute on function public.edit_idea(bigint, text, text) to anon"
expect_check prod-edit-idea FAIL "grant execute on function public.edit_idea(bigint, text, text) to public"
expect_check prod-edit-idea FAIL "revoke execute on function public.edit_idea(bigint, text, text) from authenticated"
expect_check prod-edit-idea FAIL "grant update (title) on public.ideas to authenticated"
expect_check prod-edit-idea FAIL "grant update on public.ideas to authenticated"
expect_check prod-edit-idea FAIL "alter table public.ideas disable trigger ideas_before_update"
expect_check prod-edit-idea FAIL "drop function public.edit_idea(bigint, text, text)"
expect_check prod-edit-idea FAIL "grant insert on public.ideas to anon"
expect_refusal "EDIT1 prod script again" "$(cat $APPLYE_PROD)" "already exists"
expect_check prod-edit-idea PASS
echo "   After EDIT1 the older prod check no longer matches (the fingerprint now includes edit_idea):"
expect_check prod-post-key FAIL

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
NIK=supabase/history/nik/preview/owner-nik.sql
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
REMOVE=supabase/history/nik/people/remove-person.sql
COPIES=$(mktemp -d)
trap 'rm -rf "$COPIES"' EXIT
REMOVAL_CHECK="$COPIES/person-removal-test.sql"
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
copy_for supabase/history/nik/checks/person-removal.sql feedbox-preview "$DEL" "$REMOVAL_CHECK"
copy_for "$REMOVE" feedbox-prod "$DEL" "$COPIES/remove-prod.sql"
expect_refusal "removal template as it is" "$(cat $REMOVE)" "this is the template"
expect_check person-removal FAIL
echo "   Before the removal, the copy of the check says what is still there:"
expect_check "$REMOVAL_CHECK" FAIL
expect_refusal "removal copy for feedbox-prod, run in feedbox-preview" "$(cat $COPIES/remove-prod.sql)" "only for feedbox-prod"
expect_refusal "removal copy, migration changed" "grant insert on public.ideas to anon; $(cat $COPIES/remove.sql)" "does not match the reviewed Feedbox v1, O2, F6a and CT1 migrations"
expect_refusal "removal copy, the person owns a board" "insert into public.board_owners (board_id, user_id) select b.id, '$DEL' from public.boards b where b.slug = 'lumen'; $(cat $COPIES/remove.sql)" "owns 1 board"
expect_refusal "removal copy, another idea was merged into the person's idea" "insert into public.ideas (board_id, author_id, title) select b.id, u.id, 'K merged into Del' from public.boards b, auth.users u where b.slug = 'lumen' and u.email = 'j-nik@feedbox.test'; update public.ideas set merged_into_id = (select id from public.ideas where title = 'K idea by Del') where title = 'K merged into Del'; $(cat $COPIES/remove.sql)" "merged into ideas by this person"
expect_refusal "removal copy pasted twice" "$(twice $COPIES/remove.sql)" "pasted twice into one query: then nothing was changed"
expect_success "removal copy" "$(cat $COPIES/remove.sql)"
expect_check "$REMOVAL_CHECK" PASS
OFFLINE_AFTER=$(sql "select vote_count || '/' || comment_count from public.ideas where title = 'Offline mode'")
if [[ -n "$OFFLINE_BASE" && "$OFFLINE_AFTER" == "$OFFLINE_BASE" ]]; then
  ok "the counts follow: Offline mode is back to $OFFLINE_BASE votes/comments without Del's vote and comment"
else
  bad "the counts on Offline mode: $OFFLINE_AFTER after the removal (expected $OFFLINE_BASE, as before Del)"
fi
expect_check "$REMOVAL_CHECK" FAIL "update triad.project set name = 'feedbox-prod'"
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
copy_for supabase/history/nik/checks/person-removal.sql feedbox-preview "$N2" "$REMOVAL_CHECK"
expect_check "$REMOVAL_CHECK" FAIL
expect_success "removal copy after OSF3" "$(cat $COPIES/remove-n2.sql)"
expect_check "$REMOVAL_CHECK" PASS
N2_LEFT=$(sql "select count(*) from public.messages where body = 'N2 sent twice'")
if [[ "$N2_LEFT" == "0" ]]; then ok "the person's message, with its key, is gone"; else bad "messages left: $N2_LEFT (expected 0)"; fi
expect_check preview-message-key PASS
echo "   After OSF3 the older preview check no longer matches (the fingerprint now includes the message key):"
expect_check preview-messages FAIL

echo "== N3. feedbox-preview: the OSF4c migration (an idea or a comment posted twice is stored once)"
expect_check preview-post-key FAIL
expect_refusal "OSF4c prod script in preview" "$(cat $APPLYP_PROD)" "only for feedbox-prod"
expect_refusal "OSF4c preview script pasted twice" "$(twice $APPLYP_PREVIEW)" "pasted twice into one query. Nothing was changed: the whole query is undone"
expect_success "OSF4c preview script" "$(cat $APPLYP_PREVIEW)"
expect_check preview-post-key PASS
expect_check prod-post-key FAIL
expect_refusal "OSF4c preview script again" "$(cat $APPLYP_PREVIEW)" "already exists"
echo "   The keys work on the pasted migration: the same key twice from one person is one idea, and one comment."
expect_success "a member signs in and sets a name (test person)" "$(person n3-member); update public.profiles set display_name = 'Ola P.' where id = (select id from auth.users where email = 'n3-member@feedbox.test')"
expect_success "the member posts an idea with a key" "$(act_as n3-member) set local role authenticated; insert into public.ideas (board_id, title, client_key) select id, 'N3 posted twice', '7c9e6679-7425-40de-944b-e07fc1f90ae7' from public.boards where slug = 'lumen'"
expect_refusal "the same idea key again from the same member" "$(act_as n3-member) set local role authenticated; insert into public.ideas (board_id, title, client_key) select id, 'N3 posted twice', '7c9e6679-7425-40de-944b-e07fc1f90ae7' from public.boards where slug = 'lumen'" "ideas_author_client_key_idx"
expect_success "the member comments with a key" "$(act_as n3-member) set local role authenticated; insert into public.comments (idea_id, body, client_key) select id, 'N3 commented twice', '7c9e6679-7425-40de-944b-e07fc1f90ae7' from public.ideas where title = 'N3 posted twice'"
expect_refusal "the same comment key again from the same member" "$(act_as n3-member) set local role authenticated; insert into public.comments (idea_id, body, client_key) select id, 'N3 commented twice', '7c9e6679-7425-40de-944b-e07fc1f90ae7' from public.ideas where title = 'N3 posted twice'" "comments_author_client_key_idx"
N3_COUNT=$(sql "select (select count(*) from public.ideas where title = 'N3 posted twice') || '/' || (select count(*) from public.comments where body = 'N3 commented twice')")
if [[ "$N3_COUNT" == "1/1" ]]; then ok "the idea and the comment are each stored once"; else bad "ideas/comments stored: $N3_COUNT (expected 1/1)"; fi
echo "   Removing a person still works after OSF4c (the template accepts the new fingerprint):"
N3=$(sql "select id from auth.users where email = 'n3-member@feedbox.test'")
copy_for "$REMOVE" feedbox-preview "$N3" "$COPIES/remove-n3.sql"
copy_for supabase/history/nik/checks/person-removal.sql feedbox-preview "$N3" "$REMOVAL_CHECK"
expect_check "$REMOVAL_CHECK" FAIL
expect_success "removal copy after OSF4c" "$(cat $COPIES/remove-n3.sql)"
expect_check "$REMOVAL_CHECK" PASS
N3_LEFT=$(sql "select (select count(*) from public.ideas where title = 'N3 posted twice') + (select count(*) from public.comments where body = 'N3 commented twice')")
if [[ "$N3_LEFT" == "0" ]]; then ok "the person's idea and comment, with their keys, are gone"; else bad "rows left: $N3_LEFT (expected 0)"; fi
expect_check preview-post-key PASS
echo "   After OSF4c the older preview check no longer matches (the fingerprint now includes the post keys):"
expect_check preview-message-key FAIL

echo "== N4. feedbox-preview: the EDIT1 migration (an idea's title and details can be edited)"
expect_check preview-edit-idea FAIL
expect_refusal "EDIT1 prod script in preview" "$(cat $APPLYE_PROD)" "only for feedbox-prod"
expect_refusal "EDIT1 preview script pasted twice" "$(twice $APPLYE_PREVIEW)" "pasted twice into one query. Nothing was changed: the whole query is undone"
expect_success "EDIT1 preview script" "$(cat $APPLYE_PREVIEW)"
expect_check preview-edit-idea PASS
expect_check prod-edit-idea FAIL
expect_refusal "EDIT1 preview script again" "$(cat $APPLYE_PREVIEW)" "already exists"
echo "   Editing works on the pasted migration: the author while Open, another member never."
expect_success "a member signs in and sets a name (test person)" "$(person n4-author); update public.profiles set display_name = 'Ida E.' where id = (select id from auth.users where email = 'n4-author@feedbox.test')"
expect_success "another member signs in and sets a name (test person)" "$(person n4-other); update public.profiles set display_name = 'Oto E.' where id = (select id from auth.users where email = 'n4-other@feedbox.test')"
expect_success "the member posts an idea" "$(act_as n4-author) set local role authenticated; insert into public.ideas (board_id, title) select id, 'N4 before the edit' from public.boards where slug = 'lumen'"
expect_success "the author edits it while it is Open" "$(act_as n4-author) set local role authenticated; select public.edit_idea((select id from public.ideas where title = 'N4 before the edit'), 'N4 after the edit', 'Edited details.')"
expect_refusal "another member edits it" "$(act_as n4-other) set local role authenticated; select public.edit_idea((select id from public.ideas where title = 'N4 after the edit'), 'N4 by another', '')" "Only the idea's author or an owner of this board can edit it."
expect_refusal "a signed-in person changes the title directly" "$(act_as n4-author) set local role authenticated; update public.ideas set title = 'N4 directly' where title = 'N4 after the edit'" "permission denied"
N4_STATE=$(sql "select title || '/' || (edited_at is not null) || '/' || vote_count from public.ideas where title like 'N4 %'")
if [[ "$N4_STATE" == "N4 after the edit/true/1" ]]; then ok "the idea has the new title, an edit time and still its one vote"; else bad "the idea is: $N4_STATE (expected 'N4 after the edit/true/1')"; fi
echo "   Removing a person still works after EDIT1 (the template accepts the new fingerprint):"
N4=$(sql "select id from auth.users where email = 'n4-author@feedbox.test'")
copy_for "$REMOVE" feedbox-preview "$N4" "$COPIES/remove-n4.sql"
copy_for supabase/history/nik/checks/person-removal.sql feedbox-preview "$N4" "$REMOVAL_CHECK"
expect_check "$REMOVAL_CHECK" FAIL
expect_success "removal copy after EDIT1" "$(cat $COPIES/remove-n4.sql)"
expect_check "$REMOVAL_CHECK" PASS
N4_LEFT=$(sql "select count(*) from public.ideas where title like 'N4 %'")
if [[ "$N4_LEFT" == "0" ]]; then ok "the person's edited idea is gone"; else bad "ideas left: $N4_LEFT (expected 0)"; fi
expect_check preview-edit-idea PASS
echo "   After EDIT1 the older preview check no longer matches (the fingerprint now includes edit_idea):"
expect_check preview-post-key FAIL
rm -rf "$COPIES"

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

echo "== M3. The local database as supabase db reset builds it up to the OSF3 migration (feedbox-preview before task OSF4c)"
reset --version "$OSF3"
sql "update triad.project set name = 'feedbox-preview'" >/dev/null
echo "   The migration files give the same database as the pasted scripts:"
expect_check preview-message-key PASS
expect_check preview-message-key-before FAIL
expect_check preview-post-key FAIL
expect_refusal "OSF3 preview script on the local database up to OSF3" "$(cat $APPLYK_PREVIEW)" "already exists"

echo "== M4. The local database as supabase db reset builds it up to the OSF4c migration (feedbox-preview before task EDIT1)"
reset --version "$OSF4C"
sql "update triad.project set name = 'feedbox-preview'" >/dev/null
echo "   The migration files give the same database as the pasted scripts:"
expect_check preview-post-key PASS
expect_check preview-message-key FAIL
expect_check preview-edit-idea FAIL
expect_refusal "OSF4c preview script on the local database up to OSF4c" "$(cat $APPLYP_PREVIEW)" "already exists"

echo "== M5. The local database as supabase db reset builds it (all seven migrations)"
reset
sql "update triad.project set name = 'feedbox-preview'" >/dev/null
echo "   The migration files give the same database as the pasted scripts:"
expect_check preview-edit-idea PASS
expect_check preview-post-key FAIL
expect_refusal "EDIT1 preview script on the full local database" "$(cat $APPLYE_PREVIEW)" "already exists"

echo "== S. A new installer's project (task OSF2): the general set-up scripts in supabase/setup"
# A fresh project after step 2: every migration applied, no marker, no board, nobody signed in.
reset --no-seed
MARK=supabase/setup/project-marker.sql
BOARD=supabase/setup/board.sql
FIRST=supabase/setup/first-owner.sql
SETUP=$(mktemp -d)
# fill <file> <key> <value> [<key> <value> ...]: the file's text with the values typed into its
# block "values", as an installer does in the SQL Editor. A key is a variable (v_slug) in a
# changing script, or a column (slug) in a check.
fill() {
  python3 - "$@" <<'PY'
import re, sys
path, pairs = sys.argv[1], sys.argv[2:]
text = open(path).read()
start, end = text.index("-- values:begin"), text.index("-- values:end")
block = text[start:end]
for key, value in zip(pairs[::2], pairs[1::2]):
    value = value.replace("'", "''")
    block, n1 = re.subn(r"(\b%s\s+constant text := )''" % re.escape(key), lambda m: m.group(1) + "'" + value + "'", block)
    block, n2 = re.subn(r"''(::text as %s\b)" % re.escape(key), lambda m: "'" + value + "'" + m.group(1), block)
    if n1 + n2 != 1:
        sys.exit("fill: no value %s in %s" % (key, path))
sys.stdout.write(text[:start] + block + text[end:])
PY
}
# filled <check name> <key> <value> ...: a copy of a set-up check with its values, as a file.
filled() { local name="$1"; shift; fill "supabase/setup/$name.sql" "$@" > "$SETUP/$name.sql"; echo "$SETUP/$name.sql"; }
both() { printf '%s\n%s\n' "$1" "$1"; }

BOARD_VALUES=(v_for myapp-prod v_slug myapp v_name "Nik's & Co <App>" v_tagline "Ideas & votes" v_intro "Post an idea; vote for <yours>.")
BOARD_CHECK=(project myapp-prod slug myapp name "Nik's & Co <App>" tagline "Ideas & votes" intro "Post an idea; vote for <yours>.")

echo "   Step 1, the project marker:"
expect_check supabase/setup/project-marker-check.sql FAIL
expect_check "$(filled project-marker-check project myapp-prod)" FAIL
expect_refusal "board script before the marker" "$(fill $BOARD "${BOARD_VALUES[@]}")" "no project marker"
expect_refusal "marker, the name left empty" "$(cat $MARK)" "project name in the block \"values\" at the top is empty"
expect_refusal "marker, a name with capitals" "$(fill $MARK v_name MyApp)" "is not 2 to 40 lowercase"
expect_refusal "marker, the name local" "$(fill $MARK v_name local)" "kept for the local database"
expect_refusal "marker pasted twice" "$(both "$(fill $MARK v_name myapp-prod)")" "pasted twice into one query. Nothing was changed: the whole query is undone"
expect_success "marker myapp-prod" "$(fill $MARK v_name myapp-prod)"
expect_check "$(filled project-marker-check project myapp-prod)" PASS
expect_check "$(filled project-marker-check project myapp-preview)" FAIL
expect_check supabase/setup/project-marker-check.sql FAIL
expect_check "$(filled project-marker-check project myapp-prod)" FAIL "grant usage on schema triad to anon"
expect_check "$(filled project-marker-check project myapp-prod)" FAIL "alter table triad.project disable row level security"
expect_check "$(filled project-marker-check project myapp-prod)" FAIL "grant select on triad.project to authenticated"
expect_refusal "marker again" "$(fill $MARK v_name myapp-prod)" "already marked as myapp-prod"
expect_refusal "marker again, another name" "$(fill $MARK v_name myapp-preview)" "already marked as myapp-prod"

echo "   Step 3, the board (step 2, the migrations, ran with the reset):"
expect_check "$(filled board-check "${BOARD_CHECK[@]}")" FAIL
expect_refusal "board, values left empty" "$(cat $BOARD)" "missing: project, slug, name"
expect_refusal "board, the slug not allowed" "$(fill $BOARD v_for myapp-prod v_slug "My App" v_name MyApp)" "is not 2 to 40 lowercase"
expect_refusal "board, a name of 81 characters" "$(fill $BOARD v_for myapp-prod v_slug myapp v_name "$(printf 'x%.0s' {1..81})")" "too long"
expect_refusal "board, another project's name" "$(fill $BOARD v_for myapp-preview v_slug myapp v_name MyApp)" "marked myapp-prod, not myapp-preview"
expect_refusal "board, a migration changed" "grant insert on public.ideas to anon; $(fill $BOARD "${BOARD_VALUES[@]}")" "does not match the Feedbox migrations"
expect_refusal "board, the OSF3 migration missing" "drop index public.messages_author_client_key_idx; alter table public.messages drop column client_key; $(fill $BOARD "${BOARD_VALUES[@]}")" "does not match the Feedbox migrations"
expect_refusal "board, no migration applied" "drop table public.boards cascade; $(fill $BOARD "${BOARD_VALUES[@]}")" "not applied"
expect_refusal "board pasted twice" "$(both "$(fill $BOARD "${BOARD_VALUES[@]}")")" "pasted twice into one query. Nothing was changed: the whole query is undone"
expect_success "board myapp (with ', & and < in its text)" "$(fill $BOARD "${BOARD_VALUES[@]}")"
expect_check "$(filled board-check "${BOARD_CHECK[@]}")" PASS
expect_check "$(filled board-check "${BOARD_CHECK[@]}")" FAIL "update public.boards set tagline = 'Something else'"
expect_check "$(filled board-check project myapp-prod slug myapp name "Nik's & Co <App>" tagline "Ideas & votes" intro "")" FAIL
expect_check "$(filled board-check project myapp-prod slug other name Other)" FAIL
expect_check "$(filled board-check project myapp-preview slug myapp name "Nik's & Co <App>" tagline "Ideas & votes" intro "Post an idea; vote for <yours>.")" FAIL
expect_check "$(filled board-check "${BOARD_CHECK[@]}")" FAIL "grant insert on public.ideas to anon"
expect_refusal "board again" "$(fill $BOARD "${BOARD_VALUES[@]}")" "already has a board \"myapp\""

echo "   Step 4, the first owner:"
OWNER_VALUES=(v_for myapp-prod v_slug myapp v_email "S-Owner@Feedbox.test")
OWNER_CHECK=(project myapp-prod slug myapp email s-owner@feedbox.test)
expect_check "$(filled first-owner-check "${OWNER_CHECK[@]}")" FAIL
expect_refusal "first owner, values left empty" "$(cat $FIRST)" "missing: project, slug, email"
expect_refusal "first owner, not an email address" "$(fill $FIRST v_for myapp-prod v_slug myapp v_email s-owner)" "has no \"@\""
expect_refusal "first owner, nobody signed in yet" "$(fill $FIRST "${OWNER_VALUES[@]}")" "nobody signs in with the email address"
expect_success "the owner signs in for the first time (test person, no display name yet)" "$(person s-owner)"
expect_refusal "first owner, no display name yet" "$(fill $FIRST "${OWNER_VALUES[@]}")" "has no display name yet"
expect_success "the owner sets a display name" "update public.profiles set display_name = 'Sam Owner' where id = (select id from auth.users where email = 's-owner@feedbox.test')"
expect_success "another person signs in and sets a name" "$(person s-other); update public.profiles set display_name = 'Olga Other' where id = (select id from auth.users where email = 's-other@feedbox.test')"
expect_refusal "first owner, no such board" "$(fill $FIRST v_for myapp-prod v_slug other v_email s-owner@feedbox.test)" "no board \"other\""
expect_refusal "first owner, another project's name" "$(fill $FIRST v_for myapp-preview v_slug myapp v_email s-owner@feedbox.test)" "marked myapp-prod, not myapp-preview"
expect_refusal "first owner, no marker" "drop table triad.project; $(fill $FIRST "${OWNER_VALUES[@]}")" "no project marker"
expect_refusal "first owner, a migration changed" "grant insert on public.ideas to anon; $(fill $FIRST "${OWNER_VALUES[@]}")" "does not match the Feedbox migrations"
expect_refusal "first owner, the board has an owner already" "insert into public.board_owners (board_id, user_id) select b.id, u.id from public.boards b, auth.users u where b.slug = 'myapp' and u.email = 's-other@feedbox.test'; $(fill $FIRST "${OWNER_VALUES[@]}")" "already has 1 owner"
expect_refusal "first owner pasted twice" "$(both "$(fill $FIRST "${OWNER_VALUES[@]}")")" "pasted twice into one query. Nothing was changed: the whole query is undone"
S_OUT=$(sql "$(fill $FIRST v_for myapp-prod v_slug myapp v_email nobody@feedbox.test)")
if printf '%s' "$S_OUT" | grep -q 'Refused' && ! printf '%s' "$S_OUT" | grep -qi 'nobody@feedbox.test'; then
  ok "a refusal never repeats the email address"
else
  bad "a refusal repeated the email address, or did not refuse: $S_OUT"
fi
expect_success "first owner (the email typed with capitals)" "$(fill $FIRST "${OWNER_VALUES[@]}")"
expect_check "$(filled first-owner-check "${OWNER_CHECK[@]}")" PASS
S_OUT=$(sql "$(cat "$(filled first-owner-check "${OWNER_CHECK[@]}")")")
if ! printf '%s' "$S_OUT" | grep -qi 's-owner@feedbox.test'; then ok "the check never shows the email address"; else bad "the check showed the email address"; fi
expect_check "$(filled first-owner-check project myapp-prod slug myapp email s-other@feedbox.test)" FAIL
expect_check "$(filled first-owner-check "${OWNER_CHECK[@]}")" FAIL "delete from public.board_owners"
expect_check "$(filled first-owner-check "${OWNER_CHECK[@]}")" FAIL "insert into public.board_owners (board_id, user_id) select b.id, u.id from public.boards b, auth.users u where b.slug = 'myapp' and u.email = 's-other@feedbox.test'"
expect_check "$(filled first-owner-check "${OWNER_CHECK[@]}")" FAIL "update public.profiles set display_name = null where id = (select id from auth.users where email = 's-owner@feedbox.test')"
expect_check "$(filled first-owner-check "${OWNER_CHECK[@]}")" FAIL "update triad.project set name = 'myapp-preview'"
expect_check "$(filled first-owner-check "${OWNER_CHECK[@]}")" FAIL "grant insert on public.ideas to anon"
expect_check "$(filled board-check "${BOARD_CHECK[@]}")" PASS
expect_refusal "first owner again" "$(fill $FIRST "${OWNER_VALUES[@]}")" "already has 1 owner"
echo "   The owner functions work for the new owner: Sam posts an idea and moves it to Planned."
expect_success "Sam posts an idea and plans it" "insert into public.ideas (board_id, author_id, title) select b.id, u.id, 'S first idea' from public.boards b, auth.users u where b.slug = 'myapp' and u.email = 's-owner@feedbox.test'; $(act_as s-owner) set local role authenticated; select public.set_idea_status((select id from public.ideas where title = 'S first idea'), 'planned')"
S_STATUS=$(sql "select status from public.ideas where title = 'S first idea'")
if [[ "$S_STATUS" == "planned" ]]; then ok "the idea is Planned"; else bad "the idea's status: '$S_STATUS' (expected planned)"; fi
expect_refusal "another person cannot change the status" "$(act_as s-other) set local role authenticated; select public.set_idea_status((select id from public.ideas where title = 'S first idea'), 'open')" "owner"
echo "== S2. A new installer removes a person on request (task OSF2b): supabase/setup/remove-person.sql"
# The same fresh project as S, with its board myapp and its owner Sam. Rita signs in, writes and asks to be removed.
# Her 3 votes: her own idea (posting casts the author's vote), Sam's idea, and the merged idea (its vote is in the merge log).
REMOVE_ANY=supabase/setup/remove-person.sql
expect_success "Rita signs in and writes: an idea, a vote, a comment, a vote in the merge log, a message (test person)" "$(person s2-rita); update public.profiles set display_name = 'Rita Remove' where id = (select id from auth.users where email = 's2-rita@feedbox.test');
  insert into public.ideas (board_id, author_id, title) select b.id, u.id, t from public.boards b, auth.users u, unnest(array['S2 idea by Rita', 'S2 idea by Sam', 'S2 merge target', 'S2 merge source']) t where b.slug = 'myapp' and u.email = case when t = 'S2 idea by Rita' then 's2-rita@feedbox.test' else 's-owner@feedbox.test' end;
  insert into public.votes (idea_id, user_id) select i.id, u.id from public.ideas i, auth.users u where i.title in ('S2 idea by Sam', 'S2 merge source') and u.email = 's2-rita@feedbox.test';
  insert into public.votes (idea_id, user_id) select i.id, u.id from public.ideas i, auth.users u where i.title = 'S2 idea by Rita' and u.email = 's-other@feedbox.test';
  insert into public.comments (idea_id, author_id, body) select i.id, u.id, 'S2 comment by Rita' from public.ideas i, auth.users u where i.title = 'S2 idea by Sam' and u.email = 's2-rita@feedbox.test';
  insert into public.comments (idea_id, author_id, body) select i.id, u.id, 'S2 comment by Olga on Rita''s idea' from public.ideas i, auth.users u where i.title = 'S2 idea by Rita' and u.email = 's-other@feedbox.test';
  insert into public.comments (idea_id, author_id, body) select i.id, u.id, 'S2 comment by Olga' from public.ideas i, auth.users u where i.title = 'S2 idea by Sam' and u.email = 's-other@feedbox.test';
  insert into public.messages (board_id, author_id, body) select b.id, u.id, 'S2 message by Rita' from public.boards b, auth.users u where b.slug = 'myapp' and u.email = 's2-rita@feedbox.test';
  $(act_as s-owner) select public.merge_ideas((select id from public.ideas where title = 'S2 merge source'), (select id from public.ideas where title = 'S2 merge target'))"
RITA=$(sql "select id from auth.users where email = 's2-rita@feedbox.test'")
OLGA=$(sql "select id from auth.users where email = 's-other@feedbox.test'")
S2_BEFORE=$(sql "select concat_ws(' ', (select count(*) from auth.users), (select count(*) from public.ideas), (select count(*) from public.votes), (select count(*) from public.comments), (select count(*) from public.messages), (select count(*) from public.idea_merge_votes))")
RM_VALUES=(v_for myapp-prod v_person "$RITA")
RM_CHECK=(project myapp-prod person "$RITA")
echo "   Before the removal, the check says what is still there (and shows no name or email):"
expect_check "$(filled remove-person-check "${RM_CHECK[@]}")" FAIL
S2_OUT=$(sql "$(cat "$(filled remove-person-check "${RM_CHECK[@]}")")")
if printf '%s' "$S2_OUT" | grep -q '3|person removed|FAIL|FAIL: the person still exists, with 1 ideas (with 2 votes and comments by other people on them, which go too); 3 votes; 1 comments; 1 votes in the merge log; 1 messages to owners; owner of 0 boards' \
   && ! printf '%s' "$S2_OUT" | grep -qiE 'Rita|s2-rita|feedbox.test'; then
  ok "the check counts what goes, without the name or the email address"
else
  bad "the check before the removal: $S2_OUT"
fi
expect_check supabase/setup/remove-person-check.sql FAIL
expect_check "$(filled remove-person-check project myapp-prod person not-a-uid)" FAIL
expect_refusal "removal, values left empty" "$(cat $REMOVE_ANY)" "missing: project, User UID"
expect_refusal "removal, the User UID left empty" "$(fill $REMOVE_ANY v_for myapp-prod)" "missing: User UID"
expect_refusal "removal, an email address instead of the User UID" "$(fill $REMOVE_ANY v_for myapp-prod v_person s2-rita@feedbox.test)" "is not a User UID"
S2_OUT=$(sql "$(fill $REMOVE_ANY v_for myapp-prod v_person s2-rita@feedbox.test)")
if ! printf '%s' "$S2_OUT" | grep -qi 's2-rita'; then ok "a refusal never repeats what was typed as the person"; else bad "a refusal repeated the value: $S2_OUT"; fi
expect_refusal "removal, another project's name" "$(fill $REMOVE_ANY v_for myapp-preview v_person "$RITA")" "marked myapp-prod, not myapp-preview"
expect_refusal "removal, no marker" "drop table triad.project; $(fill $REMOVE_ANY "${RM_VALUES[@]}")" "no project marker"
expect_refusal "removal, a migration changed" "grant insert on public.ideas to anon; $(fill $REMOVE_ANY "${RM_VALUES[@]}")" "does not match the Feedbox migrations"
expect_refusal "removal, the OSF3 migration missing" "drop index public.messages_author_client_key_idx; alter table public.messages drop column client_key; $(fill $REMOVE_ANY "${RM_VALUES[@]}")" "does not match the Feedbox migrations"
expect_refusal "removal, no migration applied" "drop table public.boards cascade; $(fill $REMOVE_ANY "${RM_VALUES[@]}")" "not applied"
expect_refusal "removal, a person who does not exist" "$(fill $REMOVE_ANY v_for myapp-prod v_person 3f2b6c1e-8a4d-4c2e-9b7a-1d2e3f4a5b6c)" "no person with the User UID"
expect_refusal "removal, the person owns a board" "insert into public.board_owners (board_id, user_id) select b.id, '$RITA' from public.boards b where b.slug = 'myapp'; $(fill $REMOVE_ANY "${RM_VALUES[@]}")" "owns 1 board"
expect_refusal "removal, another idea was merged into the person's idea" "update public.ideas set merged_into_id = (select id from public.ideas where title = 'S2 idea by Rita') where title = 'S2 idea by Sam'; $(fill $REMOVE_ANY "${RM_VALUES[@]}")" "merged into ideas by this person"
expect_refusal "removal pasted twice" "$(both "$(fill $REMOVE_ANY "${RM_VALUES[@]}")")" "pasted twice into one query. Nothing was changed: the whole query is undone"
S2_SAME=$(sql "select concat_ws(' ', (select count(*) from auth.users), (select count(*) from public.ideas), (select count(*) from public.votes), (select count(*) from public.comments), (select count(*) from public.messages), (select count(*) from public.idea_merge_votes))")
if [[ "$S2_SAME" == "$S2_BEFORE" ]]; then ok "after every refusal, the people, ideas, votes, comments, messages and merge-log votes are as before: $S2_SAME"; else bad "counts changed by a refusal: $S2_BEFORE -> $S2_SAME"; fi
expect_success "removal of Rita (the User UID typed in capitals)" "$(fill $REMOVE_ANY v_for myapp-prod v_person "$(printf '%s' "$RITA" | tr a-f A-F)")"
expect_check "$(filled remove-person-check "${RM_CHECK[@]}")" PASS
S2_GONE=$(sql "select concat_ws(' ',
  (select count(*) from public.ideas where title = 'S2 idea by Rita'),
  (select count(*) from public.comments where body in ('S2 comment by Rita', 'S2 comment by Olga on Rita''s idea')),
  (select count(*) from public.votes where user_id = '$OLGA'),
  (select count(*) from public.messages where body = 'S2 message by Rita'),
  (select count(*) from public.idea_merge_votes where user_id = '$RITA'))")
if [[ "$S2_GONE" == "0 0 0 0 0" ]]; then ok "gone: Rita's idea with Olga's vote and comment on it, her comment, her message, her vote in the merge log"; else bad "left of Rita's things: $S2_GONE (expected 0 0 0 0 0)"; fi
S2_KEPT=$(sql "select concat_ws(' ',
  (select count(*) from public.ideas where title in ('S2 idea by Sam', 'S2 merge target', 'S2 merge source', 'S first idea')),
  (select count(*) from public.comments where body = 'S2 comment by Olga'),
  (select count(*) from public.idea_merges),
  (select count(*) from public.board_owners),
  (select count(*) from public.boards where slug = 'myapp'),
  (select vote_count || '/' || comment_count from public.ideas where title = 'S2 idea by Sam'))")
if [[ "$S2_KEPT" == "4 1 1 1 1 1/1" ]]; then ok "kept: the other ideas, Olga's comment, the merge record, the owner and the board; the counts follow (S2 idea by Sam: only Sam's own vote and Olga's comment)"; else bad "kept: $S2_KEPT (expected '4 1 1 1 1 1/1')"; fi
expect_check "$(filled remove-person-check "${RM_CHECK[@]}")" FAIL "update triad.project set name = 'myapp-preview'"
expect_check "$(filled remove-person-check "${RM_CHECK[@]}")" FAIL "grant insert on public.ideas to anon"
expect_check "$(filled remove-person-check project myapp-prod person "$OLGA")" FAIL
expect_check "$(filled first-owner-check "${OWNER_CHECK[@]}")" PASS
expect_check "$(filled board-check "${BOARD_CHECK[@]}")" PASS
expect_refusal "removal again" "$(fill $REMOVE_ANY "${RM_VALUES[@]}")" "no person with the User UID"
rm -rf "$SETUP"

echo "== E. Back to the normal local database"
reset
echo
if [[ $FAILURES -eq 0 ]]; then
  echo "SQL checks: all $CHECKS expectations met."
else
  echo "SQL checks: $FAILURES of $CHECKS expectations NOT met."
  exit 1
fi
