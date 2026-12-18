# Podcast app: 0.5 spec

**Goal:** an up next queue. Line up episodes yourself, from any show, and they play one after another.

**Builds on:** 0.4 (last commit 8158a03). Everything before it keeps working.

## Packages added
None.

## Saving the queue
- New `queue` table in the existing SQLite database, added by raising the database version from 5 to 6.
- One row per queued episode, with everything needed to play it without loading its feed: episode ID (the key), feed address, show title, artwork address, episode title, guid, audio address, release date, and its place in the queue.
- It survives closing the app.

## Adding to the queue
- Long-press an episode on the Episodes screen (online or offline) for a menu: "Play next" puts it at the front of the queue, "Add to queue" at the end.
- A short message confirms it: "Playing next" or "Added to your queue".
- An episode already in the queue moves to the new place instead of appearing twice.
- The episode playing now has no queue options in the menu.
- An episode without audio can't be queued.
- Queuing an episode from a show you haven't added also adds the show, as downloading does.

## The Up next screen
- Opened by an "Up next" button on the full player, next to speed and the sleep timer, and by a queue icon at the top of Home. The Home icon shows how many episodes are queued.
- Lists the queued episodes in order, with show artwork, episode title, show title and "23 min left" / "Played" as elsewhere.
- Tap an episode: it plays now (and leaves the queue).
- Drag the handle at the right to reorder. Swipe an episode away to remove it.
- "Clear" removes them all, after asking.
- Empty: "Nothing up next. Long-press an episode to add it."
- The mini bar shows here too.

## Playing from the queue
- An episode leaves the queue when it starts playing, however it was started (from the queue, or by tapping it anywhere).
- When an episode plays to its end, what follows is, in order:
  1. Nothing, if the sleep timer is set to "End of episode". The queue is kept.
  2. The first episode in the queue.
  3. If the queue is empty and "Play next episode" is on: the next unplayed episode down the list you were last playing from, after the last episode you played from that list. The queue doesn't change this place.
  4. Otherwise nothing: playback stops with the replay button, as today.
- Queued episodes play even if marked "Played" (you picked them), from the start if played, otherwise where you stopped.
- The list you were playing from is remembered only while the app is open. After a restart, playback stops when the queue is empty.
- If a queued episode can't be played (for example offline and not downloaded), a short message names it, it stays in the queue, and the next queued one is tried. If none can be played, the episode that ended is loaded again, ready to replay, as in 0.4.
- As in 0.4, Android never sees a stop between two episodes, so this works with the screen off.

## Changes elsewhere
- Removing a show also removes its episodes from the queue.
- Deleting a download leaves the episode in the queue: it then streams.
- The notification keeps back, play/pause and forward.

## Assumptions (not separate tickets)
- One queue. No playlists.
- The full player's row of small buttons (speed, sleep timer, Up next) must fit on a small screen.

## Risks to check during the build
- Drag to reorder and swipe to remove in the same list must not get in each other's way.
- The same episode ID must be used for the queue, downloads and positions, so labels and downloads match.

## Build slices
1. `queue` table (database version 6) with on-device tests; "Play next" and "Add to queue" on long-press; the Up next screen listing the queue, with swipe to remove.
2. Playing from the queue: when an episode ends, leaving the queue when it starts, tapping on Up next, carrying on down the list afterwards, and moving past episodes that can't be played.
3. Reorder by dragging, "Clear", the Home icon with its count, removing a show's queued episodes; then run the definition of done.

## Definition of done
On the emulator:
1. After upgrading from 0.4, all shows, downloads, positions and settings are still there, and the queue is empty.
2. Queue three episodes from two shows, one with "Play next": the Up next screen shows them in the right order, and Home shows 3. Queue one of them again: it moves, no duplicate.
3. Play an episode to its end with the screen off: the first queued episode starts, leaves the queue, and the notification shows it.
4. When the queue is empty, playback carries on down the list you were playing from, at the episode after the one you left. With "Play next episode" off, it stops instead.
5. With "End of episode" set, playback stops at the end and the queue is unchanged.
6. Reorder by dragging, swipe one away, then restart the app: the queue is as you left it.
7. Offline, with a downloaded and a not-downloaded episode queued: the downloaded one plays; the other is skipped with a message and stays queued.
8. Remove a show: its episodes leave the queue. Delete a queued episode's download: it stays queued and streams.
9. Regression: downloads, offline play, skip times, speed, sleep timer and the end-of-episode buttons still work.

## Out of scope (later versions)
A skip-to-next button, several queues or playlists, auto-downloading new episodes, a Downloads screen, download notifications, a speed per show, skipping silence, Android Auto.
