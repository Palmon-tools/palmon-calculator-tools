# R02 — App Store Connect privacy assessment (30 Dec 2026)

Scope: accepted 1.0.0 (25), no App Store Connect changes yet. Technical assessment, not legal certification. R01 is live.

## Verified source and current candidate answers

- PalmonCore Package.swift has no external package dependencies. The release manifest states no tracking, no tracking domains, empty collected data types; required-reason APIs are UserDefaults (CA92.1) and file timestamps (C617.1, 3B52.1). Owner's numbered Build 25 Mac log verifies the built privacy manifest lint. This does not independently establish a correct App Store privacy label.
- Profiles, achievements, research/building levels, settings and recovery copies are stored locally; explicit export may use the user's chosen destination. No app-account, advertising, tracking, or own analytics path identified in the reviewed implementation. Such local-only data is not collected per Apple's app-label definition.
- CatalogUpdateClient requests the public manifest from raw.githubusercontent.com and public JSON from pinned commits. Ephemeral URLSession; local cache and cookie storage disabled; JSON Accept header; no uploaded profile or game data, no redirect, no own log backend. Technical IP and request metadata necessarily reach GitHub. Public GitHub guidance establishes IP retention for Pages and general service usage collection, not specific retention/purposes/roles for unauthenticated raw downloads. These must be evaluated before asserting a definitive app-wide no-data label.
- Support opens an external mail composer/link. No in-app support SDK or automatic submission of profile content was identified; voluntary messages are covered by the website privacy policy. Provider assessment remains R03.
- TestFlight diagnostics are distinct from the production label. Apple states developer collection from Apple services must be disclosed if applicable, while data collected solely by Apple is not the developer's obligation. Owner previously accepted optional reports but has not confirmed actual use. Recommended: aggregate reports only, subject to owner confirming actual practice; no external diagnostics tools or user-level reporting by default.

## Next steps

1. Owner to supply screenshot of current app-specific App Privacy screen (redact personal identifiers) or confirm current collection selection and categories. Do not edit or publish unverified answers.
2. Confirm whether owner actually receives/accesses individual production crash/performance/user-level reports versus aggregate-only reporting; determine types, purpose and identifiability if individual logs used.
3. R03: clarify raw/Pages handling and consumer Gmail provider relationship. Use actual facts to settle label, not a speculative category for IP addresses. A website request is distinct from the app's catalog request.
4. Verify privacy policy linked to published https://palmon-tools.github.io/palmon-calculator-tools/privacy.html and support URL. Compare final questionnaire with manifest and actual behavior. No public release until material uncertainty resolved. If no app changes needed, label/policy can be updated without bumping Build 25.

## Primary sources checked

- https://developer.apple.com/app-store/app-privacy-details/
- https://developer.apple.com/help/app-store-connect/manage-app-information/manage-app-privacy/
- https://developer.apple.com/documentation/BundleResources/describing-data-use-in-privacy-manifests
- https://docs.github.com/en/pages/getting-started-with-github-pages/what-is-github-pages
- https://docs.github.com/en/site-policy/privacy-policies/github-general-privacy-statement

Status: R02 started; final answers remain pending. No guessing, no App Store submission or app modification.

## Owner screenshot and R03 follow-up (30 Dec 2026)

App Privacy screenshot showed the initial questionnaire with neither collection answer selected; preceding screen showed the privacy URL unset for English (US), not yet confirmed saved. Owner asked to continue after recommendation of aggregate-only production statistics; confirmation of actual use remains needed. See R03_PROVIDER_PRIVACY.md for official provider desk review and pending GitHub inquiry. Do not publish a definitive collection answer until the remaining scope is clarified.

## Approved practical disclosure approach (30 Dec 2026; supersedes wait-for-provider instruction)

Owner approved retaining GitHub catalog updates, current Build 25 and using aggregate-only production Apple statistics; no GitHub ticket required as a prerequisite to the Apple label assessment. Apple's App Privacy guidance defines covered third-party partners by code integrated into the app. The source review found no GitHub/vendor SDK or integrated third-party code, no own log backend or access to individual raw download logs, and no user content sent to the public content endpoint. GitHub independently receives technical metadata; exact endpoint retention is not established, and the conclusion does NOT assume that GitHub discards IP addresses. The remote content host is assessed as outside the integrated-code partner definition for this specific architecture, subject to reassessment if actual practices differ. GDPR treatment is separate (R03).

Candidate App Store Connect answer: **No, we do not collect data from this app**, provided the owner does not receive/access/retain individual production user data through other paths (including Apple services) and no additional collection has been added. Only genuinely aggregated, non-user-level production statistics are intended. TestFlight handling remains separate and disclosed. Owner approved the recommended operating practice, but actual Apple account configuration and existing use are not independently verified. Do not select false categories or claim that the app never makes a network request. Revisit label immediately if actual collection changes.

Owner action: App Store Connect > Palmon Tools > Vertrieb > App-Datenschutz; verify the bilingual privacy URL https://palmon-tools.github.io/palmon-calculator-tools/privacy.html in applicable localizations; choose No if the conditions are true; save and publish the privacy details (this is not submission/publication of the app). Optional privacy choices URL can remain blank. Record owner confirmation of the published label and aggregate-only practice. Privacy manifest is already consistent with this assessment. No new build required for these metadata/scope decisions. No third-party SDK, web publication or app source change.

## Owner-provided App Privacy preview and continuation (30 Dec 2026)

Owner screenshot showed English (US) privacy URL matching the published policy, optional choices field blank and product page preview No Data Collected. Publish button was visible, so the screenshot itself is pre-publication evidence. Owner then instructed proceeding after being asked to check other locales and click Publish conditional on aggregate-only practice. Treat as owner-indicated completion/proceed instruction; actual publication and remaining localizations not independently verified. Do not upload screenshot to public Git. If not yet published, owner must complete that action before review. No independent verification of production statistics or legal compliance.
