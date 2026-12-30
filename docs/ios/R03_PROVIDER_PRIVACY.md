# R03 — Provider privacy review (30 Dec 2026)

Status: desk review complete; provider clarification and owner operating-practice confirmation pending. No legal certification or App Store disclosure submitted.

## GitHub: distinguish the website and the app

- The app downloads public catalog files from raw.githubusercontent.com via an ephemeral Apple URLSession without authentication, local cookie storage or cache. No uploaded profile data, own request logging or external SDK was found in the prior source audit. Technical connection metadata necessarily reaches the endpoint. Ephemeral storage on the device does not establish server-side deletion.
- GitHub Pages documentation explicitly identifies IP retention for security. GitHub's general privacy statement identifies service usage metadata (including IP, timestamps, device information) and describes retention dependent on purpose and legal obligations. It describes GitHub as controller for services covered by the statement, with separate processor arrangements in some organization contexts. It does not settle exact raw-endpoint fields, retention, access, purposes, or roles for this free public repository. Pages statements cannot automatically be applied to raw downloads.
- Apple excludes off-device data discarded when a request is serviced; retained data accessible to the developer or covered partners needs assessment. GitHub is a remote content host, not an integrated SDK. Whether particular retained metadata falls within Apple's label must be assessed from actual facts and, if ambiguous, clarified with Apple. Do not equate GDPR processing with Apple's narrower label or invent a data category.
- Current public privacy policy already distinguishes Pages and raw downloads, states unknown specific retention, and explains disabling automatic updates. No change to this policy or network functionality is made in R03.

## Consumer Gmail support

Google explicitly says consumer Gmail has no DPA and that it does not act as a processor for consumer services. This position is relevant but does not conclusively determine the legal role for the actual arrangement. GDPR Art. 28 requires a binding processing agreement if a provider is processing on behalf of a controller; assessment of the actual relationship, legal basis, information duties and transfers remains necessary. The owner previously requested retaining Gmail if legally appropriate. Keep this decision provisional until reviewed; if a processor agreement is required and unavailable, move to a provider with suitable terms before public release.

Support is initiated voluntarily through an external mail composer; no automatic app data submission was identified. The support mailbox is a separate processing activity, not automatically an app-label data category. Proposed operating practices: MFA on the mailbox; only necessary data; no full profile backups or unredacted screenshots requested; keep support correspondence private; delete closed messages/attachments including accessible trash within 90 days unless a documented legal exception applies; do not promise deletion from provider-managed backups. Confirm owner actually implements these practices and assess provider terms and transfer mechanisms. No mailbox settings have been verified or changed.

## Apple diagnostics

The owner replied to the instruction to proceed after a recommendation for aggregate-only production reporting. Treat this as a provisional preference, not verified account configuration or proof of past practices. Confirm only aggregate reports are used, not individual production crash/performance reports. TestFlight feedback/diagnostics remain a separate beta process. Apple distinguishes developer-collected data from collection solely by Apple.

## Provider inquiry — draft, not sent

Use https://support.github.com/contact or the privacy contact in GitHub's privacy statement; do not post user logs or personal information publicly.

Hello GitHub Privacy/Support team,

I maintain a free, noncommercial iOS/iPadOS community app, Palmon Tools. It downloads public JSON files using unauthenticated HTTPS GET requests to raw.githubusercontent.com via Apple's URLSession. No account, profile data, game data, analytics SDK, cookies or developer logging is involved. The project also has a separately hosted GitHub Pages website.

For the Apple App Privacy disclosure and GDPR assessment, could you clarify:

1. Are IP addresses, request headers (including User-Agent), URL/path and timestamps retained by GitHub or its delivery providers after servicing unauthenticated raw downloads? If so, which fields and for how long (or according to what criteria)?
2. For which purposes are these records used, who can access them, and can the repository owner access or link them to individual visitors?
3. For public raw downloads and, separately, GitHub Pages visits, does GitHub act as an independent controller or as a processor on behalf of the repository owner? If the latter, what data processing terms apply to a free public repository?
4. Which international transfer safeguards apply to EU users for these services?

I have read the General Privacy Statement and the GitHub Pages IP logging notice, but could not find raw-endpoint-specific retention details. Thank you for your help.

If response does not resolve Apple-label applicability, ask Apple Developer Support about the exact unauthenticated public-content host configuration. Preserve the provider response privately and record a non-sensitive summary. Recheck R02 label against findings and update the privacy policy only if necessary with owner approval. Do not submit a final label or public release until remaining material issues are resolved.

## Official sources checked

- https://developer.apple.com/app-store/app-privacy-details/
- https://docs.github.com/en/pages/getting-started-with-github-pages/what-is-github-pages
- https://docs.github.com/en/site-policy/privacy-policies/github-general-privacy-statement
- https://support.google.com/policies/answer/9581826
- https://eur-lex.europa.eu/eli/reg/2016/679/oj
