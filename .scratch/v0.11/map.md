# Map: version 0.11 (ready for your phone)

## Destination

A spec for version 0.11 of the podcast app: a named, properly signed release that John installs on their own Android phone and can update without losing anything. Ready to build.

## Notes

- Solo engineer, personal Windows PC, Flutter in VS Code, Android first.
- Builds on 0.10 (last commit cb5f184, on GitHub). Everything before it keeps working.
- John picked this on 2026-12-27: "Ready for your phone: a proper name, icon and app ID, then a signed release version you can install and use every day." The 0:00 length fix was not added.
- Facts checked 2026-12-27:
  - The app is called "podcast_app", its ID is `com.example.podcast_app`, it has the Flutter icon, and releases are signed with the debug key.
  - Android ties an app's data to its ID and signing key. A different ID is a different app; a different key can't update an installed app. So both have to be right before the first real install, and the key has to be kept safe.
  - The repo is public. `android/.gitignore` already leaves out `key.properties`, `*.jks` and `*.keystore`.
  - `keytool`, which makes signing keys, comes with Android Studio on this PC.
  - Android's own backup copies app data to the phone owner's Google account, but only up to 25 MB per app; above that nothing is backed up (developer.android.com). Downloaded episodes go far past that, so today nothing would be.
  - Android is starting to require verified developers for installed apps, in four countries since 2026-09-30 and more widely in 2027 according to news reports. Installing over a USB cable (adb) is reported as exempt.
  - A trial release build works (still signed with the debug key): 21 MB for current phones. It has not been run yet.
- Settled as defaults:
  - The development version gets its own ID (ending in `.dev`) and name, so it can sit next to the real one and testing never touches real data.
  - The phone starts empty; what's on the emulator is test data.
  - The signing password is typed by John, never by Claude, and never goes in the repo.

## Decisions so far

- [The name](issues/01-the-name.md): Serious Podcasts.
- [The app ID](issues/02-the-app-id.md): `io.github.jrak1204.serious_podcasts`.
- [The icon](issues/03-the-icon.md): a sound wave in the shape of a play triangle, white on orange.
- [Getting it on the phone](issues/04-getting-it-on-the-phone.md): John shares the APK to the phone with LocalShare; the build makes the file.
- [Backup](issues/05-backup.md): on, without the episodes.
- Written up in [spec.md](spec.md).

## Not yet specified

_Nothing left: the way is clear._

## Out of scope (later versions)

The Play Store, updating by itself, moving emulator data to the phone, export and import, a speed per show, skipping silence, chapters, new-episode alerts, the episode length showing 0:00 after a "Couldn't play the next episode" error, labels offline.
