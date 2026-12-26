# Map: version 0.9 (finding episodes)

## Destination

A spec for version 0.9 of the podcast app: search inside a show's episode list, and see which episodes are trailers and bonuses. Ready to build.

## Notes

- Solo engineer, personal Windows PC, Flutter in VS Code, Android first.
- Builds on 0.8 (last commit 42027d2, on GitHub). Everything before it keeps working.
- John picked this on 2026-12-26: "Finding episodes: search inside a show, plus the Trailer: and Bonus: labels." The 0:00 length fix was offered as an extra and not picked.
- Facts checked 2026-12-26:
  - Opening a show loads its whole feed, so search can run on the phone as John types, with no network calls. Offline, the list holds only downloaded episodes, so search covers only those.
  - The app doesn't show episode descriptions anywhere yet.
  - Episode types in real feeds: Serial has 12 trailers and 3 bonuses out of 70; Dolly Parton's America 1 and 2 out of 12; This Is Love marks all 161 as full; Podcasting 2.0 has no types.
  - `podcast_search` 0.7.16 is still the newest version and still drops the episode type. `rss_dart` 1.0.14, which it already uses, reads it. No new download is needed, but `rss_dart` has to be listed in pubspec.yaml to be used directly.
  - Feeds are loaded in four places (Home, Add podcast, Downloads screen, auto-download). They should share one function that also reads the types.
  - `Feed.loadFeed` doesn't hand back the feed's text, so the types need either a second fetch or fetching the text ourselves. To be settled in the spec; fetching once is preferred.
  - Offline lists are built from the `downloads` table, which has no episode type.
- Settled in the 0.7 spec: trailers and bonuses show "Trailer: Title" / "Bonus: Title", whether or not they have a number.

## Decisions so far

- [Where search opens](issues/01-where-search-opens.md): a magnifier icon in the show's top bar.
- [What search looks at](issues/02-what-search-looks-at.md): the title and its label.
- [Search and the filters](issues/03-search-and-the-filters.md): search ignores the filters and season; they come back afterwards.
- [What the labels change](issues/04-what-the-labels-change.md): labels only, nothing else changes.
- Written up in [spec.md](spec.md).

## Not yet specified

_Nothing left: the way is clear._

## Out of scope (later versions)

Searching across all shows, showing episode descriptions, a speed per show, skipping silence, checking while the app is closed, download notifications, the episode length showing 0:00 after a "Couldn't play the next episode" error.
