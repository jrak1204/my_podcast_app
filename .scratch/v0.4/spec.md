# Podcast app: 0.4 spec

**Goal:** listening settings. Choose your own skip back and forward times, listen faster or slower, carry on with the next episode when one ends, and set a sleep timer.

**Builds on:** 0.3 (last commit e5c26a3). Everything before it keeps working.

## Packages added
None.

## Saving settings
- New `settings` table in the existing SQLite database, added by raising the database version from 3 to 4 (shows, downloads and positions are kept).
- One row per setting: name (the key) and value, both text.
- Saved: skip back, skip forward, speed, play next episode. The sleep timer is not saved.
- Settings are read once at startup, before the first screen. A missing or unreadable value means its default: 15 back, 30 forward, 1×, play next episode on. A settings problem never stops the app from starting.

## Settings screen
- Opened by a gear at the top of Home.
- Two rows, "Skip back" and "Skip forward", each showing the current time. Tapping one opens a list: 5, 10, 15, 20, 30, 45, 60 seconds, with the current one marked.
- A change applies straight away: the player's buttons (and the numbers inside them), the notification, and headset buttons.
- A switch, "Play next episode", on by default.
- The mini bar shows here too.

## Playback speed
- A button on the full player shows the current speed ("1×") and opens a list: 0.8×, 1×, 1.2×, 1.5×, 1.75×, 2×, 2.5×, with the current one marked.
- One speed for everything. It applies straight away, to every episode after it, and after a restart.
- Voices keep their normal pitch.
- Times on screen stay in episode time, not adjusted for speed. Saved positions and the "finished" rule are unchanged.

## Playing the next episode
- When an episode plays to its end, the next one in that show's list starts by itself: the row below it, in the order the Episodes screen shows. Most feeds list the newest first, so this moves to older episodes.
- It works with the screen off and from any screen. The mini bar, full player and notification change to the new episode.
- The episode that ended is marked "Played" first. Episodes already marked "Played", and episodes without audio, are passed over. A started one resumes where it stopped.
- Opened offline, the list is the show's downloads, so it moves to the next downloaded one. Today that list shows the most recently downloaded first, which can differ from the online list. Downloads will store the release date, so both lists run the same way.
- It stops at the end of the list, with the replay button, as today. If the next episode can't be played, a short message shows and the one that ended is loaded again, ready to play from the start.
- With the switch off, playback stops at the end of every episode, as in 0.3.

## Sleep timer
- A moon button on the full player opens a list: 5, 15, 30, 45 or 60 minutes, "End of episode", plus "Turn off" while a timer runs.
- While it runs, the button shows the time left, or that it stops at the end of the episode.
- When time is up, playback pauses and the position is saved, as with any pause. The timer is then off; pressing play carries on without one.
- "End of episode" stops after the episode that is playing, instead of starting the next one, and then turns itself off. If you switch to another episode first, it applies to that one.
- Minutes count clock time, also while paused and while the phone is locked. If they run out while paused, the timer just turns off.
- Picking another option replaces the running one. Switching episodes, by hand or by itself, keeps a timer running.
- Closing the app turns it off.

## Changed after the tickets (John, 2026-12-13)
- Playback continues with the next episode by default. "End of episode" in the sleep timer depends on this.

## Assumptions (not separate tickets)
- No sound fade when the timer ends.
- The full player must still fit on a small screen; the artwork shrinks to make room.

## Risks to check during the build
- Starting the next episode with the screen off: Android may refuse to restart background playback once the app has reported "stopped". The app must not report a stop between two episodes.
- The notification fix from 0.2 (play button after the end) must keep working when nothing follows.
- The timer must fire with the screen off. Playback keeps the app running, but check it on the emulator.
- The speed must be set again whenever it might reset (new episode, after a stop), and Android's notification seek bar must move at the chosen speed.
- A saved position must be right at speeds other than 1×.

## Build slices
1. `settings` table (database version 4) with on-device tests; Settings screen with skip times.
2. Playback speed button, saved and applied everywhere.
3. Play the next episode when one ends, with its switch in Settings; release date on downloads (one more database step), so the offline list has the same order.
4. Sleep timer, including "End of episode", then run the definition of done.

## Definition of done
On the emulator:
1. After upgrading from 0.3, all shows, downloads and positions are still there, and skips are 15 / 30.
2. Set back to 10 and forward to 45: the player shows the new numbers, and its buttons and the notification's skip by them. Restart the app: still 10 / 45.
3. Set 1.5×: 20 seconds of clock time moves the episode about 30 seconds. Play another episode, then restart the app: still 1.5×.
4. At 1.5×, pause, restart and resume: it carries on where it stopped.
5. Set a 5 minute timer and turn the screen off: playback pauses after 5 minutes and the position is saved.
6. Change a running timer, then turn it off: playback carries on.
7. Let an episode play to its real end with the screen off: the next one in the list starts, and the notification shows it. The first one says "Played".
8. Turn "Play next episode" off: playback stops at the end, and replay works.
9. With "End of episode" set, playback stops at the end and the next episode does not start.
10. Regression: downloads, offline play, artwork, adding and removing shows, and the end-of-episode buttons still work.

## Out of scope (later versions)
Up next queue (your own line-up of episodes), a speed per show, skipping silence, volume boost, sound fade, auto-downloading new episodes, a Downloads screen, download notifications, Android Auto.
