# R07 — Final TestFlight acceptance (30 Dec 2026)

Target: Palmon Tools 1.0.0 (25), existing Fury external group. No new build, tester invitation, expiry, CI or public App Store submission performed.

## Already accepted

- Owner's Mac preflight for numbered Build 25: Xcode 27.3, 66/66 XCTest, 17/17 web smoke assertions, 11/11 web-release regression checks, successful unsigned Release simulator build and compiled device/orientation/version/single-scene verification. See R01 handover; source build tests are not signed archive tests.
- A01–A07 and B01 manual candidate acceptance, including max-tree confirmation follow-up, owner reported passed; see BUILD25_ACCEPTANCE.md. Existing community beta feedback was positive with no errors reported at that earlier stage, not proof of Build 25 tester uptake.
- Source comparison 5b7d2ab84ec06acab07fab51d3d5d4db5963a553 → 46e0db8a4d9facfe2bcb9d3e0cd16c444b84adfb via GitHub: five commits ahead, only docs/ios files and privacy.html changed, no native code, app resources or catalogs changed.
- Owner now confirms the R06 items (Build 25 visible/processed, manual release and copyright entered) after instructions. Actual App Store Connect account and signed archive not independently inspected. R06 owner-confirmed; R02/R03/R04 remain separate release gates.

## Final beta smoke check — owner-confirmed

1. App Store Connect > Palmon Tools > TestFlight > External Testing > Fury > Builds: verify 1.0.0 (25) is actually available to testers (not just uploaded, ready for submission or waiting for beta review). If missing, inspect status and add existing build to existing group if eligible and authorized; complete additional beta review only if needed. Do not expire Build 24 while verifying 25.
2. On an existing TestFlight installation, export a backup to a user-controlled location first, then update in place rather than delete/reinstall. Confirm version/build 25 in Settings; existing profile names, current levels, goals, achievements and bonuses persist, dashboard values remain consistent; restart offline and reopen. A short targeted smoke check suffices; no need to repeat all local tests. Do not reset real profiles or share backup data.
3. Review current Build 25 tester feedback and aggregate crash/install/session figures in TestFlight, distinguish earlier Build 24 feedback. Record whether any new reproducible release-blocking issues exist and whether Build 25 has actually been installed by external testers. Do not publish or share individual crash logs, identifiers, private screenshots or support records. If no Build 25 feedback yet, record that fact rather than claiming positive feedback for this specific build.

Acceptance: owner confirms external group availability, in-place update with retained data, and no known release-blocking defect based on actual Build 25 evidence. If no external testing yet, leave community acceptance provisional; no forced tester count or arbitrary time requirement, but distinguish evidence. Fix only reproducible blockers; keep existing beta stable.

Apple sources:
- https://developer.apple.com/help/app-store-connect/test-a-beta-version/add-testers-to-builds
- https://developer.apple.com/help/app-store-connect/test-a-beta-version/invite-external-testers
- https://developer.apple.com/help/app-store-connect/test-a-beta-version/view-build-status-and-metrics/
- https://developer.apple.com/help/app-store-connect/reference/app-uploads/app-build-statuses

R08 may be prepared without merging or deploying; source/tag reconciliation is a later release gate. R02/R03/R04 still must be resolved. No new public release authorization.

## R07 acceptance — 30 Dec 2026

Owner explicitly instructed marking all three remaining TestFlight checks complete:
- [x] Build 25 availability in Fury.
- [x] In-place Build 24 → 25 update with profile/progress/goal/bonus retention.
- [x] Review Build 25 feedback and crashes for new release blockers.

Record R07 as owner-confirmed. No independent observation, numerical tester count, installation count, crash count or detailed feedback supplied; do not infer those metrics. No new issue reported with acceptance. R08 preparation may follow, independently of remaining R02/R03/R04 gates; no merge, tag, deployment or App Store submission authorized by this acceptance.
