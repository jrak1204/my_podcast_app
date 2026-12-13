# Map: version 0.4 (listening settings)

## Destination

A spec for version 0.4 of the podcast app: choose your own skip back and forward times, listen faster or slower, carry on with the next episode, and set a sleep timer. Ready to build.

## Notes

- Solo engineer, personal Windows PC, Flutter in VS Code, Android first.
- Builds on 0.3 (last commit e5c26a3). Everything before it keeps working.
- John asked for configurable skip times on 2026-12-10, defaulting to 15 back / 30 forward.
- Facts checked 2026-12-13:
  - Skip times already live in one file, `lib/playback_settings.dart`. The player, the notification and headset buttons all read them from there, but nothing saves a change yet.
  - The notification's skip buttons are plain double arrows without a number, so they stay right whatever the times are.
  - `just_audio` can change speed (`setSpeed`), and `lib/audio_handler.dart` already passes the speed to Android.
  - There is no settings screen. `shared_preferences` is not in the project.
  - None of this needs a new package.

## Decisions so far

- [Where the controls go](issues/01-where-the-controls-go.md): speed and sleep timer on the full player; skip times on a Settings screen behind a gear on Home.
- [Saving settings](issues/02-saving-settings.md): settings table in the SQLite database (version 4).
- [Choosing skip times](issues/03-choosing-skip-times.md): a list from 5 to 60 seconds, separately for back and forward.
- [Playback speed](issues/04-playback-speed.md): one remembered speed for everything, 0.8× to 2.5×.
- [Sleep timer](issues/05-sleep-timer.md): 5 to 60 minutes or "End of episode", then stop.
- [Playing the next episode](issues/07-playing-the-next-episode.md): on by default; goes to the next one down the list, as shown.
- [Write the 0.4 spec](issues/06-write-the-v0.4-spec.md): written up in [spec.md](spec.md).

## Not yet specified

_Nothing left: the way is clear._

## Out of scope

- Later versions: queue / up next, auto-downloading new episodes, a Downloads screen, download notifications, skipping silence, volume boost, a speed per show, browsing charts or categories, searching for single episodes, Android Auto.
