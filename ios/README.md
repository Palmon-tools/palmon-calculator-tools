# Palmon Tools — iOS

Native, noncommercial iPhone/iPad companion. M4.1 preview (v0.5.1, build 8). All three calculators are implemented and M4.1 awaits native acceptance; multiple profiles remain a future milestone.

## Open in Xcode

1. Clone the existing repository (or use your clean local checkout).
2. Fetch and check out branch `feature/ios-m4-1-assets-localization`; never copy these files into main directly.
3. Verify that the branch includes `ios/` and `docs/ios/` at the repository root.
4. Open `ios/PalmonTools.xcodeproj`. Select the shared **PalmonTools** scheme and an installed iOS 17+ simulator. Build/run.
5. For a real device, select your Apple development team in Signing & Capabilities and use a unique development bundle ID. The checked-in ID `com.example.palmontools` is a placeholder, not a production decision.

The project uses the iOS 17 deployment target and Swift 5.9 language features; an appropriate Xcode/iOS SDK is required. No external Swift package dependencies. The exact Xcode version must be recorded after a successful build. No production signing or app icon is embedded. Build 8 bundles existing repository icons for development; release rights remain subject to review. The three root catalog JSONs are copied by Xcode as resources; data files are not duplicated in git.

## Checks from repo root

```bash
python3 ios/Scripts/verify_web_baseline.py
python3 ios/Scripts/validate_canonical_catalogs.py
swift test --package-path ios/Packages/PalmonCore
xcodebuild -project ios/PalmonTools.xcodeproj -scheme PalmonTools -showdestinations
xcodebuild -project ios/PalmonTools.xcodeproj -scheme PalmonTools \
  -configuration Debug -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO build
```

The Python check needs Python 3 and Node.js. It regenerates the website in a temporary directory, compares bytes with the current checkout, and runs isolated JS smoke assertions. It never writes the repository's existing web files. Swift package tests are run separately from the app scheme: that scheme does not have an app test target yet.

See [CURRENT_HANDOVER](../docs/ios/CURRENT_HANDOVER.md) for milestones and acceptance.

## Build 2 troubleshooting (Xcode 26.2 simulator)

Close the project, fetch the branch with `git pull --ff-only`, reopen Xcode, resolve package versions from File > Packages, then clean the build folder and run on the chosen simulator. Debug builds use the active architecture and temporarily opt out of explicit Swift modules in the app target; package tests remain separate. If the build still fails, report the full build log and output of `swift test --package-path ios/Packages/PalmonCore`. The Build 2 correction was verified by Marcel; the Debug workaround is retained until later QA.

## M1 languages

English, German, Japanese, Korean, Simplified Chinese, Traditional Chinese, and Thai are selectable via the system app language. Translation review and in-app language preference are deferred to M6. The canonical game catalog retains source names. Build 8 adds provisional display translations and original-name search.

## Technology reference tests

To regenerate the fixture from the pinned web calculator, run `node ios/Scripts/generate_technology_fixtures.cjs`. The script rejects a changed web blob; do not overwrite goldens without reviewing new web semantics. Run the package suite (expected 17 XCTest cases). The app locally saves technology progress and modifiers; legacy JSON export/import is level-only.

## Building reference tests (M3)

Run `node ios/Scripts/generate_building_fixtures.cjs` to regenerate the nine pinned Web reference scenarios (73 slots each), including exact screenshot modifiers, Armigo Hut 31.1→35, and compact duration strings. Expected package total: 26 XCTest cases. M3 native build/acceptance pending. Building progress uses a separate atomic local file. Import/export includes levels and _targets, not modifiers. Resource output uses M and B only; tap for the full number.

Build 6: compact time format now matches web; tap time totals to see the full elapsed duration.

## Achievement reference tests (M4)

Run `node ios/Scripts/generate_fate_fixtures.cjs` to recreate nine pinned Web scenarios, including 39 per-Fate results each, totals and filters. Expected native package suite: 33 XCTest cases. Stage progress is atomically saved and can be manually imported/exported as a group-ID-to-stage JSON object (same shape as web localStorage). Build 7 accepted by Marcel (33/33 XCTest and manual checks).

## M4.1 presentation checks

Run `python3 ios/Scripts/verify_catalog_presentation.py` from the repository root. The check verifies the 600 game-name keys per locale and the existing icon references. See the M4.1 manual acceptance section of CURRENT_HANDOVER. The translations are provisional and not official game text.
