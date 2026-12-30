#!/usr/bin/env bash
# Run from any directory in a complete checkout. Building reference stays temporary.
set -euo pipefail
cd "$(dirname "$0")/../.."
static_only=false
web_mode=auto
for arg in "$@"; do
  case "$arg" in
    --static-only) static_only=true ;;
    --web-release) web_mode=release ;;
    *) echo "Usage: bash ios/Scripts/qa.sh [--static-only] [--web-release]" >&2; exit 2 ;;
  esac
done
python3 ios/Scripts/verify_premium_design.py
python3 ios/Scripts/verify_release.py
python3 ios/Scripts/verify_input_help.py
python3 ios/Scripts/validate_canonical_catalogs.py
python3 ios/Scripts/verify_catalog_presentation.py
python3 ios/Scripts/verify_web_baseline.py
python3 ios/Scripts/test_verify_web_release.py
python3 ios/Scripts/verify_web_release.py --mode "$web_mode"
# Manually regenerate the pinned web references in a temporary directory.
# Never rewrite committed fixtures during QA; deliberate formula changes require review.
fixture_dir=$(mktemp -d)
trap 'rm -rf "$fixture_dir"' EXIT
reference_dir=ios/Packages/PalmonCore/Tests/PalmonCoreTests/Fixtures
node ios/Scripts/generate_technology_fixtures.cjs . "$fixture_dir/technology_reference.json"
node ios/Scripts/generate_fate_fixtures.cjs . "$fixture_dir/fate_reference.json"
for name in technology_reference.json fate_reference.json; do
  if ! cmp -s "$fixture_dir/$name" "$reference_dir/$name"; then
    echo "Web reference differs from committed $name; review before updating fixtures." >&2
    exit 1
  fi
  echo "PASS: regenerated web reference matches $name"
done
if [[ "$static_only" == true ]]; then
  echo 'Static checks complete; Swift tests and Xcode build not run.'
  exit 0
fi
node ios/Scripts/generate_building_fixtures.cjs . "$fixture_dir/building_reference.json"
PALMON_BUILDING_FIXTURE="$fixture_dir/building_reference.json" swift test --package-path ios/Packages/PalmonCore
# Use Xcode for the app build and simulator/device UI checklist in PREMIUM_DESIGN.md.
echo 'Swift tests complete. Next: build PalmonTools in Xcode and follow the manual release gate.'
