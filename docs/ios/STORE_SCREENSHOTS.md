# App Store screenshot capture — preparation

Do not publish yet. Use a fresh, anonymous demo profile and genuine screens of the accepted app build. Do not copy player names, account IDs, guild names or any personal data into the capture. In-game help images require the authorized/anonymized set only. No game login needed.

## Capture targets

Apple accepts 1–10 screenshots per device family and locale. Recommended native portrait targets for Palmon Tools:
- iPhone 17 Pro Max simulator (6.9-inch group): 1320 × 2868 px.
- iPad Pro 13-inch (M4 or M5): 2064 × 2752 px.

The iPad group is required because the app supports iPad. Use original screenshots in the accepted pixel sizes; do not resize a smaller device or insert fake UI. PNG/JPEG without alpha for final upload. Verify sizes against the current App Store Connect screen and Apple's reference before submitting.

## Capture order, six per device

1. Home: dashboard with nonzero progress and remaining resources.
2. Research: technology tree and remaining upgrade work/cost; show a meaningful target.
3. Buildings: current and target levels, totals in M/B.
4. Achievements: detail with required Palmon, stage and costs.
5. Bonuses and help: contextual question-mark help with an authorized anonymous illustration.
6. Profiles or Settings: profile management or language selector.

Start with German and English. Additional localized sets can be captured with the in-app language selector (Japanese, Korean, Simplified Chinese, Traditional Chinese, Thai) before store publication. Avoid publishing a screenshot set with text in a different language while claiming localized content.

## Mac workflow

1. Complete testflight_preflight.sh with the new source. Open the project in Xcode and choose the matching simulator (install the runtime/device if absent).
2. Run Build 22 and create a fresh demo profile. Never use your real game progress if it contains identifying information. Use the same anonymous example levels and bonuses across languages.
3. Open each screen and use Simulator File > Save Screen (Cmd+S), or use xcrun simctl io booted screenshot with a PNG output path when only the intended simulator is booted. Capture the simulator screen, not the Mac window with the device frame.
4. Save captures outside the Git working tree (e.g. Documents/PalmonTools-Store/), with device/locale and order in filenames.
5. Inspect text clipping, status bar, orientation, progress data, and each screenshot's actual dimensions. Provide the original PNGs for review before any overlays or upload.

Native capture and final visual inspection cannot be performed from the Linux development environment; these require macOS/Xcode or actual devices.

Reference: https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications
