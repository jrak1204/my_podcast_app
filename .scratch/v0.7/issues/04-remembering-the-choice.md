# Remembering the sort and filter

Type: grilling
Status: resolved

## Question

When you leave a show and come back, are its sort and filter still set?

## Options

1. **(Recommended) Each show remembers its own sort; the filter goes back to All.** The order suits the show (oldest first for a story you're working through), while a forgotten filter would hide episodes.
2. **Each show remembers both.**
3. **Nothing is remembered.** Every visit starts from the default.

## Notes

- Remembering per show means two more columns on the `shows` table (database version 8), like 0.6's auto-download columns.

## Answer

Option 2 (John, 2026-12-23): each show remembers both its sort and its filter.
