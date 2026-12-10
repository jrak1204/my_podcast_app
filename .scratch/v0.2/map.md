# Map: version 0.2 (better listening)

## Destination

A spec for version 0.2 of the podcast app: playback keeps going when you leave the Episodes screen, lock the phone or switch apps, with play/pause on the lock screen and in the notification shade; and each episode remembers where you stopped, so tapping it again resumes there. Ready to build.

## Notes

- Solo engineer, personal Windows PC, Flutter in VS Code, Android first.
- Builds on 0.1 (downloads, offline playback; last commit 8781db8). Everything 0.1 does keeps working.
- Today the player belongs to the Episodes screen and stops when you leave it. 0.2 has to move it up to app level.
- Package facts gathered 2026-12-10: `just_audio_background` is the simple add-on to `just_audio` for background playback and media notifications; `audio_service` is the lower-level option it is built on, for custom needs (Android Auto, CarPlay, custom handlers). Check current versions on pub.dev at build time.

## Decisions so far

_None yet._

## Not yet specified

- [Background playback package](issues/01-background-playback-package.md)
- [Where the player lives](issues/02-where-the-player-lives.md)
- [Player controls](issues/03-player-controls.md)
- [Storing playback positions](issues/04-storing-positions.md)
- [Resume and finished rules](issues/05-resume-and-finished-rules.md)
- [Lock screen and notification](issues/06-lock-screen-and-notification.md)
- [Write the 0.2 spec](issues/07-write-the-v0.2-spec.md) (blocked by all of the above)

## Out of scope

- Later versions: auto-downloading new episodes, a Downloads screen, download notifications, directory search, managing several shows, playback speed, sleep timer, queue / up next, Android Auto.
