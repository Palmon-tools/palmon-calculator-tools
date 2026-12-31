#!/usr/bin/env bash
# SDK-only debug build for environments where the Gradle Android plugin cannot be fetched.
# Reuses the caller-provided debug key; never package or commit the keystore.
set -euo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
sdk="${ANDROID_HOME:?Set ANDROID_HOME to an installed Android SDK}"
key="${PALMON_DEBUG_KEYSTORE:?Set PALMON_DEBUG_KEYSTORE to a persistent debug keystore}"
out="${1:?Usage: build-sdk-preview.sh /absolute/path/output.apk}"
[[ "$out" = /* ]] || { echo "Output path must be absolute"; exit 1; }
[[ -f "$key" ]] || { echo "Debug key missing. Generate and retain it before building."; exit 1; }
B="$sdk/build-tools/35.0.0"; api="$(awk '/compileSdk / {print $2; exit}' "$root/android/app/build.gradle")"
target="$(awk '/targetSdk / {print $2; exit}' "$root/android/app/build.gradle")"
J="$sdk/platforms/android-$api/android.jar"
[[ -f "$J" ]] || { echo "Android SDK platform $api missing"; exit 1; }
W="$(mktemp -d)"; trap 'rm -rf "$W"' EXIT
mkdir -p "$W"/{res/drawable-nodpi,res/values,assets/localization,classes,dex,gen}
cp "$root/android/app/src/main/res/values/styles.xml" "$W/res/values/"
cp "$root/ios/App/Assets.xcassets/AppIcon.appiconset/AppIcon.png" "$W/res/drawable-nodpi/palmon_icon.png"
for entry in techtrees_final.json buildings_final.json fates_final.json translations.json catalog_manifest.json tech_icons building_icons palmon_icons help_screenshots; do cp -r "$root/$entry" "$W/assets/"; done
cp -r "$root"/ios/App/Resources/*.lproj "$W/assets/localization/"
cp -r "$root"/ios/App/{DesignArt,ResourceArt} "$W/assets/"
"$B/aapt2" compile --dir "$W/res" -o "$W/res.zip"
sed 's/<manifest /<manifest package="com.palmontools.app" /' "$root/android/app/src/main/AndroidManifest.xml" > "$W/AndroidManifest.xml"
code="$(awk '/versionCode / {print $2; exit}' "$root/android/app/build.gradle")"
version="$(awk '/versionName / {gsub(/\047/,"",$2);print $2;exit}' "$root/android/app/build.gradle")"
"$B/aapt2" link -I "$J" --manifest "$W/AndroidManifest.xml" --min-sdk-version 26 --target-sdk-version "$target" --version-code "$code" --version-name "$version" --debug-mode --java "$W/gen" -A "$W/assets" -o "$W/unsigned.apk" "$W/res.zip"
javac --release 17 -cp "$J" -d "$W/classes" "$root"/android/app/src/main/java/com/palmontools/app/*.java
find "$W/classes" -name '*.class' -print0 | xargs -0 "$B/d8" --min-api 26 --lib "$J" --output "$W/dex"
(cd "$W/dex" && zip -q "$W/unsigned.apk" classes*.dex)
"$B/zipalign" -f -p 4 "$W/unsigned.apk" "$W/aligned.apk"
mkdir -p "$(dirname "$out")"
"$B/apksigner" sign --ks "$key" --ks-pass pass:android --key-pass pass:android --ks-key-alias androiddebugkey --out "$out" "$W/aligned.apk"
"$B/apksigner" verify --verbose "$out"
"$B/aapt" dump badging "$out" | head -15
