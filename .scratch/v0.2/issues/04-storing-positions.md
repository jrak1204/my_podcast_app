# Storing playback positions

Type: grilling
Status: resolved

## Question

Where are playback positions saved?

## Options

1. **(Recommended) A new `positions` table in the existing SQLite database.** One row per episode: episode ID (same ID as downloads), position in milliseconds, episode length, finished yes/no, updated-at. Added with a database version bump (a "migration", like Laravel's), so existing downloads are kept.
2. **A separate JSON file**, like saved feeds. Simpler to read, but it is rewritten every few seconds while playing and is easier to corrupt.

## Notes

- Positions for episodes that are not downloaded are kept too (streaming episodes resume as well).

## Answer

Option 1: a `positions` table in the existing SQLite database, added with a database version bump. (Accepted by John, 2026-12-10.)
