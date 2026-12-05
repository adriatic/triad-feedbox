# Task FIND1b: the cover image on all four TRIAD articles on dev.to

Date: 2026-12-05 (Pacific). The cover was set at 1:14-1:15 PM Pacific (21:14-21:15 UTC).

Decided by Nik on 2026-12-05 at 12:49 PM: FIND1a-D1 (a). At 12:59 PM, Nik reported the uploaded address: `https://dev-to-uploads.s3.us-east-2.amazonaws.com/uploads/articles/3ai10oy6v0psw7xyicqt.png`.

## In short

- **The address is right.**
  - The address as given in the task has only plain ASCII characters, with no look-alike letters.
  - It answers 200 with `image/png`, 1000 x 420 pixels.
  - The file is **byte for byte identical** to the local `triad-series-cover-1000x420.png`. Both have md5 `015c602f6123abf2c297cce7377004fe` and 21,544 bytes, so dev.to did not re-encode it.
- **The cover is on all four articles**, through the API and on each public page.
  - 5126834, 5146910 and 5146904 got it through `main_image`.
  - 5154727 got it through a `cover_image:` line in its front matter.
- **Nothing else changed:**
  - The three bodies without front matter keep their md5.
  - In One human, only the `cover_image:` line was added; the text below the front matter is identical.
  - Tags, series, titles, descriptions, publication dates and published state are as before.
- **One API answer was an error, but the change was saved.** The update of 5126834 answered `500 Internal Server Error`. Reading it back at once showed the cover saved and everything else unchanged, so I did not send it again.
- **A finding for Nik:** the image dev.to gives to link previews (1200 x 627) cuts the cover's left and right edges. The line "One human, two Claudes, and very few mistakes" then loses its first and last letters. See FIND1b-1 and FIND1b-D1.
- **Not changed:** nothing run against a hosted database. No repository change. The Obsidian files were not edited.
- **The key:** handled as in FIND1a (from the Keychain, through stdin to curl only). It does not appear in this report.

## Step 1: the address

Plain GET, no key:

| Check | Result |
|---|---|
| Characters of the address (as given in the task) | ASCII only; 0 characters outside printable ASCII |
| HTTP answer | 200, `Content-Type: image/png`, `Content-Length: 21544`, `Server: AmazonS3`, `Last-Modified: Sat, 05 Dec 2026 20:55:06 GMT` |
| Pixel size (`sips`) | 1000 x 420, format png |
| Against `/Users/nikolajivancic/CC reports and tasks/feedbox-inputs/triad-series-cover-1000x420.png` | `cmp` finds no difference. md5 `015c602f6123abf2c297cce7377004fe` for both, which is also the S3 ETag. 21,544 bytes each. **Identical; not re-encoded.** |

## Step 2: setting the cover

**Sources:**
- Forem API v1 documentation, https://developers.forem.com/api/v1, "Update an article" (`PUT /api/articles/{id}`): "main_image: Absolute URL of the cover image for the article".
- dev.to editor guide, https://dev.to/p/editor_guide, front matter: "cover_image: cover image for post, accepts a URL (best size is 1000 x 420)".

**What was sent:**

| Article | Request | Answer |
|---|---|---|
| TRIAD setup (5126834) | `PUT /api/articles/5126834` with only `{"article":{"main_image":"https://dev-to-uploads.s3.us-east-2.amazonaws.com/uploads/articles/3ai10oy6v0psw7xyicqt.png"}}` | **500** `{"status":500,"error":"Internal Server Error"}`. Read back 10 seconds later: the cover is set, edited at 21:14:39 UTC, everything else unchanged (step 3). Not sent again. |
| Application development cycle (5146910) | the same, to `/api/articles/5146910` | 200, cover set |
| On screen (5146904) | the same, to `/api/articles/5146904` | 200, cover set |
| One human, two Claudes (5154727) | `PUT /api/articles/5154727` with its body, where only one line was added to the front matter (below) | 200, cover set |

The change to One human's markdown, as `diff` gives it:

```diff
 ---
 title: One human, two Claudes, and very few mistakes
 published: true
 tags: ai, claude, claudecode, productivity
 series: "TRIAD: one human, two Claudes"
+cover_image: https://dev-to-uploads.s3.us-east-2.amazonaws.com/uploads/articles/3ai10oy6v0psw7xyicqt.png
 ---
```

## Step 3: read back

**From the API** (`GET /api/articles/me/all`, compared with the same call just before the changes):

| Article | md5 of body_markdown now | Expected | Tags | Title, description, published at, published |
|---|---|---|---|---|
| One human, two Claudes (5154727) | **f31f54e7d9ba34cb0ca42ba521f29884** (was ae1927327b736684cce68e72b3a6f78e) | one front-matter line added; the text below the front matter is identical ✔ | ai, claude, claudecode, productivity ✔ | unchanged ✔ (2026-12-05 00:05:01 UTC, published) |
| TRIAD setup (5126834) | aaff19ce00308148be5f016250083e9e | aaff19ce00308148be5f016250083e9e ✔ | ai, claude, claudecode, terminal ✔ | unchanged ✔ (00:05:20, published) |
| Application development cycle (5146910) | 9c1640ddee8d8832b25fbb7067b9ba9c | 9c1640ddee8d8832b25fbb7067b9ba9c ✔ | ai, claudecode, productivity, softwaredevelopment ✔ | unchanged ✔ (00:05:31, published) |
| On screen (5146904) | d144ff60311e7b1527df94ebdafcb76d | d144ff60311e7b1527df94ebdafcb76d ✔ | ai, claude, claudecode, productivity ✔ | unchanged ✔ (00:05:02, published) |

**The cover in the API:**
- `cover_image` on all four is `https://media2.dev.to/dynamic/image/width=1000,height=420,fit=cover,gravity=auto,format=auto/https%3A%2F%2Fdev-to-uploads.s3.us-east-2.amazonaws.com%2Fuploads%2Farticles%2F3ai10oy6v0psw7xyicqt.png`. That is dev.to's image service serving the uploaded file.
- A plain GET of that address answers 200 with a 1000 x 420 image (webp).

**On each public page** (plain GET, no key, HTTP 200 each):

| Page | Cover shown at the top | Tags shown | Series box |
|---|---|---|---|
| one-human-two-claudes-and-very-few-mistakes-2i9b | yes, the address above | claudecode, claude, ai, productivity | "TRIAD: one human, two Claudes (3 Part Series)": 1 One human… · 2 TRIAD setup · 3 Application development cycle with TRIAD |
| triad-setup-4hg1 | yes | ai, claude, claudecode, terminal | the same three, same order |
| application-development-cycle-with-triad-10c1 | yes | ai, claudecode, productivity, softwaredevelopment | the same three, same order |
| application-development-cycle-with-triad-on-screen-7pi | yes | claudecode, claude, ai, productivity | **none** (outside the series) ✔ |
| https://dev.to/adriatic/series/47872 | – | – | lists: One human, two Claudes…; TRIAD setup; Application development cycle with TRIAD ✔ |

**One human's front-matter block, exactly as it now is:**

```
---
title: One human, two Claudes, and very few mistakes
published: true
tags: ai, claude, claudecode, productivity
series: "TRIAD: one human, two Claudes"
cover_image: https://dev-to-uploads.s3.us-east-2.amazonaws.com/uploads/articles/3ai10oy6v0psw7xyicqt.png
---
```

- **md5 of its full markdown: `f31f54e7d9ba34cb0ca42ba521f29884`.**
- For Claude.ai: the Obsidian file `TRIAD/Other TRIAD notes/TRIAD article for dev.to candidate (dev.to version).md` matches it once the `cover_image:` line above is added after its `series:` line, and its `tags:` line reads as above (from FIND1a).

### The link-preview image cuts the edges

- **What dev.to gives to link previews:** each page's `og:image` (the picture shown when the link is shared, for example on LinkedIn, X or Slack) is `https://media2.dev.to/dynamic/image/width=1200,height=627,fit=cover,…` of the same file.
- **Why it cuts:** 1200 x 627 is narrower in proportion than 1000 x 420, so `fit=cover` keeps the middle and cuts the sides. In pixels of the original, about 99 are cut on each side, leaving the middle 803 x 420.
- **What is lost:** "TRIAD" and the orange line are whole, but the line below loses its first and last letters: "ne human, two Claudes, and very few mistake".
- **The crop to look at:** I fetched it from dev.to's image service and saved it as `/Users/nikolajivancic/CC reports and tasks/feedbox-inputs/triad-series-cover-as-shared-1200x627-crop.png`. That is the only new file; nothing else was saved there.

## Steps for Nik

- **FIND1b-1:** open https://dev.to/adriatic/one-human-two-claudes-and-very-few-mistakes-2i9b and `/Users/nikolajivancic/CC reports and tasks/feedbox-inputs/triad-series-cover-as-shared-1200x627-crop.png`. Judge whether the cover looks right on the page, and whether the cut-off line in the shared version is acceptable.
  - Result: for Nik to write.

## Decisions for Nik

- **FIND1b-D1, the cut edges in link previews: your decision, after FIND1b-1.**
  - My recommendation: a short task makes a second version of the cover, still 1000 x 420, with the line in smaller letters so it fits inside the middle 800 pixels.
  - You upload it once in the editor, as before, and the same task as FIND1b swaps the address on all four.
  - Until then, the page covers are fine, and only shared previews lose two letters.
