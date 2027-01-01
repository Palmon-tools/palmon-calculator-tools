# Palmon Tools Android — current handover

Baseline: accepted iOS 1.0.0 Build 25, commit 620943f2c83a2fd0da4a512a9fc460ba47df4af3.
Android 1.0.0-rc.1 Build 6, package com.palmontools.app. This is an independent development preview, NOT a Play Store release.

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
| A0: Android project, offline catalog and navigation | Implemented; Build 1 launch confirmed |
| A1: three calculation engines and basic calculator screens | Implemented; 24 core golden scenarios passed |
| A2: profile storage, dashboard, backup/restore | Implemented; 23 A4 codec checks pass; device acceptance pending |
| A3: Premium design | Build 2 user accepted appearance; device/tablet accessibility audit pending |
| A4: functional parity | Implemented in Build 3; 24 web scenarios, 52,605 details, all bonus factors, 23 codec tests pass. Actual device and iOS interoperability acceptance pending |
| A5: catalog update parity | Implemented in Build 4; 33 tests passed; live endpoint and device acceptance pending |
| A5.1: Layout and UX refinement | Build 5 implemented across all screens; user confirmed visual design accepted |
| A6: QA | Build 6 technical candidate tested; user confirmed all works on 2026-12-31 |
| A7: Play Store | Pending — distribution rights for Android, current provider privacy disclosures, target SDK, signing and Play Console metadata, user acceptance |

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

## Build 2 — Premium UI preview, 2026-12-31
User confirmed Build 1 launches on Android, but requested a less basic appearance.

- Android 0.2.0 Build 2. Native UI reworked to match the iOS Premium Design semantic palette (Midnight, Daylight, System), serif titles, outlined cards, category artwork, native line navigation and illustrated resources. Appearance is persisted locally.
- Dashboard: completion percentage, progress bars, remaining upgrades, work times, resource rows expandable beyond top four, separate research/building scopes, achieved targets, achievement progress and offline data version. Two columns on wide devices with normal font sizes.
- Research: illustrated tree navigation, layer sections, stepper and level picker, per-tree subtotal, max-tree confirmation. Buildings: illustrated individual slots, current/target selectors preserving authored Peak labels. Achievements: Palmon thumbnails, stage controls (0–VI), remaining costs, aggregate/per-achievement bonuses.
- Settings and profiles use same visual language, including profile rename/delete confirmation and existing backup/restore. Localized labels for modifiers are now sourced from the seven shared iOS dictionaries; numeric inputs are still preliminary rather than exact choice lists with contextual help.
- Bundles existing iOS design and resource artwork plus repository icon sets at build time (no new game assets added). Verified all 467 research/tree and 43 building catalog image references exist. Native fallback for missing artwork.
- Calculations unchanged; 24/24 goldens rerun successfully. Java compilation and SDK-only APK build/signature verified with SDK 35. No emulator/device runtime or visual acceptance performed for Build 2. Gradle build not rerun. Debug APK is not a Play release.
- The Build 1 temporary debug key was lost when the prior ephemeral tool directory was cleaned. A replacement debug key is retained outside the repository in the current workspace for future builds. Android may require removing Build 1 before installing Build 2; export profile backup before uninstalling and restore it afterwards. Never commit signing keys.
- Remaining parity: native device screenshots/appearance acceptance, level prerequisite/detail screens, full modifier options and context help, legacy import/export, robust backup validation/migration, catalog updates, tablet/accessibility testing, release readiness.


## Build 3 — A4 functional parity, 2026-12-31
- User accepted Build 2 design. A4 extends that design without changing iOS or web production.
- Detailed research/building levels with prerequisite labels and raw/adjusted costs and times. Achievement stages with requirements and hero evolution. Global reset/max actions, named modifier selections, contextual help with existing screenshots, localization dictionaries, legal and support links.
- Legacy web tool-level JSON import/export and full versioned profile backups with validation, canonical Swift-compatible modifier fields, previous-state recovery, stale profile protection, size limits and confirmation. Legacy data normalization and strict full-backup validation are separate.
- Reproducible JVM tests: all **24** scenarios from the actual checked-in website calculators regenerated and passed against overall and individual totals; all reference bonus factors pass; **52,605** individual research/building level comparisons against original website JavaScript helpers pass; **23** codec validation, migration and JSON interchange checks pass. No Swift runtime or Android UI test executed in this environment.
- Native Android SDK 35 preview APK built with SDK-only script; full Gradle dependency resolution and real handset tests remain pending. A real iOS-to-Android and Android-to-iOS profile transfer must be verified before release. Seven language dictionaries are included; device-level locale rendering and all controls still require acceptance. Catalog update parity remains A5.


## Build 4 — A5 catalog updates, 2026-12-31
- User confirmed Build 3 is acceptable. Android gains an optional automatic launch check (default enabled as iOS), manual check, active release display, status and confirmed rollback using the shared iOS translation keys.
- Fixed HTTPS raw GitHub base and immutable source commit; only three manifest-listed catalog files; no redirects, no cleartext, no account/profile data; 16 KiB manifest and 16 MiB release limits, exact lengths and SHA-256 integrity. The manifest is trusted over HTTPS, not independently digitally signed (same protocol as iOS).
- Native strict catalog validator checks IDs, level sequences, prerequisite links, buff shapes, typed resources, times, fate stages/costs and known calculator-critical bonus nodes; exercises totals to reject overflow. Calculator logic/data format changes still require a new app version. Updated icons/translations remain bundled; missing assets fall back as before.
- Single atomically replaced, bounded catalog-only cache with previous snapshot and highest observed installed release. Invalid current falls back to validated previous or bundled data. All current profiles are checked immediately before applying an update/rollback; incompatible versions are not activated and profiles are not written by the catalog store. Activity recreated to invalidate older dialogs. Explicit retry allowed after rollback; automatic retry of rolled-back release blocked.
- 24 fresh website scenario, 52,605 level-detail, 23 profile and 33 catalog lifecycle/integrity/recovery tests pass. Tests simulate new releases, corrupt or truncated data, incompatible profiles, stale release, and actual local cache writes/restarts. They do not execute Android networking or UI. APK compiled and signed with retained debug key via SDK-only path; Gradle and real-device acceptance still pending.
- A6: test manual catalog check on device, automatic setting, airplane-mode cold launch, profile preservation and interoperability, small/large displays, rotation, TalkBack, numeric formats and release QA. Real new catalog release and live HTTP transfer not exercised here. A7: extend published privacy/support scope to Android, verify Play requirements and rights, release signing and distribution (no public publication performed).

## A5.1 — Layout and UX refinement (added 2026-12-31)
The user requested an additional visual refinement milestone before quality assurance because parts of Build 4 still do not meet their design preferences. Preserve the accepted premium visual direction and existing functional behavior.

- Collect screen-specific feedback (screenshots or descriptions); identify what should remain versus change.
- Review dashboard, tool navigation, technology/building/fate lists and detail screens, profiles and settings. Refine spacing, hierarchy, typography, resource imagery, card density, controls and navigation only where useful.
- Review small phone and tablet layouts, landscape, light/dark appearance, long localized labels and larger font sizes. Maintain accessible touch targets and contrast.
- Produce a new test APK for each substantial design iteration, retain the debug signing key, and obtain user approval of the affected screens before entering A6.
- Keep the calculators, catalog data, profile compatibility and offline update behavior unchanged unless a separately agreed functional defect requires a fix. Rerun the full website comparator suite, profile/codec tests and catalog update tests for each new build.
- Do not claim visual acceptance until user feedback and real device testing confirm it. A7 publication stays blocked until A6 acceptance.


## Build 5 — A5.1 layout refinement, 2026-12-31
- User provided three Android and three iPhone screenshots, requesting the iPhone's coherent visual rhythm across **all** Android pages. Build 5 adjusts the original shared theme, card treatments, text hierarchy, navigation, rounded native dock, icons, switches, spacing and adaptive control widths. Light and dark themes both use the same presentation system.
- Dashboard uses a small profile pill, leaf heading, outlined category cards, rounded progress bars, aligned work time/upgrade rows, and inline resource disclosure. Removed duplicate navigation buttons.
- Research/building overviews show raw and adjusted amounts together and actual speed/flat time bonus summaries instead of large modifier buttons. Progress actions are grouped in the header overflow. The tree header uses its localized name; the only max-tree action is beside the completed filter, with reset and modifier access in the overflow. Tree requirements are separate.
- Building/technology cards retain level pickers and accessible clickable detail headers, eliminating duplicate detail buttons. Fate overview, complete stage controls (compact segmented selection on eligible widths, picker for small/large-font layouts), cost and bonus rows, modifier dialogs, help, profiles, backup, catalog settings and legal navigation use the same native grouping style. Existing business logic and data files are untouched.
- All 24 fresh website golden scenarios, 52,605 level references, 23 profile interchange checks and 33 catalog checks passed. SDK 35 native compilation and debug signature verified. No actual emulator/device visual run available: font-scale, localized text, tablet and actual tap-path inspections remain pending. A5.1 is not yet visually accepted. No GitHub sync/public release performed.

## Build 6 — A6 technical QA, 2026-12-31
User approved Build 5 visually and requested A6. Build 6 is an internal release candidate, not a Play release.
- Corrected compact and fractional exact elapsed-time formatting; precise resource scaling, device-region M/B display. System language preference, 48dp controls and adaptive stage picker, profile-name validation, scroll/expansion restoration, startup gating for updates and document results, strict UTF-8 input, snapshot caching and package-derived version.
- Previous A6 execution: 24 golden scenarios, 52,605 detail comparisons, all reference factors, 23 profile/codec checks, 33 catalog checks, 63 format/locale tests, three web state roundtrips. Seven dictionaries with 1,480 keys and 92 literal labels each. APK compiled with SDK-only API 35, signature and 409 packaged files verified.
- User subsequently confirmed everything works and authorized A7. Preserve the accepted APK in Library as the reference; separately verify live catalog, Swift interoperability and exact device matrix if not evidenced by test logs.
- Recovery: workspace cleanup removed the local A6 commit before GitHub sync. A6 application changes and test scripts were reconstructed from the saved turn's commands and the GitHub Build 5 baseline. 63 display tests rerun successfully; no full Android build or comparator rerun on recovered source yet. Never treat this recovered source as byte-identical to the accepted APK until rebuilt, compared and tested. Debug signing key was also removed; do not uninstall Build 6 without a verified export.

## A7 start — 2026-12-31
User confirmed Build 6 works and requested release preparation. See A7_RELEASE_PLAN.md. Candidate versionCode 7, versionName 1.0.0-rc.2; API 36 build config, Gradle/AGP upgrade, local-only signing configuration and API 33+ back navigation callback prepared. No new APK/AAB or Gradle/Android 16 validation was possible in the freshly pruned workspace. No store upload, privacy publication or release. 

## Build 8 — research level interaction fix (A7 follow-up)
- Candidate versionCode 8 / 1.0.0-rc.3. In research tree screens, saved level changes no longer replace the Activity content, navigation or ScrollView. Existing level controls stay attached, callbacks read the current saved profile, and changed totals and row content rebind from the complete engine snapshot. Completed cards and empty layers update in place. The viewport anchors to a remaining visible card when possible.
- Engine, profile storage format, shared catalogs, iOS and web code unchanged. The existing synchronous validated persistence path is retained. Building and achievement UI interaction paths are outside the scope of this patch.
- Java source syntax parsed successfully; store listing length checks pass. Full compile, native lint, website parity regression, APK/AAB verification and real device reproduction remain required for Build 8. See android/README.md for manual checks; do not sign/upload until acceptance.
