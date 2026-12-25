# M5 catalog updates — Build 12

Current app version: 0.6.1 (12). Supersedes older M5 status/test instructions.
The previous local-profile build passed manual acceptance; its native XCTest count has not been supplied.
M5 Build 12 still requires native build and acceptance. M5.1 dashboard and M5.2 contextual input help remain planned.

## Update policy

- On cold launch, load the validated local catalog immediately, then check the public GitHub manifest in the background when automatic updates are enabled. Settings also has an explicit manual check.
- Release numbers are monotonically increasing integers, independent of the source game's version. Release 1 is the current approved static data, with 448 technologies, 35 enabled building types, 65 building instances, 36 achievements.
- Manifest schema 1 pins the immutable data-source commit and the exact names, byte counts and SHA-256 digests of the three known JSON files. No user-defined URLs, redirects, credentials or uploads.
- Network is optional. Validate all three downloads, schema and references before use. Display failure status and keep the last valid data. Downloaded data and one prior snapshot are stored together in a single atomic cache file; the bundled catalog remains available.
- Existing profiles are revalidated immediately before switching data. An incompatible update or rollback is refused rather than clamping or silently removing saved levels. The profile file is never rewritten by a catalog update.
- Rollback keeps a high-water release marker so the removed release does not install automatically on the next launch. A manual check explicitly allows retrying a newer release.
- If the cache is invalid, use its validated prior snapshot or bundled data. If that catalog cannot represent saved progress, block calculator editing and allow a manual newer catalog check in Settings; do not overwrite progress.
- Only catalog JSON updates are supported. New UI layout, calculation algorithms, translations and game icons require an app build. Missing new names/icons use existing fallbacks. SHA-256 verifies consistency with the trusted manifest, not authenticity independent of GitHub repository access.

## Publish a reviewed data release

1. Commit and publish the three updated canonical JSON datasets and their matching regenerated web calculators to the public repository.
2. Run the existing canonical validation and web parity checks; review all changed data, stable IDs and compatible profile ranges.
3. From a Git checkout, on main, run `python3 generate_catalog_manifest.py <next-release> <full-published-data-commit-sha>`. It reads data from the specified commit using git show, not from mutable working files.
4. Review the manifest and commit/push it to main only after the referenced source commit is available. Never reuse an existing release number for different bytes. The app fetches main/catalog_manifest.json then files from the pinned commit.
5. The iOS bundle must contain a manifest matching its three bundled data files. Update those together in the iOS branch before a new build.

## Native QA

```bash
node ios/Scripts/generate_building_fixtures.cjs . /tmp/palmon-building-reference.json
PALMON_BUILDING_FIXTURE=/tmp/palmon-building-reference.json swift test --package-path ios/Packages/PalmonCore
open ios/PalmonTools.xcodeproj
```

45 XCTest cases expected. Seven new synthetic tests cover bundled manifest integrity, malicious manifest paths/schema, corrupted/missing files, invalid catalog with correct hash, release suppression/rollback, cache recovery and profile file unchanged. Test release 1 is the actual baseline; no new production release is created merely to test downloads.

Manual acceptance: Settings reports 0.6.1 (12), release 1; online check reports current; automatic check toggles on/off and persists; profile data is unchanged after check; offline check retains catalog and allows calculation; restart offline; inspect the same data in the three calculators. Successful live installation and rollback should be verified when the next reviewed data release is available (or in isolated development QA), not by publishing dummy production data. Native Xcode/Swift not available in the agent environment.

## Next milestones

M5.1 remaining research/building targets, resources and cumulative work time, dashboard scoped to active profile, relocate catalog diagnostics to Settings. M5.2 verified contextual bonus/help text in all seven languages. Then M6 device, accessibility, localization, parity, performance and CI; M7 signing, distribution rights, TestFlight and release.
