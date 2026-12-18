# Map: version 0.5 (up next queue)

## Destination

A spec for version 0.5 of the podcast app: line up episodes yourself, from any show, and they play one after another. Ready to build.

## Notes

- Solo engineer, personal Windows PC, Flutter in VS Code, Android first.
- Builds on 0.4 (last commit 8158a03, on GitHub). Everything before it keeps working.
- John chose this theme on 2026-12-15.
- Facts checked 2026-12-15:
  - The player holds one episode at a time. When it ends, `PlayerService._onEnded` decides what follows: nothing if the sleep timer says "End of episode", otherwise the next unplayed episode down the list it was started from (`lib/next_episode.dart`), if "Play next episode" is on.
  - The notification decides in the same moment whether something follows, so Android never sees a stop between two episodes. A queue plugs into that same decision.
  - Playing an episode needs its show and episode details. Today they come from the loaded feed, or from the downloads table when offline. Queued episodes have to keep their own copy, because they can come from any show.
  - The notification shows back, play/pause and forward. Android also has a "skip to next" button that `audio_service` supports.
  - No new package is needed.

## Decisions so far

- [Adding to the queue](issues/01-adding-to-the-queue.md): long-press for "Play next" and "Add to queue".
- [Queue and the episode list](issues/02-queue-and-the-episode-list.md): queue first, then carry on down the list you were playing from.
- [Seeing and changing the queue](issues/03-seeing-and-changing-the-queue.md): an Up next screen, from the full player and Home.
- [When an episode leaves the queue](issues/04-when-an-episode-leaves-the-queue.md): when it starts playing.
- [Keeping the queue](issues/05-keeping-the-queue.md): saved (database version 6); one that can't play stops playback with an error you dismiss (John).
- [Skip to next](issues/06-skip-to-next.md): not in 0.5.
- [Write the 0.5 spec](issues/07-write-the-v0.5-spec.md): written up in [spec.md](spec.md).

## Not yet specified

_Nothing left: the way is clear._

## Out of scope

- Later versions: auto-downloading new episodes, a Downloads screen, download notifications, several queues or playlists, a speed per show, skipping silence, Android Auto.
