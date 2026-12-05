# Task FIND1a: "On screen" out of the series, new tags; cover stopped before step 3

Date: 2026-12-05 (Pacific), changes made at 11:22-11:23 AM Pacific (19:22-19:23 UTC).

Decided by Nik on 2026-12-05 at 11:20 AM, after summary-task-FIND1.md (cc-reports 130a455):
- FIND1-1: the proposed cover is fine.
- FIND1-D2 (b): take "On screen" out of the series.
- FIND1-D3: yes, the proposed tags.
- FIND1-D4: yes, the cover on all four.

## In short

- **Step 1, series: done.**
  - "On screen" (5146904) is out of the series, still published, its body unchanged.
  - The series page https://dev.to/adriatic/series/47872 lists exactly One human, two Claudes; TRIAD setup; Application development cycle with TRIAD, in that order.
  - The "On screen" page shows no series box.
- **Step 2, tags: done, exactly as proposed in FIND1.** Read back from the API and from each public page.
- **Step 3, cover: stopped before any change, as the task says.**
  - dev.to's documentation gives only two ways to set a cover, and both need an image address.
  - The only documented way to put an image on dev.to's own servers is the upload button in the editor, used by a person.
  - Nothing was changed for the cover. The options are in decision FIND1a-D1.
- **Step 4, bodies:** three bodies are byte for byte as before. In One human, only the `tags:` line of its front matter changed; the text below the front matter is unchanged. Its front-matter block and md5 are below.
- **Not changed:** titles, descriptions, publication dates, addresses and published state of all four. Nothing run against a hosted database. No repository change. The Obsidian files were not edited.
- **The key:** handled as in FIND1 (from the Keychain, through stdin to curl only). It does not appear in this report.

## Step 1: "On screen" out of the series

**Source:** the Forem API v1 documentation, https://developers.forem.com/api/v1, "Update an article" (`PUT /api/articles/{id}`). Its request body lists `series` as "string or null".

**What was done:** `PUT /api/articles/5146904` with `"series": null`. "On screen" has no front matter, so nothing in its body names the series.
- Answer: 200, `collection_id` null, published, `published_at` unchanged (2026-12-05 00:05:02 UTC).
- The same request also sent the tags as a string. dev.to ignored them; see step 2.

**Read back** (plain GET of each public page, no key, HTTP 200 each):

| Page | Series box |
|---|---|
| https://dev.to/adriatic/series/47872 | page title "TRIAD: one human, two Claudes Series' Articles"; lists: 1 One human, two Claudes, and very few mistakes · 2 TRIAD setup · 3 Application development cycle with TRIAD |
| one-human-two-claudes-and-very-few-mistakes-2i9b | "TRIAD: one human, two Claudes (3 Part Series)": 1 One human… · 2 TRIAD setup · 3 Application development cycle with TRIAD |
| triad-setup-4hg1 | the same three, same order |
| application-development-cycle-with-triad-10c1 | the same three, same order |
| application-development-cycle-with-triad-on-screen-7pi | **no series box** |

`GET /api/articles?collection_id=47872` gives the same three: 5154727, 5126834, 5146910.

## Step 2: tags

**Source:**
- Editor guide, https://dev.to/p/editor_guide, front matter: "tags: max of four tags, needs to be comma-separated".
- Forem API v1 documentation, "Update an article": `tags`.

**How it was done:**
- **The documentation shows `tags` as a string, but a comma-separated string was ignored.** The answer was 200 with the old tags.
- Forem's source (https://github.com/forem/forem, `app/controllers/concerns/api/articles_controller.rb:785-791`, `main` at `a471c06`) accepts `tags` only as a list (`{ tags: [] }`). So I sent a list, for example `"tags": ["ai","claude","claudecode","productivity"]`.
- **5126834, 5146910, 5146904:** `PUT /api/articles/5126834`, `/5146910` and `/5146904`, each with the tags list only.
- **5154727 (One human):** its tags are in its front matter, which overrides the API field. I sent its body with only the `tags:` line changed, the way the editor guide gives it:

```diff
 ---
 title: One human, two Claudes, and very few mistakes
 published: true
-tags: ai, claude, webdev, productivity
+tags: ai, claude, claudecode, productivity
 series: "TRIAD: one human, two Claudes"
 ---
```

**Read back:**

| Article | Proposed in FIND1 | API `tag_list` now | Tags on the public page |
|---|---|---|---|
| One human, two Claudes (5154727) | ai, claude, claudecode, productivity | ai, claude, claudecode, productivity ✔ | claudecode, claude, ai, productivity ✔ |
| TRIAD setup (5126834) | ai, claude, claudecode, terminal | ai, claude, claudecode, terminal ✔ | ai, claude, claudecode, terminal ✔ |
| Application development cycle (5146910) | ai, claudecode, productivity, softwaredevelopment | ai, claudecode, productivity, softwaredevelopment ✔ | ai, claudecode, productivity, softwaredevelopment ✔ |
| On screen (5146904) | ai, claude, claudecode, productivity | ai, claude, claudecode, productivity ✔ | claudecode, claude, ai, productivity ✔ |

The page shows the same four tags; only the display order differs, which dev.to chooses.

## Step 3: cover (stopped; nothing changed)

**What dev.to's documentation describes:**

| Source | What it says |
|---|---|
| Editor guide, https://dev.to/p/editor_guide, front matter | "cover_image: cover image for post, accepts a URL (best size is 1000 x 420)" |
| Forem API v1 documentation, "Update an article" | "main_image: Absolute URL of the cover image for the article" |
| Editor guide, "Providing alternative descriptions for images" | "When you upload an image in the editor, you will see the following text to copy and paste into your post: `![Image description](/file-path/my-image.png)`" |

**Why I stopped:**
- Both documented ways (front matter `cover_image`, API `main_image`) take an **address** of an image, not a file.
- The API documentation lists no endpoint for uploading an image. The endpoint list covers articles, comments, tags, follows, analytics, agent sessions, admin and others; none of them is for images.
- The only documented way to get an image onto dev.to's own servers is the editor's upload button, which a person uses in the browser.
- So setting the cover from here would need either an undocumented upload, or the image at a public address that is not dev.to's own. The task says to stop in both cases, so the cover was not set on any article.
- **Read back:** all four pages show no cover, and the API shows `cover_image` null on all four, as before.

The options are in decision FIND1a-D1.

## Step 4: bodies and front matter

From `GET /api/articles/me/all` after the changes, compared with the same call before them:

| Article | md5 of body_markdown before | after | Result |
|---|---|---|---|
| One human, two Claudes (5154727) | bbac945727bd40fcb24e96e65492c198 | **ae1927327b736684cce68e72b3a6f78e** | only the `tags:` line of the front matter changed; the text below the front matter is identical |
| TRIAD setup (5126834) | aaff19ce00308148be5f016250083e9e | aaff19ce00308148be5f016250083e9e | identical |
| Application development cycle (5146910) | 9c1640ddee8d8832b25fbb7067b9ba9c | 9c1640ddee8d8832b25fbb7067b9ba9c | identical |
| On screen (5146904) | d144ff60311e7b1527df94ebdafcb76d | d144ff60311e7b1527df94ebdafcb76d | identical |

**Front-matter blocks:** only One human starts with one. Its block now reads exactly:

```
---
title: One human, two Claudes, and very few mistakes
published: true
tags: ai, claude, claudecode, productivity
series: "TRIAD: one human, two Claudes"
---
```

- **md5 of One human's full markdown after the change: `ae1927327b736684cce68e72b3a6f78e`.** For Claude.ai: the Obsidian file `TRIAD/Other TRIAD notes/TRIAD article for dev.to candidate (dev.to version).md` matches it once its line 4 reads `tags: ai, claude, claudecode, productivity`.
- The other three have no front matter. Their tags and series live only on dev.to, so their Obsidian copies need no change.

**Other fields:** titles, descriptions, publication dates and published state are unchanged on all four. Covers are still empty (step 3).

**A correction to FIND1:** FIND1-D2 said that the series order could only be changed by publishing again. That was not right. Forem's source also accepts `published_at` in an update (the same lines 785-791), though the API documentation does not list it. It no longer matters, because "On screen" is out of the series and the three left are in the right order.

## Steps for Nik

None for this task. The cover's next step depends on decision FIND1a-D1.

## Decisions for Nik

- **FIND1a-D1, how the cover gets onto dev.to: your decision.**
  - (a) **Upload once in the editor (recommended).** Open any of your articles in dev.to's editor and use its image-upload button with `/Users/nikolajivancic/CC reports and tasks/feedbox-inputs/triad-series-cover-1000x420.png`. Copy the address it shows (on `dev-to-uploads.s3.us-east-2.amazonaws.com`, the dev.to storage that already holds the articles' images) and leave without saving. Then a short task FIND1b sets that address as the cover:
    - on the three articles without front matter, through `main_image`;
    - on One human, as a `cover_image:` line in its front matter, which Claude.ai then copies to Obsidian.
    - This is the same kind of step as copying a preview address in publishing.
  - (b) **Add the cover by hand in the editor of each article**, four times. This needs no task but more of your time. One human's cover would then go into its front matter through the editor, which Claude.ai would have to copy to Obsidian.
  - (c) **Host the PNG in the public repository** adriatic/triad-feedbox (it is public) and give dev.to its raw GitHub address. This needs a repository change and depends on a site that is not dev.to. Not recommended.
  - My recommendation: (a).
