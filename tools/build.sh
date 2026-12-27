#!/bin/sh
# tools/build.sh apk   -> build/sixty-second-city-test.apk   (debug key, always test ads)
# tools/build.sh aab   -> build/sixty-second-city-release.aab (upload key from keystore.properties)
# Needs: godot 4.7.2 on PATH, ANDROID_HOME, JDK 17+, and tools/setup_android.py run once.
set -e
cd "$(dirname "$0")/.."
: "${ANDROID_HOME:?set ANDROID_HOME}"
export ANDROID_HOME
mkdir -p build
cfg="${XDG_CONFIG_HOME:-$HOME/.config}/godot"; mkdir -p "$cfg"
java=${JAVA_HOME:-$(dirname "$(dirname "$(readlink -f "$(command -v javac)")")")}
[ -f "$HOME/.android/debug.keystore" ] || { mkdir -p "$HOME/.android"; keytool -genkeypair -keystore "$HOME/.android/debug.keystore" -storepass android -keypass android -alias androiddebugkey -dname "CN=Android Debug,O=Android,C=US" -keyalg RSA -keysize 2048 -validity 10000; }
cat > "$cfg/editor_settings-4.7.tres" <<T
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/android_sdk_path = "$ANDROID_HOME"
export/android/java_sdk_path = "$java"
export/android/debug_keystore = "$HOME/.android/debug.keystore"
export/android/debug_keystore_user = "androiddebugkey"
export/android/debug_keystore_pass = "android"
T
case "$1" in
apk) godot --headless --export-debug "Test APK" build/sixty-second-city-test.apk ;;
aab)
	[ -f keystore.properties ] || { echo "keystore.properties is missing: see docs/RELEASE.md"; exit 1; }
	get() { sed -n "s/^$1=//p" keystore.properties; }
	GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$(cd "$(dirname "$(get file)")" && pwd)/$(basename "$(get file)")"
	GODOT_ANDROID_KEYSTORE_RELEASE_USER=$(get alias)
	GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=$(get password)
	export GODOT_ANDROID_KEYSTORE_RELEASE_PATH GODOT_ANDROID_KEYSTORE_RELEASE_USER GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD
	godot --headless --export-release "Play Store AAB" build/sixty-second-city-release.aab ;;
*) echo "usage: tools/build.sh apk|aab"; exit 2 ;;
esac
