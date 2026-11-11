# Allow non-HTTPS feeds and audio?

Type: grilling
Status: resolved
Blocked by:

## Question

Android blocks plain http addresses by default. Should v0 allow them, or allow only https?

## Answer

Allow them. v0 enables cleartext traffic in the Android manifest so every feed and audio host works. This is a personal app that only plays podcasts the user chooses; revisit before any wider release.
