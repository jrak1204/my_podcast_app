## Question

How is an episode recognised as the one already downloaded?

## Resolution

The feed guid plus the feed address; fall back to the audio address if guid is missing. Confirm at build time that podcast_search exposes guid; if not, use the audio address alone.
