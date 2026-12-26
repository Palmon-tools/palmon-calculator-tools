#!/usr/bin/env bash
# Xcode on macOS only. No signing, archive, or upload; preserves the development app.
set -euo pipefail
cd "$(dirname "$0")/../.."
if [[ $# -gt 1 || ( $# -eq 1 && "$1" != --web-release ) ]]; then
  echo 'Usage: bash ios/Scripts/testflight_preflight.sh [--web-release]' >&2; exit 2
fi
if [[ "$(uname -s)" != Darwin ]]; then
  echo 'Run this script on your Mac with Xcode 26 or newer.' >&2; exit 2
fi
command -v xcodebuild >/dev/null
xcodebuild -version
sdk="$(xcodebuild -version -sdk iphoneos SDKVersion)"
major="${sdk%%.*}"
if [[ ! "$major" =~ ^[0-9]+$ || "$major" -lt 26 ]]; then
  echo "Select Xcode with iOS 26+ SDK; found $sdk." >&2; exit 2
fi
bash ios/Scripts/qa.sh "$@"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
xcodebuild -project ios/PalmonTools.xcodeproj -scheme PalmonTools \
  -configuration Release -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath "$work" CODE_SIGNING_ALLOWED=NO build
app="$work/Build/Products/Release-iphonesimulator/PalmonTools.app"
test -f "$app/PrivacyInfo.xcprivacy"
plutil -lint "$app/PrivacyInfo.xcprivacy"
test -f "$app/Assets.car"
[[ "$(plutil -extract ITSAppUsesNonExemptEncryption raw -o - "$app/Info.plist")" == false ]]
[[ "$(plutil -extract CFBundleShortVersionString raw -o - "$app/Info.plist")" == 1.0.0 ]]
[[ "$(plutil -extract CFBundleVersion raw -o - "$app/Info.plist")" == 24 ]]
echo 'Release simulator build + compiled resources and version 1.0.0 (24) passed. Next: confirm signing, archive and distribution approval with the project owner.'
