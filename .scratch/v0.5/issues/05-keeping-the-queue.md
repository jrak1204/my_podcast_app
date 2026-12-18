# Keeping the queue

Type: grilling
Status: resolved

## Question

Does the queue survive closing the app, and what happens to a queued episode that can't play?

## Options

1. **(Recommended) Saved in the database (version 6), with everything needed to play each episode.** Title, show, artwork, audio address, release date, so a queued episode plays even when its feed can't load. If one can't play when its turn comes (for example offline and not downloaded), the queue moves on to the next one, with a short message, and keeps the one that failed.
2. **Saved, but a failure stops playback.** Simpler, but one bad episode in a long queue stops your listening, for example in a car.
3. **Not saved.** Closing the app empties the queue. Least work, but surprising.

## Answer

Option 1: saved in the database (version 6); an episode that can't play is skipped with a message and stays queued. (Accepted by John, 2026-12-18.)

## Changed (2026-12-18)

John: an episode that can't play must not be skipped. Playback stops, and an error you have to dismiss says why, so you can fix it (for example download it). This also replaces the short message for the next episode down a show's list.
