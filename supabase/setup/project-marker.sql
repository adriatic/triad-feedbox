-- supabase/setup/project-marker.sql | 75 lines | last line: -- end of project-marker.sql
-- =============================================================================
-- Set-up, step 1 of 4: the project marker (task OSF2). CHANGES the database:
-- ONE row in triad.project. Run once per hosted Supabase project, in its SQL
-- Editor, before anything else.
--
-- Why: SQL cannot tell one Supabase project from another (every project's
-- database is called "postgres"). So each project gets a name, set ONCE with
-- this script, and every Feedbox set-up script and check reads it first and
-- refuses to run in a project with another name. Give each of your projects
-- its own name, for example "myapp-preview" and "myapp-prod".
--
-- How: paste this whole file into a new query, type the project's name
-- between the quotes in the block "values" below (and change nothing else),
-- then click Run. Your value stays in the SQL Editor; there is nothing to
-- save in the repository.
--
-- * ONE statement (a do-block): all or nothing. No psql commands.
-- * It refuses, and changes nothing, if the name is empty, is not 2 to 40
--   lowercase letters, digits and dashes (starting with a letter or digit),
--   is "local" (kept for the local database), or if this project already has
--   a marker. If it was pasted twice into one query, the message says so.
-- * The schema "triad" is not exposed by the API (only the schemas listed in
--   the project's API settings are). Its privileges are also revoked from
--   anon and authenticated, and row-level security is on with no policy.
-- * Check afterwards with supabase/setup/project-marker-check.sql.
-- =============================================================================

do $marker$
declare
-- values:begin (type your value between the quotes; change nothing else)
  v_name constant text := '';  -- the name of this project, for example myapp-prod
-- values:end
  v_existing text;
  v_at       timestamptz;
  v_same_txn boolean;
begin
  -- 1. The value.
  if btrim(v_name) = '' then
    raise exception 'Refused: the project name in the block "values" at the top is empty. Type it between the quotes, then run again. Nothing was changed.';
  end if;
  if v_name !~ '^[a-z0-9][a-z0-9-]{1,39}$' then
    raise exception 'Refused: the project name "%" is not 2 to 40 lowercase letters, digits and dashes, starting with a letter or digit. Nothing was changed.', v_name;
  end if;
  if v_name = 'local' then
    raise exception 'Refused: the name "local" is kept for the local database (supabase/marker/local.sql). Choose another name. Nothing was changed.';
  end if;

  -- 2. Already marked? This also catches a double paste.
  if to_regclass('triad.project') is not null then
    select p.name, p.marked_at, p.xmin::text = (pg_current_xact_id()::xid)::text
      into v_existing, v_at, v_same_txn
    from triad.project p;
    if v_same_txn then
      raise exception 'Refused: this script was pasted twice into one query. Nothing was changed: the whole query is undone. Clear the editor, paste the script once and run it again.';
    end if;
    if v_existing is not null then
      raise exception 'Refused: this project is already marked as % (since %). A marker is set once. If you pasted this script twice into one query, that is the cause. Nothing was changed by this copy.', v_existing, v_at;
    end if;
  end if;

  -- 3. The marker.
  create schema if not exists triad;
  revoke all on schema triad from public, anon, authenticated;
  create table if not exists triad.project (
    id        boolean primary key default true check (id),
    name      text not null check (name ~ '^[a-z0-9][a-z0-9-]{1,39}$'),
    marked_at timestamptz not null default now()
  );
  revoke all on table triad.project from public, anon, authenticated;
  alter table triad.project enable row level security;
  insert into triad.project (name) values (v_name);
end;
$marker$;
-- end of project-marker.sql
