# Show artwork

Type: grilling
Status: resolved

## Question

Where does artwork appear, and is it kept on the phone?

## Options

1. **(Recommended) On Home rows, search results and the full player, kept on the phone with `cached_network_image`.** Images appear quickly and still show offline. This is the usual Flutter package for the job and the only new package in 0.3.
2. **Same places, with Flutter's built-in image loading.** No new package, but images are fetched again after each app restart and are missing offline.

## Notes

- A plain podcast icon is shown when there is no artwork or it fails to load.
- Shows saved before 0.3 have no artwork address yet; it is filled in the next time the show is opened online.
- Run the package check and pick the version at build time; don't upgrade other packages.

## Answer

Option 1: artwork on Home, search results and the full player, kept on the phone with cached_network_image. (Accepted by John, 2026-12-11.)
