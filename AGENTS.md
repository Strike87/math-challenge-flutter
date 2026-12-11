# Math Challenge Agent Instructions

## Required reading

Before working, read:

- `docs/behavior_contracts.md`
- `docs/refactor_tracker.md`
- any feature specification explicitly named in the task

Do not rely on undocumented assumptions or old conversation history.

## Project-wide Elephant & Goldfish handoff (proposed)

For context preservation and duplication checks, read
`docs/egm/README.md`, `docs/egm/PROJECT_MEMORY.md` and
`docs/egm/WORK_REGISTER.md` before starting a new workstream.
Follow `docs/egm/WORKFLOW.md` and its task template when drafting a new
cross-feature specification. These documents are **indexes**, not substitutes
for live source code, approved contracts or this file's agent governance.

Never claim a fresh Goldfish review was performed unless a genuinely separate
fresh-context reviewer ran. If unavailable, record its unavailability and
follow the fallback rules above. Do not treat this pointer as authorization
to change behavior, commit, merge, build or release.

---

## Repository

This is a Flutter application.

Primary production-state orchestration currently remains in:

- `lib/engine/game_state.dart`

Do not broadly decompose `GameState` unless a reviewed tracker item explicitly
authorizes one narrow responsibility.

## Main orchestration rule

The root Codex session is the orchestrator.

For behavior-sensitive work:

- delegate read-only investigation to `parity_reasoner`;
- delegate an approved bounded implementation to `flutter_worker`;
- delegate final read-only review to `regression_reviewer`;
- wait for each role before continuing;
- never run multiple code-writing agents against the same working tree.

Flutter-worker availability policy:

- use `flutter_worker` with its configured preferred model when available;
- if that model is unavailable on the account, delegate the required bounded
  implementation to the strongest supported implementation-capable model that
  can reliably work in the repository;
- the fallback agent must operate under equivalent repository and
  workspace-write sandbox constraints appropriate to `flutter_worker`, follow
  the same worker instructions, and remain within the explicitly approved
  implementation scope;
- disclose any flutter-worker model substitution in the implementation report;
- fallback authorization does not permit the root orchestrator to silently
  self-implement work that governance requires to be delegated;
- if no reliable supported implementation-capable model is available, block
  the task;
- the fallback worker must not stage, commit, push, merge, or tag unless
  existing governance and explicit user authorization permit those actions;
- this availability fallback does not weaken parity, testing,
  regression-review, scope, or commit requirements.

### Temporary MD3-UX-ACC direct-execution exception (RELEASE-EXEC-01)

Only after the exact amendment has passed its applicable governance review,
been separately authorized, merged, verified on main with required CI, and
explicitly activated by the owner, the root coordinator may act as the
implementation worker for the remaining MD3-UX-ACC presentation corrections
when documented preferred and supported fallback worker attempts cannot
produce a usable result. This is an explicit, disclosed exception to the
worker-delegation and worker-unavailability stop rules above, solely for the
scope, conditions and expiration in [RELEASE-EXEC-01](docs/egm/RELEASE_EXEC_01.md).
It is not permission to self-review as independent, bypass review or testing,
expand scope, or implement high-risk or GameBrain work. The rest of this file
remains in force. If this exception is inactive, expired, or its conditions
are not met, the ordinary delegation and stop rules apply.

Parity-reasoner availability policy:

- use `parity_reasoner` with its configured preferred model when available;
- if that model is unavailable on the account, delegate the mandatory read-only
  parity investigation to the strongest supported parity-capable model that
  can reliably audit the repository;
- the fallback agent must remain independent from the implementation pass where
  the workflow requires independence and must remain read-only;
- disclose any parity-reasoner model substitution in the parity report;
- if the configured reviewer cannot complete because of an unsupported role or
  model, account quota or usage exhaustion, tool or service unavailability, or
  repeated failure to return a terminal audit result, attempt an alternate
  independent read-only reviewer when reasonably available;
- if no independent reviewer is available after documented attempts, the
  project owner may authorize an `OWNER_AUTHORIZED_BOUNDED_FALLBACK_AUDIT` for
  ordinary bounded feature work. It is not independent: use an available
  general-purpose reviewer with fresh read-only instructions where possible,
  inspect the actual source and baseline, make no changes, explicitly record
  `INDEPENDENT_REVIEW_UNAVAILABLE`, assess contract, regression, architecture,
  side-effect, persistence, and scope risks, and return exactly one terminal
  classification: `PASS`, `BLOCKED`, or `INCONCLUSIVE`;
- a `PASS` from the explicitly owner-authorized bounded fallback satisfies the
  pre-implementation audit gate, but does not waive focused/regression tests,
  analyzer and diff checks, scope review, or post-implementation review;
- never use this fallback to waive a truly independent review for destructive
  persistence or schema migration, billing or payment behavior, production
  credentials or security, or irreversible user-data mutation. A change to
  this high-risk rule requires a separate explicit governance amendment,
  independently reviewed and committed before the affected implementation
  begins; no inline owner waiver is permitted.

Reviewer availability policy:

- use `regression_reviewer` with its configured preferred model when available;
- if that model is unavailable on the account, delegate the mandatory final
  read-only review to the strongest supported review-capable model that is
  independent from the implementation pass and can reliably review the
  repository;
- disclose any reviewer-model substitution in the review report;
- apply the same `OWNER_AUTHORIZED_BOUNDED_FALLBACK_AUDIT` policy above when
  no independent final reviewer is available; disclose its non-independence
  and the documented unavailability attempts;
- do not commit until the preferred or independent fallback reviewer passes,
  or the project owner has explicitly authorized and the bounded fallback has
  returned `PASS` for ordinary bounded work.

Use one bounded task per cycle:

```text
reason -> approve scope -> implement -> test -> review -> commit
```

## Working method

1. Inspect current behavior.
2. Audit the smallest safe boundary.
3. Obtain approval before implementation.
4. Start implementation from a clean branch based on updated `main`.
5. Implement only the approved boundary.
6. Run focused tests.
7. Run the full non-golden suite when shared behavior is involved.
8. Run visual parity tests.
9. Run `flutter analyze`.
10. Review the complete diff.
11. Commit the task separately.

Audit and implementation must remain separate tasks when behavior is complex.

## Behavior preservation

Do not incidentally change:

- gameplay rules;
- scoring;
- question generation;
- timers;
- adaptive-difficulty formulas;
- Survival progression or rewards;
- Master stage contracts;
- Daily Boss behavior;
- two-player turn counting;
- coins or shop prices;
- achievements;
- persistence keys or migrations;
- AdMob cadence;
- IAP delivery;
- navigation;
- reset behavior;
- user-visible copy or visuals.

The frozen contracts are recorded in `docs/behavior_contracts.md`.

### Unsupported hybrid compatibility

The publicly constructible `Survival + Master` state is unsupported by normal
UI flow but remains part of executable-reference behavior.

Do not delete the Survival phase-scoring branch or add a challenge/mode
coherence guard as incidental cleanup.

Any normalization or rejection of unsupported challenge/mode combinations
requires a separately approved behavior-matrix audit and product decision.

## Architecture boundaries

Pure domain policies and engines must not depend on:

- Flutter;
- Provider or Riverpod;
- `GameState`;
- `Storage` or SharedPreferences;
- navigation;
- notifications;
- UI;
- AdMob;
- IAP.

`GameState` remains responsible for orchestration, mutation, timing,
persistence, navigation, and external side effects unless an approved step
explicitly moves one responsibility.

## Explicit exclusions

Do not revive:

- broad `GameState` decomposition;
- a global `ModeController`;
- a global `GameSession` replacement;
- large file or module splits;
- merging primary and secondary adaptive mastery updates;
- full localization;
- accessibility tasks 6-9;
- splash or application-icon redesign;
- unrelated design-system cleanup;
- speculative folders or layers.

## Validation

Use the appropriate focused tests, followed by:

```powershell
flutter test --reporter compact --exclude-tags golden --no-pub
flutter test test\visual_parity_test.dart --reporter compact --no-pub
flutter analyze --no-pub
```

Use commands without `--no-pub` when package resolution requires it.

Before finishing:

```powershell
git diff --check
git diff --stat
git status --short
```

## Git safety

Never use `git add .`.

Do not commit:

- `android/key.properties`;
- `android/local.properties`;
- `*.jks`;
- `*.keystore`;
- `build/`;
- `.dart_tool/`;
- `android/.kotlin/`;
- `test/failures/`;
- logs;
- generated Graphify churn;
- secrets.

Do not commit, push, or merge automatically unless the user explicitly
instructs it.

---

## graphify

This project has a knowledge graph at graphify-out/ with god nodes, community structure, and cross-file relationships.

When the user types `/graphify`, use the installed graphify skill or instructions before doing anything else.

Rules:
- For codebase questions, first run `graphify query "<question>"` when graphify-out/graph.json exists. Use `graphify path "<A>" "<B>"` for relationships and `graphify explain "<concept>"` for focused concepts. These return a scoped subgraph, usually much smaller than GRAPH_REPORT.md or raw grep output.
- Dirty graphify-out/ files are expected after hooks or incremental updates; dirty graph files are not a reason to skip graphify. Only skip graphify if the task is about stale or incorrect graph output, or the user explicitly says not to use it.
- If graphify-out/wiki/index.md exists, use it for broad navigation instead of raw source browsing.
- Read graphify-out/GRAPH_REPORT.md only for broad architecture review or when query/path/explain do not surface enough context.
- After modifying code, run `graphify update .` to keep the graph current (AST-only, no API cost).
