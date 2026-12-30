# R06 — Final App Store product-page checklist (30 Dec 2026)

Target: Palmon Tools 1.0.0 (25), com.palmontools.app. Owner reports app-specific DSA status saved after R05 instructions; actual App Store Connect fields not independently viewed. No account or listing mutations performed. R06 is a verification pass on the existing draft, not creation of a new app record or rewriting accepted metadata.

## Verified technical/public facts

- Both target configurations: MARKETING_VERSION 1.0.0, CURRENT_PROJECT_VERSION 25, PRODUCT_BUNDLE_IDENTIFIER com.palmontools.app; device family 1,2 (iPhone/iPad), deployment target iOS 17.0. Signed archive not independently inspected.
- Main unchanged at ffd585baa8edb4580aacc277df8fa6c33d27e0d6. GitHub Pages deployment 52722611252 completed successfully for that head. All four expected files present on main. Direct curl HTTPS GET checks returned HTTP 200 for each on 30 Dec 2026:
  - https://palmon-tools.github.io/palmon-calculator-tools/index.html
  - https://palmon-tools.github.io/palmon-calculator-tools/support.html
  - https://palmon-tools.github.io/palmon-calculator-tools/privacy.html
  - https://palmon-tools.github.io/palmon-calculator-tools/impressum.html
- Privacy content exact blob previously verified in R01. HTTP 200 is reachability, not a fresh legal assessment. R02/R03 and R04 still open.

## Final App Store Connect pass (owner)

Open existing draft iOS version 1.0, for app version 1.0.0. Do not duplicate the app record.

| Check | Expected / action | Status |
|---|---|---|
| Name | Palmon Tools | Previously owner-entered |
| Primary locale/category | English (US), Utilities | Previously observed |
| Localizations | EN, DE, JA, KO, TH, zh-Hans, zh-Hant; saved descriptions, subtitle, keywords, support URL. Preserve accepted wording; no official affiliation or unsupported features. | Owner previously confirmed texts |
| Screenshots | Existing accepted genuine iPhone sets in seven languages and iPad sets (owner previously prepared EN/DE). Check displayed sets/fallback and no invalid dimension warnings or private identifiers. Current Apple specs and actual selected slot govern sizes; no need to redo accepted images merely because build number changed. Ensure visible UI still corresponds to release. | Owner previously confirmed screenshots uploaded; final screen not observed |
| Support URL | support.html above, all applicable locale entries | HTTPS confirmed; listing field unverified |
| Privacy URL | privacy.html above, localized privacy fields where applicable | HTTPS confirmed; R02 declaration still open |
| Marketing URL | index.html above, optional | HTTPS confirmed; owner choice |
| Copyright | 2026 Marcel Luy (original app only; no claim to third-party game content) if accurate; use actual rights year/owner. Apple inserts copyright symbol. | Proposed; verify existing |
| Price and availability | Free; mainland China excluded as previously requested; verify no other country changes. | Owner previously confirmed |
| Age rating | Existing completed questionnaire; verify rating and no unresolved warnings, do not infer new answers | Owner previously confirmed |
| Content rights | Actual third-party-content declaration and private original publisher correspondence as review attachment; ensure scope | R04 remains open |
| Review information | Existing contact and review notes; no sign-in needed, no demo account; explain offline catalog and optional updates if useful | Owner previously confirmed; R04 supplemental note prepared |
| Build | Check that 1.0.0 (25) is uploaded/processed and eligible for App Store submission; ensure the intended final build is not 24. Do not select or submit until remaining release gates satisfied. | Owner upload reported; current processing/group availability unverified |
| Release option | Manually release this version, no automatic release, no preorder unless explicitly desired | Verify/save selection in existing draft |
| Submission | Do not click Add for Review / Submit for Review now | Not authorized; R02/R03/R04 pending |

Apple permits one build per version, changeable until submission. The manual release option preserves control over publication after approval. Keep the owner-confirmed seven-language listings/screenshot sets intact unless actual warnings or outdated claims require correction. No new builds, CI or site deployment needed for metadata-only verification.

## Next confirmation (R06 → R07)

Owner to confirm (1) existing listing fields and screenshots show no upload errors, (2) free/China exclusion remain correct, (3) manual release selected, (4) Build 25 is visible and processed/eligible without submitting. If anything is missing, provide only the corresponding screenshot with identifiers redacted. R07 separately confirms Build 25 actually available to the Fury external group, successful update with preserved profile and beta feedback. R02/R03/R04 remain release blockers even if R06/R07 are complete.

## Apple references

- https://developer.apple.com/help/app-store-connect/manage-builds/choose-a-build-to-submit
- https://developer.apple.com/help/app-store-connect/reference/screenshot-specifications/
- https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information
- https://developer.apple.com/help/app-store-connect/manage-your-apps-availability/select-an-app-store-version-release-option
- https://developer.apple.com/help/app-store-connect/manage-submissions-to-app-review/submit-an-app

No App Store Connect login or changes, no change to main, no fresh archive, no new CI. No public release authorized.

## Owner acceptance (30 Dec 2026)

Owner reported all requested entries entered following Build 25 processed/available check, manual release setting and copyright instructions. Record R06 as owner-confirmed; no independent account inspection or submission. Previously accepted localized screenshots, pricing and metadata remain unchanged by this agent. R02/R03/R04 remain open independently of R06. Proceed with R07.
