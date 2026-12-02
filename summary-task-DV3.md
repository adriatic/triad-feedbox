# Task DV3: fix the "The first article" link in dev.to draft 5146910

Date: 2026-11-30. Done by Claude Code on the Mac, following DV2 (cc-reports a1169fd) and Nik's DV2-1. Everything went as expected. **All six dev.to links between the four drafts now answer 200 and reach the intended draft.** Nothing was deleted, nothing was published, and no repository or Obsidian file was changed; the only file write outside the scratchpad is this report.

## Key handling

As in DV2: the key was read from the Keychain (service devto-api-key) into a shell variable, passed to curl only as the `api-key` header through stdin (`curl -K -`), and unset at the end of the command block. It was never on a command line, in a URL, a file or a log. Every request sent `accept: application/vnd.forem.api-v1+json`.

## Step 1: md5 check

`Typical cycle 1 - the quick read (dev.to draft).md`: expected 0a4f12a83f794b36c900c31950868a80, actual **0a4f12a83f794b36c900c31950868a80**, a match. It was checked twice: once on its own and again in the same command block, immediately before the PUT.

## Step 2: the request

- `PUT /api/articles/5146910` with one field, `body_markdown`, set to the file's full text, unchanged. No title field and no published field.
- Answer: **HTTP 200**, id 5146910, title "Application development cycle with TRIAD" (unchanged), path `/adriatic/typical-cycle-1-2oek-temp-slug-8733573`, published_at empty.

## Step 3: check

`GET /api/articles/me/unpublished` returned HTTP 200. For 5146910:

- path `/adriatic/typical-cycle-1-2oek-temp-slug-8733573` (unchanged)
- `published` false
- body_markdown byte-equal to the file (md5 0a4f12a83f794b36c900c31950868a80)

The other three drafts are untouched, and each body is still byte-equal to its DV2 source:

| id | title | path | published | body md5 |
|---|---|---|---|---|
| 5154727 | One human, two Claudes, and very few mistakes | /adriatic/one-human-two-claudes-and-very-few-mistakes-4g5-temp-slug-5720658 | false | 8dc1542eec3d35c16ca6c2dc9e3c9981 |
| 5146910 | Application development cycle with TRIAD | /adriatic/typical-cycle-1-2oek-temp-slug-8733573 | false | 0a4f12a83f794b36c900c31950868a80 |
| 5146904 | Application development cycle with TRIAD: on screen | /adriatic/typical-cycle-2-54mm-temp-slug-5147117 | false | f2695322f2c186ac57cd8b956e1e1064 |
| 5126834 | TRIAD setup | /adriatic/triad-setup-open-source-ol2-temp-slug-2493817 | false | 62203f20f9a8c9b8a12968113902c051 |

## Step 4: every dev.to link in the four drafts

I checked each link with a plain GET (no key, redirects followed). "Reaches" is the `data-article-id` of the returned page, confirmed by the page title. Preview tokens are shortened to 8 characters.

| in | line | link text | target | HTTP | reaches |
|---|---|---|---|---|---|
| 5146910 | 1 | The first article | /adriatic/one-human-two-claudes-and-very-few-mistakes-4g5-temp-slug-5720658?preview=54495f41… | 200 | 5154727 "One human, two Claudes, and very few mistakes" |
| 5146910 | 1 | TRIAD setup | /adriatic/triad-setup-open-source-ol2-temp-slug-2493817?preview=02e2c3c9… | 200 | 5126834 "TRIAD setup" |
| 5146910 | 1 | A companion article | /adriatic/typical-cycle-2-54mm-temp-slug-5147117?preview=345729a2… | 200 | 5146904 "Application development cycle with TRIAD: on screen" |
| 5146904 | 1 | The companion article | /adriatic/typical-cycle-1-2oek-temp-slug-8733573?preview=2092e74c… | 200 | 5146910 "Application development cycle with TRIAD" |
| 5126834 | 18 | Application development cycle with TRIAD | /adriatic/typical-cycle-1-2oek-temp-slug-8733573?preview=2092e74c… | 200 | 5146910 |
| 5126834 | 117 | Application development cycle with TRIAD | same | 200 | 5146910 |

5154727 ("One human, two Claudes…") contains no dev.to links.

## Step 5

Nothing was deleted and nothing was published. The single PUT above was the only request that changed anything.

## Steps for Nik

None in this task.

## Decisions for Nik

None. I checked `Other TRIAD notes/Important URLs.md` (read only): it already lists the new draft 5154727 (token 54495f41…), marks the old "One human" address as lost (404), and uses the current titles for 5146910 and 5146904. Nothing there needs changing.

## Key safety check

The dev.to API key appears nowhere in this report, nor in this task's scratchpad files. Before pushing, I read the key again into a variable, searched the report and the scratchpad for its value (no match), and unset it.
