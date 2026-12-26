# Spec: version 0.8 (the Downloads screen)

## Goal

One screen lists every download, shows how much room they take, and lets John delete them. An optional storage limit pauses auto-download when it's reached. Builds on 0.7; everything before keeps working.

## Opening it

- A download icon in the Home screen's top bar, between the queue icon and the gear, opens the Downloads screen.

## The list

- At the top, a total: "51 episodes, 2.5 GB".
- Then each show that has downloads, in the same alphabetical order as Home. Each show is a heading with its own count and size ("Radiolab, 10 episodes, 480 MB").
- Under each heading, that show's downloads in the show's own sort (0.7). Each row shows the label and title ("E3: Title"), the file size, and "Played", "23 min left" or nothing.
- Tapping a row plays it, the same as tapping it in the show's list (Play next episode follows that show's sort).
- Sizes are read from the files on the phone. No database change is needed for them.
- With no downloads, the screen says "No downloads" and explains that episodes can be downloaded from a show's list.

## Deleting

- Swipe a row sideways to delete that download. A bar at the bottom says "Deleted E3: Title" with Undo for a few seconds. Undo keeps the file; it is only removed once the bar goes away.
- "Delete played" at the top deletes every played download, after asking: "Delete 12 played downloads (640 MB)?". It's hidden when there are none.
- Each show heading has a "Delete all" button that asks first: "Delete all 10 Radiolab downloads (480 MB)?".
- Deleting a download never touches the episode's played state or where John stopped. It can be downloaded again from the show.
- A download that's playing when deleted stops the player first (same as 0.6's "Delete played downloads").
- Auto-download works as today: if a deleted episode is one of a show's next unplayed episodes, it downloads again at the next check, unless it's ignored (below).

## Ignoring an episode

- In a show's episode list, and on the Downloads screen, long-pressing a row offers "Ignore" (and "Stop ignoring" once it is). An ignored row shows "Ignored" under its title.
- Ignoring an episode deletes its download, if it has one (John, 2026-12-26). It asks first only if the episode is unplayed and downloaded: "Ignore E3: Title? Its download will be deleted."
- Auto-download skips ignored episodes and fetches the next one instead.
- John can still download an ignored episode by hand from the show's list. It stays ignored, so auto-download still won't fetch it.
- Stored in a new `ignored_episodes` table (database version 9: `episode_id` TEXT primary key, `feed_url` TEXT). Removing a show removes its rows.

## Unfinished downloads

- When something is downloading or has failed, a section "In progress" sits above the shows.
  - A downloading row shows its progress and a Cancel button.
  - A failed row shows "Failed" and a Retry button. This includes quiet auto-download failures (0.6).
- The section isn't there when nothing is unfinished. These rows don't count in the totals.

## Storage limit

- New setting under Downloads in Settings: "Storage limit": Off (default), 1 GB, 2 GB, 5 GB, 10 GB. Saved in the `settings` table.
- When downloads add up to more than the limit:
  - Auto-download starts nothing new. Downloads already running finish.
  - The Downloads screen shows "Over your 2 GB limit: auto-download is paused" under the total.
  - Downloads John starts himself still work.
  - Nothing is deleted automatically.
- Once deleting brings the total under the limit, auto-download resumes at its next check.

## Build slices

1. The Downloads screen: the Home icon, the list grouped by show, sizes and totals, tap to play. PC tests for grouping and totals.
2. Deleting: swipe with Undo, "Delete played", "Delete all" per show, stopping the player when needed.
3. The "In progress" section with Cancel and Retry.
4. The storage limit setting and auto-download pausing. PC tests for the pause rule.
5. Ignoring an episode (database version 9): the long-press menu, deleting the download, auto-download skipping it. PC tests for the skip.

## Definition of done

On the emulator:
1. After upgrading from 0.7, all shows, downloads, positions, settings, sort and filters, and the queue are still there.
2. The Downloads screen lists every download grouped by show; the counts and sizes add up to the total, and match the files on the phone.
3. Swipe-delete removes a download; Undo brings it back; "Delete played" and "Delete all" ask first and free the space they said.
4. Deleting an unplayed episode within a show's next 5 brings it back at the next check; ignoring it deletes its download, and at the next check the next episode downloads instead; downloading it by hand still works.
5. A running download shows progress and can be cancelled; a failed one (data cut mid-download) shows Retry, and Retry finishes it.
6. With a limit below the current total, auto-download starts nothing and the message shows; a download started by hand still works; deleting below the limit lets auto-download resume.
7. Regression: playing, Play next, the queue, auto-download, delete played downloads, sort and filters, skip, speed and the sleep timer still work.

## Out of scope (later versions)

Trailer and Bonus labels (.scratch/later/issues/01), searching inside a show's list, a speed per show, skipping silence, checking while the app is closed, download notifications, recording who started a download, the episode length showing 0:00 after a "Couldn't play the next episode" error.
