# Map: version 0.1 (offline downloads)

## Destination

A spec for version 0.1 of the podcast app: download an episode, play it offline from the saved file, and delete downloads to free space. Ready to build.

## Notes

- Solo engineer, personal Windows PC, Flutter in VS Code, Android first.
- Everything lives on drive E: (project at E:\Dev\projects\podcast_app).
- Builds on v0 (committed as 9f727af). Each version has its own folder under .scratch/.

## Decisions so far

- [Downloads when the app is closed](issues/01-background-or-foreground-downloads.md): yes, background downloading.
- [Downloader package](issues/02-downloader-package.md): background_downloader.
- [Record of downloads](issues/03-record-of-downloads.md): SQLite database.
- [SQLite package](issues/04-sqlite-package.md): sqflite.
- [Offline access](issues/05-offline-access.md): fallback on the saved show; no Downloads screen.
- [Episode row controls](issues/06-episode-row-controls.md): state button at the right of each row.
- [Failure handling](issues/07-failure-handling.md): retry button and message; no auto-retry.
- [Where files live](issues/08-where-files-live.md): private documents folder.
- [Episode identity](issues/09-episode-identity.md): guid plus feed address.
- [Write the 0.1 spec](issues/10-write-the-v0.1-spec.md): written up in [spec.md](spec.md).

## Not yet specified

_Nothing left: the way is clear._

## Out of scope

- Later versions: auto-downloading new episodes, a Downloads screen, download notifications, directory search, remembering playback position, background playback, managing several shows.