# A6 acceptance — 2026-12-31
Reference: Palmon Tools 1.0.0-rc.1 (6), debug APK, SHA256 c3eb38a006a29bf2e4b0ee97f83ad5038cb2b8c05127f35021a1ad07c7d03b90.
User confirmed all works and requested A7. Previous automated test results are recorded in CURRENT_HANDOVER. User acceptance is not a device-by-device test log.

Before releasing recovered source or a new target SDK:
- Rebuild, regenerate all website references, run codec, catalog, display, language, web roundtrip and packaging verification.
- Install on actual Android phones/tablets/API 36 and old supported APIs, check offline launches, profile isolation, persistence, rotation, restore/cancel/invalid file, manual/automatic catalog updates and rollback, all seven languages, light/dark/system appearance, large fonts and TalkBack.
- Export actual iOS and Android profile backups both ways, compare totals with the same catalog and modifiers. Test Swift interop script on Mac.
- Check settings/About package version, different screen widths, stage pickers, level selectors, back gestures and content insets.
- Debug and Play signing keys differ; export and verify backups before removing debug installation. Do not lose data.
