# Podcast app: 0.6 spec

**Goal:** auto-download. Each show keeps its next few unplayed episodes downloaded, so you don't run out of things to play offline.

**Builds on:** 0.5 (last commit 199c08c). Everything before it keeps working.

## Packages added
None. `background_downloader` (already used) can hold a download until the phone is on Wi-Fi.

## Saving the settings
- Two new columns on the `shows` table, added by raising the database version from 6 to 7:
  - how many episodes to keep downloaded: 0 (Off), 1, 3, 5 or 10. Every show starts at 5, including shows already added.
  - the order: Oldest first (the default) or Newest first.
- Two new rows in the `settings` table:
  - "Auto-download on mobile data": off by default.
  - "Delete played downloads": on by default.

## Which episodes are kept downloaded
- For a show set to N, the app keeps the first N unplayed episodes with audio downloaded, taking the show's episodes in release order: oldest to newest with "Oldest first", newest to oldest with "Newest first".
- "Unplayed" is the opposite of today's Played mark. An episode you've started but not finished counts as unplayed.
- Episodes already downloaded, however they were downloaded, count toward the N.
- When fewer than N of those episodes are downloaded, the app starts downloading the missing ones. As you finish episodes, the next ones move into the N, so the show stays topped up.
- Nothing is downloaded for a show set to Off. Nothing already downloaded is deleted because of this setting.

## When the app checks
Only while the app is open:
- every show, shortly after the app starts (after Home appears, so start-up isn't slower);
- a show, when you open its episode list;
- a show, when one of its episodes finishes playing;
- a show, when you change its number or order.
- Downloads already started carry on if you close the app, as today.
- Offline, a check does nothing, and the next check tries again.
- A check loads the show's feed, the same way opening the show does.

## Downloading
- Downloads the app starts by itself wait for Wi-Fi, unless "Auto-download on mobile data" is on. A waiting one shows as downloading.
- Downloads you start yourself are not affected, as today.
- If one fails: no message. The episode shows the retry icon, and the next check tries it again, at most once per check. Downloads you start yourself still show their message.

## Played downloads
- With "Delete played downloads" on, a download is deleted as soon as you finish its episode, whoever downloaded it. Then the show is checked, so the next episode can come in.
- An episode is never deleted while it is playing.
- With it off, played downloads stay until you delete them.

## The Settings screen
- New "Downloads" section with two switches: "Auto-download on mobile data" and "Delete played downloads".
- New "Auto-download" section listing every show you've added, with its artwork, title and setting, such as "5 episodes, oldest first" or "Off".
- Tap a show to choose its number (Off, 1, 3, 5, 10) and its order (Oldest first, Newest first).

## Changes elsewhere
- Removing a show removes its setting with it (it already removes its downloads).
- Adding a show starts it at 5, oldest first, and checks it.

## Changed after the tickets (John, 2026-12-22)
- The order is release order, oldest to newest by default, changeable in Settings. Where you last played doesn't affect it.
- Deleting played downloads is a setting, on by default, and applies to every download, not only the app's own.

## Assumptions (not separate tickets)
- The order is chosen per show, next to its number (my reading of "can be changed in the settings").
- "Play next episode" (0.4) keeps going down the list as shown. Only auto-download uses the new order.
- No storage limit. With the defaults, the first check downloads about 30 episodes (roughly 2 GB) across the 6 shows.

## Risks to check during the build
- Several shows checking at start-up must not start the same download twice.
- A deleted played download must not be downloaded again (it is played, so it isn't in the N).
- The Wi-Fi wait needs testing on the emulator by turning Wi-Fi off and on.

## Build slices
1. Database version 7 with the two show columns and two settings, with on-device tests; the Settings screen's "Downloads" and "Auto-download" sections, saving changes. Nothing downloads yet.
2. Choosing the episodes to keep (a small function with PC tests for both orders, played episodes and episodes with no audio), and the checks: at start, on opening a show, when an episode finishes, and when a setting changes. Wi-Fi only unless allowed, and quiet failures.
3. Deleting played downloads when "Delete played downloads" is on, then checking the show; then run the definition of done.

## Definition of done
On the emulator:
1. After upgrading from 0.5, all shows, downloads, positions, settings and the queue are still there, and every show shows "5 episodes, oldest first" in Settings.
2. With Wi-Fi on, opening the app downloads each show's 5 oldest unplayed episodes. Episodes already downloaded count, and nothing is downloaded twice.
3. Set a show to Newest first: its 5 newest unplayed episodes download. Set it to Off: nothing more downloads for it, and nothing is deleted.
4. With Wi-Fi off and mobile data on, auto-downloads wait, and start when Wi-Fi comes back. With "Auto-download on mobile data" on, they start on mobile data.
5. Finish an episode of a show set to 5 with "Delete played downloads" on: its download is deleted and the next episode starts downloading. With it off, the download stays.
6. A failing auto-download shows the retry icon and no message, and is tried again at the next check.
7. Add a new show: it starts at 5, oldest first, and its episodes download.
8. Regression: playing, the queue, offline play, the "Couldn't play the next episode" error, skip times, speed and the sleep timer still work.

## Out of scope (later versions)
Checking while the app is closed, a storage limit, a Downloads screen, download notifications, a speed per show, skipping silence, Android Auto, the episode length showing 0:00 after a "Couldn't play the next episode" error.
