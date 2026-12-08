#!/usr/bin/env bash
#
# Creates the Android release signing key, once, and prints the two values to
# paste into the repository's GitHub secrets.
#
# Why once, and not in CI: Android only installs an update over an existing app
# when the new APK is signed with the same key as the one already there. A key
# generated fresh on every run would make each APK a different app, and the
# phone would refuse every update until the old one was uninstalled.
#
# Usage, from the project root (the folder holding pubspec.yaml):
#
#   tool/make_android_keystore.sh
#
# It writes todo-tasks-release.jks and todo-tasks-release.jks.base64 into the
# folder you run it from, both ignored by git. Keep the .jks somewhere safe:
# losing it means every future APK is a new app to the phone.

set -euo pipefail

keytool_bin="${KEYTOOL:-keytool}"
if ! command -v "$keytool_bin" >/dev/null 2>&1; then
  echo "keytool was not found. Install a JDK 17 (for example Temurin) and run this again." >&2
  exit 1
fi

keystore="todo-tasks-release.jks"
if [ -e "$keystore" ]; then
  echo "$keystore already exists here. Move it away first if you really mean to replace it:" >&2
  echo "replacing it makes every APK built before now impossible to update over." >&2
  exit 1
fi

password="${KEYSTORE_PASSWORD:-}"
if [ -z "$password" ]; then
  password=$(openssl rand -base64 24 | tr -d '/+=' | cut -c1-24)
fi

"$keytool_bin" -genkeypair \
  -keystore "$keystore" \
  -storetype PKCS12 \
  -alias todo-tasks \
  -keyalg RSA \
  -keysize 2048 \
  -validity 10000 \
  -storepass "$password" \
  -keypass "$password" \
  -dname "CN=Todo Tasks, OU=Android, O=Ahmed Shaban, L=Cairo, C=EG"

base64 -w0 "$keystore" > "$keystore.base64" 2>/dev/null \
  || base64 "$keystore" | tr -d '\n' > "$keystore.base64"

cat <<EOF

Done. Two things to add, at
https://github.com/ahmedshaban-blip/todo-tasks/settings/secrets/actions :

  1. Name: ANDROID_KEYSTORE_BASE64
     Value: the whole contents of $keystore.base64 (one long line)

  2. Name: ANDROID_KEYSTORE_PASSWORD
     Value: $password

The workflow uses the same password for the key and the store, and the alias is
fixed at "todo-tasks", so those two secrets are all it needs.

Keep $keystore and this password somewhere you will still have them in a year.
The base64 file can be deleted once the secret is saved; the .jks cannot be
recreated, and without it no future APK can update this one.
EOF
