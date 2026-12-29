# M11.2 — Privacy and release gate review (29 Dec 2026)

Scope: current Community Beta 1.0.0 (24), technical audit M11.1. This is a technical and document review against primary provider guidance, not a legal opinion, and does not attest compliance. No App Store Connect changes, legal-page deployment or app binary change. The owner has chosen the existing publisher response as the basis and wants to retain consumer Gmail if legally appropriate.

## Build 25 backlog (carry forward all M11.1 findings)

| ID | Priority | Acceptance / work |
|---|---|---|
| A01 | P1 | Recovery copy retention and explicit deletion; preserve failed-restore recovery; test active profiles, legacy migration and duplicate restores; adjust DE/EN policy to actual deployed implementation. |
| A02 | P2 | Seven-language stable error localization, including invalid import, failed storage, incompatible catalog and stale session; verify localized format placeholders. |
| A03 | P2 | Use explicit selected locale in numeric presentation if chosen; keep M/B and exact underlying values. Test different system/app languages. |
| A04 | P2 | Add read-only CI (no deploy) with regenerated fixture checks and Mac tests if available within budget. |
| A05 | P2 | Catalog-update checklist for new IDs, icons, name translations and help; test fallback and rollback with synthetic future dataset. |
| A06 | P2 verification | Check actual multi-scene setting in signed archive and test iPad multi-window isolation; coordinate single store or restrict multi-window if needed. |
| A07 | P3 verification | VoiceOver, largest Dynamic Type, light/dark, contrast, controls, iPad orientation. |

Do not increment build number or publish fixes until the candidate is implemented and tested. M11.3 feedback can inform the final scope. Keep Build 24 stable for testers.

## App privacy decision matrix (App Store release, not final submission)

| Flow | Evidence / purpose | Candidate declaration / remaining decision |
|---|---|---|
| Local profile names, levels, targets, bonuses and settings | In-device computation and app-local storage; user-controlled export, no project server. | Not collected under Apple's off-device collection definition. User exports/system backup are separate. |
| Advertising, tracking, accounts, own telemetry | No SDK/advertising/analytics/account path found in code review; no tracking manifest. | No tracking; no data collection for ads or developer marketing. Recheck final archive. |
| Catalog downloads | Fixed HTTPS raw.githubusercontent.com, requests contain no profile data; IP, HTTP metadata necessarily reach server. Client uses ephemeral session, no cookies/cache; default automatic checks enabled. | No own logs. GitHub's retention and role for this particular endpoint not established. Do not select blanket “Data Not Collected” until evaluated. If retained and applicable to Apple collection definition, select purpose/category based on actual use of IP/metadata (not assume location/device ID); app functionality or diagnostics only where supported. |
| GitHub Pages web hosting | Website GETs; GitHub documents retention of visitor IPs for security. Calculator inputs in localStorage. | Disclose in web privacy policy; separate third-party website traffic from the native catalog request. Website privacy is broader than Apple's app label. |
| Support mail | Voluntary external mail contact with message/address/attachments; no in-app upload. | Candidate no app-collected support data if solely external contact; do not rely on optional in-app feedback exemption automatically. Policy covers external support. |
| TestFlight | Apple automatically collects diagnostics and usage, supplies to developer; can contain identifying details; public link hides name/email in tester list, voluntary feedback may include these. | Keep current beta-specific notice. No public raw tester feedback/logs, no third-party sharing. TestFlight alone does not establish production-app collection. |
| Production Apple analytics / diagnostics | Apple offers opt-in reports and crash/performance data; owner usage not verified. | Confirm whether developer receives/uses individual diagnostics or usage reports. Apple guidance excludes data collected solely by Apple but requires disclosure of developer collection from Apple services. Assess actual fields, purpose, identifiability and retention. Aggregate-only reporting separate from access to individual logs. |

Privacy Policy URL: https://palmon-tools.github.io/palmon-calculator-tools/privacy.html
Support URL: https://palmon-tools.github.io/palmon-calculator-tools/support.html
Legal notice URL: https://palmon-tools.github.io/palmon-calculator-tools/impressum.html
Optional Privacy Choices URL: policy sections 2, 6, 10; add dedicated anchor after recovery controls are finalized if useful.

Current PrivacyInfo.xcprivacy: tracking=false, no tracking domains, empty collected data array, reasons CA92.1 (UserDefaults), C617.1 and 3B52.1 (file timestamp) per inspected source. This structured declaration is not identical to the App Store questionnaire and must be reconciled with any actual app collection for final build.

## Provider review and decisions

- GitHub Pages: official docs explicitly state security logging of visitor IPs. General privacy statement describes GitHub as a controller for covered services and as a processor in certain organization-account scenarios; these general provisions do not determine endpoint-specific roles/retention. Request purpose, retention, role, applicable terms and transfer safeguards for Pages and raw separately. No production service change proposed pending answer.
- Consumer Gmail: Google expressly does not offer a consumer DPA and does not classify itself as a processor for consumer Gmail. Absence of DPA is not on its own a finding of illegality; if the concrete relationship constitutes processing on behalf of the controller under GDPR Art. 28, a suitable agreement/provider is required. Retain the address provisionally as requested; legal assessment and provider relationship remain open. No passwords, sensitive game/account data or unredacted screenshots; delete concluded support messages/attachments within the stated 90-day period subject to lawful exceptions. Use restricted mailbox access and 2FA; do not copy support or beta logs to public issues. If a processor arrangement is required, use a service with appropriate agreement, optionally retain the address temporarily only as permitted by the final assessment. No change of provider made here.
- Apple: current beta privacy text reflects automatic TestFlight reporting even without opt-out. Apple prohibits sharing those reports with third parties; log only generalized anonymized issue descriptions, no individual diagnostics/identifiers/screenshots. Do not upload raw reports to public GitHub or external tools. Delete local copies after troubleshooting as stated. Production handling to be finalized based on actual developer usage.
- GDPR transfer safeguards: providers describe transfer mechanisms in their policies; do not infer coverage or contractual execution for this specific project from those statements. Any necessary Art. 28 agreements and transfer basis need final verification.

### Current-build recovery disclosure (prepare, do not deploy without approval)
The audit establishes that Build 24 itself retains legacy files and creates a local full copy before profile restoration; an individual profile deletion does not erase those copies. Current policy describes user backups but omits app-created recovery copies. Proposed factual supplement for section 6, German and English, independently of future Build 25:

DE: „Bei der Wiederherstellung einer Profilsicherung erstellt die App lokal eine Kopie des vorherigen Profilbestands, damit Daten bei der Wiederherstellung nicht verloren gehen. Auch frühere lokale Speicherdateien können nach einer Migration zur Wiederherstellung erhalten bleiben. Das Löschen eines einzelnen aktiven Profils entfernt diese Wiederherstellungskopien in der aktuellen App-Version nicht automatisch. Die Kopien werden nicht an uns gesendet. Eine vollständige Deinstallation der App entfernt die im App-Speicher befindlichen Kopien; von dir erstellte Exporte oder Gerätesicherungen können getrennt bestehen bleiben.“

EN: “When restoring a profile backup, the app creates a local copy of the previous profile collection to help prevent data loss. Earlier local storage files may also be retained after migration for recovery. In the current app version, deleting an individual active profile does not automatically remove these recovery copies. We do not receive these copies. Fully uninstalling the app removes copies within its app storage; user-created exports or device backups may remain separately.”

After A01, replace wording with verified actual retention, controls and deletion behavior. Do not promise future controls in current beta policy. Recommend timely publication of the factual current-build correction after owner approval. Do not alter live pages in this review.

## DSA and content rights

- Project owner confirmed private noncommercial operation without advertising, donations or IAP. Apple states status depends on actual professional/business relationship, revenue, business/VAT and commercial practices, and allows per-app classification. A hobby project outside business can be non-trader, but free price alone is insufficient. Since owner has a separate VAT/business registration, seek explicit confirmation that Palmon Tools is genuinely independent of that business and does not promote it. Recommend app-specific non-trader only if the assessment supports it. Owner to confirm current declaration in App Store Connect; do not change unrelated apps' trader status.
- Publisher's documented written response covers free community sharing and in-game screenshots, avoiding official-looking presentation; owner additionally reports permission to use data. Keep evidence privately. No express public App Store permission for all extracted game artwork/icons/translations is established by the quoted response alone. Apple review guideline 5.2 requires appropriate rights to third-party material. For public release maintain written evidence of scope or exclude/replace assets not covered; no extra publisher question imposed during beta. Beta approval is not proof of App Store rights.
- Legal notice: owner-approved address already deployed, private project identity retained. Reassess applicability of DDG requirements (including VAT-ID disclosure if applicable) if project is connected with a business; do not publish personal tax numbers. No changes to owner data in this review.

## Questions to resolve before public release

1. Is Palmon Tools strictly separate from the owner's commercial activity (no commercial branding/promotion/accounting), and what is currently selected in the app-specific DSA declaration? Final legal classification remains owner's responsibility.
2. Does the owner plan to access/use production crash logs, performance data, or app usage analytics, or only TestFlight feedback and aggregated App Store figures? Complete declarations according to actual use.
3. GitHub endpoint/provider clarification. Suggested inquiry (send through GitHub support, not a public issue): “For an unauthenticated public GitHub Pages calculator and an iOS application downloading public JSON from raw.githubusercontent.com, which HTTP/IP/device/request metadata is retained beyond serving the request, for what purposes and retention criteria, what controller/processor role applies in each scenario, and which contractual/transfer safeguards apply?” Do not claim a response; not sent.
4. Approval to publish current-build recovery disclosure; later A01 final text. Confirm final rights scope and evidence before App Store submission.
5. Verify published legal links on actual devices and final App Store Connect privacy fields. No final submission while material gaps remain.

## Primary sources checked
- https://developer.apple.com/app-store/app-privacy-details/
- https://www.apple.com/legal/privacy/data/en/test-flight/
- https://developer.apple.com/help/app-store-connect-analytics/overview/analytics-reports-api
- https://developer.apple.com/help/app-store-connect/manage-compliance-information/manage-european-union-digital-services-act-trader-requirements
- https://developer.apple.com/app-store/review/guidelines/
- https://docs.github.com/en/pages/getting-started-with-github-pages/what-is-github-pages
- https://docs.github.com/en/site-policy/privacy-policies/github-general-privacy-statement
- https://support.google.com/policies/answer/9581826
- https://eur-lex.europa.eu/eli/reg/2016/679/oj
- https://www.gesetze-im-internet.de/ddg/__5.html

Completion: M11.2 review and Build 25 planning prepared; actual provider responses, classification, privacy label, correction approval and rights confirmation remain release gates. Follow with M11.3 feedback management without changing live code or collecting personal tester data on GitHub.

## Owner decisions (29 Dec 2026)
- Palmon Tools is explicitly operated independently of Yutiforge. Noncommercial restrictions remain confirmed. This supports an app-specific non-trader assessment; the actual App Store Connect declaration and legal conclusion still need verification. No change to other apps/account status.
- Owner agrees that Apple crash and performance analytics may be used, but they are not required. Recommendation: start with privacy-preserving aggregate Apple reports; no additional analytics/advertising SDK and no app feature dependent on analytics. Assess actual production diagnostic fields/retention and any individual report access before completing Apple's privacy label; keep TestFlight handling distinct. Not enabled or configured here.
- Owner expressly approves publication of the current-build recovery disclosure in DE/EN. Text added only to section 6 of privacy.html in feature commit `7085c76e659589058ba8832f6a38f6eb028f5f77` and main commit `4d992f4ac9ec972df3184a29f052f65fe927416a`. Strict gate and 11/11 regressions passed. A01 recovery deletion/retention controls remain Build 25 scope. Earlier draft-only notes above are historical for this particular disclosure.
- GitHub raw/Pages role and endpoint retention, consumer Gmail relationship, actual Apple privacy label and public App Store rights scope remain release gates. Do not equate approval of wording with legal certification.
