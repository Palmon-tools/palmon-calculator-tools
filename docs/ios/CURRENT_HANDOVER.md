# Palmon Tools — CURRENT_HANDOVER

**Date:** 2026-12-25 · **Milestone:** M4.1 ready for native acceptance; M5 paused · **App:** 0.5.1 (build 8)
**Repository:** Palmon-tools/palmon-calculator-tools
**Verified source commit:** `9f5875bd8f99fe1b595d5944b5989d973241b4f3`
**Source tree:** `e340ae37407c5d7899580059f79322f28ff131f5`
**Branch:** `feature/ios-m4-1-assets-localization` (based on accepted M4; main untouched)
**Remote status:** branch creation initially returned HTTP 403. After Marcel reconnected GitHub through the web browser, branch creation succeeded. The foundation and Build 2 fix are committed on the separate M0 branch. M1 uses a milestone branch based on that accepted commit. Main remains unchanged. Marcel confirmed the Xcode build and all eight primary manual smoke checks passed on 2026-12-25. Standalone Swift package tests passed (3/3). Marcel accepted M0 and explicitly moved extended device, accessibility and language checks to M6.

## Product decisions

Approved by Marcel: same repository (separate ios directory and branch); app display name **Palmon Tools**, allowing future tools; proposed native architecture, iOS 17+, adaptive iPhone/iPad, multilingual UI (English, German, Japanese, Korean, Simplified Chinese, Traditional Chinese, Thai; confirmed initial scope, Vietnamese and Indonesian excluded), local Codable persistence, GitHub dataset distribution with validated offline fallback, no backend and no monetization. Final bundle ID, signing team, public support contact and distribution rights are open. Placeholder bundle ID is **com.example.palmontools**, not suitable for distribution. No publisher assets were copied in M0–M4. M4.1 bundles existing repository icons for development; user reported noncommercial image permission; written scope must be confirmed for redistribution, data, branding and App Store before release.

## M0 delivered

- Native SwiftUI target with shared Xcode scheme and iOS/iPadOS deployment configuration.
- Navigation: Home, Tools, Profiles, Settings; clickable Technology, Buildings and Achievements placeholder destinations; no fabricated calculated results.
- English and German strings, native light/dark appearance, system symbols, Dynamic Type-friendly layouts.
- Local Swift Package Manager PalmonCore package with stable calculator identifiers and three unit tests; future modules remain unimplemented.
- Isolated reproduction tool for all web generators and executable JS smoke tests.
- This living handover, architecture decisions, test plan, changelog and release gates.

## Architecture / decisions

Use a native app target and local Swift packages; no dynamic code, external analytics, accounts, SDK dependencies or game integration. The app is the composition root. Keep calculations framework-independent with deterministic functions; UI does not directly write catalog files. M1 adds typed source adapters and data validation. The app copies the three canonical root JSON files via the native Xcode Copy Bundle Resources phase (no scripts or duplicate committed catalog files). Runtime decoding occurs asynchronously off the UI thread, and the dashboard exposes success, error or loading state. No network is needed for startup. M1 does not implement dataset update or profile persistence. Add PalmonData, PalmonCalculations, PalmonFeatures and shared UI by feature need rather than empty modules. Store profiles atomically in Application Support as versioned Codable files; UserDefaults only for small preferences. Catalog source remains the root JSON files; bundle through a deterministic build preparation process without duplicate committed catalogs. Dataset release manifest must validate versions, file sizes and hashes; stage and atomically replace catalog only after full schema/reference checks, keep prior valid version, never replace player progress.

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

## M0 acceptance record (complete)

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
| M1 | Data schemas, loaders, validation, stable IDs, fixtures | Complete |
| M2 | Technology parity including modifiers/import/export, UI | Complete (17/17 native tests and manual acceptance) |
| M3 | Buildings parity, cross-tool tech bonuses, targets, import/export | Complete (Build 6 accepted by Marcel) |
| M4 | Fates stages, bonuses, filtering, required Palmon, UI | Complete (33/33 tests and manual acceptance) |
| M4.1 | Existing repository icons and provisional game-name translations | Implemented; awaiting native acceptance; official name review deferred |
| M5 | Profiles, persistence, updates, migration, backup/restore | Paused until M4.1 accepted |
| M5.1 | Home progress dashboard for research and building targets; remaining stages, resources and work time; move catalog diagnostics to Settings | Planned (Marcel approved) |
| M5.2 | Contextual input help for titles, VIP, guild, skills, modifiers etc.; verified in-game location, value, units, effect, update guidance and optional authorized screenshots; all seven locales | Planned (Marcel approved) |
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

- 2026-12-25: Marcel explicitly accepted M0 and deferred extended appearance, iPad, language and accessibility tests to M6. M0 complete. No merge to main.

## M1 implementation and acceptance (Build 3)

### Delivered scope

- `PalmonCore/Catalog`: typed Decodable models for technology, building and fate catalogs, including prerequisites, costs, level sequences, buff rows, unlocks, fate upgrade costs and raw metadata; stable IDs; open-ended Int64 resource keys. Empty buff objects are accepted only in the known empty form; unsupported shapes fail decoding.
- Building level numeric IDs are not unique in source: use the stable building/slot key plus authored level label. Decimal level values preserve sublevels; raw numeric ID retained for reference. Catalog stores all types; calculator projection excludes the six known web-excluded types and expands the same slot counts as the web (37 included types, 73 instances).
- Offline catalog loading with per-file 25 MiB limit, all-or-nothing validation, duplicate ID checks, level sequencing, nonnegative time/cost/power and prerequisite references. No runtime network calls. Unknown resource keys retained; no inferred building dataset version.
- Copy Bundle Resources directly references the three canonical JSONs at the repo root, rather than duplicate data or use a web view. Dashboard shows actual decoded totals and technology data version only after success, with loading and error states. The three calculator UIs remain placeholders until their own milestones.
- Initial UI localization: en, de, ja, ko, zh-Hans, zh-Hant, th, with 29 keys in all seven languages. User explicitly excluded Vietnamese and Indonesian for now. System iOS app language selects localization; in-app override and review by fluent speakers are future M6 work. Catalog names retain original source text; no fabricated official game translations.
- Independent Python checker: `python3 ios/Scripts/validate_canonical_catalogs.py` reports counts, hash and structural/data validation. Swift tests use the actual checked-out canonical source files; exact baseline counts become intentional regression checks and should be updated if a verified catalog revision changes.

### Actual validation

- Verified against canonical source commit 9f5875bd8f99fe1b595d5944b5989d973241b4f3: 19 trees / 448 technologies / 3,148 technology levels; 43 building types / 2,620 authored levels; 37 included types / 73 slots; 39 fates / 36 visible / 234 stages. Maximum resource cost 4,300,000,000.
- Python catalog validator succeeded; three source SHA-256 digests: technology fe8aaa0f62877e2aef1927f1aa7db42244c245e93d7723edb093372995a9a5f3; building 860d7b6983e747a6976ea291cb314de204bd4433ff69f49360cc01823de579a2; fates d9830c6c7a15b499013ed23e43ac2de1b4748787c2549d06f1a3f010fc174b4b.
- Existing web baseline still 3 byte-identical regenerated pages, 13/13 JS smoke checks passed.
- Static Xcode project reference and localization checks passed: 37 unique project object IDs resolved; all three canonical files in resources phase; seven locales with identical 29 keys; shared scheme XML valid. Linux cannot compile the Swift models or build the app. User provided a screenshot of the running Build 3 app on 2026-12-25: German Home screen reports Offline-Daten bereit, 448 technologies, 43 building types, 39 fates, technology data version 0.5.541. This verifies app launch, bundled catalog decode/validation and German dashboard text. Exact simulator/device remains unreported. Marcel confirmed the offline restart was successful. The package test results arrived subsequently (see below).
- Seven new Swift XCTest cases authored (real catalog counts, economic range and decimal sublevels, slot IDs and exclusions, missing data, corrupted JSON, duplicate fate IDs, buff variants). Including three existing M0 tests, expected total 10 XCTest cases. User-supplied terminal screenshot then confirmed all seven new CatalogLoaderTests and all three existing CalculatorToolTests passed on 2026-12-25 09:35:11; 10 XCTest tests, 0 failures, total 0.759 seconds. Real canonical catalog load test took 0.155 s on the Mac; not an iPhone launch benchmark. Swift Testing runner separately reports zero tests, as the suite uses XCTest.

### M1 acceptance checklist

- Check out feature/ios-m1-data; package tests: `swift test --package-path ios/Packages/PalmonCore` (expected 10 tests, no failures).
- Open project; build/run iPhone simulator. Home must show Offline data ready: Technologies 448, Building types 43, Achievements 39, Technology data version 0.5.541. No error, and tool navigation/settings still functional. Settings version 0.2.0, build 3.
- Stop and restart app in airplane mode / with network unavailable; same catalog counts. No dependent network requests. If convenient, change app language to one of ja/ko/zh-Hans/zh-Hant/th and verify labels; detailed all-language, layout, iPad and accessibility QA remains M6.
- M1 accepted by Marcel on 2026-12-25 after 10/10 package tests, successful catalog load, and confirmed offline restart. M2 then implements Technology calculation parity and actual calculator screen.


- 2026-12-25: Marcel supplied a screenshot confirming successful native dashboard startup and real catalog counts in German. Package test output was received subsequently; offline restart remains pending.

- 2026-12-25: Marcel supplied terminal output proving 10/10 XCTest tests passed, zero failures, including all seven M1 catalog tests. Offline restart and final M1 acceptance were subsequently confirmed.

- 2026-12-25: Marcel confirmed offline restart succeeded and explicitly accepted M1. M1 complete. M2 Technology Calculator begins on a separate milestone branch; main remains untouched.

## M2 implementation and acceptance (Build 4)

### Scope

- Pure Swift research calculation engine: current levels to authored maximum, raw and adjusted resources/times, per-technology and per-tree plus grand totals. All existing web modifiers included, including research title, VIP, research aid, pass, individual Field Lab queues, Limudroid, builder skills, guild, Sanctum, Desert Official and opt-in Squad 4. Development Research, Quick Minds, Adept Academic, full Guild Duel auto-detected from levels. Electricity and TriumphBadge special cases, unknown resource types preserved. Research time floors at each level before subtracting flat time, clamps at zero; decimal time bonus may result in fractional seconds. Resource discounts apply after summing and are rounded to the nearest integer; not interchangeable with Building rules.
- Web-reference work time is a sum, not a calendar schedule for concurrent queues. Source order mirrors web tile order (layer then tech type) to preserve numeric behavior. Source game truth is not independently verified.
- Native tree overview and totals, layer grouping, per-technology current-level stepper, direct level picker in detail, remaining per-level cost and prerequisites, tree building/server-day/season gates, search and hide-maxed. Tree progress gating pair is preserved in the catalog but not interpreted (meaning of source IDs/threshold to verify). Reset/max per tree/all with confirmation. Squad 4 opt-in, total speed and flat deduction shown. Modifier sheet contains all source inputs; precise numeric options and labels included.
- Single local progress store (version 1) in Application Support, atomic JSON write; states survive navigation and restart. Missing storage starts default; corrupt storage blocks editing to prevent overwrite. Profiles/migration and recover UI belong to M5. Web import/export is legacy level-only JSON, independent of global modifiers. Import replaces levels only after confirmation, validates known IDs and clamps numeric prefixes; unusual scientific-notation malformed values may differ from JS parseInt semantics; canonical integer exports supported. Export through system file picker/share destination. No network or app cloud storage.
- Seven UI locales expanded to 90 matching keys. Game/data names and some diagnostic errors stay in source English, no unverified official translations. Detailed language QA and accessibility still M6.
- Source models remain unchanged; game art still not embedded pending release-scope review. Other calculators remain placeholders.

### Validation actually performed

- The JS fixture harness reads *exact* checked-in generated HTML (git blob 6216c0b246ee64513576c70be23d4088633b5042; pinned source commit 9f5875bd8f99fe1b595d5944b5989d973241b4f3), captures result data before UI output and uses actual DOM tile order via attribute extraction. Six deterministic scenarios (default, Development/Guild Duel and both queues, partial levels/Squad 4 excluded, maxed, zero floor) include raw and adjusted totals for every tree and overall, plus computed factors.
- Fixture regenerated byte-identically on Linux (Node.js); 13/13 legacy smoke assertions and three byte-identical regenerated web pages still passed. Catalog source validator passed. Static project and localization checks passed (39 object IDs, seven locales, 90 common keys, shared scheme XML; Swift source reference in sources build phase).
- Seven new Swift XCTest cases authored (golden parity for six scenarios x 19 tree subtotals and grand totals; Squad 4 behavior; maxed tech; tolerant legacy import/export; invalid/unknown/empty import; persistence roundtrip; corrupt storage preservation). Combined M0/M1/M2 expected 17 XCTest cases. **Native Swift compilation and XCTest execution for Build 4 are not verified here because Linux has no Swift/Xcode.** Golden regression accuracy is asserted by tests, not yet measured against executed Swift.
- No existing web files changed; M2 branch only, no merge to main.

### M2 acceptance checklist

- Check out feature/ios-m2-technology and run `swift test --package-path ios/Packages/PalmonCore`; expect 17 tests, 0 failures. In case of failure send full log.
- Xcode run simulator, Settings version 0.3.0 build 4. Home and Tools open same technology progress. All catalogs still show expected counts.
- Open Technology; initial totals and 19 trees appear. Open Development, edit a known tech level by stepper and detail picker; check totals change and level persists across switching tabs and app relaunch. Check search, hide completed and detail prerequisites.
- Set one or more exact modifiers, switch Queue 1/2 with different Field Lab values, verify total time changes; toggle Squad 4 and observe overall totals change without altering its own tree subtotal.
- Export legacy level-only JSON, change a level, import saved file and confirm replacement; verify imported level returns, modifiers unchanged. Cancel a destructive reset and verify no change; use a scratch test state before testing reset/max controls.
- Confirm app remains functional offline. Report actual manual results; M2 stays open until native tests and acceptance.

### M2 acceptance record

- 2026-12-25: Marcel confirmed Xcode build successful, 17/17 Swift tests and all nine manual checks passed. M2 accepted. M3 was briefly paused to discuss home dashboard and contextual modifier help; both added to roadmap and Marcel authorized continuation. No unverified game paths or screenshot assets will be invented.

## M3 implementation and acceptance (Build 5)

- 37 enabled building types / 73 independent slots, same source keys, exclusions and level sequence as web; exact Decimal stage selection (including peak stages). Default target 35 capped to known level; per-slot current and target; below-current target gives zero remaining work. Reset/max current or targets independently with confirmation.
- Source-equivalent per-stage ceiling for Gold/Lumber/Steel and Pharaoh Coin (with separate Build Calculus discount); electricity and other materials unreduced; floor adjusted time then subtract flat seconds per stage, clamp at zero. All source modifiers and both passes. Development Precision Engineering, Efficient Construction I-IV and Master Mason derive from saved technology levels; desert bonuses apply to types 71–75 only, as specified by web. No actual upgrade scheduling, no instant skill/cooldown or guild aid action modeling beyond source.
- Building overview, search, hide target-complete, current/target stage picker, per-stage detail with prerequisites, raw and adjusted costs/time, automatic bonuses, modifier form, single atomic offline JSON store. Web-compatible building JSON with _targets; modifiers retained on import. Invalid/corrupted saved progress blocks edits. Cross-tool bonuses refresh when opening Buildings; warning if research storage could not open. Source game/skill names retained (not claimed official translations).
- User explicitly requested resource shortening in both calculators: fixed M=10^6 and B=10^9, no K/T or localized replacement suffixes. Locale-specific numeric separators, up to 2 decimals; exact Int64 stored and used in calculations; tap displayed resource to toggle exact value. Even trillion-scale values expressed in B.
- Dashboard and contextual help remain planned M5.1/M5.2, not included in this build. Detailed official menu paths, localization review, device and accessibility checks are still pending. Game catalog and web formulas not changed.

### Validation actually performed

- Web fixture harness checks exact building HTML git blob d0a1608e7379db38bc9e9af8fa398b44e65ef707 at pinned source commit; executes original formulas over actual DOM tile IDs. Six scenarios (default, all modifiers + development, peak/independent slot, all maxed, zero time floor, target below current) store grand and all 73 instance outputs, plus factors. Regeneration byte-identical.
- Existing 13 web smoke assertions passed, three regenerated HTML files byte-identical, canonical dataset validation passed; 7 localization files with 126 matching keys. 7 new XCTest cases authored (6 golden scenarios, independent slots/peak, target below current, development/desert isolation, import/export, persistence/corruption, M/B display). Total expected 24 native tests. **Swift/Xcode not available in this environment; full native build and 24 tests remain pending.** No web or main changes.

### M3 manual acceptance

1. Switch to feature/ios-m3-buildings; swift test --package-path ios/Packages/PalmonCore (24 expected); run Xcode build 5 on simulator.
2. Open Buildings from Home and Tools, check 73 instances and default targets, change current and target independently, including 30.1 peak stage and one duplicate slot; check target below current shows zero.
3. Compare example identical current/target/modifier settings in web and app, tap compact resources to verify exact amounts. Test M/B formatting in both calculators.
4. Set Precision Engineering, Efficient Construction and Master Mason research levels; return to Buildings and verify automatic bonuses / totals update. Test desert speed affects only desert buildings and coin cost is independent.
5. Export JSON, modify current/target, import saved file and confirm both restored while bonuses unchanged. Validate cancel and reset/max with scratch progress.
6. Restart offline; verify building levels, targets and bonuses persist. Report Xcode and native suite results before accepting M3.

## M3 follow-up: duration comparison (Build 6, 0.4.1)

Marcel reported differing web/app times and provided exact modifier screenshots on 2026-12-25. M3 remains unaccepted. Main and checked-in web source are unchanged. Screenshot values: full Development (2.5% material, 20% speed, 10 min Master Mason), VIP 50%, lifetime 30%, monthly 10%, Sanctum 20%, guild tech 10%, Master Builder 25%, Cost Cutter 5%, Builder's Passion 180 min, Palmon 357 min, all six generic desert nodes +5% each, all specific desert nodes / title / aid / guild official / Build Calculus zero. Thus base speed 165%, desert speed 195%, time factor 1/2.65 or 1/2.95 and flat 32,820 seconds each stage. The screenshots do not include building current/target levels or the differing result values, so the exact user state and root cause of any numerical mismatch are not confirmed.

Two added golden cases use these exact modifiers with (a) all zero/default targets and (b) explicit mixed peak/desert levels. Actual pinned JS produces 1,483,806,598 seconds (17173d 16h compact, 17173d 16h 29m 58s exact) in (a). Camp 30→30.1 in (b) is 495,481 seconds (5d 17h compact, 5d 17h 38m 1s exact); Minting Center 30→31 with full generic desert and no specific bonus is zero. Independent Python arithmetic reconstruction matched all 584 instance subtotals across eight scenarios / 24,706 included stages, also matched grand times. This is not a native Swift execution.

Confirmed presentation difference: web fmtTime drops minutes whenever days > 0 and drops seconds whenever any higher unit is present, whereas DateComponentsFormatter had its own calendar-style formatting and max units. Build 6 replaces the shared technology/building format with deterministic elapsed duration decomposition exactly matching web; tap raw or adjusted time totals to reveal all units. Display effective building speed in per-building details and generic desert bonus in the overview. Allow decimal Palmon minutes in the field (357 vs 357.33 is 20 seconds per nonzero affected stage, not interchangeable). The resource and calculation engine logic are unchanged. Fixture now also captures actual web strings and verifies all 584 slot displays. Added duration unit test; expected combined 25 XCTest cases, native execution pending. Regeneration deterministic, 13 web checks and byte-identical HTML passed. 7 locales with 128 keys. For persistent discrepancies compare identical levels/targets and modifiers via exports/screenshots including the exact result; do not mark M3 accepted until native tests and comparison pass.

### Exact Armigo Hut screenshot received during follow-up

Marcel supplied app screenshot: Armigo Hut 31.1 → 35, displayed net 359d 5h 20min and raw 971d 2h 33min; stage 31-2 net 9d 5h 29min. Exact actual web JS isolated case (ninth scenario): 19 stages, raw 83,900,000 s = 971d 1h 33m 20s, adjusted 31,036,785 s = 359d 5h 19m 45s. Compact web 971d 1h / 359d 5h. Stage 31.2 raw 2,200,000 s, adjusted 797,368 s = 9d 5h 29m 28s. This confirms the old app was rounding net time to minutes and displayed raw time one hour too high; calendar-based formatter is the confirmed presentation path, exact calendar offset cause is not instrumented on device. No numerical formula change is warranted on the available evidence. Native dedicated regression test added; expected suite 26. Nine web cases / 657 slot comparisons; screenshot case isolated all other targets at zero for exact subtotal. User authorized continuation once this case has been checked; native acceptance still requires user validation.

### M3 final acceptance

- 2026-12-25: Marcel confirmed Build 6 looks good and explicitly accepted M3, including the Armigo Hut duration comparison. Requested M4. Native Swift/Xcode test-count evidence for Build 6 was not separately supplied; acceptance recorded as user-confirmed, not an independently witnessed 26/26 run.

## M4 implementation and acceptance (Build 7)

- Native achievement calculator: 39 source Fates / 36 visible by default; optional show unreleased toggle includes 3 hidden entries in both list and aggregate. Sort by rank/group like web. Search name, required Palmon or first-stage stat; hide VI. Search/hide completed affect list only; show hidden affects totals, same as web. Total activated, VI, achievement power, remaining upgrade items and current stat bonuses.
- Stage 0 inactive, free activation I after game requirements, paid I→II through V→VI using cost on the current stage row. VI has no remaining costs. Stats are absolute for selected row (not cumulative), percent values stored as integer hundredths; flat and percentage stats with the same name are separate aggregate keys. Exact integer calculations; M/B compact display for large values; tap numeric resource amount for full value.
- Detailed native card shows required Palmon/evolution, prerequisite Fate and stage with status, Camp level, server day OR season/day rules, all six stage stats and power/cost to next stage. Prerequisites inform planning but never block manually entered progress (web parity); no automatic claim that Palmon are owned or server time reached. Hidden content explicitly labeled. Original catalog names/skill terms retained in source language; no copied game artwork.
- Independent atomic version-1 local achievement store, same model from Home/Tools, corrupt state blocks edits. Reset/max all includes hidden entries after confirmation (web parity). Added manual JSON import/export of the same group-ID-to-stage structure as website localStorage; website does not currently have a dedicated export button, no automatic browser access. Existing research, buildings and time fixes unchanged; M5 profiles/dashboard/help remain planned.
- UI strings in seven locales (167 matching keys), game terms sourced as-is; language and accessibility tests remain M6.

### M4 verification actually performed

- Fixture generator pins exact fates calculator HTML blob 38e73359da2f05777efe09d864f6e8d4f3d2ee3c at verified web commit. Actual JS renderTotals, remainingCost, stageOf and visibleFates exercised for nine scenarios: empty visible/all, all activated, all maxed incl hidden with list filter, mixed visible/all, stat/hero search, clamped values. Every scenario has all 39 per-fate results, aggregate and filtered group IDs. Deterministic regeneration; independent Python reconstruction verified 351 per-fate results, nine aggregate/filter sets without discrepancies. Native Swift results not executed here.
- 13/13 prior JS smoke assertions, three regenerated web HTML files byte-identical, canonical catalog check and Xcode static 43 object IDs + scheme references passed. Seven new XCTest cases authored; expected combined 33 native cases. Swift/Xcode unavailable here, so native build and test execution pending.
- No main or website files changed.

### Manual acceptance

1. Switch to feature/ios-m4-achievements; run swift test --package-path ios/Packages/PalmonCore (33 expected), Xcode build version 0.5.0 build 7.
2. Open Achievements from Home and Tools, confirm 36 visible initially. Toggle unreleased →39 and confirm aggregate changes, search and hide stage VI do not alter sums.
3. Set a known Fate from 0 to I (cost unchanged; current bonus now active); compare stage III, VI and per-stage costs/bonuses with web. Percent and flat stats stay distinct. Stage VI remaining costs empty.
4. Check Palmon/evolution, Camp/server/season gates and prerequisite status; set required Fate to VI and confirm status changes.
5. Export stages, edit, import after confirmation; cancel reset/max on real data or test with scratch state; restart offline and confirm saved values. Research/buildings remain intact. Report native build and suite results before accepting M4.

### M4 acceptance

- 2026-12-25: Marcel confirmed Xcode build successful, 33/33 Swift tests and all manual checks passed. M4 accepted. Marcel requested M5 next. Existing Palmon/building/technology images and official translations remain M4.1 follow-up; no new game artwork or unsupported official translation claims.


## M4.1 — offline icons and provisional game names (Build 8)

- Marcel corrected the milestone order: M4.1 before M5. He approved provisional translations followed by comparison with the game. Existing M4 acceptance is preserved. M5 implementation and branch publication are paused.
- App reuses the repository's existing PNG directories through Xcode folder references, with no copied or generated art files in git. Research trees and technology rows/details, building rows/details, required Palmon list thumbnails/detail rows. All 19 tree, 448 tech, 43 building and 100 required-Palmon icon references resolve in the verified Git tree. Building icon is per type, not guessed per level. Missing resources use a neutral SF Symbol. No network lookup.
- 600 distinct catalog names in each of seven locale files: English source names, provisional German, Japanese, Korean, Simplified Chinese, Traditional Chinese and Thai. All 39 Fate names and 38 distinct Fate stat names, all research trees/technologies and building names, known named resources and upgrade tokens. Proper names and unknown resource IDs remain unchanged. No official translation claim. Original English entity names shown in detail for comparison; search matches both original and displayed text. Future official verification remains required. Modifier labels and contextual input help remain planned M5.2.
- Calculation implementations, canonical JSON data, golden fixtures, saved IDs, exports and website unchanged. No migration needed; existing app bundle ID and progress stores unchanged. Asset redistribution/App Store rights require final M7 confirmation.
- Verified here: canonical data validation, three byte-identical regenerated web pages and 13/13 smoke checks. Presentation validator checks localization-key coverage, icon references and project structure. Xcode and Swift unavailable in this environment; native build, actual PNG rendering and 33 XCTest cases still require Mac verification.

### M4.1 manual acceptance

1. Switch to feature/ios-m4-1-assets-localization, run the presentation validator and Swift package tests (33 expected). Build/run in Xcode and check Settings version 0.5.1 build 8.
2. Open research trees, technology list/detail and building list/detail; check icons load correctly and original names are visible in details. In achievements, check all required Palmon icons and names for one 4-Palmon group, including an evolution condition.
3. In German, check that achievement names, resources and bonus terms are localized. Search a German title and its English source name; both must find the same entry. Switch to English and at least one Asian locale to confirm localized content and layout. The remaining exhaustive locale review belongs to M6.
4. Restart offline and confirm icons load, existing progress persists, and research/building/Fate totals stay identical to Build 7 for the same values. Check resource formatting M/B remains unchanged.
5. Approve M4.1 before beginning M5. Final official terminology and image rights validation remain release gates.

## Current release-preparation status — M7, Build 20 (0.8.0)

This section supersedes earlier milestone status and placeholder identifiers in this historical handover.

- Build 18 user-accepted. M6.2 shipped shared seven-language contextual help for app/web; Build 19 added an original calculator app icon, privacy manifest, localized privacy summaries and macOS Release simulator preflight script.
- Build 20: user selected permanent bundle ID com.palmontools.app and the public support address kontakt.yutiforge@gmail.com; both app configurations use the confirmed identifier. Export profiles from the previous placeholder app before updating, since a changed identifier creates a different app data container. The native app and web help use an independent noncommercial community-project disclaimer and support link.
- User explicitly approved updating the previously blocked release documentation and publishing anonymized S9. S9 was restored with names, avatars and third-party identifiers covered; metadata stripped. It illustrates the research Sanctum in both Sanctum help topics, with a clarification in the building help. 18 images; 43 help topics; seven languages. Squad 4 and automatic/time bonus topics remain without screenshots.
- Publisher support confirmation supplied by the user: completely non-profit, community-driven sharing within the community and use of in-game screenshots permitted; avoid wording suggesting the tool is a publisher product. No monetization, IAP, advertising or claims of affiliation. The response is not an explicit confirmation of every existing extracted asset or distribution channel; broader App Store distribution and all other asset categories require clarification before release.
- User chose first TestFlight test only for themselves. Native Release build and archive, Apple Developer team/identifier registration, App Store Connect record, support/privacy URLs and privacy/export/age-rating declarations are still open. No build uploaded. The live web page and main remain untouched.
- See TESTFLIGHT.md for current instructions. Run bash ios/Scripts/testflight_preflight.sh on Mac (Xcode 26+ with iOS 26+ SDK). The previous build is preserved in git; no formula, catalog data or progress format changes.

## Build 21 — app icon refinement before first TestFlight upload
- User selected option D, an independent friendly mascot for the brand. Replaced only the original app icon with newly generated teal/gold botanical dragon holding a calculator with an ascending chart, no existing game character or logo used. Final bundled image is fully opaque RGB PNG, 1024×1024, full bleed.
- Marketing version 0.8.0 retained; build number incremented to 21. Build 20 archive was created successfully on the user's Mac, but must be superseded by a newly built Build 21 archive for the desired icon. Build 21 native archive and upload remain pending. No changes to app screens, web, catalog data, formulas, profile storage, bundle ID or signing configuration.

## M8 — parallel release preparation (Build 22)

- User reported Build 21 upload and progressed through the export compliance dialog; selected internal-only test for themselves. Device installation and full native beta acceptance are not yet confirmed. Keep Build 21 for current testing.
- Build 22 retains version 0.8.0 and adds a partial source Info.plist declaring no non-exempt encryption, with verification of the compiled app plist in macOS preflight. Existing calculation, app UI and catalog content are unchanged.
- New responsive web landing, original mascot/favicon and DE/EN support and draft privacy pages, linked from calculators via shared localized help runtime. Calculator HTML and formulas are untouched. Web landing is initially English; shared calculator help retains seven languages. No live deployment.
- Confirmed GitHub Pages base URL, operator name and conditional address disclosure preference. Street address intentionally not committed; privacy draft is not final. APP_STORE_RELEASE.md contains proposed seven-language metadata, screenshot plan and release gates.
- Pending: native QA, live deployment and verification, operator/privacy/rights review, public privacy link within app, external beta and release approval.

## M8 — Build 21 internal beta acceptance

- Marcel reports all checks work and authorizes moving forward. Internal Build 21 is accepted by the owner; no independent device logs or individual test evidence were provided.
- Build 22 source remains at 0.8.0 with the export compliance declaration. Next gate: local native preflight, then archive validation. Preserve local Xcode signing settings; do not reapply a conflicted stash or make unrelated project changes.
- Store screenshot capture guide is ready in STORE_SCREENSHOTS.md. Privacy/rights review, live web deployment, broader test distribution and store submission remain separate gates.

## M8 — Build 22 preflight finding and fixture correction

- Owner supplied Mac preflight log: 56 XCTest tests executed, 264 assertion failures in the building parity test (visible excerpt identifies synthetic scenarios); the native Release simulator build did not proceed. No new archive/upload is approved.
- Fixture generator injected impossible dropdown values directly into browser storage: guild official 5% (actual web/native choices 0/2%), construction aid 5% (0/10/20), sanctum 5% (0/20/21/22), Builder's Passion 40/45 minutes (0/36/72/108/144/180). The native normalizer capped guild official at 2%, explaining the observed 3 percentage point speed divergence (92 vs 95, 72 vs 75). Other impossible values were within numeric bounds but not selectable.
- Corrected fixtures use only real dropdown options; generator validates every modifier select against the pinned HTML, validates pass toggles and numeric Palmon time; Swift parity test explicitly checks fixture normalization. Single-building case now covers positive time. Still nine scenarios, 65 slots each. No calculation, UI, data, build number or persistence changes; Build 22 remains 0.8.0.
- Validation: generator ran successfully, deliberately invalid guild value fails; independent Python mirror of the unchanged Swift calculation matched every one of 585 instance results, nine aggregate totals and factors. This is not a native Swift run. Repeat Mac preflight; require 56/56 XCTest green and Release simulator artifact verification before archiving.

## Build 22 — native preflight passed

Owner supplied Mac log (25 Dec 2026): 56 XCTest tests, zero failures, all suites passed. Unsigned Release simulator build succeeded with Xcode 26.2/iOS Simulator SDK 26.2; compiled assets, privacy manifest lint and export compliance flag passed. AppIntents metadata extraction skipped because no AppIntents framework is linked. This is native simulator preflight, not a signed device archive or approval of external distribution. Proceed to genuine App Store screenshot capture (STORE_SCREENSHOTS.md), then legal/privacy gates and archive validation.

## M9 — Build 23 native staging (26 Dec 2026)
- Native Settings links for future privacy/legal notice, seven localized labels, DE/EN language-aware anchors. No new calculation or data changes. The linked pages are not yet approved or deployed; the full texts and web integration remain private.
- Build 22 native preflight passed. Build 23 requires a new Mac preflight. Existing main unchanged; no release, external TestFlight or Pages deployment. Publisher clarification pending.

### Build 23 technical follow-up — web publication gate
The draft-only assertion in `verify_web_release.py` has been corrected: automatic checks recognize consistent draft/final pages, and the explicit `--web-release` preflight blocks incomplete or draft legal pages. Eleven regression tests added. Native app build number stays 23. No legal-text upload, deploy, main merge or external distribution. See APP_STORE_RELEASE.md for final release command.

## M10 — release candidate staging (26 Dec 2026)
- Marketing version 1.0.0, build 24, permanent bundle ID unchanged. Update both target configurations, static release verifier and compiled Info.plist preflight checks. No change to calculation logic, catalog data, translations, images, UI, profile storage, signing configuration, or web files.
- Owner reported Build 23 functional acceptance; legal links remain untestable in production until deployment. Owner reported store metadata and screenshots completed in seven languages, app review contact/notes configured, pricing free and mainland China excluded. No independent App Store Connect or signed archive verification.
- Owner reported publisher permission to use data; retain the exact written reply and verify the scope for App Store distribution and in-game screenshots/icons/translations. No assumption of broader permission from this statement alone.
- RC is staging only: native preflight, signed archive checks, internal TestFlight smoke test, approved DE/EN legal pages and live URLs, final App Privacy answers, content rights and owner release authorization remain gates. No main merge, Pages deployment, external distribution or App Review submission.

### Build 24 preflight correction (26 Dec 2026)
- Owner pull succeeded; Mac preflight stopped at obsolete Build 23 assertion in `verify_premium_design.py`. Remove only this duplicate version guard: `verify_release.py` remains the authoritative static version check (1.0.0/24), and native preflight checks the compiled Info.plist. All design/resource assertions remain intact. Reviewed all iOS test scripts for stale version literals. Static checks passed individually using hash-matched files and the verified Git tree icon path listing for catalog presentation; 17 web smoke and 11 legal-gate regressions passed. Full Mac preflight still required. No binary, build number, website, calculation, signing, or distribution changes.

## M10 — Community Beta legal pages deployed (26 Dec 2026)
- Owner explicitly approved public deployment of the prepared German/English privacy policy, legal notice and support pages; private legal-review files remain outside GitHub. Consumer Gmail retained subject to legal assessment, with intended 90-day deletion after resolution. Publisher's existing non-profit community-sharing and screenshot permission remains the basis; no wider express App Store permission is claimed.
- Main commit `531ef8e9518a9a3fc8ef086df0d654c5ca7a6cec`; development branch legal integration `f95c6206e6495c43797f3014ddb5d08733c99328`. GitHub Pages deployment run 51930247084 completed successfully. Live GETs for privacy.html, impressum.html, support.html, index.html, shared help script, site assets, anonymized S9 and all three calculators returned HTTP 200 and matched staged files byte-for-byte; both legal language anchors verified. Base: https://palmon-tools.github.io/palmon-calculator-tools/.
- Strict web release gate, 11/11 release-gate regression tests and 17/17 web smoke tests passed; generated calculators matched source. Existing main calculators/generators changed only by injecting the shared help script. All catalogs/formulas unchanged; iOS build 24 unchanged. Earlier draft-only and no-deployment notes are historical.
- Next: verify legal links in the installed iPhone/iPad beta, check external TestFlight group Fury review and configure limit 100 after the remaining provider/data-flow and beta readiness checks. Store App Privacy declarations and final public App Store rights review remain separate. No public TestFlight link or App Store submission performed here. This deployment is not legal certification.

## M11.1 — Technical audit completed (29 Dec 2026)
- Owner reported Apple external TestFlight approval; beta invitation copy prepared. Actual invitation count/feedback not independently verified.
- Audit report: [M11_1_TECHNICAL_AUDIT.md](M11_1_TECHNICAL_AUDIT.md). 17/17 web and 11/11 gate tests, strict gate, canonical data, translations, generated reference and nine live URL checks passed. Native test rerun requires Mac/Xcode; prior 56/56 remains historical. Main and feature shared product blobs identical at audited revisions. No product code, build or Pages changes.
- Highest priority confirmed finding: unbounded local profile recovery copies can persist after active-profile deletion. Plan a safe retention/clear-recovery correction and privacy disclosure before store release. Other findings: error localization, numeric locale, CI and future catalog presentation/multi-window/accessibility verification. Proceed with M11.2 and prioritize candidate fixes separately from active beta.

## M11.2 — Privacy and release gate review (29 Dec 2026)
- Owner instructed to retain all M11.1 findings and continue. [M11_2_PRIVACY_AND_RELEASE_GATES.md](M11_2_PRIVACY_AND_RELEASE_GATES.md) records A01–A07 in the Build 25 backlog, App Store privacy decision matrix, provider/DSA/rights review and proposed bilingual current-build recovery disclosure. Actual retention/clear controls to be implemented with A01, not promised prematurely.
- GitHub raw endpoint specifics, actual production Apple report usage, Gmail/provider assessment, app-specific DSA declaration and public distribution rights remain open. No final blanket Data Not Collected answer. Current-build recovery disclosure prepared, not deployed; owner approval needed. No code change or version increment. Original publisher response remains the basis for noncommercial beta; no broader permission inferred.
- Next: M11.3 feedback management can proceed while these questions are resolved. No raw TestFlight or support data in public issues. Store submission remains separate.

## M11.2 — Owner decisions and recovery disclosure (29 Dec 2026)
- Owner confirms private operation independently of Yutiforge. App-specific DSA declaration remains to be verified; no other app/account changes. Apple integrated aggregate diagnostics/performance reports are optional, not enabled/configured here; production privacy label remains subject to actual data flow. No additional analytics SDK planned.
- Owner explicitly approved current-build recovery disclosure in DE/EN. Section 6 updated in feature commit `7085c76e659589058ba8832f6a38f6eb028f5f77` and main commit `4d992f4ac9ec972df3184a29f052f65fe927416a`. GitHub Pages run 52549154940 completed successfully; live HTTPS GET for privacy.html returned 200 and matched staged content byte-for-byte. Strict web release gate and 11/11 regressions passed. Only privacy.html changed publicly. Build 24 unchanged; A01 recovery deletion/retention controls remain Build 25 scope.
- Provider roles/retention (GitHub raw/Pages and Gmail), actual Apple privacy declarations, app-specific DSA and final public App Store rights scope remain release gates. Continue M11.3 feedback management; no public store submission during the beta.

## M11.3 — Community beta feedback (29 Dec 2026)
- Owner reports positive feedback only so far, no reported bugs (tester count/telemetry not independently verified).
- B01 (Build 25 candidate): expose existing Max tree levels action in each research tree, as a separate visible button in the same section just below Hide completed technologies. Remove its duplicate from the ellipsis menu; Reset tree levels remains there. Existing confirmation, persistence, tree-only scope, storage protection and all seven localizations remain unchanged. Global Max all levels stays in the global menu. No calculator, catalog, web, profile data schema or build-number changes.
- Static source/diff checks passed; existing translation keys confirmed in all seven languages. Native Xcode build and manual acceptance pending: iPhone/iPad; cancel confirmation leaves levels unchanged; confirm updates only selected tree, preserves modifiers and persists across relaunch; hide-completed on/off correct; reset still available; verify all seven languages and VoiceOver. Include B01 with planned Build 25; keep TestFlight Build 24 running without reupload for this change alone.

## M11.4 — Build 25 candidate: A01 recovery management (29 Dec 2026)
- Implemented A01 in candidate source without changing the shipped Build 24 or the build number. Successful explicit restore with a structurally valid previous library keeps its byte-for-byte recovery copy and removes older UUID-named restore copies. No cleanup on launch or ordinary profile deletion. Failed restore preserves all copies. A corrupt/oversized previous library or cleanup failure retains recovery material; a successful restore still adopts the new state and reports the cleanup warning. Legacy migration files are retained until explicitly cleared. Historical copies may persist until a successful restore or explicit cleanup.
- Profiles > Backup now contains a destructive Clear recovery copies action with confirmation, available only when an active library has loaded. The store independently validates the active file before deletion; only exact legacy filenames and UUID-named regular restore files are eligible, never symlinks, directories, unknown files, current profiles, or user exports. Restore dialog explains normal retention. Six new localized UI keys in seven languages.
- Five added XCTest cases (61 methods total): repeated successful restores, injected write failure, corrupt previous file, explicit clearing including legacy/unknown files/symlinks and active profile deletion, and refusal to clear a corrupt active library. Source ordering check and existing platform-independent design, release, localization/icon and input-help checks passed; Swift/Xcode unavailable here, native 61-test execution and iPhone/iPad acceptance still required. No claim of native test success.
- Before releasing Build 25: manually export a backup; test migration, multiple restores, cancel/confirm clear and subsequent restart, error handling, all locales and iPad multi-window isolation (A06). Prepare final DE/EN privacy wording only after actual behavior is verified: automatic previous-library copy; on normal successful restore older restore copies removed; failed restores and legacy/older copies can remain; explicit locally confirmed clear does not touch current profiles or exports; no remote transfer. Live Build 24 policy remains unchanged until new behavior ships. B01 included; A02–A07 and legal release gates remain open.

## M11.4 — Build 25 candidate: A02 and A03 (29 Dec 2026)
- A02: stable AppFailure keys and optional arguments replace pretranslated error strings across startup, research/building/achievement, profile and catalog update surfaces. Errors render using the selected AppText bundle, including after changing languages; 22 new keys in all seven languages. Known domain errors, invalid decoding, storage and network failures are mapped; unexpected failures use a generic message, without displaying raw technical descriptions or paths. The original Core LocalizedError descriptions remain available to developers. Recovery warnings use existing translated keys. Parameter replacement is literal and not a printf invocation.
- A03: explicit selected app locale (system locale for System setting) used for display-only numeric formatting, including dashboards, totals, resource M/B and exact values, bonus percentages, exact duration seconds, achievement stats and decimal inputs. Keep canonical IDs, building level notation, raw data, formulas and compact web duration rules unchanged. No web change. Three additional XCTest methods (64 total) cover error classification, safe parameter substitution and explicit numeric locale overrides. Native Swift/Xcode execution and device checks pending; do not treat static checks as native test success.
- Acceptance: on a German system select English, and vice versa; check totals, bonuses, resource tap exact display and decimal input save/reopen (1.25 vs 1,25). Check seven-locale invalid JSON, unavailable network, incompatible catalog and storage/reopen errors; confirm existing error changes language when switching. Continue A04–A07; keep Build 24 and public policy unchanged until candidate verification.

## M11.4 — A04 owner decision: manual QA only (29 Dec 2026)
- Owner prefers no additional automated GitHub CI tests to avoid cloud consumption and possible costs. Do not configure GitHub Actions test workflows, runners, or new paid services. Existing GitHub Pages deployment remains untouched. A04 closed by owner decision with manual alternative.
- Strengthened existing local qa.sh: regenerate research and achievement references into a temporary directory, compare byte-for-byte with the committed Swift fixtures; fail on mismatch without editing fixtures. This runs for local static-only and full QA, with the existing building fixture generation and Swift tests on full mode. Shell syntax and 6 research / 9 achievement scenario comparison passed in the preparation environment. Native execution remains pending on Mac. Before each candidate archive run `bash ios/Scripts/testflight_preflight.sh --web-release` from the complete checkout; preflight also builds the simulator app. Bump version-gate expectations only when preparing Build 25. No app, web, beta or deployment change. Continue A05–A07.

## M11.4 — A05 future catalog release safeguards (29 Dec 2026)
- Expanded [CATALOG_UPDATES.md](CATALOG_UPDATES.md) with a manual, pre-publication gate covering stable IDs, actual game counts, exclusions/slots, Web/Swift reference parity, seven locales, artwork/help and manifest activation. Release 1 remains live; do not publish a data-only release requiring unavailable translations/assets or incompatible old clients (manifest v1 has no min-app-version). No CI added.
- Added two synthetic native test methods (66 total): real research cost delta (12345 Lumber for an unfinished level), install/restart/rollback and unchanged profile bytes; new synthetic research ID with missing icon/source name, checking compatibility and refused rollback when the saved profile uses that ID. Uses in-memory snapshots and temporary stores only. No live JSON, web, app build or manifest change. Independent canonical source validation passed on temporary equivalents of both synthetic datasets (448 and 449 technologies respectively). Native test execution and manual UI fallback checks remain pending. A06/A07 next.

## M11.4 — A06 iPad scene safety (29 Dec 2026)
- Current source had Xcode automatic scene-manifest generation enabled in Debug and Release, and RootView creates its own ProfileManager. Multiple same-app scenes could independently keep stale profile and catalog state and overwrite the same local files; this was a source-level risk, not a reproduced Build 24 data loss.
- Conservative candidate decision: explicitly disable simultaneous Palmon Tools scenes using UIApplicationSceneManifest.UIApplicationSupportsMultipleScenes=false with an empty UISceneConfigurations dictionary (SwiftUI lifecycle retained). Turn off auto-generation of that manifest in both target configurations so Xcode cannot reintroduce a multi-window entry. Keep WindowGroup, profile storage, iPhone/iPad device families, all four iPad orientations and ordinary system multitasking support; no UIRequiresFullScreen change. Do not promise independent same-app windows until a coordinated store/session design is implemented and tested.
- Apple references: https://developer.apple.com/documentation/BundleResources/Information-Property-List/UIApplicationSceneManifest/UIApplicationSupportsMultipleScenes and https://developer.apple.com/documentation/Xcode/build-settings-reference (scene manifest generation).
- Static release verification now checks source plist, Debug/Release configuration, device families, orientations and no full-screen requirement. Manual TestFlight preflight additionally verifies the compiled simulator plist's explicit false, device families, orientations and no forced full screen. Source plist parsing, release/design/catalog presentation checks and preflight shell syntax passed. No new Swift tests for this configuration-only change (66 methods remain); Xcode build and runtime device behavior still pending.
- Required owner acceptance on iPad: upgrade from Build 24 without uninstalling; open active profile, change research/building/achievement and persist; try creating a second own window via iPad window controls/app switcher, verify no simultaneous second Palmon Tools scene opens; reopen original; use Palmon Tools beside another app where OS permits, rotate portrait/landscape, background/foreground/relaunch, verify profile and catalog unchanged. Also verify normal iPhone startup. If preflight or device test fails, stop release and inspect actual signed archive Info.plist (UIApplicationSceneManifest.UIApplicationSupportsMultipleScenes false, UIDeviceFamily 1 and 2, no forced full-screen requirement). No live app, build number, website, or release upload change. A07 next.

## M11.4 — A07: accessibility and display preparation (29 Dec 2026)

- Preserved the accepted design and all existing calculation/data, profile formats, localization strings and web files. Adaptive resource/value rows stack at accessibility text sizes; dashboard progress and achievement names/requirements use the same adaptive layout. Exact values remain tappable and retain full VoiceOver labels; allow vertical text wrapping. Dashboard expansion and profile action controls have explicit 44-point minimum dimensions. Warning and success text uses the adaptive palette; light gold slightly darkened. Status text and requirement icons retain non-color indications.
- Extended the existing local design verification with 48 opaque palette contrast pairs (all passed; minimum 4.52:1) and source-level accessibility guards. Local static checks also passed for catalog/source-name coverage, release verification, seven-language help and presentation, 17 web smoke assertions, 11 web-release regression tests and final-page structure. Native system foreground colors and rendered appearance still require manual verification. This is not a full rendered accessibility audit. No GitHub Actions workflow added.
- Final candidate contains A01–A07 and the visible max-tree action (B01). Native build, 66 expected XCTest cases and manual acceptance are still required. Version remains 1.0.0 (24) intentionally until candidate acceptance; the distributed TestFlight build remains unchanged. Do not archive/upload this candidate under the already-used build number.
- See BUILD25_ACCEPTANCE.md for the combined Mac acceptance gate. Only after owner confirms successful native preflight and manual testing may source versions advance to 25 for a fresh preflight, archive and TestFlight upload.

## M11.4 — Build 25 community-beta preparation (30 Dec 2026)

- Owner provided Mac preflight log for `654e96f` (Xcode 27.3): 66/66 XCTest, 17/17 web smoke and 11/11 release checks, unsigned Release simulator build and compiled single-scene/device-family/orientation verification passed. Owner then reported remaining manual checks successful, requested the confirmation dialog closer to the max-tree action, and confirmed the revised behavior on `02723ab` worked as intended. No independent manual device observation.
- Advance marketing version 1.0.0 to build number 25 in both Xcode configurations and align authoritative source and compiled version checks. No formula, catalog, storage, signing, UI or live web changes in this numbering commit. No CI. Repeat full Mac preflight before signed archive/upload. Build 24 remains the distributed build until the new beta is made available.
- Review/update bilingual recovery-copy disclosure for A01 before Build 25 tester availability (normal cleanup on successful restore, exceptions, deliberate Clear recovery copies action). Live policy is not changed by this commit; public App Store rights/privacy/DSA and submission gates remain separate. No signed archive, upload or external group change performed here. See BUILD25_ACCEPTANCE.md and TESTFLIGHT.md.

## R01 — Build 25 privacy disclosure prepared (30 Dec 2026)

- Owner supplied Mac preflight log for numbered Build 25: 66 XCTest cases (zero failures), 17 web smoke assertions, 11 web-release regression tests, successful unsigned Release simulator build, compiled manifest and device/orientation/version checks. Owner reports archive/upload steps completed; processing status and actual group availability have not been independently observed.
- Section 6 of privacy.html now describes the verified Build 25 restore-copy lifecycle, exceptions, and explicit deletion under Profiles → Backup. Older builds are distinguished so that the text also describes the ongoing Build 24 beta accurately. No other policy section, app code, data, build number or site content changed. This is factual source-based wording, not a legal compliance determination.
- Feature-branch staging only pending owner confirmation of publication; main and live website remain untouched. After approval publish only privacy.html to main, verify successful Pages deployment and actual public HTTPS contents. Release gate R02–R09 remains open; see RELEASE_READINESS.md. No App Store review submission.

## R01 complete / R02 started (30 Dec 2026)

- Owner approved bilingual recovery disclosure. Only privacy.html published to main `ffd585baa8edb4580aacc277df8fa6c33d27e0d6`. Pages run 52722611252 succeeded; live HTTPS returned 200, exact Git blob `9a8db913da239fd222543663498d2bf1a2879ab1`, both language sections and Build 25 deletion controls present. No binary or catalog change.
- R02: source-based data-flow/manifest audit and Apple guidance reviewed; see R02_APP_PRIVACY.md. Actual App Store Connect disclosure, production developer report use and GitHub raw endpoint clarification remain pending. Do not submit a blanket no-data declaration without completing review. No App Store Connect change performed.


## R03 — Provider desk review (30 Dec 2026)

- Confirmed general GitHub service metadata and Pages IP logging documentation; exact unauthenticated raw endpoint retention, roles and Apple-label applicability remain open. Google explicitly does not provide a consumer Gmail DPA; actual role and transfer assessment pending. Provider inquiry drafted, not sent. See R03_PROVIDER_PRIVACY.md.
- R02 screenshot showed initial data-collection question with neither option selected; preceding screenshot had no English privacy URL confirmed. Aggregate-only production reporting treated as provisional owner preference, actual usage unverified. No App Store Connect changes.
- Documentation-only feature branch update; no Build 25 source, manifest, site, main branch, CI or release change.

## R04 / R05 — Rights and DSA preparation (30 Dec 2026)

- R04: inventoried repository asset directories, catalog and game-package-derived name translations; distinguished publisher's existing nonprofit community/screenshot response from broader scope not expressly established. Owner previously confirmed data use and prefers relying on existing correspondence. Private attachment and supplemental App Review note prepared as instructions only; actual rights scope must be sufficient before public submission.
- R05: owner previously confirmed Palmon Tools independent of Yutiforge and noncommercial. Apple/DSA guidance reviewed; app-specific non-trader is plausible subject to actual circumstances, including shared support address and separate business status. Earlier screenshot showed trader; current selection is unverified. Confirm app-specific status without changing other apps. Existing legal notice unchanged.
- See R04_R05_RIGHTS_DSA.md and RELEASE_READINESS.md. Documentation only; no new CI, app, site, main branch or App Store Connect edits.

## R05 owner-confirmed / R06 started (30 Dec 2026)

- Owner reported app-specific DSA status saved after non-trader instructions. R05 owner-confirmed; actual screen not independently inspected.
- R06: confirmed target build 25/1.0.0, iOS 17, both device families and bundle ID in source. Main ffd585b with successful deployment 52722611252 unchanged; direct HTTPS GET returned 200 for index, support, privacy and impressum. Existing accepted listing preserved; final App Store Connect checks in R06_STORE_LISTING.md. No live/account edits or release submission.
- R02/R03/R04 remain open independently of listing completion; no new CI or app build for documentation-only changes.

## R06 owner-confirmed / R07 started (30 Dec 2026)

- Owner reported R06 final entries completed (Build 25 visible/processed, manual release and copyright instructions). No independent App Store Connect inspection. R06 owner-confirmed; no review submission.
- GitHub comparison 5b7d2ab → 46e0db8: only docs/ios and privacy.html changed, no new native binary inputs. R07_TESTFLIGHT_ACCEPTANCE.md summarizes prior 66/66 native and manual acceptance, with remaining targeted Fury availability, in-place update, existing profile persistence and actual Build 25 feedback checks. No need for new build or full redundant local tests.
- No external group, main, CI, signed archive or website changes. R02/R03/R04 remain open.

## R07 owner-confirmed (30 Dec 2026)

Owner explicitly marked all three final TestFlight checks complete (Fury Build 25 availability, in-place update with data retention, and Build 25 feedback/crash check). No independent App Store Connect inspection or specific tester/crash figures. R07 accepted on owner confirmation. Next R08 preparation; R02/R03/R04 remain open and no public submission, merge, tag or deployment performed. Documentation-only update.

## R08 — Git release preparation (30 Dec 2026)

- Created and independently re-read release/ios-1.0.0-build25-candidate at d6aba327881774ef7b764a61b33115fd39e330a9 (R07 acceptance snapshot); numbered code source 5b7d2ab, identical native subtree eed44ce6f3187aa334716b821c38266a07f7deda. No signed archive verified independently.
- Direct complete tree comparison vs main ffd585b: 409 shared files all identical SHA and mode; 98 additional files exclusively ios/ (79) and docs/ios/ (19). Historical commit divergence 64 ahead/7 behind is not an actual web difference at branch tips.
- R08_GIT_RELEASE.md records final merge plan and exact Git object IDs. Main and live site untouched; no final tag, GitHub Release, CI or App Store submission. Final integration needs owner authorization and R02/R03/R04 clearance. Snapshot branch is a fixed candidate reference, not a development branch.

## R02/R03 — Owner-approved practical scope assessment (30 Dec 2026)

- Owner approved keeping GitHub downloads and Build 25, relying on actual Apple App Privacy scope (integrated vendor code) and aggregate-only production reporting; no mandatory wait for GitHub inquiry. No GitHub ticket sent. Technical connection metadata and unknown exact provider retention remain transparently disclosed; no claim of zero provider logging.
- R02 candidate No Data Collected conditional on actual practices, not a legal certification. App Store Connect label/URL and actual reporting behavior not independently verified. R03 desk review complete; controller/processor and transfer specifics remain residual legal checks, consumer Gmail provisional and mailbox operating practices to confirm. No new build, manifest change, website publication, main merge or App Store review submission.

## R02 preview verified / R04 attachment handoff (30 Dec 2026)

- Owner screenshot confirms English (US) privacy URL and No Data Collected preview; publish button visible. Owner asked to continue after publication instructions. Record owner-indicated completion; actual publishing and other localizations unverified. R03 residual legal checks unchanged.
- R04: prepare private attachment of original support correspondence in App Review Information, with accurate supplemental review note; do not claim extended license from the existing quotation. Owner to confirm rights scope and actual attachment. No source, policy, account or main changes.

## R04 owner entries confirmed / R09 handoff prepared (30 Dec 2026)

- Owner reported all entries completed after content-rights and attachment instructions. No independent account/attachment or exact scope verification; outstanding material rights/privacy uncertainties not waived.
- Refreshed direct tree comparison pre-documentation f7ed0cb vs main ffd585b: 409 shared files identical; 99 new paths (79 ios, 20 docs/ios), native subtree identical to fixed candidate. R09_APP_REVIEW.md prepared. Await explicit main merge and separate review submission authorization; no main/site/release changes.


## Final integration authorization — 30 Dec 2026

Owner explicitly authorized merging the accepted Build 25 feature history into main and intends to submit to Apple personally. Immediate App Store Connect follow-up: Support URL required for all seven localized product pages; use https://palmon-tools.github.io/palmon-calculator-tools/support.html (HTTPS 200 verified). No Apple submission or public app release performed by this integration. The merge preserves the 409 existing main files and the accepted ios/ subtree; only release documentation is added/updated. Remaining material privacy/rights checks are not legal certifications. No new CI, signed archive, final tag or public GitHub Release is created here.
