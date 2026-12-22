# Race Engine Stage 2 — Core Completion and Stage 3 Handoff

**Status:** READY FOR STAGE 3 in Testing scope, with rules-dependent behavior explicitly fail-closed. This is not approval for official race activation or production physics calibration.

**Implementation branch:** `feat/race-engine-stage-2-core-completion-20261223`  
**Pull request:** #516 (draft, intentionally not merged)  
**Stage 2 code-validation commit:** `7e60983f7b6a09b525a6726e6d2807ac47072c7f`

## 1. Scope and invariants

Stage 2 was limited to the Race Engine core. Existing Caleris ownership boundaries remain unchanged:

- Race Engine owns simulation facts, timing, telemetry, incidents and classification inputs.
- Caleris continues to own official results, standings, wallet/economy, payroll, maintenance settlement, rewards, contracts and progression.
- No production race tables, production functions, production data, official race records, Vercel environment variables or unrelated application scopes were changed.
- No SQL migration was required.
- Synthetic coefficients remain Testing-only and are not presented as official calibration.

## 2. Delivered implementation

### 2.1 Calibrated circuit, tyre and weather grip coupling

Files:
- `src/lib/race-engine/calibration.ts`
- `src/lib/race-engine/test-profiles.ts`
- `src/lib/race-engine/environment-coupling.test.ts`

Added optional, versioned-by-snapshot `environmentalEffects` calibration channels:

- `tyreGripLossMsPerGripPoint`: milliseconds per percentage point of tyre grip lost from 100%.
- `weatherGripLossMsPerGripPoint`: milliseconds per percentage point of track grip lost from 100%.
- `circuitGripFactorBaseline` and `circuitGripFactorMsPerUnit`: a paired baseline/coefficient for the circuit segment grip factor.

All supplied values are validated as finite and non-negative. Circuit baseline and coefficient must be supplied together; the baseline must be positive. Unknown channels are rejected. An omitted channel contributes no adjustment: the engine does not silently substitute a guessed coefficient.

The segment pace calculation now consumes tyre grip, weather/track grip and circuit segment grip factor through these explicit channels.

The Admin Testing profile uses synthetic sensitivity values only. Those values are regression fixtures, not production physics calibration.

### 2.2 Tyre temperature propagation

Regression coverage now verifies the complete tested chain:

`surface temperature → tyre wear → tyre grip → segment pace`

The test compares cold/out-of-window and optimal-temperature synthetic tyre conditions and verifies the expected directional change without claiming that the synthetic coefficient is calibrated for real-world competition.

### 2.3 DRS/ERS activation safety

Files:
- `src/lib/race-engine/calibration.ts`
- `src/lib/race-engine/simulation.ts`

Circuit DRS/ERS availability is no longer treated as active deployment. Segment performance effects require explicit `drsActive` / `ersActive` runtime state. The model rejects activation when the segment does not explicitly support that capability.

No DRS activation state machine or ERS energy budget was invented. The simulation remains fail-closed until the owner-approved D-03/D-04 rules are defined and wired by the appropriate stage.

### 2.4 Incident facts independent of optional race control

File: `src/lib/race-engine/simulation.ts`

An evaluated incident is now persisted as a simulation event even if no optional race-control response profile is configured. Race-control response remains a separate optional consequence. Incident time loss and retirement outcomes are therefore not silently discarded merely because the race-control profile is absent.

### 2.5 Regression coverage and source mirrors

- Added focused tests for tyre grip, weather grip, circuit grip factor, tyre-temperature propagation, explicit DRS/ERS activation, invalid activation, invalid calibration coefficients and incident/retirement persistence without race control.
- Updated the existing calibration regression to activate ERS explicitly rather than relying on circuit availability.
- Synchronized the changed calibration, simulation and Testing-profile modules into the Supabase Edge mirror using the repository's Deno-compatible import-extension convention.
- The repository's Edge source-parity check and Deno type checks passed.

## 3. Existing Stage 2 core preserved

The implementation reuses the existing Race Engine foundation rather than rebuilding it:

- Seeded deterministic random and simulation/checkpoint contracts.
- Stable 24-attribute schema and calibrated attribute influence.
- Driver/car performance channels, car setup and HQ snapshot effects.
- Segment geometry/demand context.
- Five tyre compounds and the existing tyre degradation model.
- Weather evolution and track-condition model.
- Pit strategy model.
- Incident and optional race-control models.

Passing tests confirms code behavior for the tested contracts; it does not by itself prove real-world physical fidelity or production calibration.

## 4. Validation evidence

**Caleris CI run:** `51170395038` — SUCCESS.

The run completed all 71 workflow steps, including:

- `npm run check`
- Production build
- Unit and schema validation: 50 test files, 283 tests passed
- Race Engine Edge Function and persistent-worker type checks
- Deno worker source parity
- Browser smoke tests
- Repository regression and migration filename checks

The code-validation commit above was the head tested by this run.

## 5. Testing deployment and data integrity

The Testing-only Supabase Edge Function `race-engine-test-service` was updated from version 24 to **version 25**. JWT verification remains enabled.

All 19 files present in the deployed function were compared with the corresponding branch source; all 19 matched exactly after deployment.

Testing Race Engine data counts were unchanged:

| Table | Rows |
|---|---:|
| Sessions | 7 |
| Checkpoints | 85 |
| Events | 4,709 |
| Commands | 80 |
| Control events | 1 |
| Penalties | 0 |
| Projections | 4 |

No existing session was resumed, reset, deleted or rewritten. Production has no deployment of this Testing-only Race Engine function and was not modified.

No Vercel deployment or environment-setting change was made. This Stage 2 slice changes no frontend presentation; CI browser smoke tests passed. Official production race execution remains disabled.

## 6. Explicitly unresolved rules and calibration gates

These are intentionally not guessed or silently treated as complete:

| Decision | Status | Safe behavior |
|---|---|---|
| D-03 — DRS detection, eligibility, activation and closure | UNRESOLVED | No inferred activation from zone availability |
| D-04 — ERS capacity, deployment, recovery and limits | UNRESOLVED | No inferred deployment or invented energy budget |
| Overtake/pass event thresholds and lifecycle | UNRESOLVED | Existing battle context/influence remains; no fabricated pass events |
| D-05 — production coefficients, units and caps for 24 attributes | UNRESOLVED | Synthetic Testing profile only |
| D-06 — compound calibration and mandatory/minimum/maximum stop rules | UNRESOLVED | Existing configurable strategy model; no invented official rules |
| D-07 — dynamic weather transition distribution | UNRESOLVED | Existing seeded model; no unapproved production distribution |
| D-08 — incident taxonomy, probabilities, severity and retirement thresholds | UNRESOLVED | Synthetic incident profile only |
| D-16 — statistical target distributions and balance bands | UNRESOLVED | No claim of competitive/physical validation |
| Remaining circuit physical coefficients (elevation, banking, radius, gradient, surface/load interactions) | UNRESOLVED | No fabricated geometry coefficients |

The unresolved rules above block official race activation and production calibration. They do not prevent Stage 3 session/lifecycle work from proceeding in Testing while these features remain gated.

## 7. Stage 3 handoff

Stage 3 may branch from this Stage 2 implementation branch and focus on qualifying, starting grid, race lifecycle, race control/penalties, checkpoint recovery, worker orchestration and concurrent-race behavior.

Keep DRS/ERS deployment and overtake/pass event generation fail-closed until the corresponding owner decisions are approved. Preserve all Testing/Production boundaries and do not activate official production race execution.

**Handoff conclusion:** Stage 2's approved core implementation and regression work are complete enough to proceed to Stage 3 in Testing. The Race Engine is not yet certified as physically calibrated, statistically validated, or ready for official production competition.
