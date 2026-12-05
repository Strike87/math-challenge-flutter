# RELEASE-GOV-01-NI — One-Time Governance Review Deviation

**Status:** PROPOSED / INACTIVE / GOVERNANCE-ONLY
**Base SHA:** `b96eca0708bbc6a8727b69127ee55708b135ba40`
**Original R2 patch SHA-256:** `4556734e59a3f390f385bef849fb3da936b024c16489193675754e5acb06fea4`
**Scope:** exact RELEASE-GOV-01-R2 documentation candidate and current MD3-UX-ACC workstream only

## Owner authorization and disclosure

The owner expressly authorized this one-time governance deviation and accepted the associated non-independence risk for reviewing the exact RELEASE-GOV-01-R2 candidate. The reviewer is the coordinating agent in the same context as the candidate and governing sources. This audit is `NON_INDEPENDENT / PRELIMINARY`; it is not a Goldfish PASS and does not claim independent provenance.

This deviation does not reuse or reactivate the consumed PR #127 deviation. It is limited to governance review of this exact documentation candidate.

## Permissibility and precedence

The route is permissible only as an explicitly owner-authorized, single-use governance exception layered on the existing `AGENTS.md` mechanism. It does not amend high-risk review rules and cannot authorize its own adoption.

Precedence remains:

1. behavior contracts and high-risk protections;
2. `AGENTS.md` safety, architecture, and fallback rules;
3. the exact RELEASE-GOV-01-R2 amendment after separate owner activation;
4. the MD3-UX-ACC allowlist and all retained acceptance gates.

GBI remains the first unchecked Active tracker item. The route does not reorder or authorize GBI.

## Audit boundary and findings

The preliminary audit inspected the complete combined documentation candidate, the exact base SHA, the original R2 patch hash, `AGENTS.md`, `docs/egm/WORKFLOW.md`, `docs/refactor_tracker.md`, `docs/egm/WORK_REGISTER.md`, `docs/egm/MD3_UX_05_GOV.md`, the PR #127 governance-only precedent, and the applicable behavior-contract boundaries.

Findings:

- the candidate is documentation-only;
- the original R2 patch is preserved byte-for-byte as a component;
- the added deviation is prospective, single-use, and explicitly non-independent;
- self-activation is prohibited;
- separate owner commit/push and merge authorization remain required;
- merged-main and post-merge CI verification remain required;
- explicit implementation authorization remains separate;
- MD3 pre-implementation and final-review gates remain separate and are not silently satisfied by this governance review;
- the 306-case matrix, existing golden comparisons, physical Android acceptance, owner visual acceptance, merge, signing, and release gates remain mandatory;
- ADM-E1A, privacy, AdMob, billing, security, persistence, gameplay authority, and GameBrain retain mandatory independent-review protections.

**Preliminary terminal result:** `PASS` for this narrowly bounded, non-independent governance candidate. This result is not an independent review and does not activate the amendment.

## Required activation sequence

1. Preserve this exact combined candidate and record its SHA-256.
2. Obtain separate owner authorization to commit and push exactly the two original R2 paths plus this one NI documentation path.
3. Open a documentation-only draft PR and obtain separate owner merge approval.
4. Verify merged `main` and required post-merge CI.
5. Record explicit owner activation of RELEASE-GOV-01-R2.
6. Obtain explicit owner implementation/commit/push authorization for MD3-UX-ACC.
7. Re-run exact clean-main PR #126 replay preflight.
8. Use the existing `AGENTS.md` fallback only for an explicitly named eligible MD3 gate after documented independent-review unavailability. Preserve the independent final-review gate unless separately named and authorized.

The deviation expires after the documentation candidate is rejected or withdrawn, after verified activation and consumption, upon successful intended release publication, owner withdrawal, or superseding governance authorization. It is not reusable.

## Explicit exclusions

No production code, PR #119, PR #126, frozen UI candidate, golden replacement, build, signing, publishing, GameBrain implementation, high-risk review waiver, or release authority is granted.
