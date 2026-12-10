# Background playback package

Type: research
Status: resolved

## Question

Which package keeps audio playing in the background and puts controls on the lock screen and in the notification shade?

## Options

1. **(Recommended) `just_audio_background`.** A small add-on to the `just_audio` player we already use. A few lines of setup in `main()`, plus Android manifest entries (a media playback service and its permissions). Covers lock screen, notification and headset buttons. Its docs say to move to `audio_service` if needs grow (Android Auto, custom handlers).
2. **`audio_service`.** The lower-level package that option 1 is built on. More code (you write a handler class that drives the player), more control. Worth it only for Android Auto, CarPlay or unusual controls, none of which are in 0.2.

## Notes

- Android 13+ asks the user for notification permission; the media notification needs it to show.
- Risk to check in the first build slice: version compatibility with our `just_audio` 0.10.x, and the manifest changes.

## Answer

Option 1: `just_audio_background`. (Accepted by John, 2026-12-10.)

## Changed (2026-12-10)

Switched to option 2, `audio_service` (chosen by John during slice 3). `just_audio_background` always shows previous / play-pause / stop / next on the lock screen, with no way to show back 15 / forward 30. A small handler class (`lib/audio_handler.dart`) now tells Android which buttons to show. Skip times live in `lib/playback_settings.dart` so they can become a user setting later.
