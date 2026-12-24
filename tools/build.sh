#!/bin/sh
# Builds all three versions into build/. The Android key can be replaced through the environment.
set -e
cd "$(dirname "$0")/.."
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="${GODOT_ANDROID_KEYSTORE_RELEASE_PATH:-$HOME/.android/debug.keystore}"
export GODOT_ANDROID_KEYSTORE_RELEASE_USER="${GODOT_ANDROID_KEYSTORE_RELEASE_USER:-androiddebugkey}"
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="${GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD:-android}"
mkdir -p build/web build/windows build/android
godot --headless --import
godot --headless --export-release Web build/web/index.html
sed -i 's/<html lang="en">/<html lang="ru">/' build/web/index.html
godot --headless --export-release "Windows Desktop" build/windows/MeAndYou.exe
godot --headless --export-release Android build/android/MeAndYou.apk
