# In-game input help screenshots (M6.2)

17 user-supplied English game screenshots, cropped to relevant UI, with player names/avatars/IDs removed from title screens. Source screenshots are not included. topics.json maps stable InputHelpTopic names to shared JPEG files. The app bundles this folder; the three web calculators use the same files via relative URLs and the generated help_content.js.

S1–S17 except S9 and S15, plus S4-2 and S5-2. Sanctum, Squad 4 and automatic/calculated bonuses are text-only, without placeholders. S10 (Team Building IV), S16 (Builder class tree) and S17 (Desert Building tree) are representative examples rather than proof of every individual skill or role. The screenshots are from the game, not generated. S9 is pending separate approval for redistribution; Sanctum help works without it.

To update: replace the authorized cropped file or add a new file to the manifest; update app localization strings and run python3 ios/Scripts/generate_web_help.py. Check with python3 ios/Scripts/verify_input_help.py. No screenshot is necessary for a help topic to function. Confirm redistribution rights before public distribution/TestFlight.
