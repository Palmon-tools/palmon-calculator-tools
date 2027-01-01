#!/usr/bin/env bash
# Run in a COMPLETE checkout on a trusted local machine with Android SDK 36.
# Does not publish or create an upload key. Stop on any failure.
set -euo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
json_jar="${1:?Usage: android/scripts/qa-release.sh /absolute/path/json-20240303.jar}"
test -f "$json_jar" || { echo "Missing org.json JAR: $json_jar"; exit 1; }
json_jar="$(cd "$(dirname "$json_jar")" && pwd)/$(basename "$json_jar")"
for cmd in java javac node python3 git; do command -v "$cmd" >/dev/null || { echo "Missing $cmd"; exit 1; }; done
sdk="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
if [[ -z "$sdk" && -d "$HOME/Library/Android/sdk" ]]; then sdk="$HOME/Library/Android/sdk"; fi
[[ -n "$sdk" && -f "$sdk/platforms/android-36/android.jar" ]] || { echo 'Install Android SDK Platform 36 via Android Studio SDK Manager and set ANDROID_HOME.'; exit 1; }
export ANDROID_HOME="$sdk"
buildtools=""
for candidate in 36.0.0 35.0.0; do
    if [[ -x "$sdk/build-tools/$candidate/aapt" && -x "$sdk/build-tools/$candidate/apksigner" ]]; then
        buildtools="$sdk/build-tools/$candidate"; break
    fi
done
[[ -n "$buildtools" ]] || { echo 'Install Android SDK Build-Tools 36.0.0 or 35.0.0.'; exit 1; }
for path in techtrees_final.json buildings_final.json fates_final.json catalog_manifest.json translations.json android/gradlew android/gradle/wrapper/gradle-wrapper.jar ios/Scripts/generate_technology_fixtures.cjs ios/App/Resources; do
    [[ -e "$root/$path" ]] || { echo "Incomplete checkout: $path"; exit 1; }
done
status="$(git -C "$root" status --porcelain --untracked-files=no)"
[[ -z "$status" ]] || { echo 'Tracked files are modified. Commit or review them before producing release evidence.'; exit 1; }
report="$root/android/build/a7-qa"
mkdir -p "$report"
log="$report/build8-qa.log"
# Use a dedicated report directory outside app/build so Gradle clean cannot erase it.
# Do not call root clean while logging to root/build; clean only the app.
{
    echo "Commit: $(git -C "$root" rev-parse HEAD)"
    date -u
    java -version
    node --version
    echo '=== Store text checks ==='
    python3 "$root/android/scripts/check-store-listing.py"
    echo '=== Website parity and codec/catalog tests ==='
    "$root/android/scripts/test-core.sh" "$json_jar"
    echo '=== Gradle release lint, APK and AAB ==='
    (cd "$root/android"; ./gradlew --no-daemon :app:clean :app:lintRelease :app:assembleDebug :app:bundleRelease)
    apk="$root/android/app/build/outputs/apk/debug/app-debug.apk"
    aab="$root/android/app/build/outputs/bundle/release/app-release.aab"
    [[ -f "$apk" && -f "$aab" ]] || { echo 'Expected APK or AAB missing'; exit 1; }
    echo '=== APK metadata and integrity ==='
    "$buildtools/apksigner" verify --verbose "$apk"
    badging="$("$buildtools/aapt" dump badging "$apk")"
    printf '%s\n' "$badging" | head -15 || true
    grep -Fq "name='com.palmontools.app' versionCode='8' versionName='1.0.0-rc.3'" <<< "$badging"
    grep -Fq "sdkVersion:'26'" <<< "$badging"
    grep -Fq "targetSdkVersion:'36'" <<< "$badging"
    python3 "$root/android/scripts/verify_apk.py" "$root" "$apk"
    echo '=== AAB payload (not a release signature verification) ==='
    python3 "$root/android/scripts/verify-aab.py" "$root" "$aab"
    echo "APK: $apk"
    echo "AAB: $aab"
    echo 'PASS: website parity, Gradle lint/build, APK/AAB payload. Actual device QA, AAB signature and Play validation still required.'
} 2>&1 | tee "$log"
