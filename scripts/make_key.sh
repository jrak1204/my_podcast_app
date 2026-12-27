#!/usr/bin/env bash
# Make the key that signs Serious Podcasts. Run this once, ever.
#
# Android only installs an update if it is signed with the same key, so keep a
# copy of the key folder somewhere safe (not in this repo: it is public).
#
# Usage:  ./scripts/make_key.sh

set -euo pipefail

KEY_FOLDER="${SERIOUS_KEYS:-E:/Dev/keys}"
KEY="$KEY_FOLDER/serious_podcasts.jks"
SETTINGS="$KEY_FOLDER/serious_podcasts.properties"

KEYTOOL="$(command -v keytool || true)"
[ -z "$KEYTOOL" ] && KEYTOOL="/c/Program Files/Android/Android Studio/jbr/bin/keytool.exe"

if [ -e "$KEY" ] || [ -e "$SETTINGS" ]; then
  echo "There is already a key in $KEY_FOLDER. Nothing was changed." >&2
  exit 1
fi

echo "Choose a password for the signing key: at least 8 letters, digits, - or _."
echo "Nothing shows while you type."
read -rsp "Password: " PASSWORD; echo
if ! [[ "$PASSWORD" =~ ^[A-Za-z0-9_-]{8,}$ ]]; then
  echo "Use at least 8 characters, and only letters, digits, - or _." >&2
  exit 1
fi
read -rsp "Same password again: " AGAIN; echo
if [ "$PASSWORD" != "$AGAIN" ]; then
  echo "The two passwords are different. Nothing was made." >&2
  exit 1
fi

mkdir -p "$KEY_FOLDER"
export PASSWORD
"$KEYTOOL" -genkeypair -keystore "$KEY" -storetype PKCS12 \
  -alias serious_podcasts -keyalg RSA -keysize 4096 -validity 20000 \
  -dname "CN=Serious Podcasts" -storepass:env PASSWORD -keypass:env PASSWORD
printf 'password=%s\n' "$PASSWORD" > "$SETTINGS"

echo
echo "Done. The key is in $KEY_FOLDER."
echo "Copy that folder somewhere safe now, like a USB stick or a password manager."
echo "Without it, the app on your phone can never be updated."
