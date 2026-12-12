# Podcast app: 0.3 spec

**Goal:** finding and managing shows. Search for a podcast by name, see show artwork, keep as many shows as you like, and remove the ones you no longer want.

**Builds on:** 0.2 (last commit b44cc9c). Everything 0.1 and 0.2 do keeps working. The limit of 10 saved feeds is gone, and the address box moves off Home.

## Packages added
- `cached_network_image`, for artwork that loads quickly and still shows offline. A dry run on 2026-12-11 picked 4.1.1 and changed no existing package. No other upgrades.

## Storing shows
- New `shows` table in the existing SQLite database, added by raising the database version from 2 to 3 (downloads and positions are kept).
- One row per show, keyed by feed address: title, artwork address (may be empty), added-at.
- No limit on the number of shows.
- The first time 0.3 starts, shows are copied once from `saved_feeds.json`. The file is left in place as a fallback but no longer used. A show removed later must not come back from it.
- The copy also adds any show that has downloads but is missing from the old list (the old limit of 10 may have dropped it), so its downloads can be reached again.

## Home
- Lists your shows A to Z (ignoring upper/lower case): artwork and title. The feed address is no longer shown.
- A + button opens the Add podcast screen.
- With no shows: "No podcasts yet" and a hint to press +.
- The list updates by itself when a show is added or removed.
- Tapping a show opens its episodes; offline it falls back to its downloads, as in 0.1.

## Add podcast screen
- One box, "Podcast name or feed address", with the keyboard open. It runs when you press search on the keyboard, not while typing (Apple allows roughly 20 searches a minute).
- Text starting with http:// or https:// is loaded as a feed and opens that show. Anything else searches Apple's podcast directory, up to 25 results.
- Result rows: artwork, title, publisher. Results without a feed address are left out.
- States: loading, results, "No podcasts found", "No internet connection", "Search failed, try again".
- Tapping a result loads its feed and opens its episodes. If the feed can't load: "Could not load that feed", and the results stay.
- The mini bar shows here too.

## Episodes screen
- A show you don't have yet has an Add button at the top. You can look and play before adding; nothing is saved until you press Add.
- After adding, the button goes away and a short message confirms it. A show you already have never shows the button.
- Downloading an episode of a show you haven't added also adds the show, so the download can be reached offline.
- Opening a show you have while online refreshes its saved title and artwork address. This is how shows saved before 0.3 get their artwork.

## Artwork
- Shown on Home rows, search results and the full player. The notification keeps its own artwork as in 0.2.
- Kept on the phone after the first load.
- A plain podcast icon is shown while loading, when there is none, or when it fails.

## Removing a show
- Long-press a show on Home, choose Remove, then confirm. The question names the show and says how many downloads will be deleted.
- In order: stop playback if one of its episodes is loaded (downloaded or streamed) and clear the mini bar; cancel its running downloads; delete its downloaded files and records (failed ones too); delete the show.
- Listening positions are kept, so adding the show again picks up where you were.

## Assumptions (not separate tickets)
- A show is identified by its feed address. The same podcast under two addresses counts as two shows.
- No undo after removing; the confirmation is the safeguard.
- Positions saved while previewing a show you never add are kept; they are tiny.

## Risks to check during the build
- The one-time copy must run exactly once and must not lose shows. Back up the app's data on the emulator before slice 1.
- Cancelling a download finishes a moment later through a status update; removing a show must not leave a record or partial file behind.
- `main.dart` holds both screens and the old feed store; move them into their own files as they change rather than in one big rewrite.

## Build slices
1. `shows` table (database version 3) with on-device tests; one-time copy from the old list; Home reads from it, A to Z, no limit. The address box stays for now.
2. Add podcast screen with search and feed address; + button; the box leaves Home.
3. Add button on Episodes (preview first); downloading adds the show.
4. Artwork on Home, search results and the full player; filled in for existing shows.
5. Remove a show, then run the definition of done.

## Definition of done
On the emulator:
1. After upgrading from 0.2, all existing shows, downloads and positions are still there.
2. Search "radiolab", open a result, play an episode, go back without adding: Home doesn't list it.
3. Open it again and press Add: Home lists it in A to Z order with artwork. Restart the app: still there.
4. Paste a feed address in the same box: that show opens and can be added.
5. Download an episode of a show that isn't added: the show appears on Home.
6. Search for nonsense: "No podcasts found". Search in Airplane mode: "No internet connection".
7. In Airplane mode, Home still shows artwork it has loaded before.
8. Have more than 10 shows: none disappear.
9. Remove a show with a playing episode, a finished download and a running download: audio stops, the mini bar clears, the files are gone and the show stays gone after a restart. Add it again: the earlier episode resumes where it was.
10. Regression: downloads, offline play, resume and the notification controls still work.

## Out of scope (later versions)
User-configurable skip times, playback speed, sleep timer, queue / up next, auto-downloading new episodes, a Downloads screen, download notifications, browsing charts or categories, searching for single episodes, Android Auto.
