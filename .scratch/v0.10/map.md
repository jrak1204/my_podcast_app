# Map: version 0.10 (episode details)

## Destination

A spec for version 0.10 of the podcast app: see each episode's release date and length in the list, and open a page with its description. Ready to build.

## Notes

- Solo engineer, personal Windows PC, Flutter in VS Code, Android first.
- Builds on 0.9 (last commit ec52b01, on GitHub). Everything before it keeps working.
- John picked this on 2026-12-26: "Episode details: show each episode's release date and length in the list, plus a page with its description." The 0:00 length fix was offered as an extra and not picked.
- Facts checked 2026-12-26 on four real feeds (Dolly Parton's America, Serial, This Is Love, Podcasting 2.0; 456 episodes):
  - Every episode has a release date, a length and a description. The app already reads all three and shows none of them in the list.
  - Descriptions are HTML. 451 of 456 contain links; most have paragraphs, many bold or italics. Typical length is 700 to 900 characters, the longest about 16,700.
  - Some feeds carry a fuller text in a second field (`content:encoded`): all 161 in This Is Love. The page should use the longer of the two.
  - Podcasting 2.0 writes times like 12:34 in 190 of 213 descriptions.
  - Flutter can't show HTML by itself. `flutter_widget_from_html_core` 0.18.0 (2026-12-11, verified publisher daohoangson.com) shows it as normal app text; `url_launcher` 6.3.3 (flutter.dev) opens links in the browser.
  - The `downloads` table keeps the release date, but not the length or description. An offline list is built from it.
  - Queue rows don't hold a description either.
- Row line, settled as a default: "Oct 15, 2019 · 47 min", then the notes shown today ("23 min left", "Played", "Ignored").

## Decisions so far

- [Opening the page](issues/01-opening-the-page.md): tapping still plays; "Details" in the long-press menu (John).
- [How the description looks](issues/02-how-the-description-looks.md): formatted, links open in the browser; two new packages.
- [Details offline](issues/03-details-offline.md): length and description are saved with each download (database version 10).
- [Where else the page opens from](issues/04-where-else-it-opens-from.md): the full player, by tapping the title.
- Written up in [spec.md](spec.md).

## Not yet specified

_Nothing left: the way is clear._

## Out of scope (later versions)

Tapping a time in a description to jump there, chapters, transcripts, searching descriptions, a speed per show, skipping silence, checking while the app is closed, the episode length showing 0:00 after a "Couldn't play the next episode" error, labels offline.
