# Task FIND1d: cover v2 on all four TRIAD articles (stopped at step 1; nothing changed)

Date: 2026-12-05 (Pacific), checked at 3:36 PM Pacific (23:36 UTC).

Decided by Nik on 2026-12-05 at 2:54 PM: FIND1c-D1 yes (use v2), FIND1c-D2 keep "TRIAD" at 150 px. Nik uploaded a file in dev.to's editor and gave this address: `https://dev-to-uploads.s3.us-east-2.amazonaws.com/uploads/articles/d2d9ermwpyuh2455ysqe.png`.

## In short

- **Stopped at step 1, as the task says.** The uploaded file is **not v2**. It is byte for byte the **first** cover, `triad-series-cover-1000x420.png`.
- **Nothing was changed on dev.to.** No update was sent; all four articles still show the first cover, with the same edit times as after FIND1b.
- Steps 2 to 4 were not done, so there is no new shared preview and no file `triad-series-cover-v2-as-shared-by-devto.png`.
- **Not changed:** nothing run against a hosted database; no repository change; the first cover file and the v2 files are unchanged.
- **The key:** not used. Every request in this task was a plain GET without the key, and the key does not appear in this report.

## Step 1: the address

| Check | Result |
|---|---|
| Characters of the address (as given in the task) | 91 characters, ASCII only; 0 outside printable ASCII. The look-alike letter and the line break from the PDF are not in it. |
| HTTP answer | 200, `Content-Type: image/png`, `Content-Length: 21544`, `Server: AmazonS3`, `Last-Modified: Sat, 05 Dec 2026 22:49:11 GMT` (2:49 PM Pacific), `ETag: "015c602f6123abf2c297cce7377004fe"` |
| Pixel size (`sips`) | 1000 x 420 |
| Against the local v2, `/Users/nikolajivancic/CC reports and tasks/feedbox-inputs/triad-series-cover-v2-1000x420.png` | **Different.** `cmp`: "differ: char 46". v2 has md5 `b5b13ad4d7a8a75e2e0cc886b342ab8a` and 20,036 bytes; the upload has md5 `015c602f6123abf2c297cce7377004fe` and 21,544 bytes. |
| Against the first cover, `/Users/nikolajivancic/CC reports and tasks/feedbox-inputs/triad-series-cover-1000x420.png` | **Identical** (`cmp` finds no difference; same md5 and size). |

So the address works and is a new upload (made at 2:49 PM), but the file uploaded was the first cover. The two files sit side by side in `feedbox-inputs`, with names that differ only by `-v2`.

## What was read to confirm nothing changed

Plain GET of `https://dev.to/api/articles/5154727`, `/5126834`, `/5146910` and `/5146904` (public, no key), after step 1:

| Article | Cover now | Last edited (UTC) |
|---|---|---|
| One human, two Claudes (5154727) | first cover (`…3ai10oy6v0psw7xyicqt.png`) | 2026-12-05 21:15:09, from FIND1b |
| TRIAD setup (5126834) | first cover | 21:14:39, from FIND1b |
| Application development cycle (5146910) | first cover | 21:14:56, from FIND1b |
| On screen (5146904) | first cover | 21:15:02, from FIND1b |

No article was edited after FIND1b.

## Steps for Nik

None. Nothing is left that only a person can judge.

## Decisions for Nik

- **FIND1d-D1, getting v2 onto dev.to: your decision.**
  - My recommendation: upload again in dev.to's editor, choosing **`triad-series-cover-v2-1000x420.png`** (20,036 bytes), not `triad-series-cover-1000x420.png`. Then give the new address in a task like this one; step 1 will confirm it is v2 before anything changes.
  - The unused upload `d2d9ermwpyuh2455ysqe.png` is harmless: nothing links to it, and the API has no way to delete it.
