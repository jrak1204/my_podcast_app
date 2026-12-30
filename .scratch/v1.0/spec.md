# Spec: version 1.0 (skipping ads)

## Goal

Outside ads in downloaded episodes are skipped, and so are loud clips a show inserts for itself, for the shows where John switches it on. It costs nothing extra. Builds on 0.11; without a Groq key the app works as before.

## Settings

A new section, "Skip ads":

- **Groq key:** typed or pasted by John, hidden on screen. "Test key" asks Groq whether it works and whether both models are still there. It can be replaced or removed.
- **A switch per show**, off by default. Without a key the switches are off, and tapping one says a key is needed first.
- It says there that the episode's audio is sent to Groq.
- The existing mobile data switch also covers the checks.

The key is kept in Android's encrypted storage (`flutter_secure_storage`). It's left out of the backup, the logs, error messages and the repo.

## The check

For each downloaded episode of a switched-on show that isn't played yet, one at a time (the playing episode first, then the oldest download):

1. **Text.** The MP3 is cut between its frames into pieces under 23 MB that overlap by 8 seconds, and each piece goes to Groq. The file itself is never changed. The words are joined by their times, in the middle of each overlap.
2. **Missing stretches.** Where no words were heard for over 8 seconds, that stretch is sent again as a short clip. At most 15 per episode.
3. **Ads.** The text goes to the model in numbered lines, in overlapping parts. The model gives the first and last line of each ad and quotes their words, which are used to check the line numbers.
4. **Tidying.** Gaps under 30 seconds between ads count as part of the break. Anything under 10 seconds is dropped.
5. **Sharper edges.** An inserted ad follows a short silence, and its music starts before its first word. So a break found in step 4 starts at the end of the last silence (0.2 seconds or more) within the 25 seconds before it (some ads open with a little scene that the model doesn't see as an ad), and ends at the end of the first silence behind it, but never past the start of the next words. Without such a silence the edge stays. This only sharpens breaks already found: hosts pause in silence too, so a silence never makes a break by itself.
6. **Loud clips of the show itself** (John, 2026-12-27), such as "Get more Nothing Much Happens… Subscribe now". A clip is skipped when it's all of these: 5 to 60 seconds long, alone between silences of over 0.6 seconds, selling the show's own subscription (words such as "subscribe", "ad-free", "bonus episodes"), and louder than the middle one of the show's other stretches. Calm promos the host reads, theme music and the story stay in.

How loud a stretch is comes from the volume scale that every MP3 frame holds, so nothing is decoded and no package is needed. It's a rough measure of loudness.

Other files (M4A and so on) are sent whole, without step 2, if they're under 23 MB. Otherwise, and for MP3s with a varying bit rate, the episode says it can't be checked.

Model names and limits are in one file, since Groq retires models.

## Waiting, retrying and closing the app

- When Groq says to wait, every check waits that long. That isn't a failure.
- Without Wi-Fi (or internet), checks wait. That isn't a failure either.
- Other errors are tried again after 1, 5 and 30 minutes. After the fourth failure the episode shows that it failed, with "Check for ads again" in its long-press menu.
- If Groq refuses the key, all checks stop until there's a new one, and Settings says so.
- **Checks run while the app is open or playing.** If Android closes the app, the request it was busy with is lost, but the text and answers received so far are kept. The check carries on from there the next time the app opens.

## Playing

- When playback reaches an ad, it jumps to the end of it and shows "Ad skipped" at the bottom of the screen, without a sound. With the app closed or the screen off nothing is shown, so the screen never lights up.
- An episode that opens with an ad starts behind it, also when it follows another episode by itself: the first moment of the ad isn't heard.
- If results arrive while playing, skipping starts from then.
- Seeking or rewinding into an ad plays that ad, and it isn't skipped again until the episode is loaded again.
- An ad at the very end finishes the episode, so the next one follows as usual.
- The ads are marked on the full player's seek bar.
- Switching a show off stops skipping in it straight away. What was found is kept.
- Streams are never skipped: the ads found belong to the downloaded file.

## What an episode shows

In its small line in the show's list, Downloads and Details: "Waiting to check for ads", "Checking for ads", "4 ad breaks", "No ads found", "Couldn't check for ads" or "Can't check this one for ads".

## Database (version 11)

- `shows.skip_ads`: off by default.
- `ad_checks`: one row per download, with its state, the ads found, and the work so far (cleared when done). Removed when the download is deleted or started again.

## Build slices

1. Database, the MP3 cutter, the text and ad rules, and the Groq client, with unit tests against a fake Groq.
2. The checker: queue, waiting, retrying, carrying on.
3. Skipping in the player, and the seek bar.
4. Settings, and what episodes show.

## Definition of done

Unit tests, with Groq faked: cutting, joining, missing stretches, parts, line checking, tidying, skipping and rewinding, waiting, failing, and carrying on after a restart.

On the emulator:
1. An existing 0.11 database is upgraded, with its shows, downloads and positions.
2. Without a key, the switches explain what's needed.
3. John enters the key; Test key says it works. The key isn't in the logs or the database.
4. A real This Is Love episode is checked after downloading, and shows its ad breaks.
5. Playing skips an ad, also with the screen off and when the next episode opens with one. Rewinding into it plays it.
6. Closing the app during a check: it carries on when the app opens.
7. Deleting the download deletes its results.

## Out of scope (later versions)

Skipping calm promos the show reads for itself, streamed episodes, shows that aren't in English, correcting an ad by hand, checking while the app is closed.
