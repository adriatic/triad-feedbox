# Task FIND1: the four TRIAD articles as one dev.to series; proposed tags and cover

Date: 2026-12-05 (Pacific), series set at 11:06-11:07 AM Pacific (19:06-19:07 UTC).

Decided by Nik on 2026-12-05 at 10:38 AM (FIND-D1). Plan: section "Getting TRIAD found" in `TRIAD/Other TRIAD notes/TRIAD open-source preparation.md`.

## In short

- **The series exists:** all four articles are in the series "TRIAD: one human, two Claudes" (dev.to collection 47872, https://dev.to/adriatic/series/47872). Each article page shows the series box "TRIAD: one human, two Claudes (4 Part Series)" with all four.
- **dev.to's order is not the wanted one:**
  - dev.to lists the articles by publication time, oldest first. The four were published within 30 seconds of each other in task PUB1b, in another order.
  - Its order: 1 One human, **2 On screen, 3 TRIAD setup, 4 Application development cycle**.
  - Wanted: One human, TRIAD setup, Application development cycle, On screen.
  - As the task says, I did not work around it. See decision FIND1-D2.
- **Body text unchanged:**
  - Three articles: their `body_markdown` is byte for byte as before.
  - One human, two Claudes (5154727): its front matter has one new line, `series: "TRIAD: one human, two Claudes"`. On dev.to, that is the only way to put an article with front matter into a series. The text below the front matter is unchanged, and the published page body (`body_html`) is identical before and after.
  - Titles, tags, descriptions, publication dates and addresses are unchanged on all four.
- **Tags:** proposed only, nothing changed. dev.to shows no follower counts where they can be read (see step 2), so the table gives post counts.
  - Proposal: `claudecode` on all four, dropping `webdev` (article 1) and one weaker tag on the others.
- **Cover:** proposed only, nothing uploaded. dev.to's editor guide says the best size is 1000 x 420.
  - Proposed file: `/Users/nikolajivancic/CC reports and tasks/feedbox-inputs/triad-series-cover-1000x420.png` (1000 x 420 pixels).
- **Not changed:** nothing run against a hosted database. No repository change. The Obsidian files were not edited. The key does not appear in this report.

## How the key was handled

As in PUB1b:
- The key was read from the Keychain (service `devto-api-key`) inside a small script in the session scratchpad.
- It went to curl only as the `api-key` header through stdin (`curl -K -`), and was unset at the end of each call.
- It was never on a command line, in a URL, a file or a log.
- Every request with the key sent `accept: application/vnd.forem.api-v1+json`.
- Public pages, the tag directory and Forem's source were read without the key.

## Step 1: the series

### Sources: how a series is set and how dev.to orders it

| Source | What it says |
|---|---|
| dev.to editor guide, https://dev.to/p/editor_guide, "Front matter" | "series: post series name". Other entries there include "tags: max of four tags" and "cover_image: … (best size is 1000 x 420)". |
| Forem API v1 documentation, https://developers.forem.com/api/v1, "Create a new article" and "Update an article" | "series: Group articles together by specifying a series name. If the series does not exist, it will be created." The article object takes `series` (string or null). |
| The same documentation, "Published articles" | "Use collection_id to retrieve articles belonging to a specific collection/series, sorted chronologically." |
| Forem's source (the code dev.to runs), https://github.com/forem/forem, `main` at `a471c06` | `app/controllers/stories_controller.rb:617-620`: the series box on an article page lists `@article.collection.articles.published…order(COALESCE(articles.crossposted_at, articles.published_at) ASC)`, which is publication time, oldest first. |
| The same source | `app/models/article.rb:1795-1799`: when the front matter has a `title`, the series is cleared unless the front matter itself names a `series`. |

### What was done

1. **TRIAD setup (5126834), cycle (5146910), on screen (5146904):** `PUT /api/articles/5126834`, `/5146910` and `/5146904`, each with only `{"article":{"series":"TRIAD: one human, two Claudes"}}`. These bodies have no front matter. Each answer was 200 with `collection_id` 47872.
   - The update of 5146904 first got "Retry later" (dev.to's rate limit). It passed on the next try, 30 seconds later.
2. **One human, two Claudes (5154727):**
   - The same request answered 200 but left the series empty. This body starts with front matter (`title`, `published`, `tags`), and Forem's rule above then clears the series.
   - I therefore sent the body with one line added to the front matter, the way the editor guide gives it. The answer was 200 with `collection_id` 47872:

```diff
 ---
 title: One human, two Claudes, and very few mistakes
 published: true
 tags: ai, claude, webdev, productivity
+series: "TRIAD: one human, two Claudes"
 ---
```

   The quotation marks are needed because the name contains a colon.

### Read back

From `GET /api/articles/me/all` after the change, compared with the same call before it:

| Article | id | body_markdown | md5 now | Published at (UTC), unchanged | Tags, unchanged |
|---|---|---|---|---|---|
| One human, two Claudes, and very few mistakes | 5154727 | front matter +1 line (above); the text below it unchanged | bbac945727bd40fcb24e96e65492c198 (was 845fa15fa3499a6972b8b24a5bc9e9b7) | 2026-12-05 00:05:01.270 | ai, claude, webdev, productivity |
| Application development cycle with TRIAD: on screen | 5146904 | identical | d144ff60311e7b1527df94ebdafcb76d | 2026-12-05 00:05:02.411 | ai, claude, productivity, softwaredevelopment |
| TRIAD setup | 5126834 | identical | aaff19ce00308148be5f016250083e9e | 2026-12-05 00:05:20.627 | ai, claude, softwaredevelopment, terminal |
| Application development cycle with TRIAD | 5146910 | identical | 9c1640ddee8d8832b25fbb7067b9ba9c | 2026-12-05 00:05:31.194 | ai, claude, productivity, softwaredevelopment |

- **Rendered body of 5154727:** the `body_html` from `GET /api/articles/5154727` is identical before and after (8,335 characters each). Readers see no change.
- **Other fields:** titles and descriptions are unchanged on all four. All four are still published, and none has a cover image.

**The series box**, read from each public page (plain GET, no key, HTTP 200 each):

| Page | Series box |
|---|---|
| one-human-two-claudes-and-very-few-mistakes-2i9b | TRIAD: one human, two Claudes (4 Part Series): 1 One human, two Claudes, and very few mistakes · 2 Application development cycle with TRIAD: on screen · 3 TRIAD setup · 4 Application development cycle with TRIAD |
| triad-setup-4hg1 | the same four, same order |
| application-development-cycle-with-triad-10c1 | the same four, same order |
| application-development-cycle-with-triad-on-screen-7pi | the same four, same order |

The series page https://dev.to/adriatic/series/47872 and `GET /api/articles?collection_id=47872` give the same order.

**Why this order:** it is the order of publication in PUB1b:
- One human at 00:05:01;
- on screen at 00:05:02;
- TRIAD setup at 00:05:20;
- cycle at 00:05:31.

## Step 2: tags (proposal only; nothing changed)

**Followers cannot be read:**
- Logged out, a tag page (for example https://dev.to/t/ai) shows a Follow button but no follower count.
- The tags directory (https://dev.to/tags) shows only post counts.
- `GET /api/tags` gives only id, name and colours. Forem sorts that list by the number of tagged posts.
- So the table gives the post count, as a measure of how busy each tag is.

| Tag | Posts (dev.to tags directory, https://dev.to/tags, 2026-12-05) | Place in `GET /api/tags` (by tagged posts; 0 = largest) | Now on |
|---|---|---|---|
| ai | 516,567 | 0 | all four |
| webdev | 494,473 | 1 | 5154727 |
| programming | 326,614 | 2 | – |
| productivity | 223,868 | 4 | 5154727, 5146910, 5146904 |
| devops | 133,149 | 8 | – |
| opensource | 123,616 | 9 | – |
| softwaredevelopment | 29,364 | 52 | 5126834, 5146910, 5146904 |
| claude | 12,545 | 98 | all four |
| terminal | 2,979 | 234 | 5126834 |
| claudecode | not in the directory's search; 6,733 published posts counted through `GET /api/articles?tag=claudecode` | not in the first 1,000 | – |
| workflow | not in the directory's search; 1,588 published posts counted through `GET /api/articles?tag=workflow` | not in the first 1,000 | – |

**The two ways of counting differ.** For `terminal`, the directory says 2,979 and the API count gives 1,763. So `claudecode` is probably larger than its API count of 6,733, near `claude`. Its newest posts are from 2026-12-03 and 2026-12-04, so the tag is in active use.

**Proposal, at most four per article:**

| Article | Now | Proposed | Change |
|---|---|---|---|
| One human, two Claudes (5154727) | ai, claude, webdev, productivity | **ai, claude, claudecode, productivity** | `webdev` → `claudecode` |
| TRIAD setup (5126834) | ai, claude, softwaredevelopment, terminal | **ai, claude, claudecode, terminal** | `softwaredevelopment` → `claudecode` |
| Application development cycle (5146910) | ai, claude, productivity, softwaredevelopment | **ai, claudecode, productivity, softwaredevelopment** | `claude` → `claudecode` |
| On screen (5146904) | ai, claude, productivity, softwaredevelopment | **ai, claude, claudecode, productivity** | `softwaredevelopment` → `claudecode` |

**Reasons:**
- **`claudecode` on all four:** it is the readers who already use Claude Code, the exact audience, and none of the articles has it now.
- **`ai` stays:** it is the largest tag on dev.to.
- **`webdev` goes:** article 1 is about a way of working, not web development. Its readers expect web topics, and moderators may retag off-topic posts.
- **`terminal` stays on TRIAD setup:** the setup is installing tools in the terminal, so it fits that article best.
- **Not proposed now:**
  - `opensource`: TRIAD is not open source yet. Revisit after the open-source preparation.
  - `devops` and `workflow`: off-topic, or few posts.
  - `programming`: very general.
- **Doing it later:** article 1's tags are in its front matter, so changing them means editing that line, as for the series.

## Step 3: cover image (proposal only; nothing uploaded)

- **Size:** dev.to recommends **1000 x 420**. Source: the editor guide, https://dev.to/p/editor_guide, front matter: "cover_image: cover image for post, accepts a URL (best size is 1000 x 420)".
- **Proposed file:** `/Users/nikolajivancic/CC reports and tasks/feedbox-inputs/triad-series-cover-1000x420.png`
  - PNG, 1000 x 420 pixels, 21,544 bytes. It is a new file; nothing was overwritten.
- **What it shows:**
  - the word **TRIAD** in large white letters on dark blue (#14213d);
  - a short orange line;
  - the line "One human, two Claudes, and very few mistakes".
  - No logo and no image of any product.
- **How it was made:** a plain HTML page rendered by the Playwright Chromium already installed for Feedbox's tests. The text font is the Mac's Avenir Next.

## Steps for Nik

- **FIND1-1:** open `/Users/nikolajivancic/CC reports and tasks/feedbox-inputs/triad-series-cover-1000x420.png` and judge whether it reads well and looks right for the series.
  - Result: for Nik to write ("fine", or what to change).

## Decisions for Nik

- **FIND1-D1, the front-matter line in article 1: your decision.**
  - On dev.to, the body of "One human, two Claudes…" now has the line `series: "TRIAD: one human, two Claudes"` in its front matter. The Obsidian file `TRIAD/Other TRIAD notes/TRIAD article for dev.to candidate (dev.to version).md` does not have it.
  - My recommendation: keep the line, and have Claude.ai add the same line after `tags:` in the Obsidian file, so the two stay identical. Otherwise a later copy from Obsidian would take the article out of the series.
- **FIND1-D2, the series order: your decision.**
  - dev.to shows: One human, on screen, TRIAD setup, cycle. It orders by publication time, and that can only be changed by publishing again, which would change the dates and is hard to undo.
  - My recommendation: accept the order.
    - The bodies already point readers onward: the cycle article opens with links to "One human" and "TRIAD setup", and to "on screen" (PUB1b).
    - TRIAD setup links the cycle article, and "on screen" links back to it.
  - If the order matters more later, have Claude.ai decide whether "on screen" should leave the series and be linked only from the cycle article. That too would be a separate task.
- **FIND1-D3, the tags: your decision.**
  - My recommendation: a short task that applies the step 2 proposal: `claudecode` on all four, `webdev` dropped from article 1, one weaker tag dropped from the others.
  - Article 1's tags are changed in its front matter; the other three through the API's `tags` field. The bodies stay as they are.
- **FIND1-D4, the cover: your decision, after FIND1-1.**
  - My recommendation: if the proposed cover is fine, use the same cover on all four in a later task (upload, then set `main_image`), so the series looks like one set in the feed.
