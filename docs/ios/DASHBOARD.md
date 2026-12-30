# M5.1 — Home dashboard (0.6.2 / build 13)

M5's online/offline and profile manual checks were accepted; a separate native test-count report was not supplied. Live update/rollback to an actual later catalog release remains a release QA follow-up.

## Scope and semantics

- Home shows the active local profile, research and building progress, remaining authored steps, net cost by individual resource, and net work time. All values come from the same existing calculator snapshots used by the calculator screens. No independent cost/time formulas or combined parallel-queue ETA.
- Research counts completed nonzero levels / all included nonzero levels to maximum. Squad 4 is included only when its existing web-compatible option is enabled. Both numerator and denominator use the same scope as the overall resource/time totals.
- Building counts actual authored stages through selected targets for all independent building slots, including Peak sublevels. A target below current contributes zero remaining stages; progress is capped at that target. Zero-stage plans show no percentage rather than misleading 100%. The display truncates to tenths of a percent, preventing a nearly complete plan from displaying 100%.
- Results reflect the active profile and currently saved modifiers. A saved research-level change immediately refreshes the same profile's building snapshot (including applicable automatic Development bonuses); the existing building screen remains in sync.
- Overview shows up to four priority resources, expandable to all remaining nonzero resources. Values use existing M/B formatting and tap-to-reveal exact amount. Times use the existing compact duration format, tap for full elapsed time. Each card opens its calculator. Achievements remains a navigation entry, not a third progress card; that additional scope has not been approved.
- Catalog diagnostics (448 technologies, 35 enabled building types / 65 slots, 36 achievements, research data version) moved to Settings under Offline data. The existing update check, profile operations, catalog/manifest files and web calculator are unchanged.
- Eleven new strings in all seven supported locales; exhaustive localization and accessibility QA remains M6.

## Manual acceptance

1. Switch to feature/ios-m5-1-dashboard, build/run version 0.6.2 build 13.
2. On Home confirm the active profile, research and building cards, progress/counts, resources including expandable additional resources and times. Tap values to verify exact amounts/time; tap card heading to open matching calculator.
3. Change a research level, compare Home remaining resources/time against research calculator; toggle Squad 4 and confirm denominator and costs/time update together.
4. Choose a Development research bonus affecting construction, change level; on returning to Home (without opening Buildings) observe correct net building time/resources. Open Buildings to confirm matching net values.
5. Change building current/target levels, including Peak stages and two independent slots; verify progress and remaining steps. Set a target below current; that slot has no remaining costs/stages. On a scratch profile with all targets zero, no percentage is shown. Completed targets show zero remaining work.
6. Switch profiles and check dashboard and all calculator states update; restart offline and confirm persistence. Check Settings diagnostics and updates, achievements entry.
7. Run package tests:

```bash
node ios/Scripts/generate_building_fixtures.cjs . /tmp/palmon-building-reference.json
PALMON_BUILDING_FIXTURE=/tmp/palmon-building-reference.json swift test --package-path ios/Packages/PalmonCore
```

52 XCTest cases expected (45 prior, seven new synthetic progress tests). Native compilation and actual execution are pending on macOS/Xcode. No personal gameplay test values are introduced or uploaded.

Next: M5.2 contextual inputs and help; M6 QA; M7 release.
