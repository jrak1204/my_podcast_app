# Podcast app: 0.4 spec

**Goal:** listening settings. Choose your own skip back and forward times, listen faster or slower, and set a sleep timer.

**Builds on:** 0.3 (last commit 97003cf). Everything before it keeps working.

## Packages added
None.

## Saving settings
- New `settings` table in the existing SQLite database, added by raising the database version from 3 to 4 (shows, downloads and positions are kept).
- One row per setting: name (the key) and value, both text.
- Saved: skip back, skip forward, speed. The sleep timer is not saved.
- Settings are read once at startup, before the first screen. A missing or unreadable value means its default: 15 back, 30 forward, 1×. A settings problem never stops the app from starting.

## Settings screen
- Opened by a gear at the top of Home.
- Two rows, "Skip back" and "Skip forward", each showing the current time. Tapping one opens a list: 5, 10, 15, 20, 30, 45, 60 seconds, with the current one marked.
- A change applies straight away: the player's buttons (and the numbers inside them), the notification, and headset buttons.
- The mini bar shows here too.

## Playback speed
- A button on the full player shows the current speed ("1×") and opens a list: 0.8×, 1×, 1.2×, 1.5×, 1.75×, 2×, 2.5×, with the current one marked.
- One speed for everything. It applies straight away, to every episode after it, and after a restart.
- Voices keep their normal pitch.
- Times on screen stay in episode time, not adjusted for speed. Saved positions and the "finished" rule are unchanged.

## Sleep timer
- A moon button on the full player opens a list: 5, 15, 30, 45 or 60 minutes, plus "Turn off" while a timer runs.
- While it runs, the button shows the time left.
- When time is up, playback pauses and the position is saved, as with any pause. The timer is then off; pressing play carries on without one.
- It counts clock time, also while paused and while the phone is locked. If it runs out while paused, it just turns off.
- Picking another time restarts it. Switching episodes keeps it running.
- Closing the app turns it off.

## Changed from the ticket
- "End of episode" is left out. Playback already stops at the end of every episode, because there is no queue yet, so the option would do nothing. It belongs with "up next".

## Assumptions (not separate tickets)
- No sound fade when the timer ends.
- The full player must still fit on a small screen; the artwork shrinks to make room.

## Risks to check during the build
- The timer must fire with the screen off. Playback keeps the app running, but check it on the emulator.
- The speed must be set again whenever it might reset (new episode, after a stop), and Android's notification seek bar must move at the chosen speed.
- A saved position must be right at speeds other than 1×.

## Build slices
1. `settings` table (database version 4) with on-device tests; Settings screen with skip times.
2. Playback speed button, saved and applied everywhere.
3. Sleep timer, then run the definition of done.

## Definition of done
On the emulator:
1. After upgrading from 0.3, all shows, downloads and positions are still there, and skips are 15 / 30.
2. Set back to 10 and forward to 45: the player shows the new numbers, and its buttons and the notification's skip by them. Restart the app: still 10 / 45.
3. Set 1.5×: 20 seconds of clock time moves the episode about 30 seconds. Play another episode, then restart the app: still 1.5×.
4. At 1.5×, pause, restart and resume: it carries on where it stopped.
5. Set a 5 minute timer and turn the screen off: playback pauses after 5 minutes and the position is saved.
6. Change a running timer, then turn it off: playback carries on.
7. Regression: downloads, offline play, artwork, adding and removing shows, and the end-of-episode buttons still work.

## Out of scope (later versions)
Queue / up next (with "End of episode" for the sleep timer), a speed per show, skipping silence, volume boost, sound fade, auto-downloading new episodes, a Downloads screen, download notifications, Android Auto.
