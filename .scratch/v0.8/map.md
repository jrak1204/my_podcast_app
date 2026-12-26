# Map: version 0.8 (the Downloads screen)

## Destination

A spec for version 0.8 of the podcast app: one screen that lists every download, shows how much space they take, and lets John delete them, with an optional storage limit. Ready to build.

## Notes

- Solo engineer, personal Windows PC, Flutter in VS Code, Android first.
- Builds on 0.7 (last commit 7747710, on GitHub). Everything before it keeps working.
- John picked this on 2026-12-26 from the "later" list: "Downloads screen: see and delete all your downloads in one place, with an optional storage limit."
- Facts checked 2026-12-26:
  - Today a download can only be seen and deleted from its show's episode list, one at a time. Removing a show deletes all of its downloads.
  - The `downloads` table records the show, episode, file name, status, when it was downloaded and when it was published. It does not record the file size or whether John or auto-download started it. Sizes can be read from the files themselves, so no database change is needed for them.
  - On the emulator: 51 downloads across 6 shows take 2.5 GB (Podcasting 2.0 has 18 of them).
  - Auto-download (0.6) keeps each show's next 5 unplayed episodes downloaded, and checks at start-up and when a show is opened. If John deletes one of those 5 before playing it, the next check downloads it again (`episodesToKeep` in `lib/auto_download.dart`). See ticket 05.
  - "Delete played downloads" (0.6, on by default) already deletes a download when its episode finishes.

## Decisions so far

- [Where the screen opens from](issues/01-where-the-screen-opens-from.md): a download icon on the Home top bar, next to the queue.
- [What the screen shows](issues/02-what-the-screen-shows.md): grouped by show, with sizes and a total at the top.
- [How to delete](issues/03-how-to-delete.md): swipe with Undo, plus "Delete played" and "Delete all" for each show.
- [The storage limit](issues/04-the-storage-limit.md): off by default; past it auto-download pauses and nothing is deleted.
- [Deleting an episode auto-download wants](issues/05-deleting-an-episode-auto-download-wants.md): it comes back as today, plus a way to ignore an episode (John). What "ignore" protects against is still open.
- [Downloads in progress and failed](issues/06-downloads-in-progress-and-failed.md): a section at the top with progress, Cancel and Retry.
- Written up in [spec.md](spec.md).

## Not yet specified

- What an ignored episode is protected from (ticket 05): waiting on John.

## Out of scope (later versions)

Trailer and Bonus labels (.scratch/later/issues/01), searching inside a show's list, a speed per show, skipping silence, checking while the app is closed, download notifications, the episode length showing 0:00 after a "Couldn't play the next episode" error.
