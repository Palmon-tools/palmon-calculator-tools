# Palmon Tools — iOS

Native, noncommercial iPhone/iPad companion. M0 preview (v0.1.0, build 2). The three calculators, data loading and player profiles are not implemented yet.

## Open in Xcode

1. Clone the existing repository (or use your clean local checkout).
2. Fetch and check out branch `feature/ios-m0-foundation`; never copy these files into main directly.
3. Verify that the branch includes `ios/` and `docs/ios/` at the repository root.
4. Open `ios/PalmonTools.xcodeproj`. Select the shared **PalmonTools** scheme and an installed iOS 17+ simulator. Build/run.
5. For a real device, select your Apple development team in Signing & Capabilities and use a unique development bundle ID. The checked-in ID `com.example.palmontools` is a placeholder, not a production decision.

The project uses the iOS 17 deployment target and Swift 5.9 language features; an appropriate Xcode/iOS SDK is required. No external Swift package dependencies. The exact Xcode version must be recorded after a successful build. No production signing, app icon, game artwork or data assets have been added to the app yet.

## Checks from repo root

```bash
python3 ios/Scripts/verify_web_baseline.py
swift test --package-path ios/Packages/PalmonCore
xcodebuild -project ios/PalmonTools.xcodeproj -scheme PalmonTools -showdestinations
xcodebuild -project ios/PalmonTools.xcodeproj -scheme PalmonTools \
  -configuration Debug -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO build
```

The Python check needs Python 3 and Node.js. It regenerates the website in a temporary directory, compares bytes with the current checkout, and runs isolated JS smoke assertions. It never writes the repository's existing web files. Swift package tests are run separately from the app scheme: that scheme does not have an app test target yet.

See [CURRENT_HANDOVER](../docs/ios/CURRENT_HANDOVER.md) for milestones and acceptance.

## Build 2 troubleshooting (Xcode 26.2 simulator)

Close the project, fetch the branch with `git pull --ff-only`, reopen Xcode, resolve package versions from File > Packages, then clean the build folder and run on the chosen simulator. Debug builds use the active architecture and temporarily opt out of explicit Swift modules in the app target; package tests remain separate. If the build still fails, report the full build log and output of `swift test --package-path ios/Packages/PalmonCore`. This correction is not yet verified by a native build.
