# Changelog

All notable changes to Feedbox are recorded in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and Feedbox follows [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- **Editing an idea.** An idea's author can correct its title and details while it is Open; a board's owners can edit any idea, at any time. The same limits apply as when posting (title 4 to 120 characters, details up to 4,000). After an edit, the idea's page shows "Edited" and the date, so the people who voted can see that the text changed. Votes, comments and the idea's stage stay as they are. Comments and changelog entries are not editable. The database keeps these rules (the new function `edit_idea`), not only the app; a new migration adds it.
- **Links in ideas and comments.** A web address that starts with `http://` or `https://`, in an idea's details or in a comment, is shown as a link that opens in a new tab. Other kinds of address, and any HTML in the text, stay plain text. Nothing stored changes.
- **Documentation.** The README says that Feedbox is developed with Feedbox, and links the board where its own ideas and roadmap are. It also links the TRIAD repository, with TRIAD's guides and templates.

## [1.0.0] - 2026-12-08

The first version: a free, open-source feedback and roadmap board for one product.

### Added

- **The board.** A public board where people post ideas and upvote them. Tabs show the ideas by status (Open, Planned, Building, Shipped), and a search box finds them. Each idea has its own page with its comments. Light or dark follows the device's setting, and the pages fit a phone.
- **Signing in.** Sign-in by an email link, with no password. A link works only once, and only after a button on the page it opens is pressed, so an email program that opens links by itself cannot use it up. Each person chooses a display name, which is never an email address.
- **Voting and posting.** One vote per person per idea, and a vote can be taken back. While a title is typed, similar ideas already on the board are shown, so a person can vote for one instead of posting a duplicate. Each person may post at most 5 ideas, 30 comments and 100 votes an hour.
- **No lost text.** If no answer comes within 10 seconds, or the connection breaks, an idea, comment or message stays in its box and the page says so. Posting the same text again stores it once. A vote with no answer within 10 seconds says so, and a vote clicked while the page is still loading counts.
- **Owners.** A board's owners can:
  - move an idea between Open, Planned, Building and Shipped;
  - merge a duplicate into the original, with nobody's vote counted twice, and undo the merge;
  - hide and unhide ideas and comments;
  - write the changelog, from the ideas that have shipped;
  - see new ideas, votes, comments and messages within about 5 seconds, without reloading.

  Everyone sees who is an owner. A person becomes an owner only through a reviewed SQL script, never from the app.
- **The changelog.** A public page of releases, each listing the ideas it shipped.
- **Contact the owner.** A signed-in person can write to the board's owners (at most 5 messages an hour). Only the owners read the messages, on their own page, and can mark them as read.
- **Privacy.** No analytics, no tracking and no cookies other than the sign-in session. A script removes a person and what they wrote on request.
- **Installing.** [INSTALL.md](INSTALL.md) guides an installation on your computer and then on Supabase and Vercel. Each set-up script has a read-only check that says PASS or FAIL in plain words, and refuses to run in the wrong project.
- **Documentation.** [docs/USER-GUIDE.md](docs/USER-GUIDE.md) explains how to use a board, for visitors, members and owners; [docs/INVARIANTS.md](docs/INVARIANTS.md) lists what Feedbox always keeps, each rule with its tests; [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) describes how the parts connect. [CONTRIBUTING.md](CONTRIBUTING.md) says how to help, and [SECURITY.md](SECURITY.md) how to report a security problem privately.
- **Tests.** Unit, database, end-to-end and concurrency tests, and tests of every set-up script, all run on each pull request.

[1.0.0]: https://github.com/adriatic/triad-feedbox/releases/tag/v1.0.0
