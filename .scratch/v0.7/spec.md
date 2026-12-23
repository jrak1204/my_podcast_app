# Spec: version 0.7 (the episode list)

## Goal

A show's episode list says which season and episode each one is, and can be sorted and filtered. Each show remembers how you left its list. Builds on 0.6; everything before keeps working.

## Numbers on each row

- A label goes before the title: "E1: She's Alive!".
- A show with more than one season gets the season too: "S2 E3: Title". A show with one season, or none, shows only "E".
- Trailers and bonus episodes (the feed's episode type) show "Trailer: Title" or "Bonus: Title", whether or not they have a number.
- An episode the feed doesn't number shows just its title, as now. Numbers are never guessed from titles (Podcasting 2.0 stays as it is).

## Changed during the build

- "Trailer:" and "Bonus:" are not shown yet: podcast_search 0.7.16 drops the feed's episode type, so trailers show their plain title (2026-12-23). Showing them needs the feed read a second way; asked John.

## Sort

- Two orders, by release date: Oldest first and Newest first.
- Every show starts at Oldest first (John, 2026-12-23). That is a change: today most lists show newest first.
- A sort button at the top of the show's screen switches between them.
- Episodes without a release date go at the end, in feed order.

## Filters

- A row of chips under the top bar: Unplayed, In progress, Downloaded. No chip on means everything is shown.
- Chips can be combined; an episode is shown only if it matches every chip that is on (Unplayed and Downloaded shows unplayed episodes that are downloaded).
  - Unplayed: not marked played (includes in progress).
  - In progress: started, not finished.
  - Downloaded: the download has finished.
- Shows with more than one season get a season picker next to the chips: All seasons, Season 1, Season 2... Episodes without a season only show under All seasons.
- When the filters leave nothing, the list says so ("No episodes match these filters") with a "Clear filters" button.

## Remembering

- Each show remembers its sort, its chips and its season, in the `shows` table (database version 8: `list_sort` TEXT default 'oldest', `list_filters` TEXT default '' as a comma list, `list_season` INTEGER, null for All seasons).
- Removing a show removes these with it.

## Play next episode

- It follows the show's sort: with Oldest first it plays the next newer unplayed episode; with Newest first, the next older one. It ignores filters and the season picker.
- The queue still comes first, and played episodes are still skipped.
- Auto-download (0.6) keeps its own order from Settings.

## Build slices

1. The row labels: a small function that turns season, episode, episode type and the show's number of seasons into a label, with PC tests; shown in the list.
2. Database version 8 with the three columns; the sort button, saved per show; Play next episode following the sort. PC tests for ordering and for what plays next in both orders.
3. The filter chips and season picker, saved per show, and the empty-list message. PC tests for the filter rules.

## Definition of done

On the emulator:
1. After upgrading from 0.6, all shows, downloads, positions, settings, auto-download choices and the queue are still there; every show's list opens at Oldest first with no filters.
2. Dolly Parton's America shows "E1: ..." style labels and its trailers show "Trailer: ..."; Podcasting 2.0 shows plain titles.
3. Switch a show to Newest first, leave and come back: it is still Newest first. Other shows are not affected.
4. Turn on Unplayed and Downloaded: only unplayed, downloaded episodes show. Leave and come back: the chips are still on. A combination with no matches shows the message and Clear filters works.
5. On a show with several seasons (found by adding one for the test), the season picker filters by season and is remembered.
6. Finish an episode with Play next episode on: with Oldest first the next newer unplayed one plays; with Newest first the next older one, whatever filters are on.
7. Regression: the queue, downloads and auto-download, offline play, the "Couldn't play the next episode" error, skip times, speed and the sleep timer still work.

## Out of scope (later versions)

Searching inside a show's list, sorting by episode number, reading numbers out of titles, a Downloads screen, a storage limit, checking while the app is closed, the episode length showing 0:00 after a "Couldn't play the next episode" error.
