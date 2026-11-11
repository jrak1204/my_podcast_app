# Saved feeds: details

Type: grilling
Status: resolved
Blocked by: 02, 04

## Question

Settle the details of the saved-feeds file: its JSON shape, what it stores, what happens at the 11th feed, how duplicates are handled, and what the app does when the file is missing or unreadable.

## Answer

- Storage: a JSON file in the app's cache folder (see ticket 01), not shared_preferences.
- Each saved feed stores its address plus the show title (captured when the feed first loads).
- Up to 10 feeds. Adding an 11th replaces the oldest.
- Re-adding an address already in the list does not duplicate it; it moves to the top as newest.
- A missing or unreadable file means an empty list, with no on-screen notice. The next added feed recreates the file.
