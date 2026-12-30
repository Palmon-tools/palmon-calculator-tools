# Palmon Tools — public release readiness (1.0.0 / build 25)

Based on owner confirmations and the supplied Mac logs (30 Dec 2026). Source version 25; 66/66 XCTest, 17/17 web smoke, 11/11 web-release tests and Release simulator artifact checks passed. Owner reports manual acceptance and upload completed. App Store Connect processing, external group availability and signed artifact details have not been independently inspected. Keep the beta stable; no additional CI or build bump unless a change requires it.

| Gate | State | Next action / acceptance |
|---|---|---|
| R01 — Recovery disclosure | Complete | Owner approved; main `ffd585b`, Pages run 52722611252 succeeded, live HTTPS 200 and exact Git blob `9a8db913da239fd222543663498d2bf1a2879ab1` verified. |
| R02 — App Privacy | Owner indicated completion | Screenshot verifies English privacy URL and No Data Collected preview; owner proceeded after publish instructions. Actual publication/other locales not independently observed; approved aggregate-only practice conditional on actual use. See R02_APP_PRIVACY.md. |
| R03 — Provider review | Desk review complete; residual checks | Owner approved retaining GitHub without mandatory support ticket; consumer Gmail provisional, provider-specific legal roles/transfer safeguards and actual mailbox practices remain residual checks. See R03_PROVIDER_PRIVACY.md. |
| R04 — Rights | Owner-confirmed entries | Owner reports all entries made after rights/attachment instructions. Actual attachment and full license scope not independently validated; resolve any uncovered rights before submission. See R04_R05_RIGHTS_DSA.md. |
| R05 — DSA | Owner-confirmed | Owner reports app-specific status saved after non-trader instructions; no independent account inspection or legal certification. See R04_R05_RIGHTS_DSA.md. |
| R06 — Store listing | Owner-confirmed | Owner reports final items entered after Build 25 availability, manual release and copyright instructions; public URLs and source settings verified. See R06_STORE_LISTING.md. |
| R07 — Beta | Owner-confirmed | Owner instructed marking all three final checks complete: Fury Build 25 availability, in-place update with retained data, and Build 25 feedback/crash review. No independent account inspection; no detailed tester metrics supplied. See R07_TESTFLIGHT_ACCEPTANCE.md. |
| R08 — Git/release | Owner authorized main integration | Candidate snapshot branch verified; all 409 shared files identical. Final tag/public GitHub release deferred. See R08_GIT_RELEASE.md. |
| R09 — Public release | Owner to submit personally | Support URL missing in seven locales; complete listing, resolve material legal residuals, select Build 25 and submit for review. Manual public release separate. See R09_APP_REVIEW.md. |

Scope of R01: section 6 only. Other provider, privacy-label, legal and content-rights findings in M11_2_PRIVACY_AND_RELEASE_GATES.md remain open. No credentials, real tester data or publisher correspondence in the repository. No third-party analytics, advertising, donations or IAP added. The checklist is a preparation aid, not a legal certification.


## Final integration authorization — 30 Dec 2026

Owner explicitly authorized merging the accepted Build 25 feature history into main and intends to submit to Apple personally. Immediate App Store Connect follow-up: Support URL required for all seven localized product pages; use https://palmon-tools.github.io/palmon-calculator-tools/support.html (HTTPS 200 verified). No Apple submission or public app release performed by this integration. The merge preserves the 409 existing main files and the accepted ios/ subtree; only release documentation is added/updated. Remaining material privacy/rights checks are not legal certifications. No new CI, signed archive, final tag or public GitHub Release is created here.
