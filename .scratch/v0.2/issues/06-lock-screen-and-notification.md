# Lock screen and notification

Type: grilling
Status: resolved

## Question

What do the lock screen and notification show, and what happens when you dismiss it?

## Options

1. **(Recommended)** Episode title, show name and the show's artwork (when the feed has one); buttons: skip back 15, play/pause, skip forward 30. While paused the notification can be swiped away, which stops playback (standard Android behaviour).
2. **Title and play/pause only, no artwork.** Slightly less to build.

## Notes

- Artwork needs network the first time; offline it falls back to no image.

## Answer

Option 1: title, show name, artwork when available; back 15, play/pause, forward 30; swipe away while paused stops playback. (Accepted by John, 2026-12-10.)

## Changed (2026-12-11)

Swiping the paused notification away only hides it; the episode stays loaded and paused in the app. That is how it behaves on the emulator, and John chose to keep it.
