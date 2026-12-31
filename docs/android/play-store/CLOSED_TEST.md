# Closed test execution — candidate 1.0.0-rc.2 (7)
Working assumption: personal Play account created after 2023-11-13 (owner believes so; verify on Play Console). Minimum under Google Play policy: 12 testers continuously opted in for 14 days; production application follows. Recruit 20–30 genuine Android participants as buffer. Do not count ordinary APK sideloads or internal-test opt-ins toward the closed-test requirement.

## Invitation (send only once the approved test link exists)
EN: We're preparing the Android version of Palmon Tools! If you have an Android device and would like to try the free companion app, we'd love your help in a closed Google Play beta. Please join with your Google Play account via the test link and stay opted in for at least 14 days. Use the calculators in normal gameplay planning and let us know what works or doesn't. No game login or password is required; please don't send personal game data or credentials. If interested, reply so we can organize the tester list privately.
DE: Wir bereiten die Android-Version von Palmon Tools vor! Wenn du ein Android-Gerät hast und die kostenlose Begleit-App ausprobieren möchtest, freuen wir uns über deine Hilfe beim geschlossenen Google-Play-Test. Nimm über den Testlink mit deinem Google-Play-Konto teil und bleib mindestens 14 Tage angemeldet. Nutze die Rechner ganz normal für deine Upgrade-Planung und teile uns Feedback mit. Es sind keine Spielzugangsdaten erforderlich. Wenn du Interesse hast, melde dich, damit wir die Testerliste privat organisieren können.

## Test tasks
1. Install via closed track link (after opting in). If upgrading from a debug APK, export profiles and verify backup before uninstall; restore after Play install.
2. On dashboard select/create a profile; note the version from About. Edit research, buildings and achievement levels; compare a few calculations to the web calculator using the same progress, bonuses and catalog.
3. Close and restart app; confirm persistence. Switch profiles and check isolation.
4. Disable automatic updates, use airplane mode, reopen the included catalog; re-enable network and test manual check.
5. Export own test profile, import into separate disposable profile library after backup, cancel an import; use a malformed file and confirm existing progress is not changed.
6. Switch UI language and device light/dark mode; test large font, rotation, back gesture, keyboard, scrolling; no clipped buttons or repeated max action.
7. Provide feedback through agreed beta channel. No personal data in screenshots.

## Feedback template
- Device model / Android version / app build:
- Language/appearance:
- Tested calculator / feature:
- Steps to reproduce:
- Expected / actual:
- Severity (crash, wrong calculation/data loss, functional, visual, suggestion):
- Screenshot with private or game account details removed (optional):

## Track privately, not in this public repository
Use locally managed tester list or Google Group. Record number of opted-in testers and days, tested devices and features, anonymized feedback summaries, fixes, retest status. Do not publish tester email addresses. Recheck actual number and eligibility in Play Console daily. Avoid fabricated feedback; production application should reflect actual coverage, findings and improvements.

Official instructions: https://support.google.com/googleplay/android-developer/answer/14151465
