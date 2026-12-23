# Map: version 0.6 (auto-download)

## Destination

A spec for version 0.6 of the podcast app: each show keeps the next few episodes downloaded ahead of where you are, so you don't run out of things to play offline. Ready to build.

## Notes

- Solo engineer, personal Windows PC, Flutter in VS Code, Android first.
- Builds on 0.5 (last commit 199c08c, on GitHub). Everything before it keeps working.
- John chose this theme on 2026-12-22, in his words: "auto download a default of 5 episodes. The next 5 needed. when the user is about 5 episodes away from running out of material. this can be changed in setting. by podcast."
- Facts checked 2026-12-22:
  - Downloads go through `DownloadManager.start` (`lib/download_manager.dart`), which uses `background_downloader` 9.7.1. That package can hold a download until the phone is on Wi-Fi (`requiresWiFi` on the task), so no new package is needed for Wi-Fi only.
  - "Next" already has a meaning: `nextEpisode` in `lib/next_episode.dart` picks the next unplayed episode down the show's list as shown (John, 2026-12-13). Auto-download can use the same rule.
  - Played state comes from the `positions` table (`finished`).
  - Settings are key/value rows in the `settings` table (database version 4), behind `lib/settings_store.dart`. The `shows` table (feed_url, title, artwork_url, added_at) has no per-show settings yet.
  - A show's episode list comes from its feed, which loads when you open the show. Checking every show means loading every feed.
  - Checking while the app is closed would need a new package (for example `workmanager`). Everything else fits the packages we have.

## Decisions so far

_None yet. Open tickets: 01 to 06 in `issues/`._

## Not yet specified

- [01 Which episodes are "the next 5"](issues/01-which-episodes.md)
- [02 When the app checks](issues/02-when-the-app-checks.md)
- [03 Wi-Fi or mobile data](issues/03-wifi-or-mobile-data.md)
- [04 Where you change it per show](issues/04-setting-per-show.md)
- [05 Played downloads](issues/05-played-downloads.md)
- [06 When an auto-download fails](issues/06-when-it-fails.md)
- [07 Write the 0.6 spec](issues/07-write-the-v0.6-spec.md), blocked by 01 to 06

## Out of scope

- Later versions: a Downloads screen, download notifications, a storage limit, several queues or playlists, a speed per show, skipping silence, Android Auto, the stalled-length display after a "Couldn't play the next episode" error.
