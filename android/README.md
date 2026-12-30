# Palmon Tools for Android — 0.1.0 (build 1)

Native Android development preview, based on the accepted iOS 1.0.0 build 25 (commit 620943f2c83a2fd0da4a512a9fc460ba47df4af3). The iOS and web code are not changed.

## Run
Open the **android** directory in Android Studio (JDK 17+; Android SDK 35).
Run the app on a device/emulator (minimum Android 8.0/API 26). From a terminal with the SDK installed:
```sh
cd android
./gradlew assembleDebug
```
The Gradle build copies shared canonical data, UI translations and the existing app icon from the repository. No separate game catalog copy is committed. A fresh checkout of the complete repository is required.

## Core parity
Run from the root with Java 17+, Node.js and the Maven org.json 20240303 JAR:
```sh
android/scripts/test-core.sh /path/to/json-20240303.jar
```
24 golden scenarios compare actual Java calculations against the existing iOS fixtures and the pinned generated web building reference. This is not a native UI or device test.

## Scope
- Native Java Android Activity/View UI; no WebView or game integration.
- Offline technology, buildings and achievement calculators; researched-level bonuses, per-slot targets and progress dashboard.
- Local profiles, language selection with existing seven iOS translation tables, profile backup/restore through Android's document picker.
- No network permission, account, ads, analytics or monetization.
- Preview only: full iOS UI/design and localized modifier/help text, profile and legacy import/export parity, catalog update validation and rollback, accessibility, tablet and real-device QA are outstanding. Do not publish this build.

See [Android handover](../docs/android/CURRENT_HANDOVER.md) for precise acceptance status.
