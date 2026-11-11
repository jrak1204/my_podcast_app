## Destination

A spec for version 0 of a podcast app: the smallest complete loop. You add a podcast by its RSS feed address, see its episode list, and tap an episode to stream it with play/pause. Ready to build.

## Notes

- Solo engineer, personal Windows PC, first app ever.
- Android first, iOS later; built with Flutter in VS Code.
- Everything lives on drive E: (this project is E:\Dev\projects\podcast_app).
- Versioning: after v0, additions ship as 0.1, 0.2, and so on. Each gets its own folder under .scratch/ (for example .scratch/v0.1/).

## Decisions so far

- [Persist added feeds](issues/01-persist-added-feeds.md): yes; up to 10 addresses in a JSON file in temporary storage, read when the address input is used.
- [Parse podcast feeds in Flutter](issues/02-parse-feeds-in-flutter.md): use the podcast_search package.
- [Stream audio in Flutter](issues/03-stream-audio-in-flutter.md): use the just_audio package; INTERNET permission needed.
- [Allow non-HTTPS feeds and audio?](issues/07-allow-non-https.md): yes; enable cleartext in the Android manifest for v0.
- [Rough screen flow](issues/04-rough-screen-flow.md): two screens (Home, Episodes) with a mini player bar; no full player screen.
- [Saved feeds: details](issues/05-saved-feeds-details.md): cache JSON file; address plus show title; oldest replaced at 11; re-adding moves to top; missing file means empty list, silently.
- [Error and empty states](issues/08-error-and-empty-states.md): standard Flutter patterns (field error text, bottom message, in-place empty message).
- [Pick test feeds](issues/06-pick-test-feeds.md): Podcast Index test feed plus This Is Love (feed address to confirm on first run).

- [Write the v0 spec](issues/09-write-the-v0-spec.md): written up in [spec.md](spec.md); assumes playback stops when leaving Episodes.

## Not yet specified

_Nothing left: the way is clear._

## Out of scope

- Deferred to later versions (0.1, 0.2, ...): searching a podcast directory, offline downloads, remembering playback position, background playback, managing several subscribed shows. Which version gets which feature is decided later.


