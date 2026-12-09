# Changelog

All notable changes to Feedbox are recorded in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and Feedbox follows [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - Unreleased

The first version: a free, open-source feedback and roadmap board for one product.

### Added

- **The board.** A public board where people post ideas and upvote them. Tabs show the ideas by status (Open, Planned, Building, Shipped), and a search box finds them. Each idea has its own page with its comments.
- **Signing in.** Sign-in by an email link, with no password. A link works only once. Each person chooses a display name, which is never an email address.
- **Voting and posting.** One vote per person per idea, and a vote can be taken back. Each person may post at most 5 ideas, 30 comments and 100 votes an hour.
- **No lost text.** If no answer comes within 10 seconds, or the connection breaks, an idea, comment or message stays in its box and the page says so. Posting the same text again stores it once.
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
- **Documentation.** [docs/USER-GUIDE.md](docs/USER-GUIDE.md) explains how to use a board, for visitors, members and owners; [docs/INVARIANTS.md](docs/INVARIANTS.md) lists what Feedbox always keeps, each rule with its tests; [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) describes how the parts connect.
- **Tests.** Unit, database, end-to-end and concurrency tests, and tests of every set-up script, all run on each pull request.

[1.0.0]: https://github.com/adriatic/triad-feedbox/releases/tag/v1.0.0
