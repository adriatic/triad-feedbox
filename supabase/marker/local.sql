-- supabase/marker/local.sql | 25 lines | last line: -- end of local.sql
-- =============================================================================
-- Project marker for the LOCAL database only (Docker on the Mac and in CI).
-- NEVER paste this into the Supabase SQL Editor. It is run by
-- `supabase db reset` and `supabase db start` before seed.sql (see
-- [db.seed] in supabase/config.toml), so local scripts know they are local.
-- A hosted project is marked once with supabase/setup/project-marker.sql
-- instead (the author's two with supabase/history/nik/marker/).
-- =============================================================================

do $marker$
begin
  create schema if not exists triad;
  revoke all on schema triad from public, anon, authenticated;
  create table if not exists triad.project (
    id        boolean primary key default true check (id),
    name      text not null check (name ~ '^[a-z0-9][a-z0-9-]{1,39}$'),
    marked_at timestamptz not null default now()
  );
  revoke all on table triad.project from public, anon, authenticated;
  alter table triad.project enable row level security;
  insert into triad.project (name) values ('local') on conflict (id) do nothing;
end;
$marker$;
-- end of local.sql
