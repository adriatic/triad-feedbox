-- supabase/setup/remove-person.sql | 196 lines | last line: -- end of remove-person.sql
-- =============================================================================
-- Removes ONE person and everything they wrote, on their request (task OSF2b;
-- README, "Privacy"). CHANGES the database. Run in the SQL Editor of the
-- project where the person signed in; it works in any Feedbox installation.
--
-- How: paste this whole file into a new query, type your values between the
-- quotes in the block "values" below (and change nothing else), then click
-- Run. The person is named by their user id: the "User UID" in the Supabase
-- dashboard, Authentication, Users. Never use their email address or name
-- (never save a copy with their values in a repository), and the script's
-- messages never repeat their name or email address.
-- Run supabase/setup/remove-person-check.sql with the same values first, to
-- see what will be removed, and again afterwards: it must then PASS.
--
-- What goes: the person (auth.users), and through the database's own
-- "on delete cascade" rules their profile, their ideas (with every vote,
-- comment and changelog line on those ideas, also other people's), their
-- votes, their comments, their votes in the merge log (idea_merge_votes: an
-- undone merge then does not give them back) and their messages to the
-- owners. What stays: everything by other people on other people's ideas;
-- and where the person hid something as an owner, wrote a changelog entry,
-- or merged or undid a merge, that record stays and only the link to the
-- person is cleared.
--
-- * ONE statement (a do-block): all or nothing. No psql commands.
-- * It refuses, and changes nothing, unless: the two values are typed in and
--   the user id has the form of a User UID; the project marker
--   (triad.project) says the project typed in; every Feedbox migration is
--   applied, unchanged (the same fingerprint as the checks); the person
--   exists; the person owns no board (an owner is removed as an owner first,
--   with a reviewed script of its own); and no idea by someone else has been
--   merged into one of their ideas. If the script was pasted twice into one
--   query, the message says so.
-- * This is the general form of Nik's template,
--   supabase/history/nik/people/remove-person.sql: it removes and keeps
--   exactly the same, and it takes any project name.
-- * A later migration changes the fingerprint below; the task that adds it
--   updates this script, its check and their tests.
-- =============================================================================

do $remove$
declare
-- values:begin (type your values between the quotes; change nothing else)
  v_for    constant text := '';  -- the name of this project, as in project-marker.sql
  v_person constant text := '';  -- the User UID of the person (Authentication, Users), never an email address
-- values:end
  v_project  text;
  v_md5      text;
  v_id       uuid;
  v_owner    bigint;
  v_merged   bigint;
begin
  -- 1. The values.
  if btrim(v_for) = '' or btrim(v_person) = '' then
    raise exception 'Refused: the block "values" at the top needs the project name and the person''s User UID (missing: %). Type them between the quotes, then run again. Nothing was changed.',
      concat_ws(', ', case when btrim(v_for) = '' then 'project' end, case when btrim(v_person) = '' then 'User UID' end);
  end if;
  if btrim(v_person) !~ '^[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{12}$' then
    raise exception 'Refused: the User UID value in the block "values" is not a User UID (it looks like 3f2b6c1e-8a4d-4c2e-9b7a-1d2e3f4a5b6c; copy it from Authentication, Users). Nothing was changed.';
  end if;
  v_id := btrim(v_person)::uuid;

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
  -- Task OSF4c: every migration (37daea37…), or every migration before OSF4c (a01d78c2…), so that an
  -- installation that has not applied the OSF4c migration yet can still remove a person.
  if v_md5 is distinct from '37daea372fd006a449cce6ce0507263d' and v_md5 is distinct from 'a01d78c29d5444433731cd96ae51e616' then
    raise exception 'Refused: the database does not match the Feedbox migrations in supabase/migrations, all applied and unchanged, with or without the newest (OSF4c) (fingerprint %, expected 37daea372fd006a449cce6ce0507263d or a01d78c29d5444433731cd96ae51e616). Is a migration missing? Nothing was changed.', v_md5;
  end if;

  -- 4. The person must exist. A second copy in the same query finds the mark the first one left.
  if current_setting('triad.removed_person', true) = v_id::text then
    raise exception 'Refused: this script was pasted twice into one query. Nothing was changed: the whole query is undone. Clear the editor, paste the script once and run it again.';
  end if;
  if not exists (select 1 from auth.users u where u.id = v_id) then
    raise exception 'Refused: there is no person with the User UID in the block "values" in this project. Either the person was removed already, or the User UID was copied from another project. Run the check script to see. Nothing was changed.';
  end if;

  -- 5. An owner is removed as an owner first, with a reviewed script of its own.
  select count(*) into v_owner from public.board_owners o where o.user_id = v_id;
  if v_owner > 0 then
    raise exception 'Refused: this person owns % board(s). Remove them as an owner first, with a reviewed script of its own. Nothing was changed.', v_owner;
  end if;

  -- 6. Ideas merged into one of theirs would point at nothing (merged_into_id has no cascade).
  select count(*) into v_merged
  from public.ideas m join public.ideas i on i.id = m.merged_into_id
  where i.author_id = v_id and m.author_id <> v_id;
  if v_merged > 0 then
    raise exception 'Refused: % idea(s) by other people were merged into ideas by this person, and would point at nothing. This needs a reviewed script of its own. Nothing was changed.', v_merged;
  end if;

  delete from auth.users u where u.id = v_id;
  -- Marks this transaction only (gone when the query ends), so that a second copy can tell.
  perform set_config('triad.removed_person', v_id::text, true);
end;
$remove$;
-- end of remove-person.sql
