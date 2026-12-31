#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
json_jar="${1:?Usage: test-core.sh /path/to/org.json.jar}"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
for kind in technology building fate; do
  node "$root/ios/Scripts/generate_${kind}_fixtures.cjs" "$root" "$tmp/${kind}_reference.json"
done
node "$root/android/scripts/generate_detail_fixtures.cjs" "$root" "$tmp"
javac -cp "$json_jar" -d "$tmp" "$root/android/app/src/main/java/com/palmontools/app/Engine.java" "$root/android/app/src/main/java/com/palmontools/app/ProgressCodec.java" "$root/android/app/src/main/java/com/palmontools/app/CatalogValidator.java" "$root/android/app/src/main/java/com/palmontools/app/CatalogUpdates.java" "$root/android/scripts/GoldenTest.java" "$root/android/scripts/CatalogTest.java" "$root/android/scripts/CodecTest.java" "$root/android/app/src/main/java/com/palmontools/app/DisplayFormats.java" "$root/android/scripts/DisplayTest.java" "$root/android/scripts/InteropTest.java"
java -cp "$tmp:$json_jar" com.palmontools.app.GoldenTest "$root" "$tmp"
java -cp "$tmp:$json_jar" com.palmontools.app.CodecTest "$root"
java -Xmx1g -cp "$tmp:$json_jar" com.palmontools.app.CatalogTest "$root"

java -cp "$tmp:$json_jar" com.palmontools.app.DisplayTest
java -cp "$tmp:$json_jar" com.palmontools.app.InteropTest "$root" "$tmp"
node "$root/android/scripts/verify_web_interop.cjs" "$root" "$tmp"
java -cp "$tmp:$json_jar" com.palmontools.app.InteropTest "$root" "$tmp" web
python3 "$root/android/scripts/audit-locales.py" "$root"
