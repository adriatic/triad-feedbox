# Task DV2: put Nik's dev.to drafts right (through the dev.to API)

Date: 2026-11-30. Done by Claude Code on the Mac, following Nik's decisions on DV1 (cc-reports 1d4b684). All four steps went as expected; nothing was deleted and nothing was published. No repository or Obsidian file was changed; the only file write outside the scratchpad is this report.

## Summary

- **5146904** now holds the long article ("Application development cycle with TRIAD: on screen"), same path, still unpublished, and its preview address answers 200 with the new title.
- **5146910** is unchanged and still identical to `Typical cycle 1 - the quick read`.
- **"One human, two Claudes, and very few mistakes" recreated as a new unpublished draft: id 5154727, path `/adriatic/one-human-two-claudes-and-very-few-mistakes-4g5-temp-slug-5720658`.**
- **5126834 TRIAD setup** updated from Obsidian; its two links now reach 5146910 (200).
- Still broken, as planned for a later task: the "The first article" link in 5146910 points to the lost old draft (404). It needs the preview address of 5154727, which the API does not give (step DV2-1 below).

## How the key was handled

Read from the Keychain (service devto-api-key) into a shell variable for each command block, passed to curl only as the `api-key` header through stdin (`curl -K -`), never on a command line, in a URL, a file or a log, and unset at the end of each block. Every request also sent `accept: application/vnd.forem.api-v1+json`. Request bodies (JSON with the Obsidian text only) were built in the session scratchpad.

## md5 checks before sending (all matched)

| file | expected | actual |
|---|---|---|
| Typical cycle 2 - on screen (dev.to draft).md | f2695322f2c186ac57cd8b956e1e1064 | f2695322f2c186ac57cd8b956e1e1064 |
| Typical cycle 1 - the quick read (dev.to draft).md | 4fdb407b648f970d6369c593ee547b39 | 4fdb407b648f970d6369c593ee547b39 |
| Other TRIAD notes/TRIAD article for dev.to candidate (dev.to version).md | 8dc1542eec3d35c16ca6c2dc9e3c9981 | 8dc1542eec3d35c16ca6c2dc9e3c9981 |
| TRIAD setup.md | 62203f20f9a8c9b8a12968113902c051 | 62203f20f9a8c9b8a12968113902c051 |

The files for steps 3 and 4 were checked again immediately before their requests; still matching.

## Step 1: draft 5146904 gets the long article

- Request: `PUT /api/articles/5146904`, fields `title` = "Application development cycle with TRIAD: on screen", `body_markdown` = full text of `Typical cycle 2 - on screen (dev.to draft).md`, `published` = false.
- Answer: **HTTP 200**, id 5146904, title as sent, path `/adriatic/typical-cycle-2-54mm-temp-slug-5147117`.
- Check `GET /api/articles/me/unpublished` (200): 5146904 is there, `published` false, path unchanged, body byte-equal to the file (md5 of the returned body f2695322…, same as the file).
- Check preview address (plain GET, no key) `https://dev.to/adriatic/typical-cycle-2-54mm-temp-slug-5147117?preview=345729a2…`: **HTTP 200**, page title "Application development cycle with TRIAD: on screen - DEV Community", `data-article-id="5146904"`, and the page contains the heading "Step 1: the request" from the long text.
- This also confirms the DV1 inference: changing a draft's title did not change its address.

## Step 2: draft 5146910 left as it is

- No request that changes anything. Check `GET /api/articles/me/unpublished` (200): title "Application development cycle with TRIAD", unpublished, path `/adriatic/typical-cycle-1-2oek-temp-slug-8733573`, md5 of its body_markdown **4fdb407b648f970d6369c593ee547b39**, byte-equal to `Typical cycle 1 - the quick read (dev.to draft).md`.

## Step 3: "One human, two Claudes, and very few mistakes" recreated

- Request: `POST /api/articles`, fields `body_markdown` = full text of `TRIAD article for dev.to candidate (dev.to version).md` (including its front matter: title, published: false, tags), `published` = false. No title field: dev.to took the title from the front matter.
- Answer: **HTTP 201**, id **5154727**, created 2026-11-30T22:08:36Z, title "One human, two Claudes, and very few mistakes", tags ai, claude, webdev, productivity, path **`/adriatic/one-human-two-claudes-and-very-few-mistakes-4g5-temp-slug-5720658`**.
- Check `GET /api/articles/me/unpublished` (200): 5154727 is listed, `published` false, that title, that path, body byte-equal to the file.
- The POST answer has no preview token in any field (its fields: ai_disclosure_label, ai_disclosure_level, body_html, body_markdown, canonical_url, collection_id, comments_count, cover_image, created_at, crossposted_at, description, edited_at, id, language, last_comment_at, path, positive_reactions_count, public_reactions_count, published_at, published_timestamp, readable_publish_date, reading_time_minutes, slug, social_image, subforem_id, tag_list, tags, title, type_of, url, user; the string "preview" does not occur in it). So the preview address must come from the dev.to page (DV2-1).
- The new article's body contains no dev.to links.

## Step 4: draft 5126834 TRIAD setup updated

- Request: `PUT /api/articles/5126834`, field `body_markdown` = full text of `TRIAD setup.md`. No title field (title unchanged).
- Answer: **HTTP 200**, id 5126834, title "TRIAD setup", path `/adriatic/triad-setup-open-source-ol2-temp-slug-2493817`.
- Check `GET /api/articles/me/unpublished` (200): unpublished, path unchanged, body byte-equal to the file.
- Its two links (plain GET, no key):

| line | link text | target | HTTP | reaches |
|---|---|---|---|---|
| 18 | Application development cycle with TRIAD | /adriatic/typical-cycle-1-2oek-temp-slug-8733573?preview=2092e74c… | 200 | 5146910 |
| 117 | Application development cycle with TRIAD | same | 200 | 5146910 |

## Step 5

Nothing deleted, nothing published. The only requests that changed anything were the two PUTs and the one POST above.

## All unpublished drafts afterwards

From `GET /api/articles/me/unpublished` after step 4:

| id | title | path | published |
|---|---|---|---|
| 5154727 | One human, two Claudes, and very few mistakes | /adriatic/one-human-two-claudes-and-very-few-mistakes-4g5-temp-slug-5720658 | false |
| 5146910 | Application development cycle with TRIAD | /adriatic/typical-cycle-1-2oek-temp-slug-8733573 | false |
| 5146904 | Application development cycle with TRIAD: on screen | /adriatic/typical-cycle-2-54mm-temp-slug-5147117 | false |
| 5126834 | TRIAD setup | /adriatic/triad-setup-open-source-ol2-temp-slug-2493817 | false |

## Links between the drafts now (plain GET, no key)

| in | line | link text | target | HTTP | reaches |
|---|---|---|---|---|---|
| 5146910 | 1 | The first article | /adriatic/triad-2943-temp-slug-9045841?preview=fb1bb58b… | **404** | nothing (old lost draft; fix in a later task with 5154727's preview address) |
| 5146910 | 1 | TRIAD setup | /adriatic/triad-setup-open-source-ol2-temp-slug-2493817?preview=02e2c3c9… | 200 | 5126834 |
| 5146910 | 1 | A companion article | /adriatic/typical-cycle-2-54mm-temp-slug-5147117?preview=345729a2… | 200 | 5146904 (now the long article, so this link is correct) |
| 5146904 | 1 | The companion article | /adriatic/typical-cycle-1-2oek-temp-slug-8733573?preview=2092e74c… | 200 | 5146910 |
| 5126834 | 18 | Application development cycle with TRIAD | /adriatic/typical-cycle-1-2oek-…?preview=2092e74c… | 200 | 5146910 |
| 5126834 | 117 | Application development cycle with TRIAD | same | 200 | 5146910 |

Preview tokens are shortened to 8 characters here; the full ones are in `Important URLs.md`.

## Steps for Nik

**DV2-1.** On the Mac, in Chrome, open https://dev.to/dashboard, find the draft "One human, two Claudes, and very few mistakes" (it is marked as a draft), and open it so that its preview page shows. Copy the full address from Chrome's address bar: it must start with `https://dev.to/adriatic/one-human-two-claudes-and-very-few-mistakes-4g5-temp-slug-5720658` and end in `?preview=` followed by a long code. Paste it into a Mac Notes note for Claude.ai.
Where exactly the link is on dev.to's page: **I cannot tell.** I have no view of the dashboard (the API does not show it), so I cannot say whether clicking the title opens the preview or the editor, or where a "preview" or "share" control sits. What I can say: the address you need is the one that contains `?preview=`; an address ending in `/edit` is the editor, not the one to copy. If you cannot find such an address, tell Claude.ai what the dashboard shows instead.

## Decisions for Nik

1. **Add the new draft's preview address to `Important URLs.md` and mark the old "One human" address (triad-2943-…, fb1bb58b…) as dead.** Your decision. Recommendation: yes, in the same later task that fixes the "The first article" link in 5146910; Claude.ai can include it once you have done DV2-1.

## Key safety check

The dev.to API key appears nowhere in this report, nor in the scratchpad files of this task. Checked before pushing by reading the key again into a variable, searching this report and the scratchpad for its value (no match), and unsetting it.
