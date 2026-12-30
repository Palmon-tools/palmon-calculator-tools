# R08 — Git source reconciliation and release candidate preservation (30 Dec 2026)

Target: Palmon Tools iOS 1.0.0 Build 25. This is source preservation/preparation, not App Store release, GitHub Release publication or final tag.

## Verified Git objects

| Ref / purpose | SHA |
|---|---|
| Numbered Build 25 source commit | 5b7d2ab84ec06acab07fab51d3d5d4db5963a553 |
| Accepted source and R07 evidence snapshot | d6aba327881774ef7b764a61b33115fd39e330a9 |
| Snapshot tree | 651e10b1b9e3cbb61511dc6014c17d8d14bd007e |
| Native ios/ subtree (same in numbered source and accepted snapshot) | eed44ce6f3187aa334716b821c38266a07f7deda |
| Current main | ffd585baa8edb4580aacc277df8fa6c33d27e0d6 |
| Main tree | 5c49314c194e2178add0baae5c942d20d641e790 |
| Common ancestor | 9f5875bd8f99fe1b595d5944b5989d973241b4f3 |
| Catalog manifest blob | 2e3d0f7e7d05c19fd3ba52ca26ff76501356b849 |
| Current privacy.html blob | 9a8db913da239fd222543663498d2bf1a2879ab1 |

Created and re-read `release/ios-1.0.0-build25-candidate` at accepted snapshot d6aba327881774ef7b764a61b33115fd39e330a9. Preserve this branch as a fixed beta source reference; the Git commit SHA is the immutable identifier (branch refs can move). Do not develop on the snapshot branch. Build 25 source inputs are unchanged since the numbered commit; differences are docs/ios and published privacy.html only. Owner confirmed native/manual acceptance and beta availability/update/feedback. This is not a cryptographic verification of the signed archive submitted to Apple; no signed artifact was independently inspected.

## Direct branch-tree comparison

GitHub compare reports feature 64 commits ahead and 7 behind main at the above snapshot. Its three-dot change list includes historical web changes since common ancestor, so direct recursive Git tree comparison was used for actual tip differences. Both tree results were complete (not truncated). Compared each blob path, content SHA and Git mode.

- Main: 409 files. Accepted snapshot: 507 files.
- 409 shared files (all paths outside ios/ and docs/ios/) match exactly in content SHA and mode; 0 differences or deletions in existing web/canonical catalog files.
- 98 new paths in feature: 79 under ios/, 19 under docs/ios/. No differing shared paths or main-only files.
- Root privacy.html and catalog manifest have identical blobs on both branches. No .github workflow files present in inspected tree; no CI added. A future main push may still trigger the existing GitHub Pages deployment.
- No changes made to main, live site, native source or existing TestFlight build. No final release tag or GitHub Release created.

## Final merge plan (not executed)

1. Resolve R02/R03/R04 and obtain explicit owner approval for main integration and public review submission. Freeze candidate source (if fixes needed, create a new build and retest). Verify latest branch heads and redo direct blob/mode comparison; if a web change appeared, inspect separately and stop before merging.
2. On Mac, close Xcode and run git status. Preserve intentional local signing/project settings separately; do not blindly commit Xcode workspace/user files or overwrite changes. The accepted snapshot is remote source only. No local modifications have been inspected/changed in R08.
3. Build a reviewable merge on a temporary local branch based on then-current main, using `git merge --no-ff --no-commit origin/feature/ios-m6-1-premium-design`. Inspect the staged diff against main and expected feature state. Abort if unexpected web/canonical data modifications appear; never force push. Re-run existing manual preflight if integration affects source or data; no new CI requested. Final merge should preserve both histories with no change to 409 existing shared files if heads remain as audited. Check actual deployment afterward if approved.
4. Only after owner approval and other release gates, merge through normal Git workflow, verify resulting tree and published web behavior, create final version tag and release notes pointing to exact final source. No need for new app binary if native build inputs truly unchanged. GitHub public release and App Store public release are separate actions; do not claim approval until Apple responds.

R08 preparation complete: accepted snapshot branch and SHA documented; final main merge/tag/release remain pending owner authorization and remaining substantive gates.


## Final integration authorization — 30 Dec 2026

Owner explicitly authorized merging the accepted Build 25 feature history into main and intends to submit to Apple personally. Immediate App Store Connect follow-up: Support URL required for all seven localized product pages; use https://palmon-tools.github.io/palmon-calculator-tools/support.html (HTTPS 200 verified). No Apple submission or public app release performed by this integration. The merge preserves the 409 existing main files and the accepted ios/ subtree; only release documentation is added/updated. Remaining material privacy/rights checks are not legal certifications. No new CI, signed archive, final tag or public GitHub Release is created here.
