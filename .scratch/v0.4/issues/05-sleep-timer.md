# Sleep timer

Type: grilling
Status: resolved

## Question

What can you pick, and what happens when the time is up?

## Options

1. **(Recommended) 5, 15, 30, 45 or 60 minutes, or "End of episode". Playback pauses when it's up.** A moon button on the player opens the list and shows the time left. Your position is saved, so you carry on where it paused.
2. **Same, and the sound fades out over the last 10 seconds.** Gentler, but more to build and test. It can be added later.

## Notes

- You can turn the timer off or pick another time while it runs.
- It counts clock time, also while paused. "End of episode" follows the episode that is loaded; playing another episode turns it off.
- It is not remembered: closing the app turns it off.

## Answer

Option 1: 5 to 60 minutes; pauses when time is up. (Accepted by John, 2026-12-13.)

While writing the spec, "End of episode" was left out: without a queue, playback already stops at the end of every episode. It moves to the version that adds "up next".

## Changed (2026-12-13)

"End of episode" is back in. John wants playback to continue with the next episode by default, so the option has a purpose: see [Playing the next episode](07-playing-the-next-episode.md).
