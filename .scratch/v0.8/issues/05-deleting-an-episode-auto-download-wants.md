# Deleting an episode auto-download wants

Type: grilling
Status: resolved

## Question

Auto-download keeps a show's next 5 unplayed episodes. If John deletes one of them without playing it, what happens at the next check?

## Options

1. **(Recommended) It stays deleted.** The app remembers that John deleted it, and auto-download skips it and fetches the next one instead. Downloading it by hand from the show still works, and clears that mark.
2. **It comes back,** as today. Simple, but deleting it does nothing for long.
3. **Deleting an unplayed episode marks it played.** Auto-download moves on, but the episode now shows "Played" when it wasn't.

## Notes

- Option 1 needs one small addition to the database (a "deleted by you" mark per episode).

## Answer

Option 2, plus a way to ignore an episode (John, 2026-12-26): "do 2 but add a way to ignore an episode so that it doesn't get deleted."

A deleted episode downloads again at the next check, as today. John can also mark an episode as ignored.

**Open:** "doesn't get deleted" can be read two ways, and the coordinator asked John which he means:
- (a) An ignored episode is skipped by auto-download, so once deleted it stays deleted. The spec is written this way for now.
- (b) An ignored episode is protected: "Delete played downloads" and bulk deletes leave it alone.

The ignore part isn't built until John answers.

**Settled** (John, 2026-12-26): "ignoring should delete the episode if it is downloaded. when auto-download checks the episode to download it - it will be skipped. it can be manually downloaded by the user if they so choose." This is reading (a), and ignoring also deletes the download.
