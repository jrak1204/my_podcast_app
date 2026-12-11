# Podcast app: 0.2 spec

**Goal:** better listening. Playback keeps going when you leave the Episodes screen, lock the phone or switch apps, with controls on the lock screen and in the notification shade. Each episode remembers where you stopped.

**Builds on:** 0.1 (last commit 8781db8). Everything 0.1 does keeps working. The v0 rule "playback stops when leaving Episodes" is replaced.

## Packages added
- `audio_service` 0.18.19 links the existing `just_audio` player to Android's media system (notification, lock screen, headset buttons) through a small handler class. (Changed from `just_audio_background` during slice 3: that package cannot show skip buttons on the lock screen.)
- Skip times (15 back / 30 forward) live in one place so a later version can make them a user setting.

## Android setup
- Manifest entries the package needs: the media playback service, its receiver, and the foreground-service and wake-lock permissions (copy them from the package's current README at build time).
- Android 13+ shows a notification-permission prompt; the media notification needs it.

## The player
- One app-wide player service (a shared instance, like `DownloadManager`) owns the audio. Screens no longer create or dispose the player.
- It plays the saved file when the episode is downloaded, otherwise streams it (same rule as 0.1).
- Deleting the download of the playing episode still stops playback.

## Mini player bar
- Shown at the bottom of Home and Episodes whenever an episode is loaded.
- Episode title, play/pause, and a thin progress line along its top edge.
- Tapping it (anywhere but play/pause) opens the full player screen.

## Full player screen
- Episode title and show name.
- Seek bar with elapsed time on the left and remaining time on the right.
- Buttons: back 15 seconds, play/pause, forward 30 seconds.
- Back arrow returns to the previous screen; playback continues.

## Lock screen and notification
- Episode title, show name, and the show's artwork when the feed has one (none offline if it was never loaded).
- Buttons: back 15, play/pause, forward 30.
- While paused, swiping the notification away hides it. The episode stays loaded and paused in the app, so you can carry on from there. (Changed 2026-12-11; was "stops playback".)

## Playback positions
- New `positions` table in the existing SQLite database, added by raising the database version from 1 to 2 (existing downloads are kept).
- One row per episode, keyed by the same episode ID as downloads: position (ms), episode length (ms), finished (yes/no), updated-at.
- Kept for streamed episodes as well as downloaded ones.

## Resume and finished rules
- The position is saved every 10 seconds while playing, and on pause, skip, seek, stop and switching episodes.
- Tapping an episode resumes from its saved position.
- An episode counts as **finished** when it plays to the end or is stopped within its last 30 seconds. Tapping a finished episode starts it from the beginning (and clears "finished" once it passes 30 seconds in).
- Episode rows get a small second line: "23 min left" when started, "Played" when finished, nothing when new. The offline list (0.1 fallback) shows the same.

## Assumptions (not separate tickets)
- No playback speed, sleep timer, queue or Android Auto in 0.2.
- Only one episode is loaded at a time; playing another replaces it (saving the first one's position).
- If the app is killed mid-episode, at most the last 10 seconds of position are lost.

## Risks to check during the build
- Manifest setup for the media service (done in slice 1).
- The handler must be told what is playing (title, show, artwork, length) each time an episode loads.
- One app-wide `AudioPlayer`, owned by the player service and wrapped by the handler.

## Build slices
1. Add the background playback package and the manifest entries; confirm the build runs and current playback shows a notification.
2. Move the player to an app-wide service; mini bar on Home and Episodes; audio keeps going across screens and with the screen locked.
3. Full player screen (seek bar, back 15, forward 30); lock screen skip buttons, show name and artwork.
4. Positions table (database version 2) with on-device tests; save and resume; finished rule.
5. Row second line ("N min left" / "Played"), then run the definition of done.

## Definition of done
On the emulator:
1. Play an episode, go back to Home, open the other show: audio keeps playing and the mini bar shows on both screens.
2. Lock the screen: the lock screen shows title, show name and artwork; back 15, pause and forward 30 work from there.
3. Open the full player and drag the seek bar to the middle; times update.
4. Pause partway, swipe the app away, reopen: the row says "N min left"; tapping it resumes within 10 seconds of where it stopped.
5. Seek to the last 20 seconds and let it end: the row says "Played"; tapping it starts from 0:00.
6. With Airplane mode on, a downloaded episode also resumes from its saved position.
7. Regression: the 0.1 definition of done still passes (download, offline play, delete, failure and retry).

## Out of scope (later versions)
User-configurable skip times, auto-downloading new episodes, a Downloads screen, download notifications, directory search, managing several shows, playback speed, sleep timer, queue / up next, Android Auto.
