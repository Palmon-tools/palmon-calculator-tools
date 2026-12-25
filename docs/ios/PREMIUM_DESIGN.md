# M6.1 – Premium Gaming × Modern & Friendly (Build 15, 0.7.0)

Design decision: Midnight (dark blue / mint / amber) and Daylight (bright neutral / ink / teal), with one common visual language. Existing native navigation is preserved. Settings > Appearance offers System appearance, Daylight and Midnight, independent of the app language. System is the default. Original category illustrations are bundled at `ios/App/DesignArt`; existing catalog pictures are unchanged. The illustrations are visual category symbols, not representations of specific game buildings or items.

- Dashboard: adaptive one/two-column layout, illustrated calculator entry points, progress indicators, remaining upgrade counts, work times and resource totals. Research uses maximum levels and buildings use selected targets, as before. No combining different target scopes into a misleading resource total. Exact amounts are still available by tapping compact M/B values.
- Tools, research, buildings, achievements, profiles, modifiers, settings and input help share the adaptive palette. Native list controls, menus, search, imports and destructive action confirmation remain intact. Resource symbols are supplemented by the localized names. The image cache is bounded; input help adapts to accessibility text sizes.
- All seven UI languages include appearance labels. The help content itself is intentionally unmodified; genuine user-provided screenshots and revised wording remain a separate pre-TestFlight requirement.
- No changes to PalmonCore, the web calculator, catalog files, application identifier, progress storage or saved calculation inputs.

## Build 15 acceptance (to be tested on Mac/iOS)

1. Xcode build and Swift package tests including the generated building reference fixture.
2. System, Daylight and Midnight; changing appearance immediately updates all tabs, sheets and the navigation stack. Settings survives a cold app launch. Check iOS system change when System is selected.
3. Dashboard: all percentages, remaining amounts, work times, reached targets and squad exclusion agree with Build 14; tap amounts and expand all resources; follow research/buildings/achievements and return. Existing data remains intact after upgrading.
4. Check main and calculator/detail screens, profile actions, bonus controls, import/export, search, settings and help sheets in both modes. Actual illustrations visible; fallback symbols still usable if an image is unavailable.
5. Small and large iPhones, iPad portrait/landscape and split-view; larger accessibility text, VoiceOver, Reduce Motion, seven supported languages. Check no cutoffs and no inaccurate/inaccessible labels; contrast and scrolling must be visually checked on target hardware.
6. Offline launch, profile switches and backup, catalog update and rollback behavior, web parity regression. No new catalog release is published here.

M5.2 Build 14 was accepted by the user. This change is a design preview (Build 15), not a sign-off of the M6 quality gate. Full native testing, help refinement with real screenshots, final QA and TestFlight preparation still follow. The build identifier is not yet a release candidate.
