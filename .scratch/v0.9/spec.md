# Spec: version 0.9 (finding episodes)

## Goal

Find an episode by typing part of its title, and see which episodes are trailers and bonuses. Builds on 0.8; everything before keeps working. No database change.

## Trailer and Bonus labels

- An episode its feed marks as a trailer shows "Trailer: Title"; a bonus shows "Bonus: Title". This replaces the number, if it has one.
- They show wherever the "E1:" labels show today: a show's episode list and the Downloads screen.
- Labels only (John): auto-download, Play next, sorting and filters treat them like any other episode.
- Feeds without types look the same as now. Offline lists, built from downloads, have no types, just as they have no numbers.

## Reading the type

- One function, `loadFeed` in `lib/feed_loader.dart`, replaces the four direct calls to `Feed.loadFeed`.
- It fetches the feed once, then reads the text twice: `podcast_search` for the show and episodes as now, and the `xml` package for `<itunes:episodeType>`. `podcast_search` can only read text from a file, so the text goes through a short-lived temporary file.
- `xml` is already in the app through `podcast_search`; it gets listed in pubspec.yaml at the version in use. Nothing new is downloaded or upgraded.
- If the types can't be read, the show still opens, without the labels.

## Search

- A magnifier icon in the show's top bar, next to Sort. It turns the title into a search box with the keyboard open. The back arrow, the phone's back button or X closes it.
- The list updates as you type. Nothing goes over the network.
- Every word typed has to match, in any order; capitals don't matter, and curly and straight quotes count as the same.
  - A word matches anywhere in the title ("doll" finds "Dolly").
  - "trailer" and "bonus" match those labels, also when half typed.
  - "E12" and "S2" match the number shown on the row exactly, so "E1" doesn't bring up E12.
- Search covers all of the show's episodes, whatever chips or season are on. The chips and season picker hide while searching and come back as they were.
- Results keep the show's sort. Rows work as usual: tap, long-press and the download button.
- Before you type, the whole list shows. With no match: No episodes match "word".
- A search isn't remembered when you leave the show.
- Play next carries on through the whole show in its sort, not through the results.

## Build slices

1. Labels: `loadFeed`, the episode type, the labels on both screens. PC tests for reading types and for the labels.
2. Search: the matching rule with PC tests, and the search box, with a widget test.

## Definition of done

On the emulator:
1. After upgrading from 0.8, shows, downloads, positions, settings and the queue are still there.
2. Dolly Parton's America shows 1 "Trailer:" and 2 "Bonus:" rows; other rows keep "E1:". Podcasting 2.0 looks as before.
3. Search finds an episode by part of its title, by "bonus" and by its number; nonsense shows the no-match message.
4. With a chip on, search still finds an episode the chip hides; closing the search brings the chip back.
5. The back button closes the search first, and only then leaves the show.
6. Tapping a result plays it.
7. Regression: a show opens offline from its downloads; adding a show from search still works; the Downloads screen shows its labels.

## Out of scope (later versions)

Searching across all shows, showing or searching descriptions, skipping trailers in auto-download or Play next, remembering searches, ignoring accents, labels in the player and queue.
