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
# Verify the actual compiled plist, not just Xcode's source setting.
[[ "$(plutil -extract UIApplicationSceneManifest.UIApplicationSupportsMultipleScenes raw -o - "$app/Info.plist")" == false ]]
python3 - "$app/Info.plist" <<'PY'
import plistlib
import sys
with open(sys.argv[1], 'rb') as f:
    info = plistlib.load(f)
assert info['UIApplicationSceneManifest']['UIApplicationSupportsMultipleScenes'] is False
assert set(info['UIDeviceFamily']) == {1, 2}
assert not info.get('UIRequiresFullScreen', False)
assert set(info['UISupportedInterfaceOrientations~ipad']) == {
    'UIInterfaceOrientationPortrait', 'UIInterfaceOrientationPortraitUpsideDown',
    'UIInterfaceOrientationLandscapeLeft', 'UIInterfaceOrientationLandscapeRight',
}
print('PASS: compiled single-scene setting, both device families and all iPad orientations.')
PY
[[ "$(plutil -extract CFBundleShortVersionString raw -o - "$app/Info.plist")" == 1.0.0 ]]
[[ "$(plutil -extract CFBundleVersion raw -o - "$app/Info.plist")" == 25 ]]
echo 'Release simulator build + compiled resources and version 1.0.0 (25) passed. Next: confirm signing, archive and distribution approval with the project owner.'
