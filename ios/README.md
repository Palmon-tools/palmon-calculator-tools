# Palmon Tools — iOS

Native, noncommercial iPhone/iPad companion. M11.4 community-beta update prepared (v1.0.0, build 25; native preflight, signed archive and TestFlight upload pending; no public App Store submission). All three calculators, local profiles, catalog updates, seven languages and contextual help are implemented. Build 18 accepted; build 20 added the confirmed permanent bundle identifier, support contact and anonymized S9 to the build 19 release assets and preflight checks. Build 21 updates the original app icon to a friendly teal/gold planning mascot. See [TestFlight preparation](../docs/ios/TESTFLIGHT.md).

## Open in Xcode

1. Clone the existing repository (or use your clean local checkout).
2. Fetch and check out branch `feature/ios-m6-1-premium-design`; never copy these files into main directly.
3. Verify that the branch includes `ios/` and `docs/ios/` at the repository root.
4. Open `ios/PalmonTools.xcodeproj`. Select the shared **PalmonTools** scheme and an installed iOS 17+ simulator. Build/run.
5. Before updating from the old identifier, export all profiles. Select your Apple development team in Signing & Capabilities. The confirmed permanent bundle ID is `com.palmontools.app`; this opens a new app container, so restore the backup into the new installation.

The project uses the iOS 17 deployment target and Swift 5.9 language features; an appropriate Xcode/iOS SDK is required. No external Swift package dependencies. The exact Xcode version must be recorded after a successful build. An original app icon and privacy manifest are embedded. Production signing is not configured. Build 8 bundles existing repository icons for development; release rights remain subject to review. The three root catalog JSONs are copied by Xcode as resources; data files are not duplicated in git.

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

See [TestFlight preparation](../docs/ios/TESTFLIGHT.md) for the current gate and [CURRENT_HANDOVER](../docs/ios/CURRENT_HANDOVER.md) for historical milestones.

## Build 2 troubleshooting (Xcode 26.2 simulator)

Close the project, fetch the branch with `git pull --ff-only`, reopen Xcode, resolve package versions from File > Packages, then clean the build folder and run on the chosen simulator. Debug builds use the active architecture and temporarily opt out of explicit Swift modules in the app target; package tests remain separate. If the build still fails, report the full build log and output of `swift test --package-path ios/Packages/PalmonCore`. The Build 2 correction was verified by Marcel; the Debug workaround is retained until later QA.

## M1 languages

English, German, Japanese, Korean, Simplified Chinese, Traditional Chinese, and Thai are selectable via the system app language. Translation review and in-app language preference are deferred to M6. The canonical game catalog retains source names. Build 9 uses the repository game-name translations; unknown resource labels retain provisional translations. Original-name search remains available.

## Technology reference tests

To regenerate the fixture from the pinned web calculator, run `node ios/Scripts/generate_technology_fixtures.cjs`. The script rejects a changed web blob; do not overwrite goldens without reviewing new web semantics. Run the package suite (expected 17 XCTest cases). The app locally saves technology progress and modifiers; legacy JSON export/import is level-only.

## Building reference tests (M3)

Run `node ios/Scripts/generate_building_fixtures.cjs` to regenerate the nine pinned Web reference scenarios (73 slots each), including exact screenshot modifiers, Armigo Hut 31.1→35, and compact duration strings. Expected package total: 26 XCTest cases. M3 native build/acceptance pending. Building progress uses a separate atomic local file. Import/export includes levels and _targets, not modifiers. Resource output uses M and B only; tap for the full number.

Build 6: compact time format now matches web; tap time totals to see the full elapsed duration.

## Achievement reference tests (M4)

Run `node ios/Scripts/generate_fate_fixtures.cjs` to recreate nine pinned Web scenarios, including 39 per-Fate results each, totals and filters. Expected native package suite: 33 XCTest cases. Stage progress is atomically saved and can be manually imported/exported as a group-ID-to-stage JSON object (same shape as web localStorage). Build 7 accepted by Marcel (33/33 XCTest and manual checks).

## M4.1 presentation checks

Run `python3 ios/Scripts/verify_catalog_presentation.py` from the repository root. The check verifies the 600 game-name keys per locale and the existing icon references. See the M4.1 manual acceptance section of CURRENT_HANDOVER. Build 9 uses the game-provided translation table, including its recorded fallbacks. Resource-name translations not present in the table remain provisional. Run `python3 ios/Scripts/import_game_translations.py` from the repository root whenever translations.json changes, then run the presentation validator.
