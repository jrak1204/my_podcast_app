# Parse podcast feeds in Flutter

Type: research
Status: resolved
Blocked by:

## Question

How does a Flutter app fetch and parse a podcast RSS feed? Which package should v0 use, how does it expose the show title, episode titles, and each episode's audio address, and what Android quirks apply (https only, redirects, large feeds)?

## Answer

Use the podcast_search package (MIT license). It loads a feed address and returns the show details and its episodes, including each episode's audio address; it is built on rss_dart (RSS 1.0/2.0/Atom). Check the package's own example for the exact call when building. It also has directory search, which fits the deferred "search" feature, so no package swap later. Avoid eof_podcast_feed (GPL-3.0, little used). Android needs the INTERNET permission in AndroidManifest.xml; plain http addresses are blocked unless cleartext is enabled (see ticket 07). Not yet tested on this machine.
