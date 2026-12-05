# RELEASE-GOV-01-R2 — Temporary Release Governance Consolidation

**Status:** PROPOSED / INACTIVE / DOCUMENTATION-ONLY
**Base SHA:** `b96eca0708bbc6a8727b69127ee55708b135ba40`
**Scope:** current consolidated MD3-UX-ACC UI workstream only
**Owner source:** explicit RELEASE-GOV-01 request, 2026-12-05 (Africa/Cairo)

## Purpose and rule precedence

This is a temporary, task-specific governance amendment for completing the
next cumulative Math Challenge production release before resuming GameBrain
development. It does not change behavior contracts, privacy, security,
billing, AdMob, IAP, GameBrain scientific authority, or the first unchecked
tracker item.

The existing `AGENTS.md` `OWNER_AUTHORIZED_BOUNDED_FALLBACK_AUDIT` mechanism is
retained. This amendment supplies the explicit Gate-0 exception required when
GBI is the first unchecked Active item. It does not replace that mechanism,
create a permanent waiver, or reuse the consumed PR #127 deviation.

For this exact workstream, precedence is:

1. Behavior contracts and high-risk protections.
2. `AGENTS.md` architecture, safety, and fallback rules.
3. This amendment only after its activation sequence completes.
4. The exact MD3-UX-ACC allowlist and gate-specific evidence.
5. All ordinary EGM, tracker, implementation, review, merge, device, signing,
   and release gates not explicitly narrowed here.

GBI remains the first unchecked Active tracker item. This is a recorded,
bounded exception; it does not reorder, complete, or authorize GBI.

## Reconciliation with MD3 review gates

MD3-UX-ACC requires a fresh independent pre-implementation review and an
independent final review by default. This amendment does not silently replace
either requirement.

After activation, the existing owner-authorized fallback may satisfy one of
those two named MD3 gates only when the activation record explicitly names the
gate, independent reviewer unavailability is documented, and the bounded audit
returns a terminal `PASS`. The audit must inspect the exact candidate and the
actual diff. A fallback result for the pre-implementation gate does not satisfy
the final-review gate, and a final-review fallback does not authorize
implementation. Owner visual acceptance, physical-device acceptance, golden
comparison, merge, signing, and release gates remain separate.

The amendment itself cannot authorize its own adoption. Its review must be
completed before the owner activates this sequence.

## Exact activation sequence

1. Review this exact documentation candidate as a governance change. The
   review must be independent unless a separately authorized governance review
   exception is recorded; this amendment cannot self-authorize that exception.
2. Obtain separate owner authorization to commit and push exactly this
   documentation patch.
3. Create the documentation-only draft PR with only the two changed paths,
   verify its exact head and CI, and obtain separate owner authorization to
   merge that PR.
4. Verify merged `main` at the merge SHA and required post-merge CI.
5. Obtain explicit owner authorization for the bounded MD3 implementation and
   its commit/push scope.
6. Re-verify the exact clean-main baseline and PR #126 three-blob identity.
7. Obtain the gate-specific MD3 pre-implementation review: fresh independent
   review by default, or the existing AGENTS fallback only if the owner has
   activated that specific gate after documented reviewer unavailability.
8. Proceed one bounded implementation batch at a time; retain the independent
   final-review, validation, device, visual, merge, signing, and release gates.

No step authorizes production code, PR #119, PR #126, golden replacement,
building, signing, publishing, or GameBrain work by implication.

## Eligible fallback scope

The fallback route is eligible only for an actual presentation-only diff in
the current MD3-UX-ACC workstream:

- modal presentation;
- responsive layout and text readability;
- action hit-target presentation;
- presentation accessibility and dark-mode presentation;
- additive presentation tests;
- bounded visual-regression corrections.

The current candidate is limited to the exact three-file PR #126 replay. PR
#126 blob identity has been verified; that identity check is not independent
implementation acceptance.

Any change to gameplay, GameState, question generation, RNG, difficulty,
scoring, timers, navigation semantics, persistence, rewards, AdMob behavior,
IAP delivery or ownership, privacy, security, credentials, or GameBrain
authority stops the fallback route and requires the ordinary applicable review.
ADM-E1A remains separately governed.

## Fallback audit requirements

A permitted fallback audit must record:

- exact base, candidate, branch, head, and changed-file identity;
- documented attempts and unavailability of an independent reviewer;
- reviewer identity and model, explicitly marked non-independent;
- actual source inspection, contract comparison, and tracker authorization;
- cross-feature, regression, rollback, and scope assessment;
- exactly one terminal result: `PASS`, `BLOCKED`, or `INCONCLUSIVE`.

No historical `INCONCLUSIVE` may be relabeled. No Goldfish PASS may be
fabricated. A fallback PASS applies only to the explicitly named gate and never
authorizes high-risk behavior, merge, signing, release, device acceptance,
golden replacement, billing, privacy, security, or GameBrain authority.

## Mandatory MD3 acceptance requirements

The consolidated UI work must retain:

- the 05F-01 through 05I allowlists;
- the 306-case modal matrix;
- existing golden comparisons without silent replacement;
- focused and full applicable tests;
- Flutter analyze, Product Guard, and exact scope/diff checks;
- modal accessibility and responsive matrices;
- cross-feature verification;
- physical Android acceptance;
- owner visual acceptance;
- separate merge, signing, and release authorization.

Assertions, tolerances, skips, baselines, and historical evidence may not be
weakened or silently replaced. The single-line attribution footer remains
unchanged.

## High-risk exclusions

Independent review remains mandatory for privacy and consent, Families Policy,
Data Safety, AdMob eligibility or SDK behavior, billing, purchase behavior,
entitlements, security, credentials, persistence or destructive migration,
irreversible user-data changes, gameplay authority, and GameBrain scientific
or runtime authority. This amendment does not extend the fallback to those
areas.

## Expiration

This amendment expires at the earliest of:

1. successful publication of the intended production release;
2. owner withdrawal of the release workstream; or
3. superseding governance authorization.

It is not reusable for another workstream, risk category, or later release.

## Minimum authorization still required

Before any UI implementation can begin, the project must have: (a) a
terminal valid review of this amendment, (b) separate owner commit/push and
merge authorization for the documentation candidate, (c) verified merged main
and required CI, (d) explicit owner implementation/commit/push authorization,
and (e) a terminal gate-specific pre-implementation review under the sequence
above. No production change is permitted before all five are recorded.

## Next executable action after activation

Re-run the exact clean-main MD3-UX-ACC replay preflight and submit the exact
candidate to the named pre-implementation review gate. Stop on candidate/base
drift, non-presentation scope, missing evidence, or a non-PASS terminal result.
