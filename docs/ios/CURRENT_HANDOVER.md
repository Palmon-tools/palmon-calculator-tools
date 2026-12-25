# Palmon Tools — CURRENT_HANDOVER

**Date:** 2026-12-25 · **Milestone:** M0 complete; M1 next · **App:** 0.1.0 (build 2)
**Repository:** Palmon-tools/palmon-calculator-tools
**Verified source commit:** `9f5875bd8f99fe1b595d5944b5989d973241b4f3`
**Source tree:** `e340ae37407c5d7899580059f79322f28ff131f5`
**Intended branch:** `feature/ios-m0-foundation`
**Remote status:** branch creation initially returned HTTP 403. After Marcel reconnected GitHub through the web browser, branch creation succeeded. The foundation and Build 2 fix are committed on the separate branch. Main remains unchanged. Marcel confirmed the Xcode build and all eight primary manual smoke checks passed on 2026-12-25. Standalone Swift package tests passed (3/3). Marcel accepted M0 and explicitly moved extended device, accessibility and language checks to M6.

## Product decisions

Approved by Marcel: same repository (separate ios directory and branch); app display name **Palmon Tools**, allowing future tools; proposed native architecture, iOS 17+, adaptive iPhone/iPad, multilingual UI (English and German baseline, additional languages requested; target list to confirm), local Codable persistence, GitHub dataset distribution with validated offline fallback, no backend and no monetization. Final bundle ID, signing team, public support contact and distribution rights are open. Placeholder bundle ID is **com.example.palmontools**, not suitable for distribution. No publisher assets copied into the app. User reported noncommercial image permission; written scope must be confirmed for redistribution, data, branding and App Store before release.

## M0 delivered

- Native SwiftUI target with shared Xcode scheme and iOS/iPadOS deployment configuration.
- Navigation: Home, Tools, Profiles, Settings; clickable Technology, Buildings and Achievements placeholder destinations; no fabricated calculated results.
- English and German strings, native light/dark appearance, system symbols, Dynamic Type-friendly layouts.
- Local Swift Package Manager PalmonCore package with stable calculator identifiers and three unit tests; future modules remain unimplemented.
- Isolated reproduction tool for all web generators and executable JS smoke tests.
- This living handover, architecture decisions, test plan, changelog and release gates.

## Architecture / decisions

Use a native app target and local Swift packages; no dynamic code, external analytics, accounts, SDK dependencies or game integration. The app is the composition root. Keep calculations framework-independent with deterministic functions; UI does not directly write catalog files. M1 adds typed source adapters and data validation. Add PalmonData, PalmonCalculations, PalmonFeatures and shared UI by feature need rather than empty modules. Store profiles atomically in Application Support as versioned Codable files; UserDefaults only for small preferences. Catalog source remains the root JSON files; bundle through a deterministic build preparation process without duplicate committed catalogs. Dataset release manifest must validate versions, file sizes and hashes; stage and atomically replace catalog only after full schema/reference checks, keep prior valid version, never replace player progress.

Use stable IDs from source: tech name_key, building name_key (build_type fallback), first slot unchanged; later slots suffix #n, fate group. Building level representation must preserve authored decimal/Peak labels and ordering; do not model as a simple integer. Quantities must handle big totals, exact source semantics and rounding. Separate raw/net values and per-calculator work time; never imply summed sequential work equals elapsed time with parallel queues.

## Baseline findings

377 files including 365 images. 448 technologies across 19 trees; 43 building types before filtering (37 visible calculator types, 73 independent instances); 39 fates of which 36 visible by default. Tech and Fates data version 0.5.541, Building unversioned in metadata. No existing test CI in the checked tree.

- Tech legacy export: object of tech name_key -> integer level, clamped to max; unknown keys dropped. Web export does not include global modifiers. Raw aggregate quantities receive resource-dependent factors and display-rounding; TriumphBadge exempt; Electricity discount differs from material discount. Time floor and flat subtraction per level; queue-specific field lab and Squad 4 opt-in aggregation.
- Buildings legacy export: flat instance key -> current level plus nested _targets; missing target defaults to min(35, max) snapped to existing level. Current and targets snap to greatest authored level <= input. Legacy import without _targets clears stored targets; no phantom decimal levels. Preserve per-level ceil of discounted Gold/Lumber/Steel and separate Pharaoh Coin factor, no discount on other resource classes. Tech bonuses from same profile; desert speed only applies to desert buildings. Some overview resources are excluded in web summary, not silently deleted from data.
- Fates: local storage keyed by group, stages 0..VI; free 0->I, upgrade cost stored on preceding stage; stage stats absolute, percent values divide by 100. Show-hidden affects totals; search/hide-done affect displayed cards, not totals. No legacy export in current implementation.

## Tests actually executed

Environment Linux, Python 3.12.16, Node 24.24.0, Git 2.56.1; Swift/Xcode absent.
- All six generator/source files checked against Git tree blob hashes. Three regenerated HTML outputs matched exact checked-in Git blobs.
- `python3 ios/Scripts/verify_web_baseline.py --source <verified baseline>`: 3 byte-identical regenerated pages, all 13 JS smoke assertions passed. This is a calculation smoke test, not a real browser UI test.
- Swift package unit tests: screenshot evidence from Marcel's MacBook Air, 2026-12-25 09:16, `swift test --package-path ios/Packages/PalmonCore`: build completed in 9.36 seconds; XCTest executed 3 tests, 0 failures (testRoundTrip, testStableIdentifiersAndOrder, testUnknownIdentifierRejected). The separate Swift Testing runner reported zero tests because these tests use XCTest; this is not a failure. Target platform in output: arm64e-apple-macos14.0 (deployment target, not necessarily installed OS). First user Xcode build failed during Swift module planning for x86_64 on iPhone 17 Pro simulator, SDK iOS 26.2: Unable to find module dependency PalmonCore. After the Build 2 changes, Marcel reported a successful native Xcode build and all eight manual smoke checks passed: launch without crash, Home, Technology, Buildings, Achievements, Profiles, Settings, version/build displayed. No independent access to the build log; exact OS/device of successful run and Xcode/Swift versions not yet recorded. Extended checks remain pending.
- Manual Xcode project authored; structural checks passed (25 project object IDs resolved, shared scheme XML parsed, 23 matching localization keys), initially not opened by Xcode; subsequent native build confirmed by Marcel. No release icon, provisioning, native catalog loading or calculation engine yet.

## M0 acceptance plan (required before completion)

- Confirm this foundation commit on the development branch and that only ios/ and docs/ios/ changed.
- Run web baseline command from root; 3 byte comparisons and 13 smoke checks must pass.
- On Mac, record Xcode and Swift versions; open project and resolve local PalmonCore package; run package unit tests and native simulator build.
- Launch on iPhone simulator: Home, Tools, Profiles and Settings; open each tool and navigate back; verify placeholders, no misleading results. Confirm version/build on Settings.
- Extended dark/light, Dynamic Type, app-language, iPad and rotation checks deferred to M6 by Marcel on 2026-12-25; offline behavior is tested again with M1 bundled catalogs and M5 updates.
- Optional real iPhone install after local development signing. Record tested OS and device. Confirm placeholder bundle ID replaced locally only if necessary.
- No critical blockers; record results, finalize M0, then start M1.

## Roadmap

| Milestone | Scope | Status |
|---|---|---|
| M0 | Audit, architecture, project setup, native build and acceptance | Complete (extended QA deferred to M6 by Marcel) |
| M1 | Data schemas, loaders, validation, stable IDs, fixtures | Open |
| M2 | Technology parity including modifiers/import/export, UI | Open |
| M3 | Buildings parity, cross-tool tech bonuses, targets, import/export | Open |
| M4 | Fates stages, bonuses, filtering, required Palmon, UI | Open |
| M5 | Profiles, persistence, updates, migration, backup/restore, dashboard | Open |
| M6 | Quality, accessibility, localization, performance, CI | Open |
| M7 | Signing, rights audit, TestFlight, release candidate | Open |

Golden parity fixtures will be tied to source commit and dataset version; cover null/invalid input, range boundaries, multiple slots, noninteger levels, per-level rounding, time reduction minima, optional trees and hidden fates. Separate confirmed source behavior from future game accuracy corrections. User approves milestone functionality prior to closure.

Provisional M6 performance goals (not measured): cold launch within 2 seconds on target iPhone after catalog loading design; ordinary level edits render calculated totals within 150 ms for the packaged dataset; no visible stalls during filtering. Refine after M1 load and M2 calculation measurements; record methodology and device.

## Release gates

Alpha after native three-tool core and local progress persistence. Beta after import/export, profiles, offline startup and rollback, accessibility and parity. RC after macOS CI, real device/simulator runs and rights/branding/privacy review. No App Store claims or release until approval. Noncommercial only; no ads, IAP, subscriptions or affiliate links.

## Changelog

- 2026-12-24: approved app name, scope and architecture; verified current source (commit and tree separated; initial planning called commit a tree); established web baseline and 13 smoke assertions; created local native foundation. Remote branch creation initially denied 403; after reconnecting via web, branch creation succeeded and foundation prepared for integration. Native compile not verified. No modification to website.

- 2026-12-25: Build 2 — expose local PalmonCore folder in Xcode project navigator, retain package product backlink, restrict Debug to the selected architecture (ONLY_ACTIVE_ARCH), and temporarily disable explicit Swift modules for the app Debug target to work around dependency scanning. Release configuration remains unchanged except build number. Static reference checks passed; actual Xcode verification required. Revisit temporary Debug workaround after successful build. No Web files changed.

- 2026-12-25: Marcel confirmed Build 2 native Xcode build successful and all eight primary manual checks passed. M0 was pending at this point; later approved with remaining QA deferred to M6.

- 2026-12-25: Mac Swift package tests passed, 3/3 XCTest with zero failures (user supplied terminal screenshot). All primary M0 technical checks passed. Extended appearance, localization, iPad and offline checks not yet verified (deferred; see next entry).

- 2026-12-25: Marcel explicitly accepted M0 and deferred extended appearance, iPad, language and accessibility tests to M6. M0 complete; M1 next. Additional UI languages requested. No merge to main.
