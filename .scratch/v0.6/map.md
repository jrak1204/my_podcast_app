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

- [Which episodes](issues/01-which-episodes.md): the next 5 unplayed in release order, oldest first by default, changeable (John).
- [When the app checks](issues/02-when-the-app-checks.md): while the app is open.
- [Wi-Fi or mobile data](issues/03-wifi-or-mobile-data.md): Wi-Fi only, with a switch for mobile data.
- [Setting per show](issues/04-setting-per-show.md): an Auto-download section in Settings, every show starting at 5.
- [Played downloads](issues/05-played-downloads.md): a setting, on by default, deleting any played download (John).
- [When it fails](issues/06-when-it-fails.md): no pop-up, retried at the next check.
- [Write the 0.6 spec](issues/07-write-the-v0.6-spec.md): written up in [spec.md](spec.md).

## Not yet specified

_Nothing left: the way is clear._

## Out of scope

- Later versions: a Downloads screen, download notifications, a storage limit, several queues or playlists, a speed per show, skipping silence, Android Auto, the stalled-length display after a "Couldn't play the next episode" error.
