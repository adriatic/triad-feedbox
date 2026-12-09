# Contributing to Feedbox

Thank you for helping. Feedbox is small on purpose, and every change keeps it that way.

## Run it and its tests

- **On your computer:** [README.md](README.md), "Run it locally", says how to start the app and run lint, typecheck and the unit tests. With Docker running, it also says how to run the end-to-end tests and the tests of the SQL scripts.
- **The database tests:** `npm run test:db`. **The tests of two people acting at once:** `npm run test:races`. Both run against the local database in Docker only.
- **Your own installation:** [INSTALL.md](INSTALL.md), step by step.
- **What a person sees and does on a board:** [docs/USER-GUIDE.md](docs/USER-GUIDE.md). A change to what people see keeps it true.

Every test runs against the local database. None needs a hosted project or a key.

## The rules a change keeps

- **What Feedbox always keeps** is in [docs/INVARIANTS.md](docs/INVARIANTS.md): one vote per person per idea, nothing lost in a merge, and more, each with the tests that prove it. A change that touches one of these rules keeps that file true and its tests passing.
- **The database** (the section "Database" in [CLAUDE.md](CLAUDE.md)):
  - every table revokes the default grants, grants back only what is needed, and has row-level security with its policies;
  - every `security definer` function sets `search_path = ''` and writes full schema names;
  - one new migration per change, which runs as one script in the Supabase SQL Editor;
  - a migration that has been released is never edited, not even its comments. A fix is a new migration;
  - a new migration changes the database fingerprint that the set-up scripts check, so update them in the same pull request (`npm run test:checks` shows which).
- **How the parts connect** is in [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md). A change to it (a new path, a new service, a new key) updates that file too.
- **No secrets** in the repository, in an issue or in a pull request: no secret key, no password, no `.env.local`, no person's email address.

## One pull request per change

- One change, one pull request, with what it changes and why in plain words.
- Every check must pass: `lint`, `typecheck`, `unit`, `db`, `e2e`.
- New behaviour comes with its test.

To report a bug, open an issue. To report a security problem, do not open an issue; see [SECURITY.md](SECURITY.md).

## How Feedbox is built

Feedbox is built with the TRIAD method (Tracker-Recorded, Independently Approved Development). Every change is a written task, one pull request and a report, and a second reviewer approves it before it is merged. The rules are in [TRIAD.md](TRIAD.md). You do not need to follow TRIAD to contribute: a clear pull request with passing checks is enough.
