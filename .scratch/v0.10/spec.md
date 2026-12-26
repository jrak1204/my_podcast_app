# Spec: version 0.10 (episode details)

## Goal

See when an episode came out and how long it is, and read what it's about. Builds on 0.9; everything before keeps working.

## The line under each title

- In a show's list: "Oct 15, 2019 · 47 min", then today's notes: "· 23 min left", "· Played", "· Ignored".
- The date is in the phone's time zone. Length is in whole minutes, as "min left" is.
- A date or length the feed doesn't give is left out.
- The length is the audio's own once the episode has been played, and the feed's until then. Feeds often leave out the ads, which gave rows like "58 min · 59 min left".

## The details page

- Opened with "Details" in the long-press menu of a show's list. Tapping a row still plays it (John).
- Also opened from the full player, by tapping the episode title, which has a small info icon after it.
- Shows the title with its label ("E3:", "Bonus:"), the show's name, the same line as the list, then the description.
- From a show's list it also has Play, the download button and Add to queue, which work as they do in the list. From the player it has none, because the episode is already loaded.
- The mini player shows at the bottom, except when opened from the full player.

## The description

- Feeds can carry two texts. The page shows the longer one.
- Formatted: paragraphs, bold, italics, lists and pictures. Plain-text descriptions keep their line breaks.
- Links open in the phone's browser (or mail app). Only web and mail links open; anything else does nothing. If a link can't open, a message says so.
- New packages: `flutter_widget_from_html_core` 0.18.0 and `url_launcher` 6.3.3. Nothing else is upgraded.

## Offline

- A download keeps its episode's length and description, next to the release date it already has: `length_ms` INTEGER and `description` TEXT on `downloads` (database version 10), both empty until known.
- Downloads made before 0.10 get theirs the next time their show opens online.
- The offline list shows dates and lengths from there too.
- When the page has no description at hand (an episode played from the queue, or an old download), it loads the show's feed. If that fails: "Connect to the internet to see the description." when offline, otherwise "Couldn't load the description. Try again later." If the feed has none: "No description".

## Build slices

1. The line: date and length, with PC tests.
2. The details page from the long-press menu, with the two packages. PC tests for choosing and preparing the text, for which links open, and a widget test.
3. Database version 10, saving details with downloads, filling old ones, the offline list. On-device test for the new columns.
4. The page from the full player, and loading a missing description.

## Definition of done

On the emulator:
1. After upgrading from 0.9, shows, downloads, positions, settings and the queue are still there.
2. Rows show date and length, before progress and Ignored.
3. Tapping a row plays it. Long-press, Details opens the page; Play, download and Add to queue work there.
4. A description shows its formatting, and a link opens the browser.
5. The longest one (Podcasting 2.0) opens and scrolls.
6. Offline, a downloaded episode shows its line and description, including one downloaded before 0.10 once its show has been opened online.
7. From the full player, the title opens the page, also for an episode played from the queue.
8. Regression: search, filters, sorting, the Downloads screen, retrying a download.

## Out of scope (later versions)

Tapping a time in a description to jump there, chapters, transcripts, searching descriptions, Details from the Downloads screen or queue, labels offline.
