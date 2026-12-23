# When the app checks

Type: grilling
Status: resolved

## Question

When does the app look at each show and start any missing downloads?

## Options

1. **(Recommended) While the app is open.** It checks every show when the app starts, a show again when you open it or when one of its episodes finishes, and a show when you change its setting. The downloads themselves keep going if you close the app (they already do today). No new package.
2. **Also when the app is closed, about twice a day.** You'd have episodes ready without opening the app. This needs a new package (`workmanager`) and Android's background-work rules, which makes it a slice of its own and harder to test.
3. **Only when you open a show.** The least work, but a show you don't open never tops up.

## Notes

- Checking a show means loading its feed, so the start-up check loads every show's feed. It runs after Home appears, so start-up isn't slower.
- Offline, the check does nothing and tries again next time.

## Answer

Option 1: while the app is open. (John kept it, 2026-12-22.)
