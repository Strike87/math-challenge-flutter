# RELEASE-EXEC-01 — Temporary direct execution for remaining MD3 corrections

**Status:** PROPOSED / INACTIVE / GOVERNANCE-ONLY
**Classification:** CONTINUATION; not a new product workstream.
**Owner:** Strike87; owner request 2026-12-11 (Africa/Cairo).
**Governance base:** `16c14241fc77ab5e72766ae73724b60eece045d6`.
**Authority:** [PR #128](https://github.com/Strike87/math-challenge-flutter/pull/128),
[activation and delegation record](https://github.com/Strike87/math-challenge-flutter/pull/128#issuecomment-7462025551),
[bounded pre-implementation audit](https://github.com/Strike87/math-challenge-flutter/pull/128#issuecomment-7462132724).
GBI remains first unchecked Active; no tracker reordering or GameBrain authority.

## Owner decision and evidence

The owner expressly accepted the risk of loss of separation between coordination
and implementation and authorized preparation of this bounded governance route
for the current release only. This is not yet authorization to adopt this patch,
commit/push/merge the governance candidate, or use a non-independent governance
review. The owner decision does not waive final review or authorize release.

Owner-supplied FIX-02/FIX-04 reports document sequential attempts using supported
`gpt-6.2-astra` and `gpt-6.2-sol` workers without terminal corrections. FIX-04A
also timed out with no observable source changes. Do not retry the same failed
route without a material change in availability. Stop all previous writing
workers and confirm no concurrent writes before direct implementation.

Recovery package `md3-ux-acc-fix03.zip` SHA-256:
`d5faae839d54fc115ea032dcbefdde2699600b57371a0a28eb406665921810fb`.
Reported local baseline `d81a6e0582e58a914c931489322f483246307ec0`, tree
`9007776c7bba29f55d7ed17c0cc2cd3ad040fd86`; local baseline/tree and worktree
identity must be checked in the execution environment. Preserve frozen replay
`63e80c39d31f4a6c89a09b5966b453d97b4647cd`, PR #119 and PR #126, and dirty primary.
Last full matrix: 284 PASS / 22 FAIL / 306 TOTAL. Later partial Avatar Builder
runs recorded 14 PASS / 4 FAIL; do not infer a new full matrix result.
No new build, device, final review, merge or release acceptance is established.

## Exact exception and bounded execution

The added AGENTS.md rule takes precedence over the ordinary worker-delegation
and worker-unavailability stop rules only for this already authorized low-risk
MD3-UX-ACC correction workstream, including the delegation references in the
EGM workflow and MD3 task record. All other architecture, safety, review,
tracker, behavior-contract and acceptance rules retain precedence. Delegation
remains preferred when a reliable worker is available. Direct execution must
be explicitly disclosed as `OWNER_AUTHORIZED_DIRECT_IMPLEMENTATION` with
agent/model, source identity, attempted worker evidence, commands and changes.
No simulated delegation or independent review claims.

Use the existing isolated implementation state, not a fresh rewrite. Preserve
all passing behavior and the existing preview Row-to-Wrap correction. Before
editing, verify the local baseline/tree, recovery checksums and diff, reconcile
only governance-only main changes without overwriting source, and ensure the
existing bounded pre-implementation audit applies to unchanged approved scope.
If identity, scope or contracts drift, stop for the applicable bounded review.
An isolated equivalent worktree may be restored from the verified package if
necessary; never edit the dirty primary checkout or rewrite frozen branches.

Correct only the observed Avatar Builder vertical overflow, Stage Cleared,
Operation Quest, Master Intro compact presentation and matrix fixture/assertion
gaps; complete outstanding actual 48dp hit targets and local readable text
fallbacks only where proven necessary within the approved scope. Permitted paths:

- `lib/widgets/modals.dart`
- `lib/screens/practice_screen.dart` (deferred heading only)
- `lib/widgets/setup_word_fit_text.dart` (local opt-in readability only; audit callers)
- `test/modal_behavior_test.dart`
- `test/iap_adult_gate_test.dart` (synthetic presentation/keyboard tests only)
- `test/practice_visual_review_test.dart`
- `test/md3_modal_visual_matrix_test.dart`

This narrower direct-execution list is not an expansion of MD3 allowlists.
Other paths, global theme changes, dependencies and workflows are outside this
exception. Preserve all existing text meaning, callbacks, focus/dismissal,
scroll ownership, navigation, gameplay, timers, RNG, scoring, progression,
rewards, persistence, ads, billing/IAP, privacy, security, entitlement ownership,
GameBrain authority and the single-line attribution footer. Stop on behavior
changes or need for scope expansion. No assertion weakening, hidden content,
unjustified skips, golden changes, tolerance increases, or global scale caps.

## Verification and acceptance

Run affected configurations as each small correction is made, then all 306
matrix cases with actual hit bounds, readable text, reachability and appropriate
synthetic fixtures; focused modal/Adult Gate/Practice checks, full applicable
non-golden regression, analyzer, Product Guard, existing golden comparisons,
and exact diff/scope checks. Record commands, executed counts, environment,
failures/skips and unresolved baseline/candidate differences. Preserve existing
GBR visual findings and Target Clash concerns; tests alone are not visual/device
acceptance. Stop on unresolved regressions; preserve evidence and revert only
specific authorized changes if necessary. No destructive history operations.

Final review remains separate and mandatory before any implementation commit.
Prefer an eligible independent read-only reviewer; only a separately named,
explicitly authorized final fallback under RELEASE-GOV-01-R2 and AGENTS.md
with documented unavailability and terminal PASS may substitute where eligible.
A self-implementation audit must never be called independent. This amendment
does not activate the final fallback, waive any review or broaden its scope.
Physical Android and owner visual acceptance, golden decision, merge, build,
signing and publication retain their separate approvals and evidence gates.
High-risk review rules remain unchanged, including ADM-E1A, privacy, Families,
Data Safety, security, billing, purchase/entitlement and destructive data changes.

## Adoption, activation and expiry

1. Freeze this exact governance-only diff; review it under existing governance.
   If independent governance review is unavailable, obtain a separately valid,
   explicitly owner-authorized governance-only review route for this exact
   candidate; neither this amendment nor the consumed PR #127/#128 deviations
   may authorize its adoption. No historical INCONCLUSIVE becomes PASS.
2. After valid review/authorization, commit/push only the three governance paths
   and open a Draft PR. Obtain required terminal exact-head review and CI.
3. Obtain separate owner merge authorization, verify merged main and post-merge
   required CI, then explicitly record activation and direct-implementation
   authorization with exact scope and recovery identity. No automatic activation.
4. Continue the isolated corrections and verification above; final review and
   commit/push follow their own existing authorization gates.

Expire at the earliest of completion/withdrawal of this MD3 correction batch,
publication of the intended release, superseding governance authorization or
owner withdrawal. No reuse for another workstream or release. The ordinary
worker rules resume on expiry. Record closure; any removal of historical
records or follow-up cleanup is separately governed.

**Next action:** exact governance candidate review and authorization. Do not
change production code under RELEASE-EXEC-01 until activation is verified.
