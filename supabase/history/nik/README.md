# Nik's own SQL scripts (the author's deployment)

The scripts and checks made for the author's two Supabase projects, `feedbox-preview` and `feedbox-prod`, before the general set-up scripts in [`supabase/setup/`](../../setup/) existed. Task OSF2 (2026-12-06) moved them here with `git mv`, **byte for byte unchanged**, from the folders under `supabase/` that their first lines still name (for example `supabase/history/nik/apply/prod-messages.sql` says `-- supabase/apply/prod-messages.sql | …`). Links pinned to earlier commits keep working; `scripts/sql-files.ts` maps each header back to this folder, and `scripts/test-sql-checks.sh` still tests every one of them.

A new installer needs none of them: see "Set up your own Feedbox" in the [README](../../../README.md).

| Folder | What | Still run on the author's projects? |
|---|---|---|
| `people/remove-person.sql` and `checks/person-removal.sql` | removing one person on request: the template and its check, copied per request with the project and the person's user id (README, "Privacy") | **yes**, as templates: each request gets a copy here (`people/remove-<date>.sql`, `checks/person-removal-<date>.sql`); they accept only `feedbox-preview` and `feedbox-prod`, and the database before and after the OSF3 migration |
| `checks/preview-message-key.sql`, `checks/prod-message-key.sql` | read-only checks of each project as it is now (every migration, up to OSF3) | **yes**, any time: they change nothing and PASS on today's projects |
| `marker/feedbox-preview.sql`, `marker/feedbox-prod.sql` | the project markers, set once | no: each project is marked; they refuse ("already marked") |
| `production/board-feedbox.sql`, `production/owner-nik.sql`, `preview/owner-nik.sql` | the board `feedbox`, and Nik as owner of `feedbox` and of `lumen` | no: done; they refuse ("already has a board", "already an owner", or the fingerprint of an older database) |
| `production/undo-feedbox-v1.sql`, `production/check-undo-feedbox-v1.sql` | the one-time undo of the first migration on feedbox-prod (2026-11-13) | no: done |
| `apply/<project>-<migration>.sql` | the later migrations, each as a guarded copy for one project | no: applied (the last, OSF3, on 2026-12-06); they refuse ("already exists") |
| `checks/` (all others) | read-only checks of one moment of one project (before or after a migration, the board, an owner, the seed, the one-time MW1a listing) | no longer PASS: they expect the database of their moment, before later migrations |

A later migration for the author's projects gets its guarded copies and checks here, like the ones before it.
