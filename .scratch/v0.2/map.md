# Map: version 0.2 (better listening)

## Destination

A spec for version 0.2 of the podcast app: playback keeps going when you leave the Episodes screen, lock the phone or switch apps, with play/pause on the lock screen and in the notification shade; and each episode remembers where you stopped, so tapping it again resumes there. Ready to build.

## Notes

- Solo engineer, personal Windows PC, Flutter in VS Code, Android first.
- Builds on 0.1 (downloads, offline playback; last commit 8781db8). Everything 0.1 does keeps working.
- Today the player belongs to the Episodes screen and stops when you leave it. 0.2 has to move it up to app level.
- Package facts gathered 2026-12-10: `just_audio_background` is the simple add-on to `just_audio` for background playback and media notifications; `audio_service` is the lower-level option it is built on, for custom needs (Android Auto, CarPlay, custom handlers). Check current versions on pub.dev at build time.

## Decisions so far

- [Background playback package](issues/01-background-playback-package.md): audio_service (changed from just_audio_background during slice 3, so the lock screen can show back 15 / forward 30).
- [Where the player lives](issues/02-where-the-player-lives.md): one app-wide player; mini bar on Home and Episodes.
- [Player controls](issues/03-player-controls.md): full player screen with seek bar, back 15, forward 30.
- [Storing playback positions](issues/04-storing-positions.md): positions table in the SQLite database (version 2).
- [Resume and finished rules](issues/05-resume-and-finished-rules.md): save every 10 s; resume on tap; last 30 s = finished; rows show time left or Played.
- [Lock screen and notification](issues/06-lock-screen-and-notification.md): title, show, artwork; back 15, play/pause, forward 30; swiping it away while paused only hides it.
- [Write the 0.2 spec](issues/07-write-the-v0.2-spec.md): written up in [spec.md](spec.md).

## Not yet specified

_Nothing left: the way is clear._

## Out of scope

- Later versions: user-configurable skip back / forward times (default 15 / 30; John wants this eventually), auto-downloading new episodes, a Downloads screen, download notifications, directory search, managing several shows, playback speed, sleep timer, queue / up next, Android Auto.
