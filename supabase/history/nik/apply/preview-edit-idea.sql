-- supabase/history/nik/apply/preview-edit-idea.sql | 217 lines | last line: -- end of preview-edit-idea.sql
-- =============================================================================
-- Applies the migration supabase/migrations/20261209180000_edit_idea.sql
-- on feedbox-preview only (task EDIT1: an idea's title and details can be edited). CHANGES the
-- database: adds the column public.ideas.edited_at (a time, may be empty) and the
-- function public.edit_idea, which signed-in people may call: an owner of the board
-- may edit any idea's title and details, the author only while the idea is Open
-- (not merged, not hidden), within the same limits as posting.
-- Nothing else: no row is changed, no idea is marked as edited, and signed-in
-- people still have no update right on public.ideas.
-- Run once in the Supabase SQL Editor of feedbox-preview, in the merge task of EDIT1, before the pull request is merged.
--
-- * ONE statement (a do-block): all or nothing. No psql commands.
-- * It refuses, and changes nothing, unless: the project marker
--   (triad.project) says feedbox-preview; the column public.ideas.edited_at does
--   not exist yet; and the reviewed Feedbox v1, O2, F6a, CT1, OSF3 and OSF4c
--   migrations are present unchanged (the same fingerprint as the check
--   scripts). If the script was pasted twice into one query, the message says so.
-- * Section 4 is the migration's statements word for word;
--   tests/sql-files.test.ts keeps them identical to the migration file.
-- * Check afterwards with supabase/history/nik/checks/preview-edit-idea.sql (run before
--   this script, it FAILs and says the EDIT1 migration is missing).
-- =============================================================================

do $edit1$
declare
  v_project  text;
  v_md5      text;
  v_same_txn boolean;
begin
  -- 1. Refuse in the wrong project.
  if to_regclass('triad.project') is null then
    raise exception 'Refused: this project has no project marker (triad.project), so this script cannot tell where it is. It is only for feedbox-preview. Nothing was changed.';
  end if;
  select p.name into v_project from triad.project p;
  if v_project is distinct from 'feedbox-preview' then
    raise exception 'Refused: this project is marked %. This script is only for feedbox-preview. Check the project name at the top of the page. Nothing was changed.', coalesce(v_project, '(no name)');
  end if;

  -- 2. Refuse to run twice (also when pasted twice into one query).
  if to_regclass('public.ideas') is not null
     and exists (select 1 from pg_attribute a
                  where a.attrelid = to_regclass('public.ideas') and a.attname = 'edited_at' and not a.attisdropped) then
    select a.xmin::text = (pg_current_xact_id()::xid)::text into v_same_txn
    from pg_attribute a
    where a.attrelid = to_regclass('public.ideas') and a.attname = 'edited_at' and not a.attisdropped;
    if v_same_txn then
      raise exception 'Refused: this script was pasted twice into one query. Nothing was changed: the whole query is undone. Clear the editor, paste the script once and run it again.';
    end if;
    raise exception 'Refused: the column public.ideas.edited_at already exists in this project, so this script has run before. Nothing was changed by this copy. Run supabase/history/nik/checks/preview-edit-idea.sql to see its state.';
  end if;

  -- 3. Refuse unless the reviewed Feedbox v1, O2, F6a, CT1, OSF3 and OSF4c migrations are present unchanged.
  if to_regclass('public.messages') is null then
    raise exception 'Refused: the Feedbox migrations are not applied in this project (no table public.messages). Nothing was changed.';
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
  if v_md5 is distinct from '37daea372fd006a449cce6ce0507263d' then
    raise exception 'Refused: the database does not match the reviewed Feedbox v1, O2, F6a, CT1, OSF3 and OSF4c migrations (fingerprint %, expected 37daea372fd006a449cce6ce0507263d). Nothing was changed.', v_md5;
  end if;

  -- 4. The migration 20261209180000_edit_idea.sql, word for word.
-- migration:begin
alter table public.ideas add column edited_at timestamptz;

comment on column public.ideas.edited_at is
  'When the title or details were last changed with edit_idea (task EDIT1); NULL if never edited.';

create function public.edit_idea(p_idea_id bigint, p_title text, p_body text)
returns timestamptz
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_me    uuid := auth.uid();
  v_idea  public.ideas;
  v_title text := btrim(regexp_replace(coalesce(p_title, ''), '\s+', ' ', 'g'));
  v_body  text := coalesce(p_body, '');
  v_owner boolean;
begin
  if v_me is null then
    raise exception 'Sign in to edit an idea.' using errcode = '42501';
  end if;

  -- Locked, so an edit and a merge or a status change of the same idea wait
  -- for each other, and the checks below hold when the text is written.
  select * into v_idea from public.ideas where id = p_idea_id for update;
  v_owner := v_idea.id is not null and public.is_board_owner(v_idea.board_id);
  if v_idea.id is null or (v_idea.hidden_at is not null and not v_owner) then
    raise exception 'This idea no longer exists.' using errcode = 'P0002';
  end if;

  if not v_owner then
    if v_idea.author_id is distinct from v_me then
      raise exception 'Only the idea''s author or an owner of this board can edit it.' using errcode = '42501';
    end if;
    if v_idea.merged_into_id is not null then
      raise exception 'This idea has been merged into another idea, so only an owner can edit it now.' using errcode = '42501';
    end if;
    if v_idea.status <> 'open' then
      raise exception 'This idea is no longer Open, so only an owner can edit it now.' using errcode = '42501';
    end if;
  end if;

  if char_length(v_title) < 4 then
    raise exception 'The title needs at least 4 characters.' using errcode = 'check_violation';
  end if;
  if char_length(v_title) > 120 then
    raise exception 'The title can have at most 120 characters (now %).', char_length(v_title) using errcode = 'check_violation';
  end if;
  if char_length(v_body) > 4000 then
    raise exception 'The details can have at most 4000 characters (now %).', char_length(v_body) using errcode = 'check_violation';
  end if;

  if (v_title, v_body) is not distinct from (v_idea.title, v_idea.body) then
    return v_idea.edited_at;
  end if;

  update public.ideas
     set title = v_title, body = v_body, edited_at = now()
   where id = p_idea_id;
  return now();
end;
$$;

revoke all on function public.edit_idea(bigint, text, text) from public, anon, authenticated;
grant execute on function public.edit_idea(bigint, text, text) to authenticated;
-- migration:end
end;
$edit1$;
-- end of preview-edit-idea.sql
