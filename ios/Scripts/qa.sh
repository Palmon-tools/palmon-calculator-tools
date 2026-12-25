#!/usr/bin/env bash
# Run from any directory in a complete checkout. Building reference stays temporary.
set -euo pipefail
cd "$(dirname "$0")/../.."
if [[ $# -gt 1 || ( $# -eq 1 && "$1" != --static-only ) ]]; then
  echo "Usage: bash ios/Scripts/qa.sh [--static-only]" >&2; exit 2
fi
python3 ios/Scripts/verify_premium_design.py
python3 ios/Scripts/verify_release.py
python3 ios/Scripts/verify_input_help.py
python3 ios/Scripts/validate_canonical_catalogs.py
python3 ios/Scripts/verify_catalog_presentation.py
python3 ios/Scripts/verify_web_baseline.py
python3 ios/Scripts/verify_web_release.py
if [[ ${1:-} == --static-only ]]; then
  echo 'Static checks complete; Swift tests and Xcode build not run.'
  exit 0
fi
fixture_dir=$(mktemp -d)
trap 'rm -rf "$fixture_dir"' EXIT
node ios/Scripts/generate_building_fixtures.cjs . "$fixture_dir/building_reference.json"
PALMON_BUILDING_FIXTURE="$fixture_dir/building_reference.json" swift test --package-path ios/Packages/PalmonCore
# Use Xcode for the app build and simulator/device UI checklist in PREMIUM_DESIGN.md.
echo 'Swift tests complete. Next: build PalmonTools in Xcode and follow the manual release gate.'
