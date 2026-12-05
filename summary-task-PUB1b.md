# Task PUB1b: the four TRIAD articles are published on dev.to

Date: 2026-12-04 (Pacific). Published at 4:05 PM Pacific (2026-12-05 00:05 UTC).

## In short

- **All four TRIAD articles are public**, each answering 200 without a preview token:

| Article | dev.to id | Final public address |
|---|---|---|
| One human, two Claudes, and very few mistakes | 5154727 | https://dev.to/adriatic/one-human-two-claudes-and-very-few-mistakes-2i9b |
| TRIAD setup | 5126834 | https://dev.to/adriatic/triad-setup-4hg1 |
| Application development cycle with TRIAD | 5146910 | https://dev.to/adriatic/application-development-cycle-with-triad-10c1 |
| Application development cycle with TRIAD: on screen | 5146904 | https://dev.to/adriatic/application-development-cycle-with-triad-on-screen-7pi |

- **The PUB1 check passed** on all four bodies, before anything was published:
  - each matches its Obsidian file;
  - every link answers (the 403 from claude.ai's bot check is allowed under PUB1-D3);
  - nothing found that must not go public.
- **Six links between the articles** (in three of them) now use the final addresses instead of preview addresses. All six answer 200 and reach the intended article. Nothing else was changed.
- The Obsidian files were not edited. The exact old and new link text for Claude.ai is under step 4.
- Nothing was run against a hosted database, and the repository was not changed.

## How the key was handled

As in DV2, DV3 and PUB1:
- the key was read from the Keychain (service `devto-api-key`) inside a small script in the session scratchpad;
- it was passed to curl only as the `api-key` header through stdin (`curl -K -`), and unset at the end;
- it was never on a command line, in a URL, a file or a log.

Every request sent `accept: application/vnd.forem.api-v1+json`. The key does not appear in this report.

## Step 1: the two changed files

| File | md5 expected | md5 found | What changed against PUB1's copy |
|---|---|---|---|
| `TRIAD/Other TRIAD notes/TRIAD article for dev.to candidate (dev.to version).md` | 845fa15fa3499a6972b8b24a5bc9e9b7 | 845fa15fa3499a6972b8b24a5bc9e9b7 ✔ | line 3: `published: false` → `published: true` (PUB1-D4) |
| `TRIAD/TRIAD setup.md` | 4390ad82a9c683a2d049bf1a5fbdda49 | 4390ad82a9c683a2d049bf1a5fbdda49 ✔ | line 121: "(https://claude.ai/artifact/…), written 2026-11-25 with Jura as its first tester" → ", written 2026-11-25 with a first tester" (PUB1-D1, PUB1-D2) |

The other two Obsidian files are byte for byte as in PUB1.

**The copy to dev.to:**
- **TRIAD setup (5126834):** `PUT /api/articles/5126834` with the new body only, at about 4:03 PM. Answer 200, still a draft. The body read back afterwards is identical to the Obsidian file, and the title, tags, description and cover are unchanged.
- **One human, two Claudes… (5154727):** I did **not** copy this body before the check. Its header now says `published: true`, and dev.to applies the header, so copying it would have published the article before step 2. Instead:
  1. step 2 checked the Obsidian file itself (the exact text to be sent);
  2. the body was sent in the same request that published it (step 3);
  3. the body read back afterwards is identical to the Obsidian file.

## Step 2: the PUB1 check again

**Bodies:** 5126834, 5146910 and 5146904 on dev.to are identical (`cmp`) to their Obsidian files. For 5154727, the Obsidian file is the body that was checked and sent; it differs from the old dev.to draft only in line 3.

**Must-not-go-public search** (emails, keys and tokens, Supabase references, Claude.ai or Claude Docs private links, the name, folder paths of the Mac, private repositories), on all four bodies:
- **Nothing found.**
- The one GitHub address is `github.com/cli/cli` (public).
- Every `/Users/` path is the reader's `/Users/yourname/…` or `/Users/(name)/…`.

**Preview tokens:** only to the four drafts (3 × cycle 1, and 1 each to the first article, TRIAD setup and cycle 2).

**Links** (plain GET, no key, a browser user-agent, redirects followed; "reaches" is the page's `data-article-id`):

| Article:line | Link | Answer |
|---|---|---|
| 5154727:51, 69 | https://arxiv.org/abs/2602.11988 | 200 |
| 5126834:5, 44 | two dev-to-uploads images | 200 each |
| 5126834:18, 117 | cycle 1 preview address (preview=2092e74c…) | 200, reaches 5146910 |
| 5126834:22, 55 | https://code.claude.com/docs/en/setup | 200 |
| 5126834:25 | https://code.claude.com/docs/en/desktop-linux | 200 |
| 5126834:61, 175 | https://claude.ai/install.sh | 200 |
| 5126834:62 | https://code.claude.com/docs/en/troubleshoot-install | 200 |
| 5126834:73 | https://github.com/cli/cli#installation | 200 |
| 5126834:156 | https://claude.com/download | 200 |
| 5126834:228 | https://claude.ai | 403 ("Just a moment...", the bot check): allowed, PUB1-D3 |
| 5146910:1 | first article preview (preview=54495f41…) | 200, reaches 5154727 |
| 5146910:1 | TRIAD setup preview (preview=02e2c3c9…) | 200, reaches 5126834 |
| 5146910:1 | cycle 2 preview (preview=345729a2…) | 200, reaches 5146904 |
| 5146904:1 | cycle 1 preview (preview=2092e74c…) | 200, reaches 5146910 |
| 5146904:11, 21, 29, 39, 49, 57, 67 | seven dev-to-uploads images | 200 each |

The PUB1 artifact link is gone. **Result: clean.**

## Step 3: publishing

| Article | Request | Answer | published_at (UTC) |
|---|---|---|---|
| 5154727 | `PUT` with the Obsidian body and `published: true` | 200 | 2026-12-05T00:05:01Z |
| 5146904 | `PUT` `published: true` only | 200 | 2026-12-05T00:05:02Z |
| 5126834 | `PUT` `published: true` only | first 429 ("Retry later", dev.to's rate limit); 200 on the retry 10 s later | 2026-12-05T00:05:20Z |
| 5146910 | `PUT` `published: true` only | first 429; 200 on the retry 10 s later | 2026-12-05T00:05:31Z |

Read back afterwards, every body was still identical to its Obsidian file.

## Step 4: preview links replaced with the final addresses

Three `PUT`s (bodies only), each answering 200 on the first try, about 10 s apart (00:05:52 to 00:06:22 UTC). Each body read back afterwards equals the old body with exactly these links changed, and no other line is different. "One human, two Claudes…" has no links to the other articles, so it was not changed.

**For Claude.ai, to make the Obsidian files match** (the old text is copied exactly; the preview tokens are given in full so the text can be found):

**TRIAD setup** (`TRIAD/TRIAD setup.md`), lines 18 and 117, the same change twice:
- old: `[Application development cycle with TRIAD](https://dev.to/adriatic/typical-cycle-1-2oek-temp-slug-8733573?preview=2092e74ccde08f7c75410c785817f2e2bc172fece3faf8e5f733069465122612b74b8f6d55dfa737daa392ec48601a798e86a23a23cd543d18dcbc77)`
- new: `[Application development cycle with TRIAD](https://dev.to/adriatic/application-development-cycle-with-triad-10c1)`

**Application development cycle with TRIAD** (`TRIAD/Typical cycle 1 - the quick read (dev.to draft).md`), line 1, three changes:
- old: `[The first article](https://dev.to/adriatic/one-human-two-claudes-and-very-few-mistakes-4g5-temp-slug-5720658?preview=54495f41fc6653bbab5ff9963697cb3e09ece3f722d2bedc3c2d477c6480c766396c5502c4d0bb8e80ad5f5dbb4e799e89fddccee5cdddc3f8f320d3)`
  - new: `[The first article](https://dev.to/adriatic/one-human-two-claudes-and-very-few-mistakes-2i9b)`
- old: `[TRIAD setup](https://dev.to/adriatic/triad-setup-open-source-ol2-temp-slug-2493817?preview=02e2c3c98d9d8eb0e8190e46e1fe6f6c0dec0d9f6decaa88e505dc0a50c81d02d393827b6ce7c018e2cfc52cab949c1789643dd9ad32f0aeb3427a11)`
  - new: `[TRIAD setup](https://dev.to/adriatic/triad-setup-4hg1)`
- old: `[A companion article](https://dev.to/adriatic/typical-cycle-2-54mm-temp-slug-5147117?preview=345729a25374d82a2e85eafcc4445ad8687b92bfc6d35623caaf865eb3863bb8089174a126c3f371bf71b41c9415e31045e9f250df79e764aa5769d2)`
  - new: `[A companion article](https://dev.to/adriatic/application-development-cycle-with-triad-on-screen-7pi)`

**Application development cycle with TRIAD: on screen** (`TRIAD/Typical cycle 2 - on screen (dev.to draft).md`), line 1:
- old: `[The companion article](https://dev.to/adriatic/typical-cycle-1-2oek-temp-slug-8733573?preview=2092e74ccde08f7c75410c785817f2e2bc172fece3faf8e5f733069465122612b74b8f6d55dfa737daa392ec48601a798e86a23a23cd543d18dcbc77)`
- new: `[The companion article](https://dev.to/adriatic/application-development-cycle-with-triad-10c1)`

**One human, two Claudes, and very few mistakes:** no change.

## Step 5: the public addresses and the links between the articles

Plain GET, no key, no preview token, at about 00:07 UTC:

| Public address | Answer | Reaches | `preview=` left in the page |
|---|---|---|---|
| https://dev.to/adriatic/one-human-two-claudes-and-very-few-mistakes-2i9b | 200 | 5154727, "One human, two Claudes, and very few mistakes" | 0 |
| https://dev.to/adriatic/triad-setup-4hg1 | 200 | 5126834, "TRIAD setup" | 0 |
| https://dev.to/adriatic/application-development-cycle-with-triad-10c1 | 200 | 5146910, "Application development cycle with TRIAD" | 0 |
| https://dev.to/adriatic/application-development-cycle-with-triad-on-screen-7pi | 200 | 5146904, "Application development cycle with TRIAD: on screen" | 0 |

The links between the articles:

| From (article:line) | Link | Answer | Reaches (intended) |
|---|---|---|---|
| TRIAD setup:18 | …/application-development-cycle-with-triad-10c1 | 200 | 5146910 ✔ |
| TRIAD setup:117 | …/application-development-cycle-with-triad-10c1 | 200 | 5146910 ✔ |
| Cycle 1:1 | …/one-human-two-claudes-and-very-few-mistakes-2i9b | 200 | 5154727 ✔ |
| Cycle 1:1 | …/triad-setup-4hg1 | 200 | 5126834 ✔ |
| Cycle 1:1 | …/application-development-cycle-with-triad-on-screen-7pi | 200 | 5146904 ✔ |
| Cycle 2:1 | …/application-development-cycle-with-triad-10c1 | 200 | 5146910 ✔ |

**One observation:**
- In PUB1, the API listed no tags for TRIAD setup and the two cycle articles.
- After publishing, it lists `ai, claude, softwaredevelopment, terminal` (TRIAD setup) and `ai, claude, productivity, softwaredevelopment` (both cycles).
- I sent no tags. For drafts, the API seems not to report tags set in dev.to's editor. The first article's tags are unchanged (`ai, claude, webdev, productivity`).

## Steps for Nik

- **PUB1b-1** (one window, 2 minutes): in Chrome, open https://dev.to/adriatic/application-development-cycle-with-triad-on-screen-7pi. Check that the seven screenshots show and are readable. Only a person can judge that.
  Result: (the screenshots show and are readable: yes or no)

## Decisions for Nik

- **PUB1b-D1, the Obsidian files:** your decision. **My recommendation:** have Claude.ai apply the six link changes of step 4 to the three Obsidian files now, so the source of truth matches dev.to again before any later edit is copied over.
- **PUB1b-D2, the "(dev.to draft)" in the Obsidian file names:** your decision. Two source files are still named "… (dev.to draft).md", although the articles are now published. **My recommendation:** leave the names until the next task that touches these files. Renaming them would change the paths that tasks use, so do it together with that task's text.
