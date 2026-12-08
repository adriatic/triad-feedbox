-- supabase/history/nik/checks/preview-post-key.sql | 256 lines | last line: -- end of preview-post-key.sql
-- =============================================================================
-- READ-ONLY check (task OSF4c). Changes nothing: one SELECT.
-- For: feedbox-preview. When: right after supabase/history/nik/apply/preview-post-key.sql,
-- and at any time afterwards. Run before that script, it FAILs on check 2 and
-- says that the OSF4c migration is missing.
-- It checks that this is feedbox-preview (project marker); that the database is the
-- Feedbox v1, O2, F6a, CT1, OSF3 and OSF4c migrations, all unchanged; that
-- public.ideas and public.comments each have the column client_key (uuid, may
-- be empty) and the unique index on (author_id, client_key) for rows with a
-- key; that signed-in people may write only the columns they post, and
-- visitors nothing; that a person may still post only as themselves, with a
-- display name; and that the rate limits are on. It also counts the ideas and
-- comments with a key (information).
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
keyinfo as (
  select
         (select count(*) from pg_attribute a
           where a.attrelid = to_regclass('public.ideas') and a.attname = 'client_key' and not a.attisdropped) as ideas_columns,
         coalesce((select format_type(a.atttypid, a.atttypmod) from pg_attribute a
                    where a.attrelid = to_regclass('public.ideas') and a.attname = 'client_key' and not a.attisdropped), '') as ideas_type,
         coalesce((select not a.attnotnull from pg_attribute a
                    where a.attrelid = to_regclass('public.ideas') and a.attname = 'client_key' and not a.attisdropped), false) as ideas_nullable,
         coalesce((select i.indexdef from pg_indexes i
                    where i.schemaname = 'public' and i.indexname = 'ideas_author_client_key_idx'), '') as ideas_indexdef,
         coalesce((select string_agg(format('%s %s', a.privilege_type, t.attname), ',' order by a.privilege_type, t.attname)
                     from pg_attribute t, aclexplode(t.attacl) a
                    where t.attrelid = to_regclass('public.ideas') and t.attnum > 0
                      and a.grantee = to_regrole('authenticated') and a.privilege_type <> 'SELECT'), '') as ideas_writes,
         (select count(*) from pg_attribute t, aclexplode(t.attacl) a
           where t.attrelid = to_regclass('public.ideas') and t.attnum > 0
             and (a.grantee = 0 or a.grantee = to_regrole('anon'))) as ideas_others,
         (select count(*) from pg_policies p
           where p.schemaname = 'public' and p.tablename = 'ideas' and p.policyname = 'ideas_insert_own'
             and p.cmd = 'INSERT' and p.roles = array['authenticated']::name[]
             and position('auth.uid()' in p.with_check) > 0 and position('has_display_name()' in p.with_check) > 0) as ideas_own,
         (select count(*) from pg_trigger t
           where t.tgenabled = 'O' and t.tgrelid = to_regclass('public.ideas') and t.tgname = 'ideas_rate_limit') as ideas_limiter,
         (select count(*) from pg_attribute a
           where a.attrelid = to_regclass('public.comments') and a.attname = 'client_key' and not a.attisdropped) as comments_columns,
         coalesce((select format_type(a.atttypid, a.atttypmod) from pg_attribute a
                    where a.attrelid = to_regclass('public.comments') and a.attname = 'client_key' and not a.attisdropped), '') as comments_type,
         coalesce((select not a.attnotnull from pg_attribute a
                    where a.attrelid = to_regclass('public.comments') and a.attname = 'client_key' and not a.attisdropped), false) as comments_nullable,
         coalesce((select i.indexdef from pg_indexes i
                    where i.schemaname = 'public' and i.indexname = 'comments_author_client_key_idx'), '') as comments_indexdef,
         coalesce((select string_agg(format('%s %s', a.privilege_type, t.attname), ',' order by a.privilege_type, t.attname)
                     from pg_attribute t, aclexplode(t.attacl) a
                    where t.attrelid = to_regclass('public.comments') and t.attnum > 0
                      and a.grantee = to_regrole('authenticated') and a.privilege_type <> 'SELECT'), '') as comments_writes,
         (select count(*) from pg_attribute t, aclexplode(t.attacl) a
           where t.attrelid = to_regclass('public.comments') and t.attnum > 0
             and (a.grantee = 0 or a.grantee = to_regrole('anon'))) as comments_others,
         (select count(*) from pg_policies p
           where p.schemaname = 'public' and p.tablename = 'comments' and p.policyname = 'comments_insert_own'
             and p.cmd = 'INSERT' and p.roles = array['authenticated']::name[]
             and position('auth.uid()' in p.with_check) > 0 and position('has_display_name()' in p.with_check) > 0) as comments_own,
         (select count(*) from pg_trigger t
           where t.tgenabled = 'O' and t.tgrelid = to_regclass('public.comments') and t.tgname = 'comments_rate_limit') as comments_limiter
),
keyrows as (
  select (xpath('/table/row/ideas/text()', x))[1]::text::int as ideas,
         (xpath('/table/row/ideas_keyed/text()', x))[1]::text::int as ideas_keyed,
         (xpath('/table/row/comments/text()', x))[1]::text::int as comments,
         (xpath('/table/row/comments_keyed/text()', x))[1]::text::int as comments_keyed
  from (select query_to_xml(
                 'select (select count(*) from public.ideas) as ideas, (select count(client_key) from public.ideas) as ideas_keyed,
                         (select count(*) from public.comments) as comments, (select count(client_key) from public.comments) as comments_keyed',
                 false, false, '') as x
         where (select ideas_columns = 1 and comments_columns = 1 from keyinfo)) q
),
checks (n, check_name, ok, detail) as (
  select 1, 'project', (select name from project) = 'feedbox-preview',
         case when (select name from project) is null
              then 'this project has no project marker (triad.project). This check is for feedbox-preview.'
              else format('this project is marked %s; this check is for feedbox-preview.', (select name from project)) end
  union all
  select 2, 'migrations', a.md5 = '37daea372fd006a449cce6ce0507263d',
         case when a.md5 = '37daea372fd006a449cce6ce0507263d'
              then 'the Feedbox v1, O2, F6a, CT1, OSF3 and OSF4c migrations are present and unchanged (fingerprint 37daea372fd006a449cce6ce0507263d).'
              when a.md5 = 'a01d78c29d5444433731cd96ae51e616'
              then 'the database is the Feedbox v1, O2, F6a, CT1 and OSF3 migrations WITHOUT the OSF4c migration (fingerprint a01d78c29d5444433731cd96ae51e616, expected 37daea372fd006a449cce6ce0507263d). Run supabase/history/nik/apply/preview-post-key.sql first.'
              else format('the database does not match the Feedbox v1, O2, F6a, CT1, OSF3 and OSF4c migrations (fingerprint %s, expected 37daea372fd006a449cce6ce0507263d).', a.md5) end
  from mig_all a
  union all
  select 3, 'idea key column', (select ideas_columns = 1 and ideas_type = 'uuid' and ideas_nullable from keyinfo),
         (select case when ideas_columns = 0 then 'the column public.ideas.client_key is MISSING.'
                      else format('the column public.ideas.client_key exists, type %s (expected uuid), may be empty: %s (expected yes).',
                                  ideas_type, case when ideas_nullable then 'yes' else 'no' end) end from keyinfo)
  union all
  select 4, 'comment key column', (select comments_columns = 1 and comments_type = 'uuid' and comments_nullable from keyinfo),
         (select case when comments_columns = 0 then 'the column public.comments.client_key is MISSING.'
                      else format('the column public.comments.client_key exists, type %s (expected uuid), may be empty: %s (expected yes).',
                                  comments_type, case when comments_nullable then 'yes' else 'no' end) end from keyinfo)
  union all
  select 5, 'one idea key per person', (select ideas_indexdef = 'CREATE UNIQUE INDEX ideas_author_client_key_idx ON public.ideas USING btree (author_id, client_key) WHERE (client_key IS NOT NULL)' from keyinfo),
         (select case when ideas_indexdef = '' then 'the unique index ideas_author_client_key_idx is MISSING.'
                      else format('the index is: %s (expected the unique index on (author_id, client_key) for rows with a key).', ideas_indexdef) end
            from keyinfo)
  union all
  select 6, 'one comment key per person', (select comments_indexdef = 'CREATE UNIQUE INDEX comments_author_client_key_idx ON public.comments USING btree (author_id, client_key) WHERE (client_key IS NOT NULL)' from keyinfo),
         (select case when comments_indexdef = '' then 'the unique index comments_author_client_key_idx is MISSING.'
                      else format('the index is: %s (expected the unique index on (author_id, client_key) for rows with a key).', comments_indexdef) end
            from keyinfo)
  union all
  select 7, 'who writes', (select ideas_writes = 'INSERT board_id,INSERT body,INSERT client_key,INSERT title'
                                  and comments_writes = 'INSERT body,INSERT client_key,INSERT idea_id'
                                  and ideas_others = 0 and comments_others = 0 from keyinfo),
         (select format('signed-in people may write ideas: %s (expected INSERT board_id,INSERT body,INSERT client_key,INSERT title), and comments: %s (expected INSERT body,INSERT client_key,INSERT idea_id); visitors and everyone else: %s column rights (expected 0).',
                        coalesce(nullif(ideas_writes, ''), 'nothing'), coalesce(nullif(comments_writes, ''), 'nothing'),
                        ideas_others + comments_others) from keyinfo)
  union all
  select 8, 'posting as oneself', (select ideas_own = 1 and comments_own = 1 from keyinfo),
         (select format('the rules that let a person post an idea and a comment only as themselves, with a display name: %s and %s (expected 1 and 1).',
                        ideas_own, comments_own) from keyinfo)
  union all
  select 9, 'rate limits', (select ideas_limiter = 1 and comments_limiter = 1 from keyinfo),
         (select format('rate limit triggers switched on, on public.ideas: %s and on public.comments: %s (expected 1 and 1).',
                        ideas_limiter, comments_limiter) from keyinfo)
  union all
  select 10, 'ideas and comments', true,
         coalesce((select format('%s ideas, %s of them with a key; %s comments, %s of them with a key (information: those posted before OSF4c have none).',
                                 ideas, ideas_keyed, comments, comments_keyed) from keyrows),
                  'a column client_key is missing, so the ideas and comments were not counted.')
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
-- end of preview-post-key.sql
