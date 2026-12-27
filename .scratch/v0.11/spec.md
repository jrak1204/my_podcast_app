# Spec: version 0.11 (ready for your phone)

## Goal

"Serious Podcasts": an APK that John installs on their own phone, and can update later without losing shows, positions or downloads. Builds on 0.10; the app itself works the same.

## Name and ID

- The name is "Serious Podcasts": under the icon and in the app switcher.
- The app ID is `io.github.jrak1204.serious_podcasts`. It must never change once the app is on the phone.
- Debug builds (`flutter run`, `pod`, tests) are a separate app: ID ending in `.dev`, named "Serious Dev". Testing can't touch the real app's data.
- The emulator's test data is copied to the new dev app. The old `com.example.podcast_app` is removed from the emulator once John agrees and the copy is checked.
- The version is 0.11.0, build 11. Each release raises the build number, because Android refuses to install an older one over a newer one.

## Icon

- Five bars getting shorter from left to right, making a play triangle; white on orange (#E4572E).
- An adaptive icon, so each phone gives it its own shape, with a one-colour version for themed icons.
- The playback notification gets the same bars as a small white icon. (It used the app icon, which Android shows as a blob.)

## Backup

- Android's own backup is on, for the Google account on the phone. It holds shows, positions, the queue, ignored episodes and settings.
- Left out: everything in the app's file folder (the episodes) and the download helper's own database.
- After restoring on another phone, downloads whose file isn't there are forgotten, so they show as not downloaded and auto-download gets the next ones again. This check runs at every start.

## Signing and the release file

- `scripts/make_key.sh`, run once by John, makes the signing key. John types the password; it isn't shown. The key goes in `E:/Dev/keys/`, outside the repo, next to a small file with the password that the build reads.
- John keeps a copy of that folder somewhere safe. Without the key, the app on the phone can never be updated, only replaced by an empty one.
- `scripts/release.sh` checks the code, runs the tests, builds, and puts `SeriousPodcasts-0.11.0.apk` in `build/release/`. Without the key it stops and says what to do. It never falls back to test signing.
- The APK is for 64-bit ARM phones, which is nearly every phone from recent years.

## Build slices

1. Name, ID, dev version, copying the emulator's data.
2. Icon and notification icon.
3. Backup rules, and forgetting downloads whose file is gone.
4. Signing and the two scripts.

## Definition of done

On the emulator:
1. The dev app has the emulator's shows, downloads, positions, queue and settings.
2. The name and icon show on the home screen; the notification shows the bars.
3. After a backup, clearing the app and restoring, shows, positions and settings are back, and no download is shown without its file.
4. A release build (signed with a throwaway key for the test) installs next to the dev app, adds a show, downloads, plays with the screen off, and opens a link.
5. A newer release installs over an older one and keeps its data.
6. `release.sh` without a key stops with a clear message.

By John: make the real key, then install on the phone.

## Out of scope (later versions)

The Play Store, updating by itself, moving emulator data to the phone, older 32-bit phones, a new colour scheme to match the icon.

## Found while building

- A release build strips images it thinks are unused, including the playback buttons that audio_service looks up by name. Without them the notification and lock screen controls don't work, only in release builds. `res/raw/keep.xml` keeps them. Check playback in a release build after changing the player or its package.
