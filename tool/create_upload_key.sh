#!/bin/bash
# Creates the Google Play upload key and android/key.properties.
# You type the password here; it is not shown or passed on the command line.
set -euo pipefail
cd "$(dirname "$0")/../android"

KEYTOOL="/Applications/Android Studio.app/Contents/jbr/Contents/Home/bin/keytool"
if [ -e upload-keystore.jks ] || [ -e key.properties ]; then
  echo "A key or key.properties already exists in android/. Nothing changed." >&2
  exit 1
fi

read -r -s -p "New key password (6+ characters): " KEY_PASS; echo
read -r -s -p "Type it again: " AGAIN; echo
[ "$KEY_PASS" = "$AGAIN" ] || { echo "Passwords differ. Nothing changed." >&2; exit 1; }
LC_ALL=C
if [ ${#KEY_PASS} -lt 6 ] || [[ "$KEY_PASS" =~ [^!-~] ]] || [[ "$KEY_PASS" == *\\* ]]; then
  echo "Use 6+ English letters, digits or symbols, with no spaces or backslashes." >&2
  exit 1
fi

umask 077
export KEY_PASS
"$KEYTOOL" -genkeypair -keystore upload-keystore.jks -storetype PKCS12 \
  -alias upload -keyalg RSA -keysize 2048 -validity 10000 \
  -dname "CN=Quadrine, O=Quadrine, C=IN" \
  -storepass:env KEY_PASS -keypass:env KEY_PASS

printf 'storePassword=%s\nkeyPassword=%s\nkeyAlias=upload\nstoreFile=upload-keystore.jks\n' \
  "$KEY_PASS" "$KEY_PASS" > key.properties

echo "Done. Back up android/upload-keystore.jks and your password."
