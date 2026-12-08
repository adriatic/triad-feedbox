-- supabase/setup/first-owner-check.sql | 204 lines | last line: -- end of first-owner-check.sql
-- =============================================================================
-- READ-ONLY check (task OSF2). Changes nothing: one SELECT.
-- When: right after supabase/setup/first-owner.sql, in the same project.
-- Type the same values as in first-owner.sql between the quotes in the block
-- "values" below, then click Run. The email address is never shown in the
-- result.
-- It checks the project marker, that every Feedbox migration is applied
-- unchanged, that the board exists, that it has exactly one owner, and that
-- this owner is the person who signs in with that email address and has a
-- display name.
-- Result: rows (n, check_name, result, message). Row 0 is the overall result.
-- =============================================================================

with
-- values:begin (type your values between the quotes; change nothing else)
vals as (
  select ''::text as project,  -- the name of this project, as in project-marker.sql
         ''::text as slug,     -- the slug of the board, as in board.sql
         ''::text as email     -- the email address the owner signs in with
),
-- values:end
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
own as (
  select (xpath('/table/row/boards/text()', x))[1]::text::int as boards,
         (xpath('/table/row/owners/text()', x))[1]::text::int as owners,
         (xpath('/table/row/is_person/text()', x))[1]::text = 'true' as is_person,
         (xpath('/table/row/owner_name/text()', x))[1]::text as owner_name
  from vals v
  cross join lateral (select query_to_xml(format(
           'select (select count(*) from public.boards b where b.slug = %1$L) as boards,
                   (select count(*) from public.board_owners o join public.boards b on b.id = o.board_id
                     where b.slug = %1$L) as owners,
                   (select bool_and(lower(u.email) = lower(btrim(%2$L)))
                      from public.board_owners o join public.boards b on b.id = o.board_id
                      join auth.users u on u.id = o.user_id
                     where b.slug = %1$L) as is_person,
                   (select string_agg(coalesce(p.display_name, %3$L), %4$L order by p.display_name)
                      from public.board_owners o join public.boards b on b.id = o.board_id
                      left join public.profiles p on p.id = o.user_id
                     where b.slug = %1$L) as owner_name', v.slug, v.email, '(no display name)', ', '), false, false, '') as x
         where to_regclass('public.boards') is not null and to_regclass('public.board_owners') is not null) q
),
checks (n, check_name, ok, detail) as (
  select 1, 'project', v.project <> '' and (select name from project) = v.project,
         case when v.project = '' then 'the project name in the block "values" at the top is empty. Type it between the quotes, then run again.'
              when (select name from project) is null then 'this project has no project marker (triad.project). Run supabase/setup/project-marker.sql first.'
              when (select name from project) = v.project then format('this project is marked %s.', v.project)
              else format('this project is marked %s, not %s.', (select name from project), v.project) end
  from vals v
  union all
  select 2, 'migrations', a.md5 = '37daea372fd006a449cce6ce0507263d',
         case when a.md5 = '37daea372fd006a449cce6ce0507263d'
              then 'every Feedbox migration is applied, unchanged (fingerprint 37daea372fd006a449cce6ce0507263d).'
              else format('the database does not match the Feedbox migrations in supabase/migrations, all applied and unchanged (fingerprint %s, expected 37daea372fd006a449cce6ce0507263d).', a.md5) end
  from mig_all a
  union all
  select 3, 'board', coalesce(o.boards, 0) = 1,
         case when v.slug = '' then 'the slug in the block "values" is empty.'
              when coalesce(o.boards, 0) = 1 then format('the board "%s" exists.', v.slug)
              else format('there is no board "%s".', v.slug) end
  from vals v left join own o on true
  union all
  select 4, 'one owner', coalesce(o.owners, 0) = 1,
         format('the board "%s" has %s owner(s) (expected exactly 1).', v.slug, coalesce(o.owners, 0))
  from vals v left join own o on true
  union all
  select 5, 'owner is the person', v.email <> '' and coalesce(o.owners, 0) = 1 and coalesce(o.is_person, false)
                                   and o.owner_name is distinct from '(no display name)',
         case when v.email = '' then 'the email value in the block "values" is empty.'
              when coalesce(o.owners, 0) = 0 then 'there is no owner whose email address could be checked.'
              when not coalesce(o.is_person, false) then format('the owner (%s) is not the person who signs in with the email address in the block "values".', o.owner_name)
              when o.owner_name = '(no display name)' then 'the owner signs in with that email address but has no display name.'
              else format('the owner is %s, who signs in with the email address in the block "values".', o.owner_name) end
  from vals v left join own o on true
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
-- end of first-owner-check.sql
