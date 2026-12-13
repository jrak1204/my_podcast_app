# Saving settings

Type: grilling
Status: resolved

## Question

Where are your choices saved?

## Options

1. **(Recommended) A small `settings` table in the existing SQLite database** (database version 4): one row per setting, a name and a value. No new package, and everything the app saves stays in one place.
2. **The `shared_preferences` package.** The usual Flutter choice for simple settings, but it adds a package and a second place where data lives.

## Notes

- Settings are read once at startup, before the first screen. If they can't be read, the app uses the defaults (15 / 30 / 1×).

## Answer

Option 1: a settings table in the SQLite database (version 4). (Accepted by John, 2026-12-13.)
