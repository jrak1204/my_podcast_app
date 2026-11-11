# Podcast app: v0 spec

**Goal:** the smallest complete loop. Add a podcast by RSS feed address, see its episodes, tap one to stream it with play/pause.

**Platform:** Flutter in VS Code, Android first. Project at `E:\Dev\projects\podcast_app`.

## Packages
- `podcast_search` parses feeds.
- `just_audio` handles streaming.
- `path_provider` finds the cache folder for the saved-feeds file.

## Android manifest
- `INTERNET` permission.
- Cleartext traffic enabled (`android:usesCleartextTraffic="true"`) so plain `http` feeds and audio work.

## Screens
1. **Home:** address field with an Add button, plus the saved-feeds list (newest first). Tapping a saved feed opens Episodes.
2. **Episodes:** the show's episode list. Tapping an episode starts streaming. A mini player bar at the bottom shows the current episode title and a play/pause button. No full player screen.

## Saved feeds
- JSON file in the app cache folder. Deleted whenever temporary data is cleared; accepted for v0.
- Each entry holds the feed address and the show title.
- The file is read when the address input is used.
- Maximum 10 entries. Adding an 11th replaces the oldest.
- Re-adding an address already saved does not duplicate it; it moves to the top as newest.
- A missing or unreadable file means an empty list, with no on-screen notice.

## Errors and empty states (standard Flutter patterns)
- Bad or unparseable feed address: red error text under the field.
- No network or failed audio: brief SnackBar at the bottom.
- Feed with no episodes: "No episodes found" in place of the list.

## Test feeds
- Podcast Index test feed: https://feeds.podcastindex.org/pc20.xml
- This Is Love (thisislovepodcast.com). Exact feed address to be confirmed on first run. This Is Love: https://feeds.megaphone.fm/VMP8871377602

## Assumption
- Playback stops when you leave the Episodes screen, because the player bar lives there. Keeping audio going would edge toward background playback, which is deferred.

## Definition of done
On an Android device: add both test feeds, see their episodes, stream an episode with play/pause, close and reopen the app, and still see the saved feeds (unless cache was cleared).

## Out of scope (later versions 0.1, 0.2, ...)
Podcast directory search, offline downloads, remembering playback position, background playback, managing several subscribed shows. Which version gets which feature is decided later, each in its own `.scratch/v0.x/` folder.