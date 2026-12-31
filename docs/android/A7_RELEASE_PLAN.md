# A7 — Google Play release preparation
Date: 2026-12-31. A6 user device acceptance received. Development branch: feature/android-a7-release-prep. No production publication authorized or performed.

## A7.0 — recover and protect source
- Previous tested APK: version 1.0.0-rc.1 (6), SHA256 c3eb38a006a29bf2e4b0ee97f83ad5038cb2b8c05127f35021a1ad07c7d03b90, Library reference preserved. Previous A6 source only committed locally and cleaned with workspace; reconstructed A6 source and tests from prior commands on Build 5 GitHub base. 63 display checks rerun; other tests and binary equivalence still pending.
- A6 prior device acceptance does not prove a new build or restored source. No production merge or iOS/web modifications.
- Debug key lost with prior workspace. Export all profiles from Build 6 before uninstalling/reinstalling another signer, verify exported JSON can restore. Never use temporary debug key for release.

## A7.1 — API 36 and release build
- Proposed candidate: 1.0.0-rc.2, version code 7, applicationId com.palmontools.app, minSdk 26 unchanged. AGP 8.10.1/Gradle 8.11.1/JDK 17+; compile/target 36. Wrapper distribution checksum pinned; refresh wrapper jar/scripts locally with the matching trusted Gradle after validating the existing wrapper.
- API 36 needed since 31 Aug 2026. Target change includes system back handling, edge-to-edge and adaptive windows: test Android 16 back/gesture, landscape/tablet, display cutout, keyboard, 200% font, status/navigation insets, API 26/32 fallback, offline, storage and all locales. Native-only Java app has no NDK or runtime libs; verify produced artifact for native libraries and any applicable 16 KiB requirements.
- Build on user's trusted Android Studio machine with SDK 36. From android/: ./gradlew clean :app:lintRelease :app:assembleDebug :app:bundleRelease. Run android/scripts/test-core.sh /path/to/json-20240303.jar from root and package checks. No CI workflow added. Gradle and API 36 device validation NOT yet executed.
- Use Google Play App Signing with Google-managed app signing key and locally managed upload key. Create RSA upload key on owner's Mac in Android Studio (Generate Signed Bundle / APK > Android App Bundle); keep key and passphrases outside repo, store securely and backup separately. Never share private keys/passwords in chat.
- Alternatively use the four configured PALMON_UPLOAD_* environment variables on the trusted machine. Without credentials an unsigned AAB is not usable in Play; verify final signed AAB with jarsigner and bundletool validate, inspect package/target/version/debuggable/permissions. No signed release AAB exists yet.
- Only a fully validated release candidate may be uploaded to internal test. New signed install differs from debug signer; export before uninstall and restore on Play version. 
- Official: https://support.google.com/googleplay/android-developer/answer/11926878 ; https://developer.android.com/build/releases/agp-8-10-0-release-notes ; https://developer.android.com/about/versions/16/behavior-changes-16 ; https://gradle.org/release-checksums/ ; https://support.google.com/googleplay/android-developer/answer/9842756

## A7.2 — Play account and policy / rights
- Confirm if personal or organization Play Console account, creation date, verification / device verification and payment status. Do not create paid accounts without owner's decision.
- Draft category: App, Tools, free, no advertisements/IAP/donations; no login or restricted access. Confirm developer display name (Yutiforge), distribution countries, age audience, IARC questionnaire responses, applicable EEA trader status, developer verification and publisher asset permission for Android and Play promotional use. Existing game support permission for community/non-profit must cover this distribution and store assets; do not imply official affiliation.
- Data safety evidence: profiles, progress, modifiers stored on device, no accounts, ads or own analytics. INTERNET only; public catalog HTTP requests convey connection metadata to GitHub over HTTPS, no profile values. Do not mark “no data collected/shared” without resolving actual IP/header processing, optional update setting, provider role/retention and Google's data definitions. Explicit user-directed file exports may involve cloud storage; support/test feedback may expose contact information. Review Google Play's diagnostics/feedback and external-link treatment. No account-deletion flow required if app does not support account creation, but confirm declaration; local deletion and backup behavior described. 
- Current privacy and support HTML are iOS-oriented. Draft Android additions in play-store/PRIVACY_ANDROID_DRAFT.md, review, verify factual/legal scope, publish DE and EN before external Play test.
- Official: https://support.google.com/googleplay/android-developer/answer/9859455 ; https://support.google.com/googleplay/android-developer/answer/10787469

## A7.3 — Store listing
- DE/EN copy prepared in play-store/. App name <=30, short <=80, description <=4000 chars. Confirm translated listings for JA, KO, TH, zh-Hans, zh-Hant.
- Existing support, privacy and legal URLs under https://palmon-tools.github.io/palmon-calculator-tools/ (privacy revision pending).
- Prepare 512×512 store icon from authorized existing artwork, 1024×500 feature graphic (RGB PNG/JPEG), 2–8 actual Android phone screenshots plus genuine 7"/10" tablet captures (four each recommended for large screen). Use synthetic profiles, no personal data. Do not reuse iOS screenshots as Android. Show dashboard, research, buildings, achievements, profile and bonus controls. Verify assets rights/format/current release before upload.
- Official: https://support.google.com/googleplay/android-developer/answer/9859152 ; https://support.google.com/googleplay/android-developer/answer/9866151

## A7.4 — Play tracks
- Internal test: owner and small trusted group, actual signed AAB, pre-launch report and regression.
- For personal accounts created after 2023-11-13: run a closed test with at least 12 opted-in testers continuously for 14 days; recruit 20–30 to allow for dropouts. Collect real usage feedback, apply for production access after eligible. Confirm account-specific conditions in console. A6 sideloading doesn't count.
- Public release after production access, reviewed listing and policy declarations, user approval, no high-priority defects, matching catalog snapshots, fresh signed bundle and release notes. Do not assume approval timeline.
- Official: https://support.google.com/googleplay/android-developer/answer/14151465

## Status
* A7.0 recovered and preserved independently; full rebuild pending.
* A7.1 configuration and back callback prepared; build/sign/device verification pending.
* A7.2 policy reviewed, privacy/support draft prepared; owner/console review pending.
* A7.3 DE/EN text drafted; actual Android captures, store art and localized listings pending.
* A7.4 account type, closed-test setup, upload and public release pending.

## A7 next preparation update
Owner believes the Play account is personal and created after 2023; verify in dashboard. Plan for closed test threshold. Store descriptions and draft release notes now prepared for all seven languages; field-length audit passes. Translations are drafts pending human/native-language review. Closed-test recruitment text and actual-feedback checklist prepared in play-store/CLOSED_TEST.md. 
A local, fail-closed QA runner is available (`android/scripts/qa-release.sh /absolute/path/json-20240303.jar`). It runs website parity, lint, build and package checks and writes an evidence log. It does NOT generate upload credentials, verify a release signature, or publish. Must be run from a full clean Git checkout with SDK 36, full JDK, Node and Python; current cloud workspace only has Java runtime and no Android SDK/Gradle. No new compiled Build 7 yet.

## A7.1 — first owner Mac QA run and lint follow-up (2026-12-31)
Owner log for commit 10ac1646bfa6fd7b70bf22023bc1c5429825bcc9, JBR 21.0.11, SDK 36: 7 store text length checks, 52,605 website cost/time comparisons, 24 golden scenarios, 23 profile checks, 33 catalog checks, 63 display/locale checks, 3 website roundtrips and all seven dictionaries passed. Debug compilation and assembleDebug completed. Release lint aborted the QA runner (2 WrongConstant errors, 10 warnings); no complete package validation or release AAB/signature confirmed.
Follow-up: use the SDK's LineBreaker constant (same inlined value), direct dialog style resources, reusable navigation drawing path, standard View constructor, resource placeholders for translated labels with arrows, and explicit Android 12+ backup/transfer exclusions. Preserve existing Gradle versions and launcher artwork. Run the entire QA runner again on the Mac; release lint, APK/AAB package checks, signed bundle and device smoke remain pending. No changes to calculator logic, shared data, iOS or web.
