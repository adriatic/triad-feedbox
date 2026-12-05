# Task FIND1c: a second TRIAD cover whose text stays whole when shared (proposal only)

Date: 2026-12-05 (Pacific). Nothing on dev.to was changed. Nothing ran against a hosted database, and the repository was not changed. No request sent the dev.to key: every check here was a plain GET. The key was read from the Keychain only to confirm it does not appear in this report.

Decided by Nik on 2026-12-05 at 1:33 PM (FIND1b-D1): make a second cover. At 1:31 PM he had judged the page cover fine and the shared crop too tight.

## In short

- **New cover:** `/Users/nikolajivancic/CC reports and tasks/feedbox-inputs/triad-series-cover-v2-1000x420.png`, PNG, 1000 x 420.
  - Same design as the first cover. Only the bottom line is smaller: 32 px instead of 38 px, still on one line.
  - All text and the orange line sit inside the part that survives dev.to's shared crop, with **48 px (left) and 47 px (right)** to spare.
- **How it looks shared:** `/Users/nikolajivancic/CC reports and tasks/feedbox-inputs/triad-series-cover-v2-as-shared-1200x627.png`, PNG, 1200 x 627. It is made with the same crop dev.to applies: scale to cover 1200 x 627, then cut the sides equally.
- **Every letter is whole in both files.** I checked by eye and by measuring where the drawn pixels end.
- **gravity=auto can crop off-centre.**
  - Source: Cloudflare's image documentation; dev.to's image addresses use Cloudflare's resizing format.
  - The margin in v2 covers a shift of up to **47 px** to either side, out of the 196 px that are cut in all. A larger shift would cut the line again.
  - For the first cover, dev.to's crop was centred: 98 px cut on the left, 99 px on the right.
- **The first cover is unchanged:** `triad-series-cover-1000x420.png` still has md5 `015c602f6123abf2c297cce7377004fe`.

## Step 1: the second cover

**File:** `/Users/nikolajivancic/CC reports and tasks/feedbox-inputs/triad-series-cover-v2-1000x420.png`
- PNG, 1000 x 420 pixels, 20,036 bytes. It is a new file; nothing was overwritten.

**The design, as in the first cover:**
- background #14213d;
- "TRIAD" in white, Avenir Next bold, 150 px, the same letter spacing;
- the orange line #fca311, 120 x 6 px;
- "One human, two Claudes, and very few mistakes" in Avenir Next medium, #e5e5e5.

**What changed:**
- **The bottom line is 32 px instead of 38 px** and still fits on one line. At 33 px the line spans columns 135-865, which leaves only 37 px on the left and 35 px on the right, so 32 px is the largest that keeps 40. At 32 px it is still easy to read: in the shared preview it shows at about 48 px (the picture is enlarged 1.49 times).
- **"TRIAD" stays at 150 px.** It was never the problem: the bottom line was the widest element in both covers. To check that the design was rebuilt exactly, I rendered it again at 38 px, and its drawn edges matched the first cover's (columns 79 and 920).

**The part that survives the shared crop:**
- dev.to's preview is `width=1200,height=627,fit=cover`. The 1000 x 420 cover is scaled by 627 / 420 = 1.4929 to 1493 x 627.
- 1200 of those 1493 pixels are kept, which is 803.8 pixels of the original.
- So 98.1 pixels are cut on each side when the crop is centred. The original's **columns 98 to 900** remain.
- Top and bottom are never cut, because the height fits exactly.

**Where the drawn content ends** (first and last columns that differ from the background, measured on the PNG):

| | Left edge | Right edge | Margin inside the kept part (98-900) |
|---|---|---|---|
| First cover (38 px line) | column 79 | column 920 | **-19 / -20**: 19 px left and 20 px right fall outside, so letters were cut |
| v2 (32 px line) | column 146 | column 853 | **48 px left, 47 px right** (at least 40 each, as asked) |

Top and bottom of the drawn content in v2: rows 96 to 334 of 420.

## Step 2: how it looks shared

**File:** `/Users/nikolajivancic/CC reports and tasks/feedbox-inputs/triad-series-cover-v2-as-shared-1200x627.png`
- PNG, 1200 x 627 pixels.
- Made the way dev.to's image service does it: scaled by 1.4929 to 1492.9 x 627, then 146.4 pixels cut from each side (98.1 pixels of the original).
- **Each side keeps 71 pixels of empty background** between the edge and the nearest letter (drawn content from column 71 to 1128 of 1200). That is 47.6 pixels in the original's scale.

**By eye:** I opened both files. Every letter of "TRIAD" and of "One human, two Claudes, and very few mistakes" is whole, with clear space on both sides, in the cover and in the shared version.

**What dev.to's service actually returns:**
- It does not enlarge the image. For the first cover, the 1200 x 627 address returned an 803 x 420 image (same proportion), which the sharing site then scales up.
- The crop is the same.

## Step 3: gravity=auto

**Which service:** dev.to's cover and preview addresses have the form `https://media2.dev.to/dynamic/image/width=…,height=…,fit=cover,gravity=auto,format=auto/<image address>`.
- That is Cloudflare's image-resizing URL format.
- Forem's source builds it in `Images::Optimizer.cloudflare` (https://github.com/forem/forem, `app/services/images/optimizer.rb:45-64`, which sets `gravity: "auto"`).
- The answer header shows `server: BunnyCDN-LA1-907`, a cache in front of the service.

**What the documentation says:** Cloudflare Images, "Features", parameter `gravity` (https://developers.cloudflare.com/images/optimization/features/, last updated Nov 25, 2026):

> auto: Automatically sets the focal point by using a saliency algorithm to detect the most visually interesting pixels.

So **yes, gravity=auto can crop off-centre**: the kept part moves toward what the algorithm finds most interesting. The documentation does not say how far it can move, or how it treats text.

**The margin v2 leaves for that:**
- In all, 196 pixels of the original are cut (1000 - 803.8). With v2's content in columns 146-853, any kept part of 803.8 pixels starting between column 51 and column 146 shows everything.
- **So the crop may move up to 47 px to the left or 48 px to the right of centre** without cutting a letter. A move larger than that would cut the line again, at most to the size of the first cover's cut.
- The design is symmetric, so the algorithm has no reason to prefer one side.

**What was measured for the first cover:**
- I compared dev.to's 803 x 420 preview of the first cover with the original, column by column.
- The best match is a crop starting at column 98: **98 px cut on the left and 99 on the right**, so centred.
- v2 has the same layout, so the same centred crop is to be expected. That can be confirmed only once v2 is uploaded (decision FIND1c-D1).

## Steps for Nik

- **FIND1c-1:** open `/Users/nikolajivancic/CC reports and tasks/feedbox-inputs/triad-series-cover-v2-1000x420.png` (the cover as it would show on the article page). Judge whether the smaller bottom line still reads well and looks right.
  - Result: for Nik to write.
- **FIND1c-2:** open `/Users/nikolajivancic/CC reports and tasks/feedbox-inputs/triad-series-cover-v2-as-shared-1200x627.png` (the same cover as a shared link would show it). Judge whether it looks right.
  - Result: for Nik to write.

## Decisions for Nik

- **FIND1c-D1, using v2 on dev.to: your decision, after FIND1c-1 and FIND1c-2.**
  - My recommendation: if both look right, upload v2 once in dev.to's editor, as for the first cover, and give the address in a task like FIND1b.
  - That task swaps the cover on all four articles: `main_image` on three, the `cover_image:` line in One human's front matter.
  - It also fetches dev.to's real 1200 x 627 preview of v2 and checks that it is centred and every letter is whole.
- **FIND1c-D2, the size of "TRIAD": your decision.**
  - v2 keeps it at 150 px, as in the first cover. It could be made somewhat larger and still fit inside the kept part.
  - My recommendation: keep 150 px, so the page cover looks the same as the one you judged fine at 1:31 PM.
