# Build 25 — final local acceptance (A01–A07 / B01)

Candidate source is now 1.0.0 (25); the currently distributed Build 24 is not modified. Owner has accepted the manual candidate checks. Repeat preflight for the numbered build before creating a new signed archive. Export a profile backup before testing and use a scratch profile for resets.

```bash
cd ~/Documents/palmon-calculator-tools
git status
git pull --ff-only origin feature/ios-m6-1-premium-design
bash ios/Scripts/testflight_preflight.sh --web-release
open ios/PalmonTools.xcodeproj
```

Stop if the pull or preflight fails; preserve local signing changes. Expected: 66 XCTest cases without failures, static checks, reference regeneration and unsigned Release simulator build. No CI workflows required.

## Manual acceptance (owner reported passed 30 Dec 2026)

- [x] A01: save/export on a scratch profile, restart offline, restore backup twice, cancel and confirm Clear recovery copies; active data and user exports must remain intact. Check recovery warnings and restart. Use a copy/scratch container for recovery and invalid-file checks; never corrupt real profiles.
- [x] A02/A03: visible safe error/recovery messages (invalid JSON, offline refresh, error language changes); switch all seven languages and verify representative labels, help, numbers and menus. Check decimal input and exact resource/time displays on German system with English app language and vice versa.
- [x] B01: visible max-tree action near hide-completed; confirmation is attached directly to that button (native OS chooses actual presentation). Cancel leaves progress unchanged; confirm on scratch profile, check totals and persistence. Check separate reset confirmation still resets only the selected tree.
- [x] A05: synthetic data update/regression tests included in native suite; check progress and totals retain expected values after app restart; do not change production catalogs.
- [x] A06: on iPad portrait and landscape, validate single app-owned window behavior and normal layout in supported system window arrangements; try opening a second own window, then background/reopen the original and confirm progress persists. No forced fullscreen.
- [x] A07: run on a small iPhone and iPad; normal and maximum accessibility text size, light/dark/system appearance. Check dashboard, technology/building totals, achievements (including long names and evolution requirements), profiles and help sheets for wrapping and readable text, with no clipping or overlapping values.
- [x] A07: expand both dashboard resource lists, scroll to achievements, collapse and repeat. Verify all controls, visible max-tree button, profile menu and input help can be reached.
- [x] A07: with VoiceOver (prefer real device), navigate in meaningful order, identify controls and status, hear exact resource/time amounts, activate expansion and help; ensure decorative images do not repeat text.
- [x] Compare an identical saved profile's totals and bonuses to previously accepted Build 24/web. Confirm M/B formatting and full-value tap behavior.
- [x] Confirm legal/privacy links open and match the current public content; review any new beta feedback.

Manual acceptance reported by owner, including the targeted dialog retest. These marks record owner confirmation, not independent observation. The version settings are now 25. Repeat full preflight, verify the signed archive and upload to TestFlight; review policy wording for the changed recovery behavior before making the build available to testers. Store submission remains a separate decision.

## 30 Dec 2026 — native acceptance progress

Owner-provided preflight log for `654e96f` on Xcode 27.3: 66 XCTest cases passed, 17 web smoke assertions and 11 web-release regression tests passed, unsigned Release simulator build and compiled single-scene/device-family/orientation checks passed. Owner requested a closer confirmation dialog during manual review. Max-tree confirmation now has its own presentation state and is attached directly to the action row; reset keeps a separate confirmation. Source scope checks passed; exact placement and cancel/confirm behavior require a targeted native retest before Build 25 numbering. No calculation, data, localization, web, or signing changes.

Owner confirmed all checks and the revised dialog worked as intended after `02723ab`. Build numbering applied; the earlier 66-test log applies to the pre-numbering candidate only. Build 25 Mac preflight and archive/upload remain pending.

## Build 25 preflight and upload follow-up (30 Dec 2026)

Owner provided numbered-build preflight log (66 XCTest, 17 web smoke, 11 web-release checks, compiled artifact checks passed) and subsequently reported upload completed. R06 owner confirmation records Build 25 visibility/processing after the final product-page instructions. See R07_TESTFLIGHT_ACCEPTANCE.md for remaining targeted distribution smoke check; no new local build required for documentation-only changes. Signed archive and external availability not independently inspected.
