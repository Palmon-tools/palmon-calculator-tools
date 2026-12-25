# Optional in-game help screenshots

Only add user-provided screenshots with permission to redistribute. Crop player names, account/server IDs, chat messages and private information when not needed. Use a screenshot of the **game** screen that shows the field or bonus, not a screenshot of the companion app. No screenshots are currently provided.

Each help topic supports up to three PNGs. Name files:
- `<topic>-1.png` (language-independent or original game language)
- `<topic>-de-1.png`, `<topic>-en-1.png`, `<topic>-ja-1.png`, `<topic>-ko-1.png`, `<topic>-zh-Hans-1.png`, `<topic>-zh-Hant-1.png`, `<topic>-th-1.png` (language-specific)
- Optional additional screenshots use suffixes 2 and 3.

For example, `palmonBuilding-de-1.png` shows the German game menu for building Palmon assignment. The names are the raw cases in `InputHelpTopic` in PalmonCore/AppLanguage.swift. A localized screenshot takes precedence over the generic one at the same index; missing screenshots are silently omitted. All images are bundled offline with the iOS app; adding/replacing images requires an app build. Review each screenshot against the corresponding hint and publisher permission before distribution.
