# Map: version 1.0 (skipping ads)

## Destination

A spec for version 1.0 of the podcast app: outside ads in downloaded episodes are found and skipped, for the shows where John switches it on. Ready to build.

## Notes

- Solo engineer, personal Windows PC, Flutter in VS Code, Android first.
- Builds on 0.11 (last commit f84361f, on GitHub). Everything before it keeps working.
- John, 2026-12-27: "I would like to develop a way to skip ads." They chose "Test it first, then build it in". The test comes first, the build after it.
- Facts from the test, 2026-12-27 (scripts and scores in `E:\Dev\ad-skip-test`, not in this repo):
  - Downloading the same episode again right away gives an identical file. The ads are in the file, but another day's download can have other ones. So what is found belongs to one downloaded file.
  - Groq (free account) turns the audio into text with `whisper-large-v3-turbo`, and `openai/gpt-oss-120b` finds the ads in that text. On five This Is Love episodes it caught all 20 breaks and 98.4% of the ad time, and wrongly marked about 5 seconds. Three episodes without outside ads gave two false alarms, of 9 seconds and 1 second.
  - Groq's text sometimes leaves out up to 30 seconds, often the start of an ad. Sending that stretch again as a short clip usually brings it back.
  - Free limits: 100 audio requests a day (about 10 episodes), 200,000 tokens a day (about 14 episodes) and 8,000 a minute. Groq's page also lists 2 hours of audio a day; about 4 hours went through.
  - Only checked against transcripts, not by listening, and on one show with ads. The instructions were improved on those same five episodes.
- Android's player seeks exactly in MP3 files with a constant bit rate, not in ones where it varies.

## Decisions so far

- [What to skip](issues/01-what-to-skip.md): outside ads only.
- [When to look for ads](issues/02-when-to-look.md): after each download, for shows where it's switched on.
- [When an ad starts](issues/03-when-an-ad-starts.md): it skips by itself; no Undo button.
- [Which AI finds the ads](issues/04-which-ai.md): Groq only, on the free account.
- [Smaller choices](issues/05-smaller-choices.md): defaults that John can change later.
- Written up in [spec.md](spec.md).

## Not yet specified

_Nothing left: the way is clear._

## Out of scope (later versions)

Skipping the show's own promos, streamed episodes, shows that aren't in English, correcting an ad by hand, checking while the app is closed.
