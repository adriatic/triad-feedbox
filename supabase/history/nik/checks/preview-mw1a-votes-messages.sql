-- supabase/checks/preview-mw1a-votes-messages.sql | 341 lines | last line: -- end of preview-mw1a-votes-messages.sql
-- =============================================================================
-- READ-ONLY listing (task MW1a). Changes nothing: one SELECT. Safe to run
-- again, and safe if pasted twice (it only reads).
-- For: feedbox-preview only. When: after Nik's MW1 run of 2026-12-02.
-- It checks that this is feedbox-preview (project marker; anywhere else it
-- shows nothing but the refusal) and that the database is the Feedbox v1, O2,
-- F6a and CT1 migrations. Then it lists, for the MW1 run:
--   a. every vote on the idea "MW1 idea from Bea" (voter, time), and what the
--      database keeps about votes taken back. The title is matched whatever
--      its capitals and spaces at the ends (task MW1b: Bea typed
--      "MW1 Idea from Bea");
--   b. the idea's stored vote count next to the number of its vote rows;
--   c. every message sent to the owners of Lumen on 2026-12-02 (sender name,
--      email, time), and every message ever stored for member3@congral.us;
--   d. what the database records about refused attempts for Bea K.
--      (member2@congral.us) and Cal T. (member3@congral.us), and their counts;
--   e. every vote a congral.us person made that day, on any idea;
--   f. the congral.us people, with their names.
-- Times are shown in Pacific time; "2026-12-02" means that day in Pacific time.
-- Result: rows (n, check_name, result, message). Row 0 is the overall result.
-- Rows 1 and 2 are checks. From row 300 on, every row is a listing: its
-- result is PASS when it was listed, and the message is what was found.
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
-- The idea "MW1 idea from Bea" on the board lumen (normally exactly one), in
-- any capitals: Bea's title was "MW1 Idea from Bea" (task MW1b).
bea_idea as (
  select i.id, i.title, i.vote_count, i.created_at, i.hidden_at, i.merged_into_id, i.author_id,
         row_number() over (order by i.id) as k
  from public.ideas i
  join public.boards b on b.id = i.board_id
  where b.slug = 'lumen' and lower(btrim(i.title)) = 'mw1 idea from bea'
),
-- Everyone who signs in with an address at congral.us (Nik's test people).
pp as (
  select u.id, u.email::text as email, coalesce(p.display_name, '(no name yet)') as name,
         u.created_at as signed_up, u.last_sign_in_at
  from auth.users u
  left join public.profiles p on p.id = u.id
  where u.email like '%@congral.us'
),
bea_votes as (
  select v.idea_id, v.created_at, coalesce(p.display_name, '(no name)') as name, coalesce(u.email::text, '(no email)') as email,
         row_number() over (order by v.created_at, v.idea_id, v.user_id) as k
  from public.votes v
  join bea_idea i on i.id = v.idea_id
  left join public.profiles p on p.id = v.user_id
  left join auth.users u on u.id = v.user_id
),
bea_merge_notes as (
  select mv.user_id, mv.source_voted_at, mv.added_to_target, mv.target_vote_removed_at, m.source_id, m.target_id,
         row_number() over (order by m.id, mv.user_id) as k
  from public.idea_merge_votes mv
  join public.idea_merges m on m.id = mv.merge_id
  where m.source_id in (select id from bea_idea) or m.target_id in (select id from bea_idea)
),
day_votes as (
  select v.created_at, i.id as idea_id, i.title, i.vote_count, pp.name, pp.email,
         row_number() over (order by v.created_at, i.id, pp.email) as k
  from public.votes v
  join pp on pp.id = v.user_id
  join public.ideas i on i.id = v.idea_id
  where (v.created_at at time zone 'America/Los_Angeles')::date = date '2026-12-02'
),
lumen_msgs as (
  select m.id, m.created_at, m.read_at, m.body, coalesce(p.display_name, '(no name)') as name,
         coalesce(u.email::text, '(no email)') as email,
         row_number() over (order by m.created_at, m.id) as k
  from public.messages m
  join public.boards b on b.id = m.board_id
  left join public.profiles p on p.id = m.author_id
  left join auth.users u on u.id = m.author_id
  where b.slug = 'lumen'
    and (m.created_at at time zone 'America/Los_Angeles')::date = date '2026-12-02'
),
lumen_all as (
  select count(*) as total, count(*) filter (where m.read_at is null) as unread
  from public.messages m
  join public.boards b on b.id = m.board_id
  where b.slug = 'lumen'
),
cal_msgs as (
  select m.id, m.created_at, b.slug, m.body,
         row_number() over (order by m.created_at, m.id) as k
  from public.messages m
  join public.boards b on b.id = m.board_id
  join auth.users u on u.id = m.author_id
  where u.email = 'member3@congral.us'
),
activity as (
  select pp.email, pp.name,
         (select count(*) from public.ideas i where i.author_id = pp.id
            and (i.created_at at time zone 'America/Los_Angeles')::date = date '2026-12-02') as ideas,
         (select count(*) from public.comments c where c.author_id = pp.id
            and (c.created_at at time zone 'America/Los_Angeles')::date = date '2026-12-02') as comments,
         (select count(*) from public.votes v where v.user_id = pp.id
            and (v.created_at at time zone 'America/Los_Angeles')::date = date '2026-12-02') as votes,
         (select count(*) from public.messages m where m.author_id = pp.id
            and (m.created_at at time zone 'America/Los_Angeles')::date = date '2026-12-02') as messages,
         case pp.email when 'member2@congral.us' then 1 else 2 end as k
  from pp
  where pp.email in ('member2@congral.us', 'member3@congral.us')
),
people_rows as (
  select pp.*, row_number() over (order by pp.email) as k from pp
),
checks (n, check_name, ok, detail) as (
  select 1, 'project', (select name from project) = 'feedbox-preview',
         case when (select name from project) = 'feedbox-preview'
              then 'this project is marked feedbox-preview, as expected.'
              when (select name from project) is null
              then 'this project has no project marker (triad.project). This script is for feedbox-preview only; it showed nothing.'
              else format('this project is marked %s; this script is for feedbox-preview only, so it showed nothing.', (select name from project)) end
  union all
  select 2, 'migrations', a.md5 = 'f48a2386ba60d5b8353cc684891bdc25',
         case when a.md5 = 'f48a2386ba60d5b8353cc684891bdc25'
              then 'the Feedbox v1, O2, F6a and CT1 migrations are present and unchanged (fingerprint f48a2386ba60d5b8353cc684891bdc25).'
              else format('the database does not match the Feedbox v1, O2, F6a and CT1 migrations (fingerprint %s, expected f48a2386ba60d5b8353cc684891bdc25). The rows below may be incomplete.', a.md5) end
  from mig_all a
  union all
  select 300, 'a. the idea',
         true,
         case when (select count(*) from bea_idea) = 0
              then 'NO idea titled "MW1 idea from Bea" (in any capitals) is on the board lumen.'
              else (select string_agg(format('idea %s "%s", posted %s Pacific by %s; hidden: %s; merged: %s.',
                                             i.id, i.title, to_char(i.created_at at time zone 'America/Los_Angeles', 'YYYY-MM-DD HH24:MI:SS'),
                                             coalesce((select pp.name || ' <' || pp.email || '>' from pp where pp.id = i.author_id), 'someone outside congral.us'),
                                             case when i.hidden_at is null then 'no' else 'yes' end,
                                             case when i.merged_into_id is null then 'no' else 'into idea ' || i.merged_into_id end),
                                      ' ' order by i.id)
                    from bea_idea i) end
  union all
  select 300 + v.k::int, 'a. vote ' || v.k, true,
         format('idea %s: a vote by %s <%s>, made %s Pacific (%s UTC).',
                v.idea_id, v.name, v.email,
                to_char(v.created_at at time zone 'America/Los_Angeles', 'YYYY-MM-DD HH24:MI:SS'),
                to_char(v.created_at at time zone 'UTC', 'HH24:MI:SS'))
  from bea_votes v
  union all
  select 390, 'a. votes taken back', true,
         case when (select count(*) from bea_merge_notes) = 0
              then 'the database keeps NO record of a vote taken back: remove_my_vote deletes the vote row. The only note of a removal is in idea_merge_votes, after a merge, and there is none for this idea.'
              else (select string_agg(format('merge note: idea %s into %s, person %s, voted on the source %s, removed on the target %s.',
                                             mn.source_id, mn.target_id, mn.user_id,
                                             to_char(mn.source_voted_at at time zone 'America/Los_Angeles', 'YYYY-MM-DD HH24:MI:SS'),
                                             coalesce(to_char(mn.target_vote_removed_at at time zone 'America/Los_Angeles', 'YYYY-MM-DD HH24:MI:SS'), 'never')),
                                      ' ' order by mn.k)
                    from bea_merge_notes mn) end
  union all
  select 400 + i.k::int, 'b. count ' || i.k, true,
         format('idea %s: stored vote count %s; vote rows %s; %s.',
                i.id, i.vote_count, (select count(*) from public.votes v where v.idea_id = i.id),
                case when i.vote_count = (select count(*) from public.votes v where v.idea_id = i.id)
                     then 'they agree' else 'they DIFFER' end)
  from bea_idea i
  union all
  select 500, 'c. messages on lumen', true,
         (select format('the board lumen holds %s messages in all, %s of them not read yet. Sent on 2026-12-02 (Pacific time): %s, listed below.',
                        a.total, a.unread, (select count(*) from lumen_msgs))
            from lumen_all a)
  union all
  select 500 + m.k::int, 'c. message ' || m.k, true,
         format('message %s from %s <%s>, sent %s Pacific (%s UTC), %s: "%s"',
                m.id, m.name, m.email,
                to_char(m.created_at at time zone 'America/Los_Angeles', 'YYYY-MM-DD HH24:MI:SS'),
                to_char(m.created_at at time zone 'UTC', 'HH24:MI:SS'),
                case when m.read_at is null then 'not read yet'
                     else 'read ' || to_char(m.read_at at time zone 'America/Los_Angeles', 'HH24:MI:SS') || ' Pacific' end,
                left(m.body, 80))
  from lumen_msgs m
  union all
  select 590, 'c. messages from Cal', true,
         case when (select count(*) from cal_msgs) = 0
              then 'member3@congral.us has NO message stored on any board, on any day.'
              else (select string_agg(format('message %s on the board %s, sent %s Pacific: "%s"',
                                             c.id, c.slug, to_char(c.created_at at time zone 'America/Los_Angeles', 'YYYY-MM-DD HH24:MI:SS'),
                                             left(c.body, 80)),
                                      ' ' order by c.k)
                    from cal_msgs c) end
  union all
  select 600, 'd. refused attempts', true,
         'the database records NO refused attempt: the per-hour limits count the rows a person has stored in the last hour (private.recent_count), and a refused insert leaves no row and no log. The counts below show how close each person came to the limits (5 ideas, 30 comments, 100 votes, 5 messages an hour).'
  union all
  select 600 + a.k, 'd. ' || a.name, true,
         format('%s <%s> stored on 2026-12-02 (Pacific): ideas %s, comments %s, votes still in place %s, messages %s.',
                a.name, a.email, a.ideas, a.comments, a.votes, a.messages)
  from activity a
  union all
  select 609, 'd. people found', true,
         format('people found: member2@congral.us %s, member3@congral.us %s (expected yes, yes).',
                case when exists (select 1 from pp where pp.email = 'member2@congral.us') then 'yes' else 'NO' end,
                case when exists (select 1 from pp where pp.email = 'member3@congral.us') then 'yes' else 'NO' end)
  union all
  select 700, 'e. votes that day', true,
         format('every vote still in place that a congral.us person made on 2026-12-02 (Pacific), on any idea: %s, listed below.',
                (select count(*) from day_votes))
  union all
  select 700 + d.k::int, 'e. vote ' || d.k, true,
         format('%s Pacific: %s <%s> on idea %s "%s" (its count now %s).',
                to_char(d.created_at at time zone 'America/Los_Angeles', 'YYYY-MM-DD HH24:MI:SS'),
                d.name, d.email, d.idea_id, left(d.title, 60), d.vote_count)
  from day_votes d
  union all
  select 800 + r.k::int, 'f. person ' || r.k, true,
         format('%s is "%s"; signed up %s Pacific; last sign-in %s.',
                r.email, r.name,
                to_char(r.signed_up at time zone 'America/Los_Angeles', 'YYYY-MM-DD HH24:MI:SS'),
                coalesce(to_char(r.last_sign_in_at at time zone 'America/Los_Angeles', 'YYYY-MM-DD HH24:MI:SS') || ' Pacific', 'never'))
  from people_rows r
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
-- end of preview-mw1a-votes-messages.sql
