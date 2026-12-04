# Task DNS1a: what the public DNS of congral.us holds today, and what Feedbox's sign-in emails depend on (read only)

Date: 2026-12-04 (Pacific). Lookups made 2026-12-04 between about 9:50 and 10:00 AM Pacific with `dig` and `whois` from the Mac. Nothing was changed anywhere: no repository change, no branch, no pull request, nothing run on any hosted database.

## In short

1. **congral.us's DNS is already at Fastmail.** The .us registry delegates congral.us to `ns1.messagingengine.com` and `ns2.messagingengine.com` (Fastmail's nameservers), and so does whois. The registry's "Updated Date" is 2026-11-21T04:47:49Z, and Fastmail's zone serial is `2026112500`. The move decided in OS-D9 (a) therefore looks done already, about two weeks ago. The registration is still at Namecheap (registrar "NameCheap, Inc.", expiring 2027-02-14).
2. **Namecheap's DNS servers still hold an old congral.us zone, but nobody is sent there.** Its records are Namecheap Private Email MX and SPF, with SOA serial `1676407371`, a timestamp from February 2023. Because the registry no longer points at Namecheap, these records are not used. **They must not be copied into Fastmail:** doing so would send congral.us mail to Private Email instead of Fastmail.
3. **Feedbox's sign-in emails are not sent from congral.us.** They are sent from `Feedbox <feedbox@pactresearch.net>` through Resend, whose sending domain is `pactresearch.net`. congral.us matters to Feedbox only as a receiving domain: Nik's test people (`member2@congral.us`, `member3@congral.us`) get their sign-in emails there. That depends only on congral.us's MX records, which point to Fastmail and work today.
4. **The Resend records Feedbox depends on live on pactresearch.net**, served by Namecheap's PremiumDNS (`pdns1/pdns2.registrar-servers.com`). They are present: the DKIM key `resend._domainkey`, plus the MX and SPF records of `send.pactresearch.net`. Moving congral.us does not touch them.

## Step 1: where Feedbox's emails are sent from (the repository)

| What | Value | File and line |
|---|---|---|
| Who sends | "Supabase Auth sends the sign-in emails through Resend's SMTP server, `smtp.resend.com`, port 465, from `Feedbox <feedbox@pactresearch.net>`." | `docs/ARCHITECTURE.md:104` |
| Where that is set | "each hosted project's dashboard (docs/dashboard-settings.md, "Sign-in by email"). It is not in this repository, and the app never talks to Resend." | `docs/ARCHITECTURE.md:105` |
| Sender email (both projects) | `feedbox@pactresearch.net` | `docs/dashboard-settings.md:33` |
| Sender name | `Feedbox` | `docs/dashboard-settings.md:34` |
| SMTP host, port, user | `smtp.resend.com`, `465`, `resend` | `docs/dashboard-settings.md:35-37` |
| Resend sending domain | "`pactresearch.net` (the domain both API keys may send for)" | `docs/dashboard-settings.md:85` |
| API keys | `feedbox-preview` and `feedbox-prod`, "Sending access, domain `pactresearch.net`" (secret values never written down) | `docs/dashboard-settings.md:86-87` |
| Local sender (mirrors hosted) | `admin_email = "feedbox@pactresearch.net"`, `sender_name = "Feedbox"` | `supabase/config.toml:120-121`; `docs/dashboard-settings.md:68` |
| Test sender check | "The sender, as on the hosted projects: Feedbox <feedbox@pactresearch.net>" | `e2e/auth.spec.ts:130` |
| Other emails | None. Contact messages are stored, "No email is sent." | `README.md:32`; `docs/ARCHITECTURE.md:488` |
| Where congral.us appears | Only in a read-only check script, as the address of Nik's test people (`member2@congral.us`, `member3@congral.us`, "Everyone who signs in with an address at congral.us (Nik's test people)") | `supabase/checks/preview-mw1a-votes-messages.sql:15-19, 142, 148, 196, 208-210` |

**The DNS records that this sending needs:** the repository does not list them. It records only the sending domain, and nowhere names a DKIM, SPF, MX or DMARC record. From Resend's usual setup, a verified domain has:
- a DKIM TXT record at `resend._domainkey.<domain>`;
- an MX record at `send.<domain>` pointing to `feedback-smtp.<region>.amazonses.com`;
- an SPF TXT record at `send.<domain>`, `v=spf1 include:amazonses.com ~all`;
- optionally, a DMARC record at `_dmarc.<domain>`.

All of these belong to **pactresearch.net**, not congral.us. I looked them up read-only (table at the end of step 2). They are present.

## Step 2: congral.us in public DNS

Each answer below comes from Fastmail's authoritative server `ns1.messagingengine.com`. NS, MX and TXT were cross-checked on Google's resolver 8.8.8.8, which gave the same answers. Every TTL is 3600 seconds unless marked.

**Note: the zone has a wildcard (`*.congral.us`)** with A `103.168.172.37` and `103.168.172.52`, and MX 10 `us1-smtp` and 20 `us2-smtp.messagingengine.com`. This is Fastmail's default. So **any name** under congral.us, even a made-up one (I tried `zz-nonexistent-probe-7.congral.us`), answers with those A and MX records. Rows marked "(wildcard)" give exactly the wildcard's answer, and probably have no record of their own.

### The bare name and mail authentication

| Name | Type | Value | TTL |
|---|---|---|---|
| congral.us | NS | `ns1.messagingengine.com.`, `ns2.messagingengine.com.` | 3600 |
| congral.us | SOA | `ns1.messagingengine.com. postmaster.messagingengine.com. 2026112500 86268 600 1209600 3600` | 3600 |
| congral.us | MX | 10 `us1-smtp.messagingengine.com.`, 20 `us2-smtp.messagingengine.com.` | 3600 |
| congral.us | TXT (SPF) | `"v=spf1 include:spf.messagingengine.com ?all"` | 3600 |
| congral.us | TXT (other) | none | |
| congral.us | A | `103.168.172.37`, `103.168.172.52` | 3600 |
| congral.us | AAAA | none | |
| congral.us | CNAME | none | |
| congral.us | CAA | none | |
| _dmarc.congral.us | TXT | `"v=DMARC1; p=none;"` | 3600 |
| fm1._domainkey.congral.us | CNAME | `fm1.congral.us.dkim.fmhosted.com.` | 3600 |
| fm2._domainkey.congral.us | CNAME | `fm2.congral.us.dkim.fmhosted.com.` | 3600 |
| fm3._domainkey.congral.us | CNAME | `fm3.congral.us.dkim.fmhosted.com.` | 3600 |
| resend._domainkey.congral.us | TXT, CNAME | none (expected: Resend does not send for congral.us) | |
| google, default, selector1, selector2, k1, s1 `._domainkey.congral.us` | TXT, CNAME | none | |

### Other names

| Name | Type | Value | TTL |
|---|---|---|---|
| send.congral.us | A | `103.168.172.37`, `103.168.172.52` (wildcard) | 3600 |
| send.congral.us | MX | 10 `us1-smtp`, 20 `us2-smtp.messagingengine.com.` (wildcard) | 3600 |
| send.congral.us | TXT, CNAME, AAAA | none | |
| www.congral.us | A | `103.168.172.37`, `103.168.172.52` (wildcard) | 3600 |
| www.congral.us | MX | 10 `us1-smtp`, 20 `us2-smtp.messagingengine.com.` (wildcard) | 3600 |
| www.congral.us | CNAME, AAAA, TXT | none | |
| mail.congral.us | A | `103.168.172.65` (its own record, not the wildcard) | 3600 |
| mail.congral.us | MX | 10 `us1-smtp`, 20 `us2-smtp.messagingengine.com.` (wildcard) | 3600 |
| mail.congral.us | CNAME, AAAA, TXT | none | |
| webmail.congral.us | A, MX | the same as the wildcard | 3600 |
| autoconfig.congral.us | A | `103.168.172.47`, `103.168.172.62` (its own record) | 3600 |
| autoconfig.congral.us | CNAME, AAAA, MX, TXT | none | |
| autodiscover.congral.us | A | `103.168.172.47`, `103.168.172.62` (its own record) | 3600 |
| autodiscover.congral.us | CNAME, AAAA, MX, TXT | none | |
| mta-sts.congral.us | A | `103.168.172.47`, `103.168.172.62` (its own record) | 3600 |
| _mta-sts.congral.us | CNAME | `_mta-sts-policy.messagingengine.com.` | 3600 |
| _smtp._tls.congral.us | CNAME | `_tlsrpt.messagingengine.com.` | 3600 |
| _submissions._tcp.congral.us | SRV | `0 1 465 smtp.fastmail.com.` | 3600 |
| _imaps._tcp.congral.us | SRV | `0 1 993 imap.fastmail.com.` | 3600 |
| _pop3s._tcp.congral.us | SRV | `10 1 995 pop.fastmail.com.` | 3600 |
| _carddavs._tcp.congral.us | SRV | `0 1 443 d6629223.carddav.fastmail.com.` | 3600 |
| _caldavs._tcp.congral.us | SRV | `0 1 443 d6629223.caldav.fastmail.com.` | 3600 |
| _jmap._tcp.congral.us | SRV | `0 1 443 api.fastmail.com.` | 3600 |
| _autodiscover._tcp.congral.us | SRV | `0 1 443 autodiscover.fastmail.com.` | 3600 |
| _submission._tcp, _imap._tcp, _carddav._tcp, _caldav._tcp `.congral.us` | SRV | `0 0 0 .` (the "not offered" record, for the unencrypted forms) | 3600 |

### Delegation and registration

| Source | Answer |
|---|---|
| .us registry (`b.cctld.us`, asked directly) | congral.us NS `ns1.messagingengine.com.`, `ns2.messagingengine.com.` |
| whois (registry) | Registrar NameCheap, Inc.; Name Server ns1/ns2.messagingengine.com; Updated 2026-11-21T04:47:49Z; Created 2023-02-14; Expires 2027-02-14T03:11:44Z; status clientTransferProhibited |
| Namecheap's servers `dns1/dns2.registrar-servers.com` (asked directly; **not used by anyone**, since the registry points elsewhere) | SOA serial `1676407371` (Feb 2023); NS dns1/dns2.registrar-servers.com; MX 10 `mx1.privateemail.com.`, 10 `mx2.privateemail.com.`; TXT `"v=spf1 include:spf.privateemail.com ~all"`; TTL 1800 |

### For comparison: pactresearch.net, where Feedbox's sending records live

Asked of its own server, `pdns1.registrar-servers.com` (Namecheap PremiumDNS):

| Name | Type | Value | TTL |
|---|---|---|---|
| pactresearch.net | NS | `pdns1.registrar-servers.com.`, `pdns2.registrar-servers.com.` | 1800 |
| pactresearch.net | MX, TXT | none | |
| _dmarc.pactresearch.net | TXT | none | |
| resend._domainkey.pactresearch.net | TXT | `p=MIGfMA0GCSq…QIDAQAB` (Resend's public DKIM key, 216 characters, shortened here) | 1799 |
| send.pactresearch.net | MX | 10 `feedback-smtp.us-east-1.amazonses.com.` | 1799 |
| send.pactresearch.net | TXT | `"v=spf1 include:amazonses.com ~all"` | 1799 |

## Step 3: what public DNS cannot show

Public DNS answers only for the names you ask about. It cannot list every record of a domain, so the tables above are complete only for the names in them. Two further things limit them:
- The wildcard hides any record that gives the same answer as the wildcard, and makes made-up names look present.
- The **full source of congral.us's records is now Fastmail's DNS page** (Settings, Domains, congral.us, DNS), not Namecheap's. Namecheap's Advanced DNS list holds only the old, unused zone from 2023.

**Names I could not check, or did not check:**
- any other subdomain not named above (for example `ftp`, `blog`, `app`, `feedbox`, `calendar`, or names a past service may have added);
- any other DKIM selector (only fm1-fm3, resend, google, default, selector1, selector2, k1 and s1 were tried);
- any TXT verification record on a subdomain (for example a `_github-challenge-…`, `_vercel` or `_acme-challenge` name), since its name must be known to ask for it;
- record types other than those listed for each name (for example SRV for other services, TLSA, SSHFP, NAPTR);
- whether the names marked "(wildcard)" also have their own records with exactly the same values;
- a zone transfer (AXFR) was not tried. It would be refused normally, and it is not a plain lookup.

## Steps for Nik

Only a person can judge one thing: whether the nameserver change seen on 2026-11-21 was yours and intended.

- **DNS1a-S1** (2 minutes): in Namecheap, open Domain List, then congral.us, then Manage. Under **Nameservers**, look at what is chosen. Expected: "Custom DNS" with `ns1.messagingengine.com` and `ns2.messagingengine.com`. Then, in Fastmail, open Settings, then Domains, then congral.us. Look at whether its DNS is shown as managed by Fastmail.
  Result: (what Namecheap shows under Nameservers, and whether Fastmail shows the DNS as its own)

## Decisions for Nik

- **DNS1a-D1, OS-D9 (a):** your decision. The move to Fastmail's nameservers looks already done: the registry has said so since 2026-11-21, and mail works through Fastmail today. **My recommendation:** if step DNS1a-S1 confirms it, record OS-D9 (a) as done on 2026-11-21 and plan no move. In particular, do not copy anything from Namecheap's Advanced DNS list into Fastmail. Those records are the 2023 Private Email setup, and copying them would send congral.us mail away from Fastmail.
- **DNS1a-D2, Feedbox's sending domain:** your decision. Feedbox sends from pactresearch.net (Namecheap PremiumDNS), and congral.us only receives test emails. **My recommendation:** leave pactresearch.net's records as they are. Treat congral.us's DNS work as unrelated to Feedbox's sending, as long as its MX records keep pointing to Fastmail.
- **DNS1a-D3, mail policy on congral.us:** your decision. The SPF record ends in `?all` (neutral), and DMARC is `p=none` (report nothing, enforce nothing). Both are Fastmail's mild defaults. **My recommendation:** change nothing now. If you want stricter rules later (`~all` and DMARC `p=quarantine`), make it its own small task, after a week of checking that all mail from congral.us goes through Fastmail.
