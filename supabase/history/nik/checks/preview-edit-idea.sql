-- supabase/history/nik/checks/preview-edit-idea.sql | 229 lines | last line: -- end of preview-edit-idea.sql
-- =============================================================================
-- READ-ONLY check (task EDIT1). Changes nothing: one SELECT.
-- For: feedbox-preview. When: right after supabase/history/nik/apply/preview-edit-idea.sql,
-- and at any time afterwards. Run before that script, it FAILs on check 2 and
-- says that the EDIT1 migration is missing.
-- It checks that this is feedbox-preview (project marker); that the database is the
-- Feedbox v1, O2, F6a, CT1, OSF3, OSF4c and EDIT1 migrations, all unchanged; that
-- public.ideas has the column edited_at (a time, may be empty); that the
-- function public.edit_idea exists as reviewed (security definer, empty search
-- path) and that signed-in people may call it and visitors may not; that
-- signed-in people still have no update right on public.ideas and write only
-- the columns they post; and that the trigger that moves updated_at (which
-- live updates read) is on. It also counts the edited ideas (information).
-- Result: rows (n, check_name, result, message). Row 0 is the overall result.
-- =============================================================================
with
-- shared:project:begin (the project marker; never fails if it is missing)
project as (
  select (xpath('/table/row/name/text()',
           query_to_xml('select name from triad.project', false, false, '')))[1]::text as name
  where to_regclass('triad.project') is not null
),
-- shared:project:end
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
-- shared:counts:begin (rows per Feedbox table; NULL if the table does not exist)
counts as (
  select t.name,
         case when to_regclass('public.' || t.name) is not null then
           (xpath('/table/row/n/text()',
                  query_to_xml(format('select count(*) as n from public.%I', t.name), false, false, '')))[1]::text::bigint
         end as n
  from unnest(array['boards', 'profiles', 'board_owners', 'ideas', 'votes', 'comments',
                    'changelog_entries', 'changelog_items']) as t (name)
),
people as (
  select count(*) as all_people,
         count(*) filter (where u.email like '%@lumen.example') as lumen_people
  from auth.users u
),
-- shared:counts:end
editinfo as (
  select
         (select count(*) from pg_attribute a
           where a.attrelid = to_regclass('public.ideas') and a.attname = 'edited_at' and not a.attisdropped) as edited_columns,
         coalesce((select format_type(a.atttypid, a.atttypmod) from pg_attribute a
                    where a.attrelid = to_regclass('public.ideas') and a.attname = 'edited_at' and not a.attisdropped), '') as edited_type,
         coalesce((select not a.attnotnull from pg_attribute a
                    where a.attrelid = to_regclass('public.ideas') and a.attname = 'edited_at' and not a.attisdropped), false) as edited_nullable,
         to_regprocedure('public.edit_idea(bigint, text, text)') is not null as fn_exists,
         coalesce((select p.prosecdef from pg_proc p where p.oid = to_regprocedure('public.edit_idea(bigint, text, text)')), false) as fn_definer,
         coalesce((select array_to_string(p.proconfig, ',') from pg_proc p
                    where p.oid = to_regprocedure('public.edit_idea(bigint, text, text)')), '') as fn_config,
         coalesce((select pg_get_function_result(p.oid) from pg_proc p
                    where p.oid = to_regprocedure('public.edit_idea(bigint, text, text)')), '') as fn_result,
         coalesce((select has_function_privilege('authenticated', to_regprocedure('public.edit_idea(bigint, text, text)'), 'EXECUTE')
                    where to_regprocedure('public.edit_idea(bigint, text, text)') is not null), false) as fn_members,
         coalesce((select has_function_privilege('anon', to_regprocedure('public.edit_idea(bigint, text, text)'), 'EXECUTE')
                    where to_regprocedure('public.edit_idea(bigint, text, text)') is not null), false) as fn_visitors,
         coalesce((select bool_or(a.grantee = 0) from pg_proc p, aclexplode(p.proacl) a
                    where p.oid = to_regprocedure('public.edit_idea(bigint, text, text)')), false) as fn_everyone,
         (select count(*) from pg_class c, aclexplode(c.relacl) a
           where c.oid = to_regclass('public.ideas') and a.privilege_type = 'UPDATE'
             and (a.grantee = 0 or a.grantee in (to_regrole('anon'), to_regrole('authenticated')))) as table_changes,
         (select count(*) from pg_attribute t, aclexplode(t.attacl) a
           where t.attrelid = to_regclass('public.ideas') and t.attnum > 0 and a.privilege_type = 'UPDATE'
             and (a.grantee = 0 or a.grantee in (to_regrole('anon'), to_regrole('authenticated')))) as column_changes,
         coalesce((select string_agg(format('%s %s', a.privilege_type, t.attname), ',' order by a.privilege_type, t.attname)
                     from pg_attribute t, aclexplode(t.attacl) a
                    where t.attrelid = to_regclass('public.ideas') and t.attnum > 0
                      and a.grantee = to_regrole('authenticated') and a.privilege_type <> 'SELECT'), '') as ideas_writes,
         (select count(*) from pg_trigger t
           where t.tgenabled = 'O' and t.tgrelid = to_regclass('public.ideas') and t.tgname = 'ideas_before_update') as touch_trigger
),
editrows as (
  select (xpath('/table/row/ideas/text()', x))[1]::text::int as ideas,
         (xpath('/table/row/edited/text()', x))[1]::text::int as edited
  from (select query_to_xml(
                 'select (select count(*) from public.ideas) as ideas, (select count(edited_at) from public.ideas) as edited',
                 false, false, '') as x
         where (select edited_columns = 1 from editinfo)) q
),
checks (n, check_name, ok, detail) as (
  select 1, 'project', (select name from project) = 'feedbox-preview',
         case when (select name from project) is null
              then 'this project has no project marker (triad.project). This check is for feedbox-preview.'
              else format('this project is marked %s; this check is for feedbox-preview.', (select name from project)) end
  union all
  select 2, 'migrations', a.md5 = '002f7c06c86e81f1e646401d67a4d054',
         case when a.md5 = '002f7c06c86e81f1e646401d67a4d054'
              then 'the Feedbox v1, O2, F6a, CT1, OSF3, OSF4c and EDIT1 migrations are present and unchanged (fingerprint 002f7c06c86e81f1e646401d67a4d054).'
              when a.md5 = '37daea372fd006a449cce6ce0507263d'
              then 'the database is the Feedbox v1, O2, F6a, CT1, OSF3 and OSF4c migrations WITHOUT the EDIT1 migration (fingerprint 37daea372fd006a449cce6ce0507263d, expected 002f7c06c86e81f1e646401d67a4d054). Run supabase/history/nik/apply/preview-edit-idea.sql first.'
              else format('the database does not match the Feedbox v1, O2, F6a, CT1, OSF3, OSF4c and EDIT1 migrations (fingerprint %s, expected 002f7c06c86e81f1e646401d67a4d054).', a.md5) end
  from mig_all a
  union all
  select 3, 'edit time column', (select edited_columns = 1 and edited_type = 'timestamp with time zone' and edited_nullable from editinfo),
         (select case when edited_columns = 0 then 'the column public.ideas.edited_at is MISSING.'
                      else format('the column public.ideas.edited_at exists, type %s (expected timestamp with time zone), may be empty: %s (expected yes).',
                                  edited_type, case when edited_nullable then 'yes' else 'no' end) end from editinfo)
  union all
  select 4, 'edit function', (select fn_exists and fn_definer and fn_config = 'search_path=""' and fn_result = 'timestamp with time zone' from editinfo),
         (select case when not fn_exists then 'the function public.edit_idea(bigint, text, text) is MISSING.'
                      else format('public.edit_idea exists; runs with its owner''s rights: %s (expected yes); settings: %s (expected search_path=""); returns: %s (expected timestamp with time zone).',
                                  case when fn_definer then 'yes' else 'no' end, coalesce(nullif(fn_config, ''), 'none'), fn_result) end from editinfo)
  union all
  select 5, 'who may edit', (select fn_members and not fn_visitors and not fn_everyone from editinfo),
         (select format('signed-in people may call public.edit_idea: %s (expected yes); visitors: %s (expected no); everyone (PUBLIC): %s (expected no). The function itself lets only an owner, or the author of an Open idea, edit.',
                        case when fn_members then 'yes' else 'no' end, case when fn_visitors then 'yes' else 'no' end,
                        case when fn_everyone then 'yes' else 'no' end) from editinfo)
  union all
  select 6, 'no direct changes', (select table_changes = 0 and column_changes = 0
                                         and ideas_writes = 'INSERT board_id,INSERT body,INSERT client_key,INSERT title' from editinfo),
         (select format('rights to change public.ideas directly, for the table: %s and for its columns: %s (expected 0 and 0); signed-in people may write: %s (expected INSERT board_id,INSERT body,INSERT client_key,INSERT title).',
                        table_changes, column_changes, coalesce(nullif(ideas_writes, ''), 'nothing')) from editinfo)
  union all
  select 7, 'live updates', (select touch_trigger = 1 from editinfo),
         (select format('the trigger ideas_before_update, which moves updated_at when a title or details change (live updates read it), switched on: %s (expected 1).',
                        touch_trigger) from editinfo)
  union all
  select 8, 'ideas', true,
         coalesce((select format('%s ideas, %s of them edited (information: none right after the migration).', ideas, edited) from editrows),
                  'the column edited_at is missing, so the ideas were not counted.')
),
-- shared:result:begin (row 0 is the overall result; every check depends on check 1, the project)
gated as (
  select c.n, c.check_name,
         coalesce(c.ok, false) and (c.n = 1 or p.ok) as ok,
         case when c.n = 1 or p.ok then c.detail
              else 'not checked, because check 1 (project) failed.' end as detail
  from checks c
  cross join (select coalesce(bool_and(k.ok), false) as ok from checks k where k.n = 1) p
)
select 0 as n, 'overall' as check_name,
       case when bool_and(g.ok) then 'PASS' else 'FAIL' end as result,
       case when bool_and(g.ok) then format('PASS: all %s checks passed.', count(*))
            else format('FAIL: %s of %s checks failed. Stop here and send this result to Claude.ai.',
                        count(*) filter (where not g.ok), count(*)) end as message
from gated g
union all
select g.n, g.check_name,
       case when g.ok then 'PASS' else 'FAIL' end,
       case when g.ok then 'PASS: ' else 'FAIL: ' end || g.detail
from gated g
order by 1;
-- shared:result:end
-- end of preview-edit-idea.sql
