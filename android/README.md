# Palmon Tools for Android — 1.0.0-rc.3 (build 8, planned)

Native Android functional parity preview, based on the accepted iOS 1.0.0 build 25 (commit 620943f2c83a2fd0da4a512a9fc460ba47df4af3). The iOS and web code are not changed.

## Run
Open the **android** directory in Android Studio (JDK 17+; Android SDK 36).
Run the app on a device/emulator (minimum Android 8.0/API 26). From a terminal with the SDK installed:
```sh
cd android
./gradlew assembleDebug
```
The Gradle build copies shared canonical data, UI translations and the existing app icon from the repository. The build also bundles the shared iOS design/resource artwork and existing catalog icons. No separate game catalog copy is committed. A fresh checkout of the complete repository is required.

## Core parity
Run from the root with Java 17+, Node.js and the Maven org.json 20240303 JAR:
```sh
android/scripts/test-core.sh /path/to/json-20240303.jar
```
All 24 golden scenarios are regenerated directly from the pinned web calculators (6 research, 9 building, 9 fate); additionally 52,605 level cost/time comparisons use the original website helpers, and bonus factors, 23 codec checks and 33 catalog integrity/lifecycle checks are verified. This is not a native UI or device test.

## Scope
- Native Java Android Activity/View UI; no WebView or game integration.
- Offline technology, buildings and achievement calculators; researched-level bonuses, per-slot targets and progress dashboard.
- Local profiles, language selection with existing seven iOS translation tables, profile backup/restore through Android's document picker.
- Android INTERNET permission solely for automatic (default enabled, user-controlled) and manual public catalog downloads from the same fixed HTTPS GitHub raw endpoint as iOS. No accounts, ads, analytics or monetization; profiles are never uploaded.
- Preview only: iOS-inspired Midnight/Daylight UI, illustrated dashboard, calculators, level details and prerequisites, modifier choices/help screenshots, legacy imports/exports, validated profile backups and legal/support links implemented. Manifest-verified catalog updates with immutable commit downloads, strict schema/semantic validation, profile compatibility checks, atomic persistence and offline rollback are implemented. An actual network download, real Android UI acceptance, actual iOS/Android backup roundtrip, accessibility and tablet acceptance remain outstanding. Do not publish this build.

A5.1 Build 5 visual design accepted. Build 6 A6 user device acceptance received. Recovered Build 6 source requires a fresh full build and regression run before release; see handover and A6 checklist.

See [Android handover](../docs/android/CURRENT_HANDOVER.md) for precise acceptance status.

SDK-only preview build (if the Gradle plugin cannot resolve): see `scripts/build-sdk-preview.sh`. Provide ANDROID_HOME and a persistent PALMON_DEBUG_KEYSTORE (Android debug alias/password). Never commit the keystore. Build 1 used a temporary different key: export profiles before uninstalling if Android refuses the update.

A7: API 36 release candidate configuration prepared. Build 8 requires a fresh build and device validation. Release signing via Android Studio or local PALMON_UPLOAD_* environment variables (see [A7 plan](../docs/android/A7_RELEASE_PLAN.md)). Never use debug signing for Play. Export existing Build 6 profiles before reinstalling with a different signature.

## A7 local verification
On a full clean checkout with Android SDK Platform 36, Build-Tools 36.0.0 or 35.0.0, JDK 17+, Node.js, Python 3, and org.json 20240303:
```sh
android/scripts/qa-release.sh /absolute/path/json-20240303.jar
```
The report is in `android/build/a7-qa/build8-qa.log` and generated packages are in `android/app/build/outputs/`. A passing script is not a Play release approval: complete real Android 16 + older device tests, signed bundle validation and Play internal testing. Never send or commit the upload key or passwords.

## Build 8 research interaction regression
After the full QA script passes, exercise rapid +/− taps, direct level selection, completion/hide filters, expanded resources, automatic research bonuses, max/reset tree, and restart/profile persistence in both themes. Check that the selected tree stays in place and the header and navigation do not flicker. Test the original reproduction in Rally & Attack and a bonus-granting Development technology. Also smoke-test building levels and achievement stages; their UI implementation was not changed by this patch. Do not upload until the device regression passes.
