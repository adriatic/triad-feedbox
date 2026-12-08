# Security

## Reporting a security problem

Please report a security problem privately, not in a public issue:

1. Open the **Security** tab of this repository.
2. Click **Report a vulnerability** ([direct link](../../security/advisories/new)).
3. Describe what you found, how to reproduce it, and what it lets someone do.

Only the maintainers see the report. You get an answer there, and the fix is published once it is ready.

## What is in scope

- **The app:** the code in this repository (`app/`, `components/`, `lib/`, `proxy.ts`).
- **Its SQL:** the migrations in `supabase/migrations/`, which hold the access rules (grants, row-level security, the owner functions), and the set-up and check scripts in `supabase/setup/`.

Examples: reading something the rules say is private (who voted for what, the messages to a board's owners, hidden ideas or comments), acting as another person, becoming an owner from the app, or bypassing the rate limits.

Not in scope: the services Feedbox runs on (Supabase, Vercel, the email sender) and the settings of a particular installation. Report those to the service, or to the person who runs that installation.

## Never in an issue or a report

Never put a secret into an issue, a pull request or a report: no secret key (`sb_secret_...`), no service or email API key, no password, no sign-in link and no person's email address. If you have pasted one by mistake, revoke it in its dashboard first.

## Supported versions

The latest release receives security fixes.
