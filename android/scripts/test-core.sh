#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
json_jar="${1:?Usage: test-core.sh /path/to/org.json.jar}"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
node "$root/ios/Scripts/generate_building_fixtures.cjs" "$root" "$tmp/building_reference.json"
javac -cp "$json_jar" -d "$tmp" "$root/android/app/src/main/java/com/palmontools/app/Engine.java" "$root/android/scripts/GoldenTest.java"
java -cp "$tmp:$json_jar" com.palmontools.app.GoldenTest "$root" "$tmp/building_reference.json"
