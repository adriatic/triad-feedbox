# Task FIND1e: cover v2 on all four TRIAD articles on dev.to, and dev.to's real shared preview

Date: 2026-12-05 (Pacific). The cover was swapped at 4:56 PM Pacific (2026-12-06 00:56 UTC).

Why: FIND1d (cc-reports ee75ae4) stopped because the upload was the first cover. Claude.ai put v2 alone in `feedbox-inputs/upload-v2-only`. At 4:54 PM Nik gave the address of his new upload: `https://dev-to-uploads.s3.us-east-2.amazonaws.com/uploads/articles/x8g158rtgexqqchctviy.png`.

## In short

- **The address is v2, byte for byte.** md5 `b5b13ad4d7a8a75e2e0cc886b342ab8a`, 20,036 bytes, 1000 x 420.
- **v2 is the cover of all four articles:**
  - 5126834, 5146910 and 5146904 through `main_image`;
  - 5154727 through its `cover_image:` line, where only the address changed.
  - All four updates answered 200; there was no error this time.
- **Nothing else changed.**
  - Tags, series, titles, descriptions, publication dates, addresses and published state are the same on all four.
  - The three bodies without front matter keep their md5.
  - The account's six other articles are unchanged.
- **dev.to's real shared preview:**
  - It is the same image on all four pages.
  - The crop is **centred**: 98 px cut on the left and 99 on the right.
  - **Every letter is whole.** The drawn content stays 48 px from the left edge and 47 px from the right.
  - Saved as `/Users/nikolajivancic/CC reports and tasks/feedbox-inputs/triad-series-cover-v2-as-shared-by-devto.png`.
- **Not changed:** nothing run against a hosted database, no repository change (the folder is on `main` and clean), and the cover files are unchanged.
- **The key:** handled as in FIND1b (from the Keychain, through stdin to curl only). It does not appear in this report.

## Step 1: the address

Plain GET, no key:

| Check | Result |
|---|---|
| Characters of the address (as given in the task) | 91 characters, ASCII only; 0 outside printable ASCII |
| HTTP answer | 200, `Content-Type: image/png`, `Content-Length: 20036`, `Server: AmazonS3`, `Last-Modified: Sun, 06 Dec 2026 00:53:00 GMT` (4:53 PM Pacific), `ETag: "b5b13ad4d7a8a75e2e0cc886b342ab8a"` |
| Pixel size (`sips`) | 1000 x 420 |
| Against `/Users/nikolajivancic/CC reports and tasks/feedbox-inputs/triad-series-cover-v2-1000x420.png` | `cmp` finds no difference; md5 `b5b13ad4d7a8a75e2e0cc886b342ab8a` and 20,036 bytes for both. **Identical.** |

## Step 2: the swap

**Before the swap:** I read the four bodies (`GET /api/articles/me/all`). Their md5s were as expected:
- 5126834: `aaff19ce00308148be5f016250083e9e`;
- 5146910: `9c1640ddee8d8832b25fbb7067b9ba9c`;
- 5146904: `d144ff60311e7b1527df94ebdafcb76d`;
- 5154727: `f31f54e7d9ba34cb0ca42ba521f29884`, from FIND1b.

| Article | Request | Answer |
|---|---|---|
| TRIAD setup (5126834) | `PUT /api/articles/5126834` with only `{"article":{"main_image":"https://dev-to-uploads.s3.us-east-2.amazonaws.com/uploads/articles/x8g158rtgexqqchctviy.png"}}` | 200, cover v2 |
| Application development cycle (5146910) | the same, to `/api/articles/5146910` | 200, cover v2 |
| On screen (5146904) | the same, to `/api/articles/5146904` | 200, cover v2 |
| One human, two Claudes (5154727) | `PUT /api/articles/5154727` with its body, where only the address in the `cover_image:` line changed | 200, cover v2 |

The change to One human's markdown, as `diff` gives it (the only difference):

```diff
-cover_image: https://dev-to-uploads.s3.us-east-2.amazonaws.com/uploads/articles/3ai10oy6v0psw7xyicqt.png
+cover_image: https://dev-to-uploads.s3.us-east-2.amazonaws.com/uploads/articles/x8g158rtgexqqchctviy.png
```

## Step 3: read back

**From the API.** I compared `GET /api/articles/me/all` before and after the swap:

| Article | md5 of body_markdown now | Expected | Title, description, tags, published, published at, series (collection), address | Cover |
|---|---|---|---|---|
| One human, two Claudes (5154727) | **0a1a99814e1512ddc8a423659e572f99** | only the address in `cover_image:` changed; byte for byte the body that was sent ✔ | all unchanged ✔ | v2 ✔ |
| TRIAD setup (5126834) | aaff19ce00308148be5f016250083e9e | aaff19ce00308148be5f016250083e9e ✔ | all unchanged ✔ | v2 ✔ |
| Application development cycle (5146910) | 9c1640ddee8d8832b25fbb7067b9ba9c | 9c1640ddee8d8832b25fbb7067b9ba9c ✔ | all unchanged ✔ | v2 ✔ |
| On screen (5146904) | d144ff60311e7b1527df94ebdafcb76d | d144ff60311e7b1527df94ebdafcb76d ✔ | all unchanged ✔ | v2 ✔ |

- **The cover address in the API:** each `cover_image` is now `https://media2.dev.to/dynamic/image/width=1000,height=420,fit=cover,gravity=auto,format=auto/https%3A%2F%2Fdev-to-uploads.s3.us-east-2.amazonaws.com%2Fuploads%2Farticles%2Fx8g158rtgexqqchctviy.png`.
- A plain GET of that address answers 200 with a 1000 x 420 image.
- **The account's six other articles:** identical before and after, apart from view and reaction counts, which were not compared.

**On each public page** (plain GET, no key, HTTP 200 each):

| Page | v2 address on the page | First cover's address on the page | Tags shown | Series box |
|---|---|---|---|---|
| one-human-two-claudes-and-very-few-mistakes-2i9b | yes | none | ai, claude, claudecode, productivity | 3 Part Series: One human…; TRIAD setup; Application development cycle with TRIAD |
| triad-setup-4hg1 | yes | none | ai, claude, claudecode, terminal | the same three, same order |
| application-development-cycle-with-triad-10c1 | yes | none | ai, claudecode, productivity, softwaredevelopment | the same three, same order |
| application-development-cycle-with-triad-on-screen-7pi | yes | none | ai, claude, claudecode, productivity | **none** (outside the series) ✔ |
| https://dev.to/adriatic/series/47872 | – | – | – | lists: One human, two Claudes…; TRIAD setup; Application development cycle with TRIAD ✔ |

**One human's front-matter block, exactly as it now is:**

```
---
title: One human, two Claudes, and very few mistakes
published: true
tags: ai, claude, claudecode, productivity
series: "TRIAD: one human, two Claudes"
cover_image: https://dev-to-uploads.s3.us-east-2.amazonaws.com/uploads/articles/x8g158rtgexqqchctviy.png
---
```

- **md5 of its full markdown: `0a1a99814e1512ddc8a423659e572f99`.**
- For Claude.ai: the Obsidian file `TRIAD/Other TRIAD notes/TRIAD article for dev.to candidate (dev.to version).md` needs only its `cover_image:` line changed to the address above to match.

## Step 4: dev.to's real shared preview

**The og:image of each page:**
- On all four pages it is `https://media2.dev.to/dynamic/image/width=1200,height=627,fit=cover,gravity=auto,format=auto/https%3A%2F%2Fdev-to-uploads.s3.us-east-2.amazonaws.com%2Fuploads%2Farticles%2Fx8g158rtgexqqchctviy.png`.
- Fetching it answers 200 with a webp of 803 x 420. The four files are identical (md5 `dd46963ff4090e8d1e3a9bc574307b7b`).
- As in FIND1c, the service does not enlarge the image; the sharing site scales it to 1200 x 627.

**Saved:** `/Users/nikolajivancic/CC reports and tasks/feedbox-inputs/triad-series-cover-v2-as-shared-by-devto.png`.
- PNG, 803 x 420, 54,734 bytes.
- Converted from One human's og:image with `sips`, without resizing or cropping. It is a new file; nothing was overwritten.

**Where the crop starts:**
- I compared the 803 x 420 preview with the original v2, column by column. The best match starts at column 98.
- So 98 px are cut on the left and 99 on the right: **centred**, as FIND1c expected. gravity=auto did not move it.

**Margins:** in the preview, the drawn content spans columns 48 to 755 of 803 and rows 96 to 334 of 420. That leaves **48 px of background on the left and 47 px on the right**, the margins FIND1c planned.

**By eye:** I opened the saved file. Every letter of "TRIAD" and of "One human, two Claudes, and very few mistakes" is whole, with clear space on both sides, and the orange line is whole.

## Step 5: nothing else

- **Cover files:** unchanged.
  - `triad-series-cover-1000x420.png`: md5 `015c602f6123abf2c297cce7377004fe`.
  - `triad-series-cover-v2-1000x420.png` and `upload-v2-only/triad-series-cover-v2-1000x420.png`: md5 `b5b13ad4d7a8a75e2e0cc886b342ab8a`.
- **Hosted databases:** nothing was run against any.
- **Repository:** no change. The folder `/Users/nikolajivancic/Work/triad-feedbox` is on `main` and clean.
- **Earlier uploads:** the first cover's upload (`3ai10oy6v0psw7xyicqt.png`) and the mistaken FIND1d upload (`d2d9ermwpyuh2455ysqe.png`) stay on dev.to's storage, linked from nowhere now.

## Steps for Nik

None. The check by eye of the shared preview is done above, and you had already judged v2 at 2:54 PM.

## Decisions for Nik

- **FIND1e-D1, the old uploads on dev.to's storage: your decision.**
  - `3ai10oy6v0psw7xyicqt.png` (first cover) and `d2d9ermwpyuh2455ysqe.png` (the FIND1d upload) are no longer used. The API offers no way to delete them.
  - My recommendation: leave them. They are harmless and cost nothing.
- **FIND1e-D2, the extra folder `feedbox-inputs/upload-v2-only`: your decision.**
  - It holds a second copy of v2, made only for the upload.
  - My recommendation: delete it yourself, or keep it. Nothing depends on it. I did not touch it, because this task says the cover files stay.
