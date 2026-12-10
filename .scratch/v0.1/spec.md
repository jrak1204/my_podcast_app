# Podcast app: 0.1 spec

**Goal:** download an episode, play it offline from the saved file, and delete downloads to free space.

**Builds on:** v0 (commit 9f727af). Everything v0 does keeps working.

## Packages added
- `background_downloader` does the downloading, including when the app is closed.
- `sqflite` holds the downloads database.
- `path` only if sqflite needs it to build the database path.

## Where things live
- Audio files: the app's private documents folder (permanent, no storage permission).
- Downloads record: a SQLite database in the app's databases folder.
- The v0 saved-feeds JSON file stays in the temporary folder, unchanged.

## Downloads record
One row per episode: episode ID, feed address, show title, episode title, audio address, file name, status (downloading, downloaded, failed), when downloaded.

## Episode identity
The feed guid plus the feed address. If a feed has no guid, use the audio address. At build time confirm podcast_search exposes guid; if not, use the audio address alone.

## Episode row (Episodes screen)
A button at the right end of each row:
- Not downloaded: download icon. Tap to start.
- Downloading: progress ring. Tap to cancel.
- Downloaded: checkmark. Tap, then confirm "Delete this download?" to remove the file and its record.
- Failed: retry icon. A bottom message says what happened and the partial file is deleted. No automatic retry.

## Playback
If an episode is downloaded, play the saved file. Otherwise stream it as in v0. The player bar is unchanged.

## Offline access
If the feed cannot load when a saved show is tapped, open the same Episodes screen listing that show's downloaded episodes, playable through the existing player bar. No separate Downloads screen.

## Background behaviour
Downloads continue when the app is in the background or closed.

## Assumptions (not separate tickets)
- No download notifications in 0.1; revisit if Android requires them for long downloads.
- A download interrupted because Android stopped the app is resumed by Android's job scheduler the next time the app opens, and finishes on its own (seen during the build, decided 2026-12-10). Only if Android has dropped the download entirely does it show as failed, with the retry button. "No automatic retry" still applies to real failures such as a lost network.
- Deleting the episode that is currently playing stops playback.

## Saved shows move to permanent storage (changed 2026-12-09)
The Home list of saved shows (`saved_feeds.json`) moves from the temporary folder to the documents folder, so Android clearing its cache no longer drops shows from Home and strands their downloads. An existing list in the temporary folder is copied over once. Built in slice 5 with the offline fallback.

~~Known limitation: the Home list stays in the temporary folder.~~ Replaced by the change above.

## Risks to check during the build
- background_downloader needs Kotlin 2.1.0 or newer in the Android build.
- Standard Android background tasks are capped at about 9 minutes.
- Swiping the app away from Recents can stop background transfers on some Android versions.

## Definition of done
On the emulator: add both test feeds, download an episode from each and watch the progress ring finish. Turn on Airplane mode and swipe the app away. Reopen, tap the show, and play the downloaded episode with no network. Delete a download and see it return to "not downloaded". Turn on Airplane mode mid-download and see the failed state, then confirm retry works afterwards.

## Out of scope (later versions)
Auto-downloading new episodes, a Downloads screen, download notifications, directory search, remembering playback position, background playback, managing several shows.