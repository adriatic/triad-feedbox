# Dashboard settings (the record)

The rule is in TRIAD.md, section "Dashboard settings": every setting that lives only in a dashboard (Vercel, Supabase, Resend) is written here, as the source of truth, with who checked it and when. A task that needs a dashboard change changes this file in the same pull request and gives Nik the step; after Nik's check, the "Checked" column is updated. **Secrets never appear here**: a row marked **SECRET** names the value and where it lives; the value itself exists only in that dashboard. Never write, ask for or copy it.

Moved here from CLAUDE.md by task CM1 (2026-12-03), unchanged except that references to CLAUDE.md's sections now say "CLAUDE.md".

### Vercel (project `triad-feedbox`, team `nikolaj-ivancics-projects`)
#### App settings on Vercel
Settings, Environment Variables. Each is type **Config** (not secret: the two `NEXT_PUBLIC_` values are built into the code the browser gets) and is set once per environment.

| Setting | Preview | Production | Where the value comes from | Checked |
|---|---|---|---|---|
| `NEXT_PUBLIC_SUPABASE_URL` | feedbox-preview's Project URL | feedbox-prod's Project URL | Supabase dashboard, the project, Connect (or Project Settings, Data API): `https://<project ID>.supabase.co` | Nik, added 2026-11-15 6:39 PM |
| `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY` | feedbox-preview's publishable key | feedbox-prod's publishable key | Supabase dashboard, the project, Project Settings, API Keys: the key starting `sb_publishable_` (never a secret key) | Nik, added 2026-11-15 6:39 PM |
| `FEEDBOX_BOARD_SLUG` | `lumen` | `feedbox` | The board's slug: `lumen` from `supabase/seed.sql`, `feedbox` from `supabase/history/nik/production/board-feedbox.sql` | Nik, added 2026-11-15 6:39 PM |
| `NEXT_PUBLIC_SITE_URL` | not set (a Preview links back to its own address) | `https://feedbox.pactresearch.net` (until OSF6c: `https://triad-feedbox-delta.vercel.app`). The value is built into the server code, so a change applies only after a new Production build (task OSF6d, steps 1 and 2c) | The Production address; it must match feedbox-prod's Site URL and Redirect URLs | Nik, set in task OSF6c (note with screenshot, 2026-12-07 5:49 PM) |

- **A changed setting reaches a deployment only when it is built again.** `NEXT_PUBLIC_` values are copied into the code at build time. After adding or changing a setting, push a new commit to the branch (Vercel builds a new Preview), or in Vercel open Deployments, the deployment's ⋯ menu, **Redeploy**.
- All settings are read through `lib/supabase/env.ts` (`NEXT_PUBLIC_SITE_URL` through `lib/supabase/site.ts`, where it is optional). A missing one fails with `Missing environment variable <NAME>. ...`, never with Supabase's "URL and Key are required"; `lib/supabase/env.test.ts` keeps this in `unit`.
- Locally and in CI the values come from `npx supabase status` (the local stack), never from a hosted project.

| Other Vercel setting | Value | Checked |
|---|---|---|
| Deployment Protection, Vercel Authentication | Standard Protection (Previews need a Vercel sign-in; Production is public) | set in Setup (F1, step C6); seen working 2026-11-15 (a Preview answers 302 to Vercel's sign-in) |
| Settings, Domains | `triad-feedbox-delta.vercel.app` and `feedbox.pactresearch.net`, both for Production. `feedbox.pactresearch.net` reaches Vercel through the Namecheap CNAME below | `feedbox.pactresearch.net` added by Nik, task OSF6a, 2026-12-07 |
| Deployment Protection, Protection Bypass for Automation (task P1a) | **SECRET**: one bypass secret for the project, used only by `.github/workflows/preview-visitor.yml`. It lives in Vercel (Vercel also gives it to deployments as `VERCEL_AUTOMATION_BYPASS_SECRET`) and in the GitHub Actions secret below; nowhere else | created by Nik on 2026-12-05 (task P1b); Claude Code set it in GitHub from the clipboard at 9:16 PM Pacific (task P1d), never printed |

### GitHub (repository `adriatic/triad-feedbox`)

| Setting | Value | Checked |
|---|---|---|
| Settings, Secrets and variables, Actions: repository secret `VERCEL_AUTOMATION_BYPASS_SECRET` (task P1a) | **SECRET**: the Vercel bypass secret above, read only by the step "Read the Preview as a visitor" of `.github/workflows/preview-visitor.yml`. `ci.yml` reads no secret | set on 2026-12-05 at 9:16 PM Pacific from a real copy (task P1d), after the 7:57 PM attempt (task P1b) had set other text from the clipboard; `gh secret list` shows its name and date only |
| The status "Preview visitor check" | posted by `preview-visitor.yml` on the head commit of each pull request from this repository, once Vercel marks its Preview ready (task P1c); **not** a required check of the ruleset on `main` (CLAUDE.md, "The ruleset on `main`") | task P1a; started on each pull request since task P1c |
| Settings, Advanced Security: **Private vulnerability reporting** (release v1.0.0) | enabled; `SECURITY.md` sends reporters to it (Security tab, "Report a vulnerability") | Claude Code, task REL2, 2026-12-08 6:42 PM: `gh api -X PUT repos/adriatic/triad-feedbox/private-vulnerability-reporting` answered `204 No Content`; `gh api repos/adriatic/triad-feedbox/private-vulnerability-reporting` → `{"enabled":true}` (it was `{"enabled":false}` before) |
| About, **Website** (release v1.0.0) | `https://feedbox.pactresearch.net` (was `https://triad-feedbox-delta.vercel.app`) | Claude Code, task REL2, 2026-12-08 6:42 PM: `gh repo edit adriatic/triad-feedbox --homepage …`; `gh api repos/adriatic/triad-feedbox --jq .homepage` → `https://feedbox.pactresearch.net` |
| About, **Topics** (release v1.0.0) | `feedback`, `nextjs`, `roadmap`, `supabase` (there were none) | Claude Code, task REL2, 2026-12-08 6:42 PM: `gh repo edit … --add-topic` once per topic; `gh api repos/adriatic/triad-feedbox --jq .topics` → `["feedback","nextjs","roadmap","supabase"]` |
| About, **Description** | "Feedbox: a free, open-source feedback and roadmap board. Worked example for the TRIAD protocol." (unchanged, Nik's decision REL1-D3) | read by Claude Code, task REL2, 2026-12-08 6:42 PM |

### Namecheap (DNS for `pactresearch.net`, PremiumDNS)
Only the Feedbox record is recorded here. The domain's other records (the apex and `www`, `pact-web`, and Resend's DKIM, SPF and MX) belong to other sites and to email sending, and are not changed by Feedbox tasks. Namecheap only saves a new row after the green check mark on the row, and then Save All Changes.

| Record | Value | Checked |
|---|---|---|
| CNAME Record, Host `feedbox` | `2360070db1cf1bf8.vercel-dns-017.com` (the value Vercel shows for `feedbox.pactresearch.net`) | added by Nik, task OSF6a, 2026-12-07 |

### Supabase (organisation TRIAD)
#### Sign-in by email (both projects)
| Setting | feedbox-preview | feedbox-prod | Checked |
|---|---|---|---|
| Authentication, Emails, Templates, **Magic Link** | subject `Your Feedbox sign-in link`, body = `supabase/templates/magic_link.html` | the same | Nik, 2026-11-15/16 (feedbox-preview also at 2026-11-15 7:16 PM) |
| Authentication, Emails, Templates, **Confirm signup** | subject `Your first Feedbox sign-in link`, body = `supabase/templates/confirmation.html` | the same | Nik, 2026-11-15/16 |
| Authentication, Emails, SMTP Settings, **Enable Custom SMTP** | on | on | Nik, 2026-11-15/16 (decision F4-D3) |
| Sender email | `feedbox@pactresearch.net` | `feedbox@pactresearch.net` | Nik, 2026-11-15/16 |
| Sender name | `Feedbox` | `Feedbox` | Nik, 2026-11-15/16 |
| Host | `smtp.resend.com` | `smtp.resend.com` | Nik, 2026-11-15/16 |
| Port | `465` | `465` | Nik, 2026-11-15/16 |
| Username | `resend` | `resend` | Nik, 2026-11-15/16 |
| Password | **SECRET**: the Resend API key named `feedbox-preview` | **SECRET**: the Resend API key named `feedbox-prod` | lives only in Supabase and Resend |

The template files are the source; `tests/email-templates.test.ts` checks them and `supabase/config.toml` uses them locally (see CLAUDE.md, "Sign-in emails"). A change to a template file is a step for Nik in both projects.

#### URL Configuration (Authentication, URL Configuration)
| Setting | feedbox-preview | feedbox-prod | Checked |
|---|---|---|---|
| Site URL | `http://localhost:3000` | `https://feedbox.pactresearch.net` | feedbox-prod: Nik, task OSF6c (screenshot 2026-12-07 6:15 PM). feedbox-preview: Nik, 2026-11-16 5:31 PM |
| Redirect URLs | exactly two: `http://localhost:3000/**` and `https://triad-feedbox-*-nikolaj-ivancics-projects.vercel.app/**` (no leftover team-slug entry) | exactly two: `https://triad-feedbox-delta.vercel.app/**` and `https://feedbox.pactresearch.net/**` | feedbox-prod: Nik, task OSF6c (note with screenshot, 2026-12-07 5:49 PM). feedbox-preview: Nik, 2026-11-16 5:31 PM |

If a Preview address is missing from feedbox-preview's Redirect URLs, Supabase quietly links to the Site URL instead, and the sign-in link breaks.

#### Sign In / Providers, Email, and Rate Limits
| Setting | feedbox-preview | feedbox-prod | Checked |
|---|---|---|---|
| Sign In / Providers: Allow new users to sign up | on | on | feedbox-prod: Nik, 2026-11-16 5:31 PM. feedbox-preview: Nik, 2026-11-16 9:13 PM |
| Sign In / Providers: **Confirm email** | on (a first sign-in gets the Confirm signup email) | on | feedbox-prod: Nik, 2026-11-16 5:31 PM. feedbox-preview: Nik, 2026-11-16 9:13 PM |
| Email: Enable email provider | on | on | Nik, 2026-11-16 9:13 PM |
| Email: Enable magic links and email OTP | on | on | Nik, 2026-11-16 9:13 PM |
| Email: Email OTP length | 8 digits | 8 digits | Nik, 2026-11-16 9:13 PM |
| Email: **Email OTP expiration** | `900` seconds | `900` seconds | Nik, 2026-11-16 9:28 PM, after a reload. **Corrected:** it was `3600` in both projects (seen 9:13 PM), not the `900` of Setup step D-9; Nik's decision F4f-D1 set both to `900`, to match "expires in 15 minutes" in both email templates and on the sign-in page |
| Rate Limits: rate limit for sending emails | `30` per hour | `30` per hour | feedbox-prod: Nik, 2026-11-16 5:31 PM. feedbox-preview: Nik, 2026-11-16 9:13 PM |
| Rate Limits: minimum interval per user | `60` seconds | `60` seconds | feedbox-preview: Nik, 2026-11-16 9:13 PM. feedbox-prod: Nik, 2026-11-17 8:47 AM (screenshot of the Rate Limits page, opened from feedbox-prod's address), and verified on screen by Nik on 2026-11-17 at 8:49 AM (noted in M7) |

#### Local Supabase (`supabase/config.toml`) against these settings
The local stack mirrors the hosted sign-in settings, except where a difference is on purpose:

| Setting | Local | Hosted (both projects) | Why |
|---|---|---|---|
| Email templates and subjects, Confirm email, OTP expiration 900, OTP length 8 | the same | the same | mirrored (OTP length since C1) |
| Sender | `Feedbox <feedbox@example.com>` (`[local_smtp]`) | `Feedbox <feedbox@pactresearch.net>` | different on purpose since OSF2: a neutral local sender (it was mirrored from C1 to OSF2); locally Mailpit catches every email, nothing is sent |
| Sending | Mailpit | custom SMTP through Resend | **different on purpose**: no email leaves the Mac or the CI runner |
| Rate limit for sending emails | `60` per hour | `30` per hour | **different on purpose**: repeated e2e runs send many emails |
| Minimum interval per user (`max_frequency`) | `1s` | `60` seconds | **different on purpose**: the e2e tests send two sign-in emails to one address within seconds |
| Redirect URLs | `http://localhost:3000/**`, `http://127.0.0.1:3000/**` | see URL Configuration | **different on purpose**: Playwright uses 127.0.0.1 |

#### Chosen at project creation (Setup, F1)
| Setting | Value (both projects) | Checked |
|---|---|---|
| Automatically expose new tables | on | chosen at creation; not part of the check of 2026-11-16 |
| Enable automatic RLS | off | chosen at creation; not part of the check of 2026-11-16 |

Every migration is written for exactly these two choices (see CLAUDE.md, "Three rules that are never broken").

### Resend (sends the Supabase emails)
| Setting | Value | Checked |
|---|---|---|
| Sending domain | `pactresearch.net` (the domain both API keys may send for) | Nik, 2026-11-15/16 |
| API key `feedbox-preview` | Sending access, domain `pactresearch.net`; **SECRET**, pasted only into feedbox-preview's SMTP password | Nik, 2026-11-15/16 |
| API key `feedbox-prod` | Sending access, domain `pactresearch.net`; **SECRET**, pasted only into feedbox-prod's SMTP password | Nik, 2026-11-15/16 |

One key per project, so either can be revoked without touching the other.
