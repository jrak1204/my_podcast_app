# Trailer and Bonus labels on the episode list

Type: task
Status: open
Raised: 2026-12-23, after 0.7 (John: "can we add this as a future todo?")

## What

The 0.7 spec planned to put "Trailer:" and "Bonus:" in front of extras in a show's episode list, the way numbered episodes get "E1:". It was left out of 0.7.

## Why it's missing

The feeds already carry this. Dolly Parton's America's feed, checked 2026-12-23, has `<itunes:episodeType>` on every item: 9 full, 2 bonus, 1 trailer.

The app loses it while reading the feed. `podcast_search` 0.7.16 keeps `itunes:season` and `itunes:episode`, but its `Episode` class has no episode type. The library it reads feeds with, `rss_dart` 1.0.14, does read it (`RssItunesEpisodeType`).

So picking a different feed won't help. The fix belongs in how the app reads the feed.

## Possible fixes

1. Read the type ourselves. Parse the feed with `rss_dart` next to `podcast_search`, and match items by guid. That's a second parse of the same XML, which costs a little time but needs no new package.
2. Check whether a newer `podcast_search` exposes the type. If so, upgrade between versions, not in the middle of a build.
3. Read the feed entirely with `rss_dart` and drop `podcast_search` for feeds, keeping it for search only. This is a bigger change.

## Done when

- Trailers show "Trailer: Title" and bonus episodes show "Bonus: Title". If a bonus or trailer also has a number, follow the 0.7 spec.
- Shows without episode types look the same as now.
