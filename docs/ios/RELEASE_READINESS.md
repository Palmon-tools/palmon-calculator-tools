# Palmon Tools — public release readiness (1.0.0 / build 25)

Based on owner confirmations and the supplied Mac logs (30 Dec 2026). Source version 25; 66/66 XCTest, 17/17 web smoke, 11/11 web-release tests and Release simulator artifact checks passed. Owner reports manual acceptance and upload completed. App Store Connect processing, external group availability and signed artifact details have not been independently inspected. Keep the beta stable; no additional CI or build bump unless a change requires it.

| Gate | State | Next action / acceptance |
|---|---|---|
| R01 — Recovery disclosure | Draft staged | Confirm DE/EN section 6 wording for Builds 24 and 25, publish only privacy.html to main, verify Pages deployment + actual public URLs/contents. |
| R02 — App Privacy | Open | Review app-specific questionnaire against actual catalog and Apple report flows. No blanket “Data Not Collected” assertion without evaluation. Confirm actual answers with owner. |
| R03 — Provider review | Open | Clarify GitHub Pages/raw metadata retention and roles; assess consumer Gmail arrangement and external support handling, including provider safeguards where applicable. |
| R04 — Rights | Open | Retain publisher response privately; clarify public App Store distribution and scope of game data, translations, icons and screenshots or replace uncovered material before public submission. |
| R05 — DSA | Open | Verify actual app-specific trader declaration; owner confirms independent private noncommercial operation, but classification needs review. |
| R06 — Store listing | Prepared | Owner reported seven-language metadata, screenshots, age-rating and review notes complete; final verify all entries, build selection, free price, availability and public links. |
| R07 — Beta | Owner reports upload completed | Confirm Build 25 available to test group; check existing profile update/install and feedback. Fix blockers only. |
| R08 — Git/release | Open | Confirm accepted source, handle local Xcode changes separately, reconcile feature/main without unintended web changes, document/tag exact final source after release gates. |
| R09 — Public release | Not authorized yet | Select final build after rights/privacy approval, use manual release option, owner authorizes submission and later public release separately. |

Scope of R01: section 6 only. Other provider, privacy-label, legal and content-rights findings in M11_2_PRIVACY_AND_RELEASE_GATES.md remain open. No credentials, real tester data or publisher correspondence in the repository. No third-party analytics, advertising, donations or IAP added. The checklist is a preparation aid, not a legal certification.
