-- Feedbox EDIT1: an idea's title and details can be edited (decisions EDIT-D1 (b)
-- and EDIT1-D1, Nik, 2026-12-09). The rules, kept here by the database:
--
-- (i)   an owner of the idea's board may edit any of its ideas, at any time;
--       the author may edit their own idea only while it is Open, not merged
--       into another idea, and not hidden (a hidden idea is not shown to its
--       author either). Nobody else may, and a visitor cannot call it at all.
-- (ii)  every edit that changes the text records when: ideas.edited_at, which
--       the idea's page shows as "Edited" with the date.
-- (iii) the same limits as posting: title 4 to 120 characters (one line,
--       single spaces, trimmed, as the table's check ideas_title_check
--       requires), details up to 4,000.
-- (iv)  only an idea's title and details; comments and changelog entries are
--       not editable.
--
-- * One function, public.edit_idea, security definer: signed-in people still
--   have no update right on public.ideas, so nothing else of an idea (status,
--   votes, comments, merge, hiding, author) can change through it.
-- * The same text again changes nothing and keeps edited_at, so an edit sent
--   twice (a retry after the 10-second limit) does no harm.
-- * The trigger ideas_before_update already moves updated_at when the title or
--   details change, so an owner's live updates (the change marker) notice an
--   edit; the similar-ideas search reads the title when it is asked, so it
--   finds the new title at once.
-- * Run it on a hosted project only through the guarded copies
--   supabase/history/nik/apply/preview-edit-idea.sql and
--   supabase/history/nik/apply/prod-edit-idea.sql.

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
