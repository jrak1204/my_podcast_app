# Played downloads

Type: grilling
Status: resolved

## Question

What happens to an auto-downloaded episode once you've played it?

## Options

1. **(Recommended) The app deletes it when you finish it, but only ones it downloaded by itself.** Episodes you downloaded yourself stay until you delete them. This keeps storage from growing by about 70 MB per episode, and makes room for the next one.
2. **Nothing; it stays until you delete it.** No surprises, but storage only grows.
3. **Delete any played download, including ones you started yourself.** Tidiest, but it removes things you chose to keep.

## Notes

- "Finished" is the same as today's Played mark.
- The episode being played is never deleted mid-play; deletion happens when it ends.
- Each download records whether the app started it (a new column on `downloads`, in the same database version 7).

## Answer

Changed by John (2026-12-22): a setting, "Delete played downloads", on by default. When on, any download is deleted once you finish it, whoever started it. When off, played downloads stay.
