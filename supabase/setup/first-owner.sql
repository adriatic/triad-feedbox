-- supabase/setup/first-owner.sql | 191 lines | last line: -- end of first-owner.sql
-- =============================================================================
-- Set-up, step 4 of 4: the board's first owner (task OSF2). CHANGES the
-- database: adds ONE row to public.board_owners. Run once in the SQL Editor
-- of the project, after supabase/setup/board.sql (step 3) and after the
-- future owner has signed in once on the deployment and set a display name.
--
-- How: paste this whole file into a new query, type your values between the
-- quotes in the block "values" below (and change nothing else), then click
-- Run. The owner is found by the email address they sign in with. That
-- address stays in the SQL Editor: never save a copy with it in the
-- repository, and the script's messages never repeat it.
--
-- * ONE statement (a do-block): all or nothing. No psql commands.
-- * It refuses, and changes nothing, unless: the three values are typed in;
--   the project marker (triad.project) says the project typed in; every
--   Feedbox migration is applied, unchanged (the same fingerprint as the
--   checks); the board exists; exactly one person signs in with that email
--   address and has set a display name; and the board has no owner yet (this
--   script makes the FIRST owner; more owners are a reviewed script of their
--   own). If the script was pasted twice into one query, the message says so.
-- * Check afterwards with supabase/setup/first-owner-check.sql.
-- * A later migration changes the fingerprint below; the task that adds it
--   updates this script, its check and their tests.
-- =============================================================================

do $owner$
declare
-- values:begin (type your values between the quotes; change nothing else)
  v_for   constant text := '';  -- the name of this project, as in project-marker.sql
  v_slug  constant text := '';  -- the slug of the board, as in board.sql
  v_email constant text := '';  -- the email address the owner signs in with
-- values:end
  v_project  text;
  v_md5      text;
  v_board    uuid;
  v_people   bigint;
  v_person   uuid;
  v_name     text;
  v_owners   bigint;
  v_same_txn boolean;
begin
  -- 1. The values.
  if btrim(v_for) = '' or btrim(v_slug) = '' or btrim(v_email) = '' then
    raise exception 'Refused: the block "values" at the top needs the project name, the board''s slug and the owner''s email address (missing: %). Type them between the quotes, then run again. Nothing was changed.',
      concat_ws(', ', case when btrim(v_for) = '' then 'project' end, case when btrim(v_slug) = '' then 'slug' end,
                case when btrim(v_email) = '' then 'email' end);
  end if;
  if position('@' in v_email) = 0 then
    raise exception 'Refused: the email value in the block "values" has no "@", so it is not an email address. Nothing was changed.';
  end if;

  -- 2. Refuse in the wrong project.
  if to_regclass('triad.project') is null then
    raise exception 'Refused: this project has no project marker (triad.project). Run supabase/setup/project-marker.sql first. Nothing was changed.';
  end if;
  select p.name into v_project from triad.project p;
  if v_project is distinct from v_for then
    raise exception 'Refused: this project is marked %, not % (the project name in the block "values"). Check the project name at the top of the page. Nothing was changed.', coalesce(v_project, '(no name)'), v_for;
  end if;

  -- 3. Refuse unless every Feedbox migration is applied, unchanged.
  if to_regclass('public.boards') is null or to_regclass('public.board_owners') is null then
    raise exception 'Refused: the Feedbox migrations are not applied in this project (no table public.boards or public.board_owners). Nothing was changed.';
  end if;
  with
-- shared:fingerprint:begin (what the migration created, read from the catalog)
mig as (
  select
    (select coalesce(string_agg(c.relname, ',' order by c.relname), '')
       from pg_class c
      where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'p', 'v', 'm', 'f')) as tables,
    (select count(*)
       from pg_class c
      where c.relnamespace = 'public'::regnamespace and c.relkind = 'r' and c.relrowsecurity) as rls_on,
    (select coalesce(string_agg(e.enumlabel, ',' order by e.enumsortorder), '')
       from pg_enum e where e.enumtypid = to_regtype('public.idea_status')) as idea_status,
    (select coalesce(md5(string_agg(format('%s.%s %s %s %s', c.table_name, c.column_name, c.data_type,
                                           c.is_nullable, coalesce(c.column_default, '')),
                                    E'\n' order by c.table_name, c.ordinal_position)), '')
       from information_schema.columns c where c.table_schema = 'public') as columns_md5,
    (select coalesce(md5(string_agg(i.indexdef, E'\n' order by i.indexname)), '')
       from pg_indexes i where i.schemaname = 'public') as indexes_md5,
    (select count(*) from pg_policies p where p.schemaname = 'public') as policies_n,
    (select coalesce(md5(string_agg(format('%s.%s %s %s %s %s %s', p.tablename, p.policyname, p.permissive, p.cmd,
                                           p.roles, coalesce(p.qual, ''), coalesce(p.with_check, '')),
                                    E'\n' order by p.tablename, p.policyname)), '')
       from pg_policies p where p.schemaname = 'public') as policies_md5,
    (select coalesce(string_agg(g.x, '; ' order by g.x), '')
       from (select format('%s %s %s', case a.grantee when 0 then 'PUBLIC' else a.grantee::regrole::text end,
                           c.relname, string_agg(a.privilege_type, ',' order by a.privilege_type)) as x
               from pg_class c cross join lateral aclexplode(c.relacl) a
              where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'S')
                and (a.grantee = 0 or a.grantee in (to_regrole('anon'), to_regrole('authenticated')))
              group by a.grantee, c.relname) g) as table_grants,
    (select coalesce(string_agg(g.x, '; ' order by g.x), '')
       from (select format('%s %s %s %s', case a.grantee when 0 then 'PUBLIC' else a.grantee::regrole::text end,
                           c.relname, a.privilege_type, string_agg(t.attname, ',' order by t.attname)) as x
               from pg_class c
               join pg_attribute t on t.attrelid = c.oid and t.attnum > 0 and not t.attisdropped
               cross join lateral aclexplode(t.attacl) a
              where c.relnamespace = 'public'::regnamespace and c.relkind = 'r'
                and (a.grantee = 0 or a.grantee in (to_regrole('anon'), to_regrole('authenticated')))
              group by a.grantee, c.relname, a.privilege_type) g) as column_grants,
    (select count(*) from pg_proc p
      where p.pronamespace in ('public'::regnamespace, to_regnamespace('private'))) as functions_n,
    (select coalesce(md5(string_agg(format('%s.%s(%s) %s %s %s %s %s', p.pronamespace::regnamespace, p.proname,
                                           pg_get_function_identity_arguments(p.oid), pg_get_function_result(p.oid),
                                           p.prosecdef, p.provolatile, coalesce(array_to_string(p.proconfig, ','), ''),
                                           md5(p.prosrc)),
                                    E'\n' order by p.pronamespace::regnamespace::text, p.proname)), '')
       from pg_proc p
      where p.pronamespace in ('public'::regnamespace, to_regnamespace('private'))) as functions_md5,
    (select string_agg(format('%s: %s', r.role,
                              coalesce((select string_agg(p.proname, ',' order by p.proname)
                                          from pg_proc p
                                         where p.pronamespace in ('public'::regnamespace, to_regnamespace('private'))
                                           and has_function_privilege(r.role, p.oid, 'EXECUTE')), 'none')),
                       '; ' order by r.role)
       from (values ('anon'), ('authenticated')) as r (role)) as function_exec,
    (select coalesce(string_agg(r.role, ',' order by r.role), 'none')
       from (values ('anon'), ('authenticated')) as r (role)
      where to_regnamespace('private') is not null
        and has_schema_privilege(r.role, to_regnamespace('private'), 'USAGE')) as private_usage,
    (select count(*)
       from pg_trigger t join pg_class c on c.oid = t.tgrelid
      where not t.tgisinternal
        and (c.relnamespace = 'public'::regnamespace
             or (t.tgrelid = 'auth.users'::regclass and t.tgname = 'on_auth_user_created'))) as triggers_n,
    (select coalesce(md5(string_agg(pg_get_triggerdef(t.oid), E'\n' order by t.tgrelid::regclass::text, t.tgname)), '')
       from pg_trigger t join pg_class c on c.oid = t.tgrelid
      where not t.tgisinternal
        and (c.relnamespace = 'public'::regnamespace
             or (t.tgrelid = 'auth.users'::regclass and t.tgname = 'on_auth_user_created'))) as triggers_md5,
    (select count(*) from pg_trigger t
      where t.tgrelid = 'auth.users'::regclass and t.tgname = 'on_auth_user_created') as auth_trigger_n,
    (select coalesce(string_agg(e.extnamespace::regnamespace::text, ','), 'not installed')
       from pg_extension e where e.extname = 'pg_trgm') as trgm_schema,
    (select count(*) from information_schema.columns c
      where c.table_schema = 'public' and c.column_name ilike '%mail%') as mail_columns
),
mig_all as (
  select md5(concat_ws('|', m.tables, m.rls_on, m.idea_status, m.columns_md5, m.indexes_md5, m.policies_n,
                       m.policies_md5, m.table_grants, m.column_grants, m.functions_n, m.functions_md5,
                       m.function_exec, m.private_usage, m.triggers_n, m.triggers_md5, m.auth_trigger_n,
                       m.trgm_schema, m.mail_columns)) as md5
  from mig m
),
-- shared:fingerprint:end
  fp as (select a.md5 from mig_all a)
  select fp.md5 into v_md5 from fp;
  if v_md5 is distinct from '002f7c06c86e81f1e646401d67a4d054' then
    raise exception 'Refused: the database does not match the Feedbox migrations in supabase/migrations, all applied and unchanged (fingerprint %, expected 002f7c06c86e81f1e646401d67a4d054). Is a migration missing? Nothing was changed.', v_md5;
  end if;

  -- 4. The board.
  select b.id into v_board from public.boards b where b.slug = v_slug;
  if v_board is null then
    raise exception 'Refused: this project has no board "%". Run supabase/setup/board.sql first. Nothing was changed.', v_slug;
  end if;

  -- 5. The person: found by the email address they sign in with (never repeated in a message).
  select count(*) into v_people from auth.users u where lower(u.email) = lower(btrim(v_email));
  if v_people = 0 then
    raise exception 'Refused: nobody signs in with the email address in the block "values" yet. The owner signs in once on the deployment and sets a display name; then run this script again. Nothing was changed.';
  end if;
  if v_people > 1 then
    raise exception 'Refused: % people sign in with the email address in the block "values", so this script cannot tell which one is meant. Nothing was changed.', v_people;
  end if;
  select u.id, p.display_name into v_person, v_name
  from auth.users u left join public.profiles p on p.id = u.id
  where lower(u.email) = lower(btrim(v_email));
  if v_name is null then
    raise exception 'Refused: the person who signs in with that email address has no display name yet. They set one on the deployment (it asks after the first sign-in); then run this script again. Nothing was changed.';
  end if;

  -- 6. The FIRST owner only (also catches a double paste).
  select o.xmin::text = (pg_current_xact_id()::xid)::text into v_same_txn
  from public.board_owners o where o.board_id = v_board and o.user_id = v_person;
  if v_same_txn then
    raise exception 'Refused: this script was pasted twice into one query. Nothing was changed: the whole query is undone. Clear the editor, paste the script once and run it again.';
  end if;
  select count(*) into v_owners from public.board_owners o where o.board_id = v_board;
  if v_owners > 0 then
    raise exception 'Refused: the board "%" already has % owner(s). This script makes only the first owner; it has run before, or was pasted twice into one query. Nothing was changed by this copy.', v_slug, v_owners;
  end if;

  insert into public.board_owners (board_id, user_id) values (v_board, v_person);
end;
$owner$;
-- end of first-owner.sql
