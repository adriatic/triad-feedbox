# Task PUB1: publish the four TRIAD drafts on dev.to (stopped at the check)

Date: 2026-12-04 (Pacific). Check made at about 3:40 PM Pacific.

## In short

- **Nothing was published, and nothing on dev.to was changed.** The step 1 check found one item that must not go public: "TRIAD setup" (5126834), line 121, links to a **Claude.ai artifact**. So, as the task says, I stopped after step 1. Steps 2 to 4 were not run.
- At 3:46 PM Pacific, all four articles were still drafts (`published: false`), as `GET /api/articles/me/unpublished` confirmed.
- **Every body matches its Obsidian file byte for byte.** `cmp` found no difference for any of the four. The Obsidian files were not edited.
- Everything else in step 1 was clean:
  - no email address, key or token, Supabase project reference, private repository link, or folder path that names the Mac (the `/Users/…` paths say `yourname` or `(name)`);
  - every preview token points to one of the four drafts.
- **Two smaller points need your judgement** before a second run (decisions PUB1-D2 and PUB1-D3):
  - "TRIAD setup" links to the public home page https://claude.ai, which answers 403 to a script (a "Just a moment..." bot check), so I could not show it as 200;
  - the same line 121 also names a person, "Jura", as the first tester.
- The repository was not changed, and nothing was run against a hosted database.

## How the key was handled

As in DV2 and DV3:
- the key was read from the Keychain (service `devto-api-key`) inside a small script in the session scratchpad;
- it was passed to curl only as the `api-key` header through stdin (`curl -K -`), and unset at the end;
- it was never on a command line, in a URL, a file or a log.

Only read requests were made: `GET /api/articles/me/all` (pages 1 and 2) and `GET /api/articles/me/unpublished`. Preview tokens are shortened to 8 characters in this report.

## Step 1 results, per draft

Links were checked with a plain GET (no key, a browser user-agent, redirects followed). "Reaches" is the `data-article-id` of the page that came back.

### 5154727 "One human, two Claudes, and very few mistakes"

- **Source:** `TRIAD/Other TRIAD notes/TRIAD article for dev.to candidate (dev.to version).md`. **Identical** to the dev.to body (69 lines).
- **Header:** the body starts with dev.to front matter: `title`, **`published: false`** and `tags: ai, claude, webdev, productivity`. The Obsidian file has the same lines. See decision PUB1-D4.
- **Links:**

| Line | Link | Answer |
|---|---|---|
| 51, 69 | https://arxiv.org/abs/2602.11988 | 200, "[2602.11988] Evaluating AGENTS.md: …" |

- **Must-not-go-public search:** nothing found.
- **Links to other drafts:** none. Only "Application development cycle with TRIAD" links to this article.

### 5126834 "TRIAD setup"

- **Source:** `TRIAD/TRIAD setup.md`. **Identical** to the dev.to body (288 lines).
- **Links:**

| Line | Link | Answer |
|---|---|---|
| 5 | dev-to-uploads …/xeq8ilx3vcizyqf47gba.png (image) | 200 |
| 18, 117 | https://dev.to/adriatic/typical-cycle-1-2oek-temp-slug-8733573?preview=2092e74c… | 200, reaches article 5146910 "Application development cycle with TRIAD" |
| 22, 55 | https://code.claude.com/docs/en/setup | 200, "Advanced setup - Claude Code Docs" |
| 25 | https://code.claude.com/docs/en/desktop-linux | 200, "Claude Desktop on Linux (beta) - Claude Code Docs" |
| 44 | dev-to-uploads …/kkwztpcp8x4kb5eyrkuw.png (image) | 200 |
| 61, 175 | https://claude.ai/install.sh (in a `curl … \| bash` command) | 200 |
| 62 | https://code.claude.com/docs/en/troubleshoot-install | 200, "Troubleshoot installation and login - Claude Code Docs" |
| 73 | https://github.com/cli/cli#installation | 200, "GitHub - cli/cli …" |
| **121** | **https://claude.ai/artifact/4CkX… (a Claude.ai artifact)** | 200, "Claude Artifact". **Must not go public: STOP.** |
| 156 | https://claude.com/download | 200, "Download Claude" |
| 200 | `https://github.com/(GitHub name)/triad-hello` | a pattern for the reader, not a link; not checked |
| 228 | https://claude.ai | **403**, "Just a moment..." (the bot check that answers scripts; the page is the public Claude.ai home) |

- **Must-not-go-public search:**
  - **Found:** line 121, "This section was the separate guide "TRIAD setup on Windows with WSL 2" (https://claude.ai/artifact/4CkX…), written 2026-11-25 with Jura as its first tester; it is now kept here."
    - The artifact link is a Claude.ai link of the kind the task lists, and it points to your own artifact.
    - The same sentence names a private person, "Jura". This is not on the task's list, but I note it for your decision.
  - **Not a problem:** the folder paths are all for the reader (`/Users/yourname/Work/triad-feedbox` at lines 85-86, `/Users/(name)/…` at 132-133, `~/work/triad-hello` and `/mnt/c/Users/$WINUSER/…` in the Windows section). None names the Mac.
  - **Public Anthropic addresses** (code.claude.com/docs, claude.ai/install.sh, claude.com/download, claude.ai): I read the task's "Claude.ai or Claude Docs links" as private ones (chats, projects, artifacts, Claude Docs documents), so I did not stop for these. See decision PUB1-D3.
  - No email address, key, token, Supabase reference or private repository link.

### 5146910 "Application development cycle with TRIAD"

- **Source:** `TRIAD/Typical cycle 1 - the quick read (dev.to draft).md`. **Identical** to the dev.to body (47 lines).
- **Links** (all on line 1):

| Line | Link | Answer |
|---|---|---|
| 1 | https://dev.to/adriatic/one-human-two-claudes-and-very-few-mistakes-4g5-temp-slug-5720658?preview=54495f41… | 200, reaches article 5154727 |
| 1 | https://dev.to/adriatic/triad-setup-open-source-ol2-temp-slug-2493817?preview=02e2c3c9… | 200, reaches article 5126834 |
| 1 | https://dev.to/adriatic/typical-cycle-2-54mm-temp-slug-5147117?preview=345729a2… | 200, reaches article 5146904 |

- **Must-not-go-public search:** nothing found.

### 5146904 "Application development cycle with TRIAD: on screen"

- **Source:** `TRIAD/Typical cycle 2 - on screen (dev.to draft).md`. **Identical** to the dev.to body (83 lines).
- **Links:**

| Line | Link | Answer |
|---|---|---|
| 1 | https://dev.to/adriatic/typical-cycle-1-2oek-temp-slug-8733573?preview=2092e74c… | 200, reaches article 5146910 |
| 11, 21, 29, 39, 49, 57, 67 | seven dev-to-uploads images (5uvswmdq…, yx70tefs…, 8futsbda…, v4buxt7l…, szd7h26q…, 9r50sn91…, p6oe4bca….png) | 200 each |

- **Must-not-go-public search:** nothing found.

## Steps 2 to 4

**Not run**, because step 1 found an item that must not go public. So there are no final public addresses, no link changes and no step 4 results. All four articles are still drafts, unchanged.

## Steps for Nik

None are needed now. A second run of PUB1 can be given once the decisions below are made and Claude.ai has changed the Obsidian file. It also needs a Claude Code task that copies the change to dev.to, because the bodies must match again before publishing.

## Decisions for Nik

- **PUB1-D1, line 121 of "TRIAD setup" (the artifact link):** your decision. **My recommendation:** remove the parentheses with the artifact address. The sentence would then read: "This section was the separate guide "TRIAD setup on Windows with WSL 2", written 2026-11-25 with …; it is now kept here." Make the change in the Obsidian file first, then copy it to draft 5126834, then run PUB1 again.
- **PUB1-D2, the name "Jura" in the same sentence:** your decision. It names a private person in a public article. **My recommendation:** say "with a first tester" instead, unless Jura has agreed to be named.
- **PUB1-D3, public Anthropic addresses:** your decision. The task names "Claude.ai or Claude Docs links". "TRIAD setup" links to public Anthropic pages: code.claude.com/docs (setup, desktop-linux, troubleshoot-install), https://claude.ai/install.sh in the install command, https://claude.com/download, and the home page https://claude.ai. The home page answers 403 to a script, only because of its bot check. **My recommendation:** treat these as allowed. They are Anthropic's own public install and documentation pages, which the setup steps need. Treat a 403 from the claude.ai home page as "reachable by a browser", and check it once in Chrome if you want certainty.
- **PUB1-D4, `published: false` in the body of "One human, two Claudes…":** your decision. That body (and its Obsidian file) begins with dev.to front matter that says `published: false`. dev.to may let that line override the API's `published: true`, and setting it to `true` would make the body differ from the Obsidian file. **My recommendation:** in the next run, change that one line to `published: true` on dev.to, and report it as a change for Claude.ai to make in the Obsidian file, as with the link changes.
