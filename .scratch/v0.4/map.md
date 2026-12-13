# Map: version 0.4 (listening settings)

## Destination

A spec for version 0.4 of the podcast app: choose your own skip back and forward times, listen faster or slower, and set a sleep timer. Ready to build.

## Notes

- Solo engineer, personal Windows PC, Flutter in VS Code, Android first.
- Builds on 0.3 (last commit 97003cf). Everything before it keeps working.
- John asked for configurable skip times on 2026-12-10, defaulting to 15 back / 30 forward.
- Facts checked 2026-12-13:
  - Skip times already live in one file, `lib/playback_settings.dart`. The player, the notification and headset buttons all read them from there, but nothing saves a change yet.
  - The notification's skip buttons are plain double arrows without a number, so they stay right whatever the times are.
  - `just_audio` can change speed (`setSpeed`), and `lib/audio_handler.dart` already passes the speed to Android.
  - There is no settings screen. `shared_preferences` is not in the project.
  - None of this needs a new package.

## Decisions so far

_None yet._

## Open tickets

- [Where the controls go](issues/01-where-the-controls-go.md)
- [Saving settings](issues/02-saving-settings.md)
- [Choosing skip times](issues/03-choosing-skip-times.md)
- [Playback speed](issues/04-playback-speed.md)
- [Sleep timer](issues/05-sleep-timer.md)
- [Write the 0.4 spec](issues/06-write-the-v0.4-spec.md) (blocked by all of the above)

## Out of scope

- Later versions: queue / up next, auto-downloading new episodes, a Downloads screen, download notifications, skipping silence, volume boost, a speed per show, browsing charts or categories, searching for single episodes, Android Auto.
