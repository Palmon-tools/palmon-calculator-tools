# M5.2 — Input help and in-app language (0.6.3 / build 14)

M5.1 dashboard has user-confirmed manual acceptance. Native test-count evidence was not supplied separately. Build 14 is prepared for native acceptance.

## Language selection

Settings → Language → App language offers System language plus German, English, Japanese, Korean, Simplified Chinese, Traditional Chinese and Thai, in their own scripts. One global UserDefaults preference selects the SwiftUI locale independently of player profiles; system uses the iOS app language. Explicit bundle lookup also changes translated catalog/entity names and localized search. Tab content is reconstructed on a selection change without reconstructing the profile manager or rereading/writing player progress. Current profile names stay as entered. Number/decimal formats in manually formatted results and numeric input follow device region; compact time units and M/B remain unchanged. Core diagnostic errors and original source names may still appear in English. Exhaustive native localization/VoiceOver QA remains M6.

## First-pass help

43 stable contextual help topics are provided in all seven languages. Info buttons are beside the 16 research modifier inputs, 24 building modifier inputs, automatic bonus summaries and research/building/achievement stage inputs. Open and dismiss without changing the saved value or losing an unsaved modifier draft. Closing a help sheet does not save the form.

The text is a provisional, editable first pass based on the existing web generator notes and calculation implementation, not a claim that every game menu path has been independently verified. In particular aid, VIP and title examples indicate which displayed value to use without inventing exact navigation paths. The source web notes identify Palmon assignment, Field Lab, skill names, guild roles, Sanctum roles and research nodes; check them against the user's in-game screenshots and terminology in a dedicated refinement pass. Source title/skill names remain identifiable, event qualifiers are localized. No formula, catalog, progression format, or web page changes.

## Game screenshots

Each help topic can display up to three locally bundled PNGs; optional language-specific PNGs take precedence over a generic version. See root `help_screenshots/README.md` for names and privacy guidance. No screenshot has been invented or copied from the game; genuine source screenshots have not yet been supplied for these help screens. Ask for the relevant game menu screenshots, crop unnecessary personal information, validate the visible field and caption, then include them in a future build. No image download and no placeholder when a topic has no image.

## Native QA

```bash
python3 ios/Scripts/verify_input_help.py
node ios/Scripts/generate_building_fixtures.cjs . /tmp/palmon-building-reference.json
PALMON_BUILDING_FIXTURE=/tmp/palmon-building-reference.json swift test --package-path ios/Packages/PalmonCore
open ios/PalmonTools.xcodeproj
```

56 XCTest cases expected (52 prior, 4 added language/help identifier cases). Native Xcode/Swift execution pending.

- Settings version 0.6.3 build 14; select English, German, Japanese and both Chinese variants, Korean and Thai. Observe settings, tabs, research/building/achievement names and search without restarting; switch back to System language. Check locale selection persists across app/start and profile changes; levels and bonuses unchanged.
- Open research and building modifiers. Tap info for title, VIP, Sanctum, Field Lab, Palmon time and desert technology. Read and dismiss. Change a draft value, open/close info, verify draft is retained, cancel and confirm saved values did not change.
- Inspect automatic research and building summaries, current/target levels, achievement stage help. Confirm net times/costs still match the calculators.
- Offline: open the help sheets, switch language and restart. Missing screenshot slots should not display errors or blank placeholders.
- Review wording and actual game menu locations with screenshots before final help-content approval. Verify accessibility and all translated terminology during M6.

Next: help wording/screenshot refinement as requested, then M6 QA and M7 release.

## M6.2 — reviewed help in iOS and web (Build 18 / 0.7.3)

The approved 43 German help texts now replace the first pass. English and the existing five Asian language versions retain their coverage and include updated screenshot-derived guidance for aid, Limudroid, Field Lab and Palmon time. The shared manifest references 17 cropped supplied screenshots; Sanctum (S9 pending separate approval), Squad 4 and automatic bonuses have no image. Screenshots are English-language examples, and other game terminology still requires native review.

All three web pages load the same help data, seven help locales and screenshot files. Help buttons beside input fields, level guidance and automatic bonus explanations open a dismissible dialog; existing technical notes are collapsible. Web help may be selected independently of the calculator's English UI. No input, profile, formula, data or resource changes. The fixture pin ignores only the exact additional script tag; the original calculator output must otherwise remain byte-identical.
