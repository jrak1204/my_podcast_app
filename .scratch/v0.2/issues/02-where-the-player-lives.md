# Where the player lives

Type: grilling
Status: resolved

## Question

Today the player is created by the Episodes screen and stops when you leave it. Where does it live in 0.2, and where is the mini player bar shown?

## Options

1. **(Recommended) One app-wide player, mini bar on every screen.** A single player service (like `DownloadManager`, a shared instance) owns the audio. The mini bar sits at the bottom of both Home and Episodes, so you can browse other shows while listening. Standard podcast-app layout.
2. **App-wide player, mini bar only on Episodes.** Audio keeps going after you leave, but you can only see or control it from the lock screen until you open a show again.

## Notes

- Web analogy: moving state from a page component up to a global store / singleton service.

## Answer

Option 1: one app-wide player; mini bar on Home and Episodes. (Accepted by John, 2026-12-10.)
