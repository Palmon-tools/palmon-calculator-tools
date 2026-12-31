# Build 26 — appearance-only patch candidate (31 Dec 2026)

Owner reported Build 25 manual and automatic Daylight/Midnight switching stopped working; no other malfunction reported. Build 25 remains in Apple review, and tag v1.0.0/main are not to be changed by this patch.

## Scope
- One persisted source of truth (same palmon.appearance key) in RootView; binding through tabs into Settings; root presentation preference uses nil for System.
- Replace UIKit trait-provider color bridging with native SwiftUI named colors in asset catalog, retaining all 12 original RGB pairs and 7 translations. This addresses plausible invalidation/trait propagation failure points; precise runtime cause cannot be established without iOS reproduction.
- No calculator, catalog, profile persistence, privacy, web, language or navigation changes. Version 1.0.1 (26); release preflight expected versions updated. No new CI.

## Acceptance (required before TestFlight or Apple submission)
- [ ] Install on a physical supported iPhone with existing Build 25 profile backup; open Settings > Appearance.
- [ ] Daylight while device dark: whole app light, including native bars, lists and sheets; Midnight while device light: whole app dark.
- [ ] Switch back and forth without restarting; verify Home, Tools, every calculator, Profiles, Settings and help sheet.
- [ ] System: change device appearance from Control Center/Settings while app is foreground/background and verify both directions, including after returning; switch manual to system in both device modes.
- [ ] Relaunch in every setting; retain selected setting and local data; check locale switching and portrait/landscape (iPad).
- [ ] Run bash ios/Scripts/testflight_preflight.sh --web-release on Mac; log results. Native compilation and on-device behavior not verified in Linux workspace.
- [ ] Update existing beta with Build 26 after owner approval; only submit/release after review decision. Do not silently replace Apple Build 25.

## Static verification on 31 Dec 2026
- `verify_premium_design.py`: all source, artwork, 7 localization and 48 exact contrast checks passed (minimum 4.52:1).
- `verify_release.py`: passed on patched version 1.0.1 (26), including unchanged icon, privacy manifest, legal links, bundle ID and iPad configuration.
- `bash -n ios/Scripts/testflight_preflight.sh`: passed. No Xcode or Swift runtime available here; full Mac preflight/device tests remain pending.
