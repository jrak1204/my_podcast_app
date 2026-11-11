# Stream audio in Flutter

Type: research
Status: resolved
Blocked by:

## Question

How does a Flutter app stream a remote audio file on Android with play and pause? Which package should v0 use, and what setup does it need (permissions, cleartext http handling, emulator quirks)?

## Answer

Use the just_audio package: load an address with setUrl, then play and pause. Add the INTERNET permission to AndroidManifest.xml. Plain http audio needs usesCleartextTraffic (or a network security config) in the manifest (see ticket 07). Bad or missing audio addresses raise a PlayerException, which feeds the "error states" fog on the map. Background playback and lock-screen controls need the separate just_audio_background add-on; deferred to a later version. Not yet tested on this machine.
