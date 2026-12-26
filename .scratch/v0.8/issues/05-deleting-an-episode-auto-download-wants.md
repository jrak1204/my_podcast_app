# Deleting an episode auto-download wants

Type: grilling
Status: open

## Question

Auto-download keeps a show's next 5 unplayed episodes. If John deletes one of them without playing it, what happens at the next check?

## Options

1. **(Recommended) It stays deleted.** The app remembers that John deleted it, and auto-download skips it and fetches the next one instead. Downloading it by hand from the show still works, and clears that mark.
2. **It comes back,** as today. Simple, but deleting it does nothing for long.
3. **Deleting an unplayed episode marks it played.** Auto-download moves on, but the episode now shows "Played" when it wasn't.

## Notes

- Option 1 needs one small addition to the database (a "deleted by you" mark per episode).
