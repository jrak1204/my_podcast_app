# Map: version 0.7 (the episode list)

## Destination

A spec for version 0.7 of the podcast app: a show's episode list says which season and episode each one is, and can be sorted and filtered. Ready to build.

## Notes

- Solo engineer, personal Windows PC, Flutter in VS Code, Android first.
- Builds on 0.6 (last commit 7eef8f9, on GitHub). Everything before it keeps working.
- John asked for this on 2026-12-22, in his words: "in the episode page I would like to see which seasons, episodes they belong to. so like: e1: she's alive e2: traveling creatures: live music from the series and we will want a way to sort and filter the episode list."
- Facts checked 2026-12-23:
  - The list is built in `lib/episodes_screen.dart`: one row per episode, in feed order (newest first for most feeds), with the title, a "23 min left" / "Played" line and the download button.
  - `podcast_search` 0.7.16 already reads `itunes:season` and `itunes:episode` into `Episode.season` and `Episode.episode`. No new package is needed.
  - What John's 6 shows carry:
    - Dolly Parton's America (John's example): marked "serial", 12 items, all season 1, 9 numbered; 3 trailers or bonus episodes.
    - The Other Latif: "serial", 8 items, season 1, 7 numbered; 1 trailer.
    - Radiolab: 685 items, 682 numbered, no seasons.
    - This is Love: 161 items, 152 numbered, no seasons.
    - Terrestrials: 79 items, 55 numbered, no seasons; 5 trailers or bonus episodes.
    - Podcasting 2.0: 213 items, no numbers in the feed (the number is only in the title, "Episode 279: ...").
  - "Play next episode" (0.4) goes down the list as shown (`nextEpisode` in `lib/next_episode.dart`). Auto-download (0.6) has its own order and isn't affected by the list.

## Decisions so far

_None yet._

## Not yet specified

- [How the numbers show](issues/01-how-the-numbers-show.md)
- [Sort orders](issues/02-sort-orders.md)
- [Filters](issues/03-filters.md)
- [Remembering the choice](issues/04-remembering-the-choice.md)
- [Play next episode and the sorted list](issues/05-play-next-and-the-sorted-list.md)
- [Write the 0.7 spec](issues/06-write-the-v0.7-spec.md) (blocked by 01–05)

## Out of scope

- Later versions: searching inside a show's list, a Downloads screen, a storage limit, checking while the app is closed, the stalled-length display after a "Couldn't play the next episode" error.
