# M7 — TestFlight preparation (0.8.0 / build 21)

This build is a technical beta preparation, not a released or approved App Store binary. Build 18 was accepted by the user. Calculations, catalog data and profile format are unchanged. Build 20 adds the restored anonymized S9 help illustration, permanent bundle identifier and shared support/disclaimer information. Web changes are staged on the feature branch, not deployed. Build 21 replaces the original generic calculator icon with an independent, newly generated botanical dragon mascot holding a calculator with a progress graph. No game asset or publisher art is used for the app icon. Existing publisher-derived illustrations and catalog content are unchanged.

## Before distribution — decisions and rights

- [x] Permanent bundle identifier selected: com.palmontools.app.
- [ ] Register it with the correct Apple Developer team. Do not commit credentials or personal signing certificates. Export all profiles from the old identifier before installing Build 20; the new ID starts a separate data container.
- [x] Project owner provided publisher support confirmation permitting completely non-profit, community-driven sharing within the community and use of in-game screenshots, avoiding wording suggesting a publisher product. Owner explicitly authorized the anonymized S9 and release documentation.
- [ ] Before broader distribution, clarify that permission covers the App Store/TestFlight distribution channels as intended and the distinct existing data/translation/icon assets (the supplied support response names screenshots, not all extracted assets or public store distribution). No advertising, monetization, or affiliation claims.
- [x] Public support contact confirmed: kontakt.yutiforge@gmail.com.
- [ ] Finalize public privacy and support URLs and operator information with the actual distribution setup. Do not publish incomplete policy text or assert an affiliation with the publisher.
- [ ] Review Apple privacy questionnaire including GitHub hosting and any provider logs, age-rating questionnaire, encryption/export compliance, and EU trader status based on the actual operator. The app has no advertising/analytics or game sign-in; this fact alone is not a substitute for review.

## Native preflight

On the Mac, in a clean checkout of the feature branch:

    git pull --ff-only
    bash ios/Scripts/testflight_preflight.sh

This runs the existing regression checks, Swift tests and unsigned Release simulator build; verifies that the privacy manifest and compiled asset catalog are present in the built app. Xcode 26 or newer with iOS 26+ SDK is required for Apple's current uploads. iOS 17 deployment target remains unchanged.

Manual on iPhone/iPad: verify icon and launch; all three calculation totals; profile backup/restore; language switch; light/dark; larger text, VoiceOver, rotation and scrolling; offline startup, then automatic/manual catalog update; app privacy note. Retain the successful preflight output. Simulator success is not a device archive or TestFlight acceptance.

## Privacy review

The app target contains PrivacyInfo.xcprivacy: no tracking, no data collection by app code, UserDefaults CA92.1 (appearance/language/update preference), file metadata C617.1 (local data/catalog/size validation) and 3B52.1 (user-selected import files). No third-party SDK is linked. The manifest does not describe the separate website and does not guarantee App Store acceptance.

Catalog downloads use ephemeral URLSession, HTTPS to raw.githubusercontent.com, pinned public catalog file paths and validated size/hash. The app does not send profile contents, identifiers or analytics. The hosting provider may process IP address and connection information; confirm its processing and App Store disclosure requirements. User-selected file export may use iCloud or another destination; system backup settings also apply. The user-confirmed support address is kontakt.yutiforge@gmail.com; privacy URL and operator identity are not yet finalized.

## Draft beta metadata

Name: Palmon Tools
Version: 0.8.0 — build 21
Category: Utilities
Beta description (EN): Plan research, building upgrades and achievement progress with an independent, noncommercial community calculator. Track multiple profiles locally, compare resource requirements and upgrade times, and consult in-app help. No game login required.
Beta description (DE): Plane Forschung, Gebäude-Upgrades und Erfolge mit einem unabhängigen, nichtkommerziellen Community-Rechner. Verwalte mehrere lokale Profile, vergleiche Ressourcen und Upgrade-Zeiten und nutze die integrierten Hilfen. Kein Spielkonto erforderlich.
What to test (EN): Verify results against the web calculator, profile export/import, offline restart, catalog updates, languages, and help on iPhone and iPad. Tell us the device, iOS version, calculator, levels and selected modifiers if results differ.
What to test (DE): Prüfe Ergebnisse gegen den Web-Rechner, Profil-Export/-Import, Offline-Neustart, Katalogupdates, Sprachen und Hilfen auf iPhone/iPad. Bei Abweichungen bitte Gerät, iOS-Version, Rechner, Level und ausgewählte Boni melden. Keine persönlichen Spieldaten nötig.

## First internal beta after the release gates are satisfied

1. Register the permanent identifier in Apple Developer and create the iOS app in App Store Connect with that identifier. Choose a unique SKU; do not assume the app name is available.
2. On the Mac select the PalmonTools target → Signing & Capabilities → actual team and permanent ID. Keep signing automatic. Confirm both Release and Debug identity as appropriate.
3. Choose a real-device/generic iOS destination, Product → Archive. In Organizer inspect archive version, build, identifier and icon; use Generate Privacy Report if available, then validate.
4. Distribute to App Store Connect as an internal-only TestFlight build initially, for the owner alone. Upload only after distribution scope and account setup are confirmed.
5. In App Store Connect, complete applicable processing/export questions, create internal tester group and add the processed build. Install via TestFlight. Internal testers must be eligible App Store Connect users. External testers and App Store release are separate later gates (a new upload will be needed if internal-only).
6. Do not merge main or deploy the website merely because the native beta passed. Align the web publication separately.

Apple references:
- https://developer.apple.com/support/upcoming-requirements/
- https://developer.apple.com/documentation/bundleresources/app-privacy-configuration/nsprivacyaccessedapitypes/nsprivacyaccessedapitype
- https://developer.apple.com/help/app-store-connect/manage-app-information/manage-app-privacy/
- https://developer.apple.com/help/app-store-connect/test-a-beta-version/add-internal-testers/

## Build 22 preparation update

Build 21 is the current internal test. Build 22 is prepared in source only and adds the no-non-exempt-encryption Info.plist declaration. Test on Mac using the same preflight; it additionally inspects the compiled app Info.plist. Review Apple export compliance again if encryption behavior changes. For proposed store metadata, seven locales, website URLs, privacy review and later distribution gates see APP_STORE_RELEASE.md. Do not upload or switch the current test build until the owner is ready. Do not merge main or publish the draft privacy page.

## Build 21 accepted

Owner reports all manual internal checks passed. Build 22 may now proceed to native preflight on Mac; keep current TestFlight build until the new archive has been validated. Build 21 was internal-only. For any later external group or store submission the uploaded build must be eligible for that distribution, and owner approval and rights/privacy gates remain required. See STORE_SCREENSHOTS.md for screenshot preparation.

Build 22 first preflight failed in the building parity fixture due to nonselectable synthetic values. Fixture generator now validates inputs against pinned web selectors, XCTest checks normalization, and calculation source is unchanged. Repeat the full preflight on Mac; 56/56 XCTest and Release simulator verification required.

## Build 22 — native preflight passed

Owner supplied Mac log (25 Dec 2026): 56 XCTest tests, zero failures, all suites passed. Unsigned Release simulator build succeeded with Xcode 26.2/iOS Simulator SDK 26.2; compiled assets, privacy manifest lint and export compliance flag passed. AppIntents metadata extraction skipped because no AppIntents framework is linked. This is native simulator preflight, not a signed device archive or approval of external distribution. Proceed to genuine App Store screenshot capture (STORE_SCREENSHOTS.md), then legal/privacy gates and archive validation.

## 30 Dec 2026 — Build 25 preparation (supersedes historical build instructions)

Version 1.0.0 (25) is prepared after the owner confirmed the candidate manual checks and max-tree confirmation placement. Build 24 is still the distributed community beta. Owner's pre-numbering log confirmed 66 XCTest cases passed and Release simulator build succeeded. Close Xcode, preserve any local signing changes, pull the feature branch, and run `bash ios/Scripts/testflight_preflight.sh --web-release`. Require all tests and compiled version 1.0.0 (25) to pass. In Xcode verify automatic signing/team and com.palmontools.app; archive for a generic iOS device (not a simulator), verify archive version/build, then upload to App Store Connect. Keep existing tester access to Build 24 until the Build 25 processing/review and recovery-disclosure review are complete. No App Store review submission or public release is authorized by this preparation alone.

## R07 — Build 25 TestFlight acceptance (30 Dec 2026)

Owner explicitly confirmed all three final beta checkpoints complete: Build 25 available in existing Fury external group, in-place upgrade retains user data, and feedback/crash check completed. No specific tester count or crash metrics supplied; no independent account inspection. No new build, tester changes, expiration or App Store submission performed. See R07_TESTFLIGHT_ACCEPTANCE.md. Build 25 remains the accepted beta candidate; public release gates are separate.
