# Task DV1: inventory of Nik's dev.to articles (read only)

Date: 2026-11-30. Done by Claude Code on the Mac. Only GET requests were sent; nothing was changed on dev.to, in Obsidian or in any repository (the only write is this report).

## Summary

- The account has **9 articles**: 6 published (the four iPad articles and two old ones) and **3 unpublished drafts**: 5146910, 5146904 and 5126834.
- **Both "typical cycle" drafts (5146910 and 5146904) hold exactly the same text, which is the short article** ("Typical cycle 1 - the quick read"). The long article ("Typical cycle 2 - on screen", 83 lines) is **on dev.to nowhere**.
- **"One human, two Claudes, and very few mistakes" is no longer in the account.** The API does not list it (neither `/articles/me/all` nor `/articles/me/unpublished`), and its preview address answers 404. The same applies to the retired "TRIAD: the typical cycle" draft. Nothing in the TRIAD notes records a deletion, so I cannot say when or how it went. The text survives in Obsidian (`Other TRIAD notes/TRIAD article for dev.to candidate (dev.to version).md`, with `title:` front matter).
- **The API gives no preview token for any draft.** Without the token a draft's address answers 404. Links between drafts **cannot be built from the API alone**: the `?preview=` part has to come from the dev.to editor (or from `Important URLs.md`, where Nik already saved them).
- The dev.to copy of "TRIAD setup" (5126834) is one edit behind Obsidian: its two links still point to the retired, now-404 "TRIAD: the typical cycle". Apart from those two lines it is identical to `TRIAD setup.md`.

## Step 1: every article

The API key was read from the Keychain into a shell variable and sent only as the `api-key` header, passed to curl on stdin (`curl -K -`), so it never appeared on a command line, in a URL or in a file. `GET /api/articles/me/all?per_page=100`: page 1 returned 9 articles and page 2 returned 0.

`/articles/me/all` returns no created or edited dates, only `published_at`. I fetched those dates with `GET /api/articles/{id}`. For published articles that works without the key. For the three drafts it answers **404 even with the key**, so the API gives no created or edited date for them.

| id | title (on dev.to) | published | path (url = https://dev.to + path) | created | edited | published at | first 120 characters of body_markdown |
|---|---|---|---|---|---|---|---|
| 5146910 | Application development cycle with TRIAD | no | /adriatic/typical-cycle-1-2oek-temp-slug-8733573 | not given (404) | not given | — | TRIAD is a way of building software with two Claudes and one human. Claude.ai plans and reviews. Claude Code builds. The |
| 5146904 | Typical cycle long version | no | /adriatic/typical-cycle-2-54mm-temp-slug-5147117 | not given (404) | not given | — | TRIAD is a way of building software with two Claudes and one human. Claude.ai plans and reviews. Claude Code builds. The |
| 5126834 | TRIAD setup | no | /adriatic/triad-setup-open-source-ol2-temp-slug-2493817 | not given (404) | not given | — | ## TRIAD at a glance⏎⏎The developer's computer on the left, the cloud on the right. The developer works in the browser a |
| 4943716 | Developing a Web App with Claude from an iPad (4): Switching from Remote Back to Local | yes | /adriatic/developing-a-web-app-with-claude-from-an-ipad-4-switching-from-remote-back-to-local-4cg | 2026-10-29T23:20:24Z | none | 2026-11-05T02:00:21Z | While the work was remote, GitHub moved ahead of the Mac. The switch back to local development brings the Mac in step be |
| 4937605 | Developing a Web App with Claude from an iPad (3): Switching from Local to Remote | yes | /adriatic/developing-a-web-app-with-claude-from-an-ipad-3-switching-from-local-to-remote-4594 | 2026-10-29T01:25:54Z | none | 2026-11-05T02:00:01Z | The loop stays the same when the work moves to an iPad. Anything left only on the Mac is out of reach. The switch to rem |
| 4937325 | Developing a Web App with Claude from an iPad (2): The Five-Tab Setup | yes | /adriatic/developing-a-web-app-with-claude-from-an-ipad-2-the-five-tab-setup-191c | 2026-10-28T23:44:49Z | none | 2026-11-05T01:59:33Z | To run on an iPad, the MacBook workflow has to be arranged for one screen. The first article named the parts of that wor |
| 4924807 | Developing a Web App with Claude from an iPad (1): The MacBook Workflow | yes | /adriatic/developing-a-web-app-with-claude-from-an-ipad-1-the-macbook-workflow-lj3 | 2026-10-27T00:32:44Z | none | 2026-11-05T01:57:43Z | ## What this series is about⏎⏎The MacBook is not available. Can the development of a web app with Claude continue from a |
| 1806381 | Nvidia free AI course - what about MacOS? | yes | /adriatic/nvidia-free-ai-course-what-about-macos-2hgn | 2024-03-30T16:45:37Z | none | 2024-03-30T16:45:35Z | After spending most of my time as a developer on Windows platform, I was advised to have a look at a Mac as the developm |
| 736006 | Is anyone worried about Gatsby vulnerabilities? | yes | /adriatic/is-anyone-worried-about-gatsby-vulnerabilities-2635 | 2021-06-22T19:31:38Z | 2021-06-22T19:33:35Z | 2021-06-22T19:31:38Z | I understand that Gatsby is not the offender here and even more nobody owns this issue, so why does it seem to me that I |

(⏎ marks a line break in the body.) The three drafts have no tags and no cover image. Each one's `canonical_url` is its own temp-slug address. One more point: the title of 5146910 was changed to "Application development cycle with TRIAD", but its slug still says `typical-cycle-1`. **Evidently, changing a draft's title does not change its address** (inferred from this one case, not tested).

## Step 2: preview addresses of the unpublished drafts

For each draft (5146910, 5146904, 5126834), the API gives these address fields: **`url`, `path`, `slug`, `canonical_url`**. None of them contains `?preview=`. The response has no other field carrying a token. Its full key list is `body_markdown, canonical_url, comments_count, cover_image, description, id, page_views_count, path, positive_reactions_count, public_reactions_count, published, published_at, published_timestamp, reading_time_minutes, slug, tag_list, title, type_of, url, user`, and `GET /api/articles/me/unpublished` returns the same fields. `GET /api/articles/{id}` answers 404 for drafts.

I checked whether the plain address works, without a token: `https://dev.to/adriatic/typical-cycle-1-2oek-temp-slug-8733573` answers **404**, and so does the `typical-cycle-2-…` address. The same addresses with their preview tokens answer 200.

**Plain answer: no, links between unpublished drafts cannot be built from the API alone.** The API gives the address without the token, and that address is 404 for every reader. The token has to come from the dev.to editor's preview link. Nik already has the tokens of the three existing drafts in `Other TRIAD notes/Important URLs.md`. All three still work (see step 4).

## Step 3: each article's body compared with the Obsidian files

Files compared, read only, with line counts:

- `Typical cycle 1 - the quick read (dev.to draft).md` (47 lines)
- `Typical cycle 2 - on screen (dev.to draft).md` (83)
- `TRIAD setup.md` (288)
- `Other TRIAD notes/Creating Screenshots for dev.to articles.md` (181)
- `Other TRIAD notes/TRIAD - the typical cycle (dev.to draft, retired 2026-11-28).md` (41)
- `Other TRIAD notes/TRIAD article for dev.to candidate (dev.to version).md` (69)
- `Other TRIAD notes/TRIAD article for dev.to candidate.md` (67)
- `Other TRIAD notes/TRIAD examples for dev.to articles.md` (24)

How I compared: line by line, with trailing spaces stripped and the final newline ignored, using Python difflib (similarity ratio plus a line diff).

| id | title on dev.to | result |
|---|---|---|
| 5146910 | Application development cycle with TRIAD | **identical** to `Typical cycle 1 - the quick read (dev.to draft).md` (47/47 lines, 0 differ) |
| 5146904 | Typical cycle long version | **identical** to `Typical cycle 1 - the quick read (dev.to draft).md` (0 differ). Its body is byte-for-byte the same as 5146910's. |
| 5126834 | TRIAD setup | closest to `TRIAD setup.md` (ratio 0.993): **2 lines differ**, lines 18 and 117. In both, dev.to links to "TRIAD: the typical cycle" (`triad-typical-cycle-174i-…`, now 404), while Obsidian links to "Typical application development cycle using TRIAD" (`typical-cycle-1-2oek-…`, id 5146910). |
| 4943716, 4937605, 4937325, 4924807 | iPad series (4), (3), (2), (1) | no match. Best ratios are 0.39 to 0.46, all against unrelated files; these articles are not in the TRIAD folder. |
| 1806381, 736006 | Nvidia / Gatsby | no match (ratio ≤ 0.14) |

Not matched by any article: **`Typical cycle 2 - on screen (dev.to draft).md`** (the long article), **`TRIAD article for dev.to candidate (dev.to version).md`** ("One human, two Claudes, and very few mistakes"), and the retired typical-cycle draft, which was replaced as intended.

## Step 4: dev.to links inside each article body

I checked each link with a plain GET (no key, browser user-agent, redirects followed). The article id is read from the `data-article-id` attribute of the returned page. Preview tokens are shortened to 8 characters here. The full ones are in `Important URLs.md` and in the article bodies.

| in article | line | link text | target | HTTP | reaches |
|---|---|---|---|---|---|
| 5146910 | 1 | The first article | /adriatic/triad-2943-temp-slug-9045841?preview=fb1bb58b… | **404** | nothing ("One human, two Claudes" is gone) |
| 5146910 | 1 | TRIAD setup | /adriatic/triad-setup-open-source-ol2-temp-slug-2493817?preview=02e2c3c9… | 200 | 5126834 "TRIAD setup" |
| 5146910 | 1 | A companion article | /adriatic/typical-cycle-2-54mm-temp-slug-5147117?preview=345729a2… | 200 | 5146904 (holds the same short text) |
| 5146904 | 1 | The first article | same as above | **404** | nothing |
| 5146904 | 1 | TRIAD setup | same as above | 200 | 5126834 |
| 5146904 | 1 | A companion article | /adriatic/typical-cycle-2-54mm-…?preview=345729a2… | 200 | **5146904 itself** |
| 5126834 | 18 | TRIAD: the typical cycle | /adriatic/triad-typical-cycle-174i-temp-slug-9026539?preview=1cfe10e7… | **404** | nothing (the retired draft is gone) |
| 5126834 | 117 | TRIAD: the typical cycle | same | **404** | nothing |

The published iPad articles and the two old articles contain no dev.to links.

The preview link that Obsidian's `Typical cycle 2` and `TRIAD setup.md` use for the short article (`typical-cycle-1-2oek-…?preview=2092e74c…`) answers 200 and reaches 5146910. So the four working tokens are: 5146910 → 2092e74c…, 5146904 → 345729a2…, 5126834 → 02e2c3c9…, and the 404 one fb1bb58b… for the lost article.

## Proposal only: how I would put it right through the API (not done; a later task, after Nik decides)

1. **5146904** (slug `typical-cycle-2-…`, token 345729a2…). With PUT, replace body_markdown with the text of `Typical cycle 2 - on screen (dev.to draft).md` and set the title to the long article's title. Its slug and token stay the same, because, judging by 5146910, changing the title of a draft does not change its address (see step 1). Check this right after the PUT.. Its existing "companion article" link then points to 5146910 (token 2092e74c…), which is correct.
2. **5146910** stays the short article (body already identical to `Typical cycle 1`). Only the title needs deciding: dev.to says "Application development cycle with TRIAD", while Obsidian's notes call it "Typical application development cycle using TRIAD". Its "companion article" link already points to 5146904, so it becomes correct once step 1 is done.
3. **"One human, two Claudes, and very few mistakes"** has to be created again: a POST of `TRIAD article for dev.to candidate (dev.to version).md` as an unpublished draft. It gets a new id, a new temp-slug and a new preview token. The API will not return that token, so Nik copies the preview link from the editor once. Then, with PUT, the "The first article" link in 5146910 and 5146904 is replaced with that address (and `Important URLs.md` is updated).
4. **5126834 TRIAD setup**: with PUT, replace the body with the current `TRIAD setup.md`. This fixes the two 404 links (lines 18 and 117) by pointing them to 5146910.
5. **Left over:** no draft is left over once step 1 reuses 5146904. The retired "TRIAD: the typical cycle" and the old "One human" draft are already gone from the account. Nothing needs deleting.
6. **Making links between drafts work:** a draft link works only as `path + ?preview=<token>`, and the token can only come from the editor. Keep the table of tokens in `Important URLs.md` as the source, and give the update task the tokens it needs. When an article is published, its address changes and its token is no longer needed, so every link pointing to it must be rewritten to the published URL. That final address can be read from the API (`url`) after publishing.

## Steps for Nik

None in this task.

## Key safety check

The dev.to API key appears nowhere in this report, in the scratchpad files or in the commit. It lived only in a shell variable, reached curl through stdin, and was unset after use. Before pushing, I searched this report for the key's value (read again from the Keychain into a variable, compared, and unset) and found no match.

## Decisions for Nik

1. **Fix the long article by overwriting 5146904, or by creating a new draft?** Your decision. Recommendation: overwrite 5146904. It keeps the `typical-cycle-2` address and token that 5146910 already links to, so one link becomes correct without being touched.
2. **Title of the short article (5146910):** keep "Application development cycle with TRIAD" (dev.to) or use "Typical application development cycle using TRIAD" (Obsidian notes)? Your decision. Recommendation: pick one and record it in the Obsidian file's front matter, so the update task does not have to guess. I have no preference on the wording.
3. **Recreate "One human, two Claudes, and very few mistakes" from `TRIAD article for dev.to candidate (dev.to version).md`?** Your decision. Recommendation: yes, as a new unpublished draft. But first check in the dev.to dashboard whether you (or someone) deleted it on purpose. Readers who got the old preview link (Wes and Jura, per the index note) now get a 404 and will need the new link.
4. **Update the dev.to copy of TRIAD setup (5126834) from Obsidian?** Your decision. Recommendation: yes. The only differences are the two broken links.
