#!/usr/bin/env bash
# Run on a Mac with Swift 5.9+ and Java 17+; no iOS project changes.
set -euo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
json_jar="${1:?Usage: verify_swift_interop.sh /path/to/org.json.jar}"
json_jar="$(cd "$(dirname "$json_jar")" && pwd)/$(basename "$json_jar")"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/classes" "$tmp/SwiftCheck/Sources/SwiftCheck"
java_src="$root/android/app/src/main/java/com/palmontools/app"
javac -cp "$json_jar" -d "$tmp/classes" "$java_src/Engine.java" "$java_src/ProgressCodec.java" "$root/android/scripts/"{GoldenTest,CodecTest,InteropTest}.java
java -cp "$tmp/classes:$json_jar" com.palmontools.app.InteropTest "$root" "$tmp"
# Symlink avoids inserting a potentially quoted absolute checkout path into Swift manifest.
ln -s "$root/ios/Packages/PalmonCore" "$tmp/PalmonCore"
cat > "$tmp/SwiftCheck/Package.swift" <<'SWIFT'
// swift-tools-version: 5.9
import PackageDescription
let package = Package(name: "SwiftCheck", platforms: [.macOS(.v13)],
 dependencies: [.package(path: "../PalmonCore")],
 targets: [.executableTarget(name: "SwiftCheck", dependencies: [.product(name: "PalmonCore", package: "PalmonCore")])])
SWIFT
cat > "$tmp/SwiftCheck/Sources/SwiftCheck/main.swift" <<'SWIFT'
import Foundation
import PalmonCore
let root = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
let dir = URL(fileURLWithPath: CommandLine.arguments[2], isDirectory: true)
let catalog = try CatalogLoader.load(directory: root)
let store = ProfileLibraryStore(directory: dir)
let original = try store.decodeBackup(Data(contentsOf: dir.appendingPathComponent("android-backup.json")))
try original.verifyCompatibility(with: catalog)
let encoded = try store.encodeBackup(original)
try encoded.write(to: dir.appendingPathComponent("swift-backup.json"))
let decoded = try store.decodeBackup(encoded)
guard decoded == original else { fatalError("Swift profile roundtrip differs") }
print("PASS: actual Swift decoder and catalog compatibility, encoder and equality.")
SWIFT
swift run --package-path "$tmp/SwiftCheck" SwiftCheck "$root" "$tmp"
java -cp "$tmp/classes:$json_jar" com.palmontools.app.InteropTest "$root" "$tmp" verify
