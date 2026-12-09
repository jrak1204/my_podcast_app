#!/usr/bin/env bash
# Start a work session: boot the Pixel_10 emulator (if it isn't already up),
# wait until Android has finished booting, then run the app on it.
#
# Usage:
#   ./scripts/dev.sh          normal start
#   ./scripts/dev.sh --cold   cold boot (use after a boot loop or a crashed emulator)
#
# With the alias from ~/.bashrc:  pod   or   pod --cold

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
EMULATOR_NAME="Pixel_10"
DEVICE_ID="emulator-5554"
BOOT_TIMEOUT_SECONDS=300

ADB="$(command -v adb || true)"
[ -z "$ADB" ] && ADB="/e/Dev/android-sdk/platform-tools/adb.exe"

COLD=""
[ "${1:-}" = "--cold" ] && COLD="--cold"

booted() {
  [ "$(timeout 10 "$ADB" -s "$DEVICE_ID" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = "1" ]
}

if [ -n "$COLD" ] && "$ADB" devices | grep -q "^$DEVICE_ID"; then
  echo "Shutting down the running emulator for a cold boot..."
  timeout 20 "$ADB" -s "$DEVICE_ID" emu kill || true
  sleep 5
fi

if booted; then
  echo "Emulator is already running."
else
  echo "Starting emulator $EMULATOR_NAME ${COLD:+(cold boot)}..."
  flutter emulators --launch "$EMULATOR_NAME" $COLD
  echo "Waiting for Android to finish booting (up to ${BOOT_TIMEOUT_SECONDS}s)..."
  waited=0
  until booted; do
    if [ "$waited" -ge "$BOOT_TIMEOUT_SECONDS" ]; then
      echo "The emulator didn't finish booting. Try: pod --cold" >&2
      exit 1
    fi
    sleep 5
    waited=$((waited + 5))
  done
  echo "Booted. Giving the home screen a few seconds to settle..."
  sleep 10
fi

cd "$PROJECT_DIR"
exec flutter run -d "$DEVICE_ID"
