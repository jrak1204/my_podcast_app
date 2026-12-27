#!/usr/bin/env bash
# Make the signed APK to put on the phone.
#
# Usage:  ./scripts/release.sh
#
# Raise the version in pubspec.yaml first (0.11.0+11 -> 0.12.0+12): Android
# refuses to install a lower build number over a higher one.

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
KEY_FOLDER="${SERIOUS_KEYS:-E:/Dev/keys}"
cd "$PROJECT_DIR"

if [ ! -f "$KEY_FOLDER/serious_podcasts.jks" ] || [ ! -f "$KEY_FOLDER/serious_podcasts.properties" ]; then
  echo "There is no signing key in $KEY_FOLDER." >&2
  echo "Never made one? Run ./scripts/make_key.sh" >&2
  echo "Made one before? Put your copy of the folder back. A new key can't update the app on your phone." >&2
  exit 1
fi

VERSION="$(sed -n 's/^version: *\([^+]*\)+.*/\1/p' pubspec.yaml | tr -d '\r')"

echo "Checking the code..."
flutter analyze
echo "Running the tests..."
flutter test
echo "Building version $VERSION..."
flutter build apk --release --target-platform android-arm64

mkdir -p build/release
APK="build/release/SeriousPodcasts-$VERSION.apk"
cp build/app/outputs/flutter-apk/app-release.apk "$APK"

echo
echo "Ready to share to your phone: $(cygpath -w "$PROJECT_DIR/$APK")"
