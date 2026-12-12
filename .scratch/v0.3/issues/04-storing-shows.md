# Storing shows

Type: grilling
Status: resolved

## Question

Where are your shows saved, how many, and in what order?

## Options

1. **(Recommended) A `shows` table in the existing SQLite database**, added as database version 3 (another migration). Columns: feed address, title, artwork address, added-at. No limit. Existing shows are copied over from `saved_feeds.json` once. Home lists them A to Z.
2. **Same table, newest first** (today's order).
3. **Keep the JSON file**, add an artwork field and lift the limit of 10. Less work now, but shows stay apart from downloads and positions.

## Notes

- `saved_feeds.json` is left in place after copying, as a fallback.

## Answer

Option 1: a shows table (database version 3), no limit, copied once from the JSON file, listed A to Z. (Accepted by John, 2026-12-11.)

## Changed (2026-12-11)

Nothing is copied from `saved_feeds.json`: it has all been development data so far, and its limit of 10 was a search history, not a list of subscribed shows. The `shows` table starts empty. (John, 2026-12-11.)
