# Map: version 0.3 (finding and managing shows)

## Destination

A spec for version 0.3 of the podcast app: find a podcast by name instead of pasting its feed address, see show artwork, keep as many shows as you like, and remove the ones you no longer want. Ready to build.

## Notes

- Solo engineer, personal Windows PC, Flutter in VS Code, Android first.
- Builds on 0.2 (last commit b44cc9c). Everything 0.1 and 0.2 do keeps working.
- Today: shows are added only by pasting a feed address; they live in `saved_feeds.json` (address + title); the list keeps 10 and silently drops the oldest; there is no way to remove one; no artwork is shown inside the app.
- Facts checked 2026-12-11:
  - `podcast_search` 0.7.16 (already used) can search Apple's podcast directory with no account or key, or Podcast Index with a key and secret.
  - A live Apple search for "radiolab" answered in about 0.5 s, with a feed address for every result and artwork in several sizes.
  - Apple documents a limit of roughly 20 searches per minute, subject to change.

## Decisions so far

- [Where search results come from](issues/01-search-source.md): Apple's podcast directory.
- [How searching works on screen](issues/02-search-screen.md): Add podcast screen behind a + button; one box for a name or feed address; searches on submit.
- [Adding a show from search](issues/03-adding-from-search.md): preview first, then an Add button; downloading also adds the show.
- [Storing shows](issues/04-storing-shows.md): shows table in the SQLite database (version 3), starting empty; no limit; A to Z.
- [Show artwork](issues/05-show-artwork.md): Home, search results and full player; kept on the phone with cached_network_image.
- [Removing a show](issues/06-removing-a-show.md): long-press, confirm; downloads deleted, positions kept.
- [Write the 0.3 spec](issues/07-write-the-v0.3-spec.md): written up in [spec.md](spec.md).

## Not yet specified

_Nothing left: the way is clear._

## Out of scope

- Later versions: user-configurable skip back / forward times (default 15 / 30; John wants this eventually), playback speed, sleep timer, queue / up next, auto-downloading new episodes, a Downloads screen, download notifications, browsing charts or categories, searching for single episodes, Android Auto.
