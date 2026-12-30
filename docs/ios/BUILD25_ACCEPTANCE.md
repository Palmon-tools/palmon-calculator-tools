# Build 25 — final local acceptance (A01–A07 / B01)

Candidate source remains 1.0.0 (24); the currently distributed Build 24 is not modified. Do not upload a candidate archive under that number. Export a profile backup before testing and use a scratch profile for resets.

```bash
cd ~/Documents/palmon-calculator-tools
git status
git pull --ff-only origin feature/ios-m6-1-premium-design
bash ios/Scripts/testflight_preflight.sh --web-release
open ios/PalmonTools.xcodeproj
```

Stop if the pull or preflight fails; preserve local signing changes. Expected: 66 XCTest cases without failures, static checks, reference regeneration and unsigned Release simulator build. No CI workflows required.

## Manual acceptance

- [ ] A01: save/export on a scratch profile, restart offline, restore backup twice, cancel and confirm Clear recovery copies; active data and user exports must remain intact. Check recovery warnings and restart. Use a copy/scratch container for recovery and invalid-file checks; never corrupt real profiles.
- [ ] A02/A03: visible safe error/recovery messages (invalid JSON, offline refresh, error language changes); switch all seven languages and verify representative labels, help, numbers and menus. Check decimal input and exact resource/time displays on German system with English app language and vice versa.
- [ ] B01: visible max-tree action near hide-completed; confirmation is attached directly to that button (native OS chooses actual presentation). Cancel leaves progress unchanged; confirm on scratch profile, check totals and persistence. Check separate reset confirmation still resets only the selected tree.
- [ ] A05: synthetic data update/regression tests included in native suite; check progress and totals retain expected values after app restart; do not change production catalogs.
- [ ] A06: on iPad portrait and landscape, validate single app-owned window behavior and normal layout in supported system window arrangements; try opening a second own window, then background/reopen the original and confirm progress persists. No forced fullscreen.
- [ ] A07: run on a small iPhone and iPad; normal and maximum accessibility text size, light/dark/system appearance. Check dashboard, technology/building totals, achievements (including long names and evolution requirements), profiles and help sheets for wrapping and readable text, with no clipping or overlapping values.
- [ ] A07: expand both dashboard resource lists, scroll to achievements, collapse and repeat. Verify all controls, visible max-tree button, profile menu and input help can be reached.
- [ ] A07: with VoiceOver (prefer real device), navigate in meaningful order, identify controls and status, hear exact resource/time amounts, activate expansion and help; ensure decorative images do not repeat text.
- [ ] Compare an identical saved profile's totals and bonuses to previously accepted Build 24/web. Confirm M/B formatting and full-value tap behavior.
- [ ] Confirm legal/privacy links open and match the current public content; review any new beta feedback.

Report native preflight and manual outcomes. Any failure blocks the build-number increment. After confirmation: increment build to 25 and repeat preflight, signed archive and TestFlight upload. Store submission remains a separate decision.

## 30 Dec 2026 — native acceptance progress

Owner-provided preflight log for `654e96f` on Xcode 27.3: 66 XCTest cases passed, 17 web smoke assertions and 11 web-release regression tests passed, unsigned Release simulator build and compiled single-scene/device-family/orientation checks passed. Owner requested a closer confirmation dialog during manual review. Max-tree confirmation now has its own presentation state and is attached directly to the action row; reset keeps a separate confirmation. Source scope checks passed; exact placement and cancel/confirm behavior require a targeted native retest before Build 25 numbering. No calculation, data, localization, web, or signing changes.
