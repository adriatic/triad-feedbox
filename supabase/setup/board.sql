-- supabase/setup/board.sql | 171 lines | last line: -- end of board.sql
-- =============================================================================
-- Set-up, step 3 of 4: your board (task OSF2). CHANGES the database: adds ONE
-- row to public.boards. Run once in the SQL Editor of the project, after
-- supabase/setup/project-marker.sql (step 1) and the migrations (step 2).
--
-- How: paste this whole file into a new query, type your values between the
-- quotes in the block "values" below (and change nothing else), then click
-- Run. Your values stay in the SQL Editor; there is nothing to save in the
-- repository. Set the same slug as FEEDBOX_BOARD_SLUG in the deployment's
-- settings: that is the board the deployment shows.
--
-- * ONE statement (a do-block): all or nothing. No psql commands.
-- * It refuses, and changes nothing, unless: the project, slug and name are
--   typed in; the slug is 2 to 40 lowercase letters, digits and dashes; the
--   name is at most 80 characters, the tagline 200 and the intro 500; the
--   project marker (triad.project) says the project typed in; every Feedbox
--   migration is applied, unchanged (the same fingerprint as the checks); and
--   there is no board with this slug yet. If the script was pasted twice
--   into one query, the message says so.
-- * Check afterwards with supabase/setup/board-check.sql.
-- * A later migration changes the fingerprint below; the task that adds it
--   updates this script, its check and their tests.
-- =============================================================================

do $board$
declare
-- values:begin (type your values between the quotes; change nothing else)
  v_for     constant text := '';  -- the name of this project, as in project-marker.sql
  v_slug    constant text := '';  -- the address name of the board, for example myapp (also FEEDBOX_BOARD_SLUG)
  v_name    constant text := '';  -- the name of the board, shown at the top, for example MyApp
  v_tagline constant text := '';  -- one line under the name (may stay empty)
  v_intro   constant text := '';  -- a short paragraph above the ideas (may stay empty)
-- values:end
  v_project  text;
  v_md5      text;
  v_same_txn boolean;
  v_at       timestamptz;
begin
  -- 1. The values.
  if btrim(v_for) = '' or btrim(v_slug) = '' or btrim(v_name) = '' then
    raise exception 'Refused: the block "values" at the top needs the project name, the slug and the board''s name (missing: %). Type them between the quotes, then run again. Nothing was changed.',
      concat_ws(', ', case when btrim(v_for) = '' then 'project' end, case when btrim(v_slug) = '' then 'slug' end,
                case when btrim(v_name) = '' then 'name' end);
  end if;
  if v_slug !~ '^[a-z0-9-]{2,40}$' then
    raise exception 'Refused: the slug "%" is not 2 to 40 lowercase letters, digits and dashes. Nothing was changed.', v_slug;
  end if;
  if char_length(v_name) > 80 or char_length(v_tagline) > 200 or char_length(v_intro) > 500 then
    raise exception 'Refused: too long: the name may have 80 characters (it has %), the tagline 200 (%), the intro 500 (%). Nothing was changed.',
      char_length(v_name), char_length(v_tagline), char_length(v_intro);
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
  if to_regclass('public.boards') is null then
    raise exception 'Refused: the Feedbox migrations are not applied in this project (no table public.boards). Run the files of supabase/migrations first, in order. Nothing was changed.';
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

  -- 4. Refuse to run twice (also when pasted twice into one query).
  select b.xmin::text = (pg_current_xact_id()::xid)::text, b.created_at
    into v_same_txn, v_at
  from public.boards b where b.slug = v_slug;
  if v_same_txn then
    raise exception 'Refused: this script was pasted twice into one query. Nothing was changed: the whole query is undone. Clear the editor, paste the script once and run it again.';
  end if;
  if v_at is not null then
    raise exception 'Refused: this project already has a board "%" (created %). This script has run before, or was pasted twice into one query. Nothing was changed by this copy.', v_slug, v_at;
  end if;

  insert into public.boards (slug, name, tagline, intro) values (v_slug, v_name, v_tagline, v_intro);
end;
$board$;
-- end of board.sql
