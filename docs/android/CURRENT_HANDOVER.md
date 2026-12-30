# Palmon Tools Android — current handover

Baseline: accepted iOS 1.0.0 Build 25, commit 620943f2c83a2fd0da4a512a9fc460ba47df4af3.
Android 0.1.0 Build 1, package com.palmontools.app. This is an independent development preview, NOT a Play Store release.

## Implementation and decisions
- Same repository; Android project under android/, no modifications to iOS or web production.
- Native Java 17 platform views and Android Gradle Plugin 8.7.3; minSdk 26, compile/target 35 for this preview. No third-party runtime dependencies. Revalidate target SDK policy before distribution.
- Shared root JSON catalogs, iOS translations and existing launcher art copied at build. Programmatically styled dark native UI; rework adaptive layouts, theming, icons and visual fidelity to accepted iOS screens.
- All three calculation engines ported from the accepted Swift code. 24/24 goldens passed on JDK 21 + JSON-java 20240303: six technology scenarios comparing all tree subtotals, nine building scenarios comparing all 65 slots, nine achievement scenarios comparing all 36 fates. Source data validation is preliminary, not yet equivalent to the Swift CatalogValidator.
- Local profiles use a versioned JSON shape aligned with iOS, stored in app-private SharedPreferences; Android system backup disabled. Backup/restore via explicit file chooser, basic structural validation only. Full cross-platform roundtrip, modifier normalization, compatibility validation, corruption/recovery and legacy files remain release blockers.
- All seven UI language dictionaries reused; some labels and modifier controls remain English/developer keys, not localized feature parity. No automatic catalog updates or networking yet.

## Roadmap / acceptance
| Milestone | Status |
| --- | --- |
| A0: Android project, offline catalog and navigation | Implemented; device acceptance pending |
| A1: three calculation engines and basic calculator screens | Implemented; 24 core golden scenarios passed |
| A2: profile storage, dashboard, backup/restore | Preliminary implementation; validation and migration tests pending |
| A3: exact iOS feature/UI parity | Pending — level details, prerequisites, modifier help, icon mapping, import/export, profile rename/delete, native tablet and light appearance |
| A4: data update parity | Pending — signed/hashed manifest checks and validated offline fallback, profile compatibility, staged rollback |
| A5: QA | Pending — actual device/emulator smoke checks, locale quality, numeric formats, accessibility, rotation, persistence, offline startup, parity |
| A6: Play Store | Pending — distribution rights for Android, current provider privacy disclosures, target SDK, signing and Play Console metadata, user acceptance |

## Manual smoke test
1. Install debug APK on Android phone; confirm launch and no crash, home shows version and progress.
2. Open all three tools; edit tech level, choose independent building level and decimal target, select fate stage VI.
3. Restart offline and verify progress is retained. Switch profiles and languages. Export and restore a test backup.
4. Verify small phone and tablet, TalkBack, large fonts, back navigation and landscape.
5. Compare against iOS Build 25 with identical data and modifiers. Record OS, device and screenshots before acceptance.

## Build 1 verification — 2026-12-30
- JDK 21 compiled the native sources against the official Android SDK API 35. Android build-tools 35.0.0 (AAPT2, D8, zipalign, apksigner) produced a debug-signed APK; signature verified (v2 and v3), package/version/launchable activity verified using aapt. No runtime/device launch was performed.
- Full Gradle assembleDebug failed in this environment at AGP dependency resolution (plugin marker could not be resolved); it has not been validated through Android Studio. Gradle wrapper 8.9 generated. Debug key is temporary and not included in the repository; the APK is for disposable testing only.
- No changes to the iOS or web production sources.
