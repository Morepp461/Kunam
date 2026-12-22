# Caleris Masters Race Engine — Stage 0 Audit & Stage 1 Architecture

**Status:** Stage 0 COMPLETE · Stage 1 COMPLETE (design only)  
**Audit date:** 22 December 2026  
**Repository:** `Morepp461/Kunam`  
**Audited base:** `main` at `2a9fb99c1497322b4060e7830ee5541ab731af62`  
**Branch:** `docs/race-engine-stage-0-1-audit-architecture-20261222`  
**Scope:** Master Prompt Stage 0–1 only. No engine implementation, database migration, data mutation, Edge deployment, environment-variable change, or production race activation was performed.

## Executive decision

Caleris already has a substantial Race Engine prototype. It is not a blank project and should not be rewritten. The canonical TypeScript domain currently has 29 modules, with deterministic segment-stepped simulation, immutable race-start snapshots, versioned model injection, checkpoint restore, synthetic calibration profiles, circuit geometry, tyre/weather/pit/incident/race-control helpers, timing projections, and segment-level replay.

It is **not yet an official-race-ready engine**. The most important reasons are:

1. All current numeric physics/tyre/weather/pit/incident values used by the Admin Race Engine Lab are synthetic Testing fixtures. The tests demonstrate code behavior and deterministic sensitivity, not real-world fidelity or approved competitive balance.
2. The current race snapshot/kernel has no complete qualifying/sprint session-format state machine. Existing starting-grid support does not implement Q1/Q2/Q3 progression or generate the official grid from qualifying.
3. Tyre and weather state contain grip/temperature outputs, but the current segment pace calculation does not consume the tyre state's calculated `gripPercent` or the weather state's calculated `gripPercent`; it uses tyre wear and track wetness channels instead. This is an incomplete physical coupling, not proof that the model is calibrated.
4. DRS/ERS are represented as segment availability flags and coefficient channels, not complete activation/energy state machines.
5. Overtaking/defending currently affect segment time in eligible contexts, but the event model does not expose a complete pass/position-change event lifecycle or spatial vehicle interaction.
6. Official Caleris result submission, standings, and settlement remain owned by existing Caleris workflows. The Race Engine test service is not connected to that official path.
7. The deployed Testing Edge Function is behind the GitHub source in three files. The current CI parity step checks repository copies, not the live deployed function.
8. The 10-race target has an in-process isolation test, but not a managed Supabase 10-session load/fairness/recovery benchmark.

**No P0 issue was established by this scoped audit.** That is not a penetration-test or production-readiness certification. The P1 findings below remain release blockers.

---

# Part A — Stage 0: Complete Audit

## A1. Evidence and environment inspected

### GitHub / application

- Audited `main` commit: `2a9fb99c1497322b4060e7830ee5541ab731af62`.
- Canonical engine directory: `src/lib/race-engine/` — 29 modules.
- Supabase Edge mirror: `supabase/functions/race-engine-test-service/race-engine/`.
- Edge API adapter: `supabase/functions/race-engine-test-service/index.ts`.
- Optional Deno worker: `workers/race-engine-worker/main.ts`.
- Admin test UI: `src/LiveRace.tsx`, mounted at the Admin LIVE RACE workflow.
- 33 Race Engine / Circuit Maker-related unit test files were found in the 50-file `tests/unit` suite. E2E contains only the general application smoke spec, not a dedicated Race Engine browser-to-database lifecycle suite.

### CI and Vercel

- GitHub Caleris CI run `50960982095` (run #8506) for the audited main commit completed successfully.
- Its job passed dependency security gates, Race Engine Edge/worker type checks, TypeScript checks, production build, unit/schema validation, browser smoke tests, and the Supabase schema parity guard.
- The same commit's production Vercel deployment `dpl_HxTy3drxaDPtTMYTvicJdqyExjsW` was `READY`, connected to `main`. The production project and its domains were inspected read-only.
- No Vercel environment variable, domain, deployment setting, or production deployment was changed.
- A green CI/build/deployment is not evidence of physical accuracy, FGC equivalence, Android GPU acceptance, or live Edge source parity.

### Supabase

Projects inspected read-only:

- Testing: `vxwvhyyvoipjwucbrvlu`.
- Production: `asltczqrmoxnayusvjta`.

Testing contains the Race Engine test persistence and test Edge Function. Production does not contain the `race_engine_test_*` session tables, the `race-engine-test-service` Edge Function, or the Race Engine test background Cron job. The existing production Caleris race/result workflow remains separate.

### Existing Testing data (not modified)

Current Testing counts:

| Table | Rows |
|---|---:|
| `race_engine_test_sessions` | 7 |
| `race_engine_test_checkpoints` | 85 |
| `race_engine_test_events` | 4,709 |
| `race_engine_test_commands` | 80 |
| `race_engine_test_control_events` | 1 |
| `race_engine_test_penalties` | 0 |
| `race_engine_test_projections` | 4 |
| `caleris_circuit_revisions` | 0 |
| `caleris_circuits` | 10 |

Six test sessions are completed and one remains in `running` state. The remaining session is at tick 7/45 and has an append-only `race_suspended` control event with `red_flag`; it has no `last_error`. The scheduler is not proof that this session should advance: the current control state requires an authorized restart before progress resumes. No test records were reset or cleaned up.

The Testing project has `pg_cron`, `pg_net`, and Supabase Vault installed. The active `race-engine-test-background` job dispatches every 30 seconds. Recent Cron entries and Edge logs show successful HTTP 200 dispatches to the Testing Edge Function. This proves dispatch is active; it does not prove 10-race throughput or that a red-flag-suspended session should advance.

## A2. Existing implementation inventory

### Core contracts and deterministic kernel

| Module | Existing implementation | Audit status |
|---|---|---|
| `attributes.ts` | Stable 8 Driver + 16 Car/Team attribute definitions; 24 total; range validation | Implemented contract |
| `contracts.ts` | Versioned race-start/circuit/entrant snapshots, max 25 entrants, validation, immutable snapshots | Implemented contract |
| `random.ts` | Serializable seeded xorshift32 random generator and restore | Implemented |
| `simulation.ts` | Segment-stepped kernel, lap/sector/segment events, classification, pit/incident/race-control integration, checkpoint schema v3–v6 restore compatibility | Implemented prototype |
| `calibration.ts` | Versioned coefficient profiles, stable attribute-ID mapping, segment context, setup/HQ channels | Architecture implemented; coefficients not production-calibrated |
| `synthetic-fixture.ts` | Deterministic synthetic circuit and entrant fixture | Testing-only |

The current base segment-time calculation is proportional to circuit segment distance:
`targetLapTimeMs * segment.distanceMeters / totalDistance`.
The injected performance model then supplies time adjustments. This is deterministic and testable, but it is not a measured vehicle-dynamics model by itself.

### Physics and race domain modules

| Module | Existing implementation | Audit status |
|---|---|---|
| `setup.ts` | Five setup inputs, explicit calibration ranges and validation | Contract/model present; real bounds and coefficients unresolved |
| `hq.ts` | Team HQ effect snapshots, facility config revisions, condition and aggregate effect validation | Implemented domain contract |
| `tyres.ts` | Soft/Medium/Hard/Intermediate/Full Wet, wear, temperature, wetness mismatch and grip state | Implemented model; synthetic profile and incomplete pace coupling |
| `weather.ts` | Weather input validation, water accumulation/drying, wetness and grip evolution | Implemented model; synthetic inputs and incomplete pace coupling |
| `pit-strategy.ts` | Candidate costs, pit windows, wear trigger, interval and stop limits | Implemented decision helper; inputs are caller-calibrated |
| `incidents.ts` | Deterministic incident sampling from seed and stable race/driver/lap/segment identity | Implemented model; synthetic rates and limited incident catalogue |
| `race-control.ts` | Flags, penalties, evidence records, ratification/reversal, classification resolution and grid-penalty resolution | Domain policy/model present; not complete official operations |
| `track-limits.ts` | Polygon validation, point-in-polygon and auditable observation contract | Geometry evidence helper only; no automatic penalty adjudication |
| `circuit-geometry.ts` | Circuit geometry validation, provenance and official-release readiness gates | Implemented contract; real-circuit fidelity still unverified |
| `circuit-import.ts` | GeoJSON LineString draft import, provenance and SHA-256 hash | Implemented draft importer; does not infer missing engineering data |
| `circuit-maker.ts` | Circuit Maker definition builder and validation | Implemented domain builder; visual/specification workflow is separate |
| `projection.ts` | Rebuildable timing projection from checkpoint/classification facts | Implemented projection helper |
| `runtime-metrics.ts` | Runtime metrics aggregation contract/helper | Implemented helper; not a complete external observability system |
| `monte-carlo.ts` | Distribution summaries and outlier summaries | Implemented statistical helper; no approved pass/fail balance bands |

### Operational policies and presentation

| Module | Existing implementation | Audit status |
|---|---|---|
| `race-lifecycle.ts` | Scheduled/manual start authorization, readiness and idempotency policy | Pure policy helper; not the official session state machine |
| `strategy-authority.ts` | Team-owner, driver, AI fallback authority policy | Pure policy helper; no complete live command integration |
| `result-governance.ts` | FIA ratification/Admin correction and cancellation authorization | Pure policy helper; no official Race Engine result adapter |
| `retention.ts` | 48-hour replay and off-season archive/hold decision policy | Pure helper; no scheduled archive/purge job |
| `telemetry.ts` | Versioned telemetry sample contract and field validation | Contract only; no full telemetry producer/persistence |
| `replay.ts` | Deterministic segment-level replay projection from immutable snapshot and ordered events | Implemented segment-level projection |
| `replay-scene.ts` | Scene-coordinate projection helpers | Implemented presentation helper |
| `api-auth.ts` | Testing gateway JWT and Testing user-token header construction | Testing-only auth adapter |

No second independent simulation kernel was found. The canonical `src/lib/race-engine` modules are mirrored into the Edge-compatible directory by `scripts/sync-race-engine-edge.mjs`. The worker imports the Edge mirror. This is intentional runtime compatibility duplication, not a second physics implementation, but it requires strict parity.

## A3. Existing, incomplete, missing and unverified behavior

### Implemented at domain/prototype level

- 24 stable attribute IDs and validation.
- Deterministic seed, serializable random state, immutable input snapshot.
- Segment-stepped simulation, classification, event sequencing and checkpoint restore.
- Versioned injected performance/tyre/weather/pit/incident/race-control models.
- Car setup and Team HQ snapshot contracts.
- Circuit geometry validation, GeoJSON draft import, circuit builder and provenance gate.
- Polygon track-limit observation.
- Race-control flag/penalty domain policies.
- Timing projection and segment-level replay.
- Admin Testing API, test persistence, bounded background dispatch, leases and checkpoint/event commit RPCs.

### Incomplete or not wired end-to-end

1. **Qualifying and sprint formats:** the race snapshot has no complete session-format model or Q1/Q2/Q3/sprint-shootout progression. Starting-grid validation and `applyStartingGridOrder` exist, but they do not simulate qualifying or derive a grid from qualifying classification.
2. **Tyre-to-pace coupling:** tyre state computes grip and temperature, but the pace model currently reads tyre wear rather than the calculated tyre `gripPercent` and tyre temperature state. The full tyre model therefore does not yet feed all of its outputs into lap-time performance.
3. **Weather-to-pace coupling:** weather evolves water/wetness/grip, but the pace model currently reads `trackWetness` for a calibrated wet-grip channel rather than consuming the weather model's calculated `gripPercent` as a complete segment surface-grip input.
4. **DRS/ERS:** segment booleans `drsAvailable`/`ersAvailable` and influence channels exist. There is no complete DRS eligibility/detection/activation state or ERS energy/deployment/recovery state machine.
5. **Overtaking/defending:** eligible battles modify segment-time adjustments based on nearby time gaps and segment opportunity flags. The event type contract does not contain a complete overtake/pass event lifecycle or spatial car interaction.
6. **Incidents:** the current catalogue includes spin, off-track, collision, crash, mechanical failure and engine failure. Component-specific failure attribution and the complete owner-approved incident/evidence/rule taxonomy remain incomplete.
7. **Race control:** flags and red-flag suspension/resume are represented. Full Safety Car/VSC/FCY field compression, ordering, pit restrictions, withdrawal and restart procedures are not implemented as a complete race lifecycle.
8. **Track limits:** polygon evidence can be evaluated, but no live validated position producer, persistence path, repeated-infringement policy or penalty adjudication is wired.
9. **Telemetry:** a contract exists. Current persisted projection is primarily timing/segment state; derived segment average speed is calculated from segment distance and recorded duration. Throttle, braking, gear, continuous position and other fields are not produced by the kernel.
10. **Retention:** a policy helper exists, but no scheduled archive/purge worker is wired.
11. **Result integration:** FIA/Admin result-governance policy exists, but the Race Engine does not submit a provisional result into the existing official Caleris result workflow.
12. **Strategy authority:** policy exists, but the complete live owner/driver/AI command routing and audit workflow is not connected to the official race runtime.
13. **3D:** the current Three.js viewer displays up to 10 procedural vehicles from segment-level replay points. It is read-only and has a 2D fallback. It is not a 25-car continuous telemetry renderer, and physical Android GPU/frame-pacing QA remains outstanding.

### Synthetic/testing-only values

`test-profiles.ts` explicitly labels its values as synthetic Testing fixtures, not production calibration. This includes:

- Attribute influence coefficients and HQ effect influence coefficients.
- Tyre compound wear, temperature and grip coefficients.
- Weather evolution values and lap/segment weather inputs.
- Pit-lane loss, expected lap-time deltas, degradation and risk penalties.
- Incident base rates, attribute risk coefficients, time losses and retirement outcomes.
- Synthetic circuit/entrant fixtures.

The 1,000-seed tests validate deterministic behavior and distribution summaries under these synthetic inputs. They do not establish real-world accuracy, FGC formula equivalence, competitive fairness, or approved race balance.

### Formula and behavior status

| Area | Current formula/behavior | Status |
|---|---|---|
| Segment baseline time | Target lap time scaled by segment distance / total circuit distance | Implemented deterministic baseline; physical calibration unresolved |
| Attribute effects | Attribute delta from baseline multiplied by explicit channel coefficients, then composed by segment/context | Implemented coefficient contract; production magnitudes/units unresolved |
| Tyre degradation | Compound, temperature, surface abrasion, load, wetness mismatch and attribute coefficients | Model implemented; coefficients and full pace coupling unresolved |
| Weather | Water accumulation/drying, wetness and grip evolution from supplied weather inputs | Model implemented; real transition/uncertainty model and pace coupling unresolved |
| Pit choice | Lowest caller-supplied expected total time cost subject to configured constraints | Implemented helper; candidate estimates and event rules unresolved |
| Incidents | Deterministic seeded/hash sampling from base rate and attribute adjustments | Implemented helper; rates/severity/retirement calibration unresolved |
| DRS/ERS | Coefficient contribution only when a segment capability flag is true | Partial; activation/energy rules unresolved |
| Overtake/defence | Time adjustment only when gap and segment-opportunity conditions pass | Partial; pass event/spatial behavior unresolved |
| Safety procedures | Configured flags, durations, pace multipliers and red-flag suspension/resume | Partial; full field/restart/pit rules unresolved |
| Qualifying/sprint | No complete engine session state machine | Missing |

No coefficient has been promoted to production status by this audit.

## A4. FGC evidence boundary

The existing FGC audit records Formula Game Companion 2.6.2 UI/AOT vocabulary for qualifying Q1/Q2/Q3, sprint shootout, sprint race, seed, weather, tyres, pit, Safety Car, incidents and DRS/ERS-related concepts. The archive and AOT identifiers are evidence of exposed vocabulary and observed UI behavior only.

The FGC audit explicitly records that controlled runtime experiments were not run. AOT strings do not reveal proprietary formulas, event probabilities, control flow, or coefficients. No FGC formula is copied or inferred in this Stage 0–1 work.

## A5. Database, worker, API and security audit

### Testing persistence

Relevant Testing-only tables include:

- `race_engine_test_sessions`
- `race_engine_test_checkpoints`
- `race_engine_test_events`
- `race_engine_test_commands`
- `race_engine_test_control_events`
- `race_engine_test_penalties`
- `race_engine_test_projections`

The base migration creates unique constraints for session/tick checkpoints, session/sequence events and session/idempotency-key commands. Claim/commit RPCs use row locking, lease ownership/expiry, expected-tick conflict checks and transactional checkpoint/event writes. Race-control audit tables are append-only for the service role.

RLS is enabled on the test tables. Browser roles have no direct table privileges; the service role is granted access. The Edge adapter validates a Testing user token and Admin membership before using the service-role client. The worker token is checked through a Vault-backed RPC. The Deno worker is optional reference/profiling tooling; the managed Cron → Edge Function route is the current selected execution model.

### Managed dispatch

- Testing Cron job: `race-engine-test-background`, every 30 seconds.
- Edge action: `background_tick`.
- Test worker lease: 60 seconds.
- Current Edge background batch is bounded and selects up to three eligible sessions per invocation, ordered fairly by last update.
- Speed controls are 1x/5x/10x/15x and change batch/clock progression, not the physics model. Replay playback controls are separate client-local controls.
- The separate `caleris-race-lifecycle` Cron job is existing Caleris race scheduling automation, not the Race Engine test worker.

### Deployment drift — confirmed

The active Testing Edge Function is deployed as version 23. A direct content comparison with the audited GitHub `main` source found four differing files:

| Deployed file | Difference from current GitHub source |
|---|---|
| `index.ts` | Older HQ parser accepts only numeric facility levels and does not freeze the current optional facility-condition input. The current Admin UI still sends numeric levels, so this specific difference is forward-compatibility drift rather than proof that the current default form is broken. |
| `race-engine/circuit-geometry.ts` | Older geometry contract requires `elevationMeters`; current source permits unavailable elevation to remain omitted rather than fabricated. |
| `race-engine/hq.ts` | Older HQ effect key list omits `pit_stop_efficiency_bonus` and does not apply facility condition. The current Testing and Production config has this effect at levels 1–8, so a non-zero Pit Crew Training Center level can be rejected by the deployed copy even though canonical source recognizes it. |
| `race-engine/test-profiles.ts` | Older synthetic profile signature has no weather-scenario option and differs from the current model setup; deployed synthetic profile must not be assumed equivalent to the canonical test profile. |

All other deployed Edge modules compared in this audit matched the current repository copies. The current `LiveRace` form sends numeric HQ levels, so the older parser still accepts that payload shape; the mismatch remains material for condition-aware snapshots and the configured Pit Crew Training Center effect. The repository parity script synchronizes 24 source modules and CI verifies that the checked-in Edge mirror is synchronized. It does **not** compare the live Supabase deployment, and it does not automatically deploy `index.ts`. Therefore CI can be green while the deployed Testing Edge Function remains behind.

**Safe remediation path:** before relying on Testing Edge behavior in Stage 2, synchronize the canonical source to the Edge mirror, review the exact function diff, deploy only to Supabase Testing, compare the deployed function contents/version against the reviewed commit, then run Admin API, background tick, checkpoint/recovery, HQ, circuit and replay smoke tests. Do not deploy this test function to Production.

### HQ configuration/documentation reconciliation

The historical `PHASE_5_IMPLEMENTATION.md` says the Pit Crew Training Center effect was empty in both databases. That statement is superseded by later migration `20261127095000_team_hq_full_engine_integration` (applied to both Testing and Production). Current database rows show `pit_stop_efficiency_bonus` values 1–8 for levels 1–8, with the facility enabled and division maxima 8/6.

This confirms a configured HQ effect exists; it does **not** validate its race-performance coefficient or its exact gameplay magnitude. The current repository `hq.ts` and `test-profiles.ts` recognize the effect. The deployed Testing Edge `hq.ts` is older and does not. This is part of the deployment-drift gate above. Do not remove or overwrite the current database configuration.

### Existing official Caleris result workflow

Existing Caleris result infrastructure includes:

- `caleris_race_input_sessions` with session types `qualification`, `sprint`, and `race`, and draft/submitted/confirmed status.
- `fia_confirm_race_result_draft`, which requires confirmed qualification before Sprint or Race result confirmation.
- `fia_submit_race_classification_v2` and the existing race result/result-entry records and settlement workflow.

The Race Engine must integrate through this existing official workflow. It must not create a second official result source, bypass FIA/Admin confirmation, or directly write wallet/maintenance/reward/ledger settlement.

### Migration boundaries

- Race Engine test session/worker migrations are Testing-only.
- Testing has the test tables and test Edge function; Production does not.
- Circuit geometry/provenance migrations exist in both environments, but the Circuit Maker revision history migration is Testing-only in the inspected migration ledgers.
- Existing Testing/Production migration ledgers contain timestamp/name divergence from repository filenames for older Team HQ work. Preserve historical records; do not reset or rewrite migration history. Reconcile before any future production Race Engine migration.
- No database migration was applied by this Stage 0–1 task.

## A6. Test coverage and what it proves

33 Race Engine/Circuit Maker-related unit test files cover the current domain modules. Important examples:

- `race-engine-foundation.test.ts`: 24 attribute contract, validation, RNG, snapshot and 25-entrant boundaries.
- `race-engine-simulation.test.ts`: segment/lap/sector completion, deterministic model injection, checkpoint restore, rollback, incidents and red-flag behavior.
- `race-engine-calibration.test.ts`: all 24 attribute mappings, Aggression/Mistake Rate separation, Reliability direction, setup/HQ and segment channels.
- `race-engine-24-attribute-sensitivity.test.ts`: every stable attribute changes at least one synthetic influence channel.
- `race-engine-monte-carlo.test.ts`: 1,000 seeded synthetic races and distribution summaries; no owner-approved balance thresholds.
- `race-engine-phase2-benchmark.test.ts`: 1,000 seeded 25-driver/10-team one-lap synthetic races.
- `race-engine-ten-session-isolation.test.ts`: 10 in-process 25-driver sessions interleaved with checkpoint restores and no cross-session leakage.
- `race-engine-replay.test.ts`: deterministic replay projection and event ordering/geometry validation.
- `race-engine-api-auth.test.ts`, `race-engine-race-control.test.ts`, `race-engine-result-governance.test.ts`, `race-engine-retention.test.ts`, `race-engine-track-limits.test.ts`: pure policy/contract tests.

These are meaningful regression tests. They do not replace managed Supabase load tests, physical Android tests, controlled FGC experiments, or statistical validation against approved real-world targets.

## A7. Performance and Android

- The kernel is segment-stepped and bounded by circuit segment count × lap count × entrants.
- The 25-entrant contract is tested. The 10-session isolation test runs in one process; it does not measure Edge CPU, Postgres write throughput, queue latency, concurrent worker contention, or fairness under realistic race duration.
- Current Edge background dispatch is bounded to three sessions per invocation. The 10 simultaneous race target remains a measured acceptance target, not a proven capacity claim.
- Current 3D replay uses a procedural scene with at most 10 cars, a bounded pixel ratio, WebGL detection/context-loss handling and 2D fallback. The renderer only consumes segment-level replay projection.
- Android viewport/GPU/frame-pacing/memory QA on representative physical devices remains outstanding.

## A8. Dependency map

```text
Caleris source data
  ├─ Driver + Car/Team attributes (24 stable IDs)
  ├─ Team HQ facility/config snapshot
  ├─ Car setup snapshot
  ├─ Circuit revision + provenance + segment capabilities
  └─ Session ruleset + seed + calibration version (ruleset/session model still to be completed)
          │
          ▼
Immutable RaceStartSnapshot + versioned model snapshots
          │
          ▼
Deterministic RaceSimulation kernel
  ├─ Segment performance / attribute calibration
  ├─ Tyre state
  ├─ Weather state
  ├─ Pit strategy
  ├─ Incidents
  └─ Race-control effects
          │
          ├─ Checkpoint + RNG state
          ├─ Ordered simulation/control events
          └─ Classification facts
          ▼
Managed Supabase runtime
  ├─ Cron dispatch
  ├─ Edge bounded worker
  ├─ Postgres lease / compare-and-swap tick
  ├─ Atomic checkpoint + event commit
  └─ Rebuildable timing projection
          │
          ├─ Admin LIVE RACE / operator UI
          ├─ 2D timing + map
          └─ Segment-level replay / 3D presentation
          │
          ▼
Official result adapter (not yet integrated)
  └─ Existing Caleris race-input / FIA result confirmation workflow
          │
          ▼
Existing Caleris standings / championship / Economy Engine
  └─ Race Engine emits facts; Economy Engine remains sole financial settlement owner
```

## A9. Risk priority

### P0 — immediate safety/integrity

**None established by this scoped audit.** No Production Race Engine test tables/function/worker were found, and no production race data was created. This is not a claim that all security controls have been penetration-tested.

### P1 — must be resolved before official race activation

1. Replace synthetic physics/tyre/weather/pit/incident coefficients only after a reviewed evidence-backed calibration process.
2. Complete session-format and qualifying/sprint state machine, including grid generation and ruleset versioning.
3. Correctly connect tyre grip/temperature and weather grip to segment performance through validated units and calibration.
4. Complete DRS/ERS activation and energy-state models.
5. Complete overtake/defence event and position-change semantics.
6. Implement full race-control procedures and approved Safety Car/VSC/FCY/red-flag restart behavior.
7. Build the official result adapter to existing Caleris race-input/FIA confirmation workflow without duplicate result/economy ownership.
8. Resolve deployed Testing Edge source drift before Stage 2 relies on its current behavior.
9. Prove 10 simultaneous managed sessions with realistic 25-entrant data, fairness, forced termination, lease reclaim and no duplicate events.
10. Complete real circuit provenance/fidelity and live track-limit adjudication gates.

### P2 — required for complete product quality, but separable from first kernel work

1. Full telemetry producer/persistence and measured sampling/retention policy.
2. Scheduled archive/purge implementation for the existing retention helper.
3. Durable runtime metrics, queue health and alerting.
4. Full broadcast and richer replay interpolation only after validated intra-segment samples exist.
5. Android physical-device renderer profiling and the 25-car presentation decision.
6. Versioned API schema/documentation and broader browser-to-Edge integration tests.
7. Historical migration-ledger reconciliation plan before any production Race Engine persistence migration.

## A10. Recommended implementation sequence after Stage 1

1. **Stage 2 entry hardening:** fix and verify Testing Edge source drift; add an automated deployed-source verification procedure; do not touch Production.
2. **Physics integration correctness:** connect tyre/weather state outputs to pace through explicit, dimensionally valid channels; add unit/sensitivity tests before selecting numeric production values.
3. **Session model:** add versioned session/ruleset contracts and qualifying/grid progression without changing existing official Caleris result semantics.
4. **DRS/ERS and battles:** implement stateful systems and explicit event outcomes after their rules are approved.
5. **Race control:** complete field behavior, restart, evidence and penalty transitions under a versioned ruleset.
6. **Managed runtime validation:** 10-session load/fairness/fault injection and checkpoint/recovery proof.
7. **Official result adapter:** integrate into the existing Caleris result draft/confirmation workflow; keep Economy Engine ownership unchanged.
8. **Telemetry/replay/Android:** add only validated fields, sampling and rendering budgets; retain 2D fallback.
9. **Release gates:** production calibration approval, Testing/Production migration review, security review, CI, Android QA, deployment verification and explicit owner activation approval.

---

# Part B — Stage 1: Architecture and Calibration Design

## B1. Architecture invariants

1. The deterministic simulation kernel remains a pure domain engine. It does not access Supabase, browser APIs, wallet balances or external services.
2. One immutable race-start snapshot and one versioned ruleset/calibration bundle define the race. Mid-race changes cannot rewrite it.
3. Supabase Postgres is the durable source of truth for managed race execution. Browser state and UI projections are not authoritative.
4. A race's committed ordered event history and last valid checkpoint are the recovery basis. There must not be a second competing race-state store.
5. Worker invocations are short and bounded. A race never depends on a browser tab or a permanently running VPS process.
6. All randomness is seeded/versioned and serialized. Same engine version, ruleset, circuit revision, calibration profile and immutable inputs must reproduce the same state/event/result sequence.
7. Replay and 3D are read-only projections. They cannot modify simulation state or classification.
8. Race Engine emits validated race facts and classifications. Existing Caleris result governance and Economy Engine own official publication and financial settlement.
9. Testing fixtures remain Testing-only. Synthetic values cannot be promoted to production presets.
10. Unknown rules and coefficients remain `UNRESOLVED`; no guessed defaults are introduced.

## B2. Target architecture

### Layer 1 — Caleris host adapter

Responsibilities:

- Resolve the selected division, round, entrants and eligibility.
- Read the authoritative 24 attribute values, Team HQ facilities/configuration, car setup and circuit revision.
- Resolve the approved session ruleset and calibration profile version.
- Freeze every input needed for deterministic execution into an immutable race-start snapshot.
- Verify FIA/Admin/operator authority server-side.

It must not copy economy rules into the engine or trust client-provided identity, role, attribute, HQ or result claims.

### Layer 2 — versioned simulation domain

Responsibilities:

- Deterministic segment/lap/sector progression.
- Performance calculation from versioned physics model inputs.
- Tyre, weather, pit, DRS/ERS, battle, incident and race-control state.
- Classification and provisional race facts.
- Checkpoint serialization and deterministic restore.

The engine should continue using injected versioned models. The current `RaceSimulation` seam is retained; missing systems should extend the seam rather than create a parallel kernel.

### Layer 3 — managed orchestration and persistence

Responsibilities:

- Queue/claim a session with a bounded lease.
- Restore the last committed checkpoint.
- Process a bounded number of deterministic steps.
- Atomically commit checkpoint, ordered events, commands and rebuildable projection.
- Release lease/heartbeat and allow safe retry/reclaim.

The managed Cron → Edge Function runtime remains the default. Optional Deno worker tooling must use the same engine contracts and persistence protocol and must never become a required runtime.

### Layer 4 — projections and clients

- Admin/FIA operator tools read authoritative session state and submit authorized commands.
- Live timing and telemetry read committed projections.
- Replay rebuilds from immutable snapshot + ordered event history.
- 2D map remains the reliable fallback; 3D is read-only.
- Viewer-local playback speed/seek cannot change simulation speed or state.

## B3. Immutable input and version bundle

The next versioned session snapshot should carry, at minimum:

- Engine version and snapshot schema version.
- Session kind/format and ruleset ID/version.
- Race/session identity, division, season, round and circuit identity.
- Exact circuit revision, geometry hash/provenance and segment capability flags.
- Seed and deterministic random algorithm/version.
- Entrant identity snapshots and exact 24 driver/car-team attribute values.
- Team HQ facility levels, condition, applied effects and source config revision.
- Car setup values and the exact calibration bounds/profile used to validate them.
- Starting tyre allocation and tyre model ID/version/snapshot.
- Weather mode, initial conditions, deterministic weather seed/input schedule and weather model ID/version/snapshot.
- Pit, incident, race-control, DRS/ERS and battle model IDs/versions/snapshots.
- Attribute schema version and any ruleset-specific constraints.

No mutable live database read may silently alter a running race. Any change creates a new session/race snapshot or a separately authorized event that is explicitly permitted by the ruleset.

## B4. Physics pipeline design

The intended segment calculation is a composition of explicit, unit-labelled stages:

1. **Baseline segment demand:** circuit segment distance and validated track demands, with a baseline lap-time source.
2. **Car/team response:** race pace, engine, aero, low/high-speed cornering, traction and mechanical grip.
3. **Driver response:** race pace, experience/consistency, aggression, defensive strength, overtake skill and mistake risk.
4. **Setup response:** aero, suspension, brake balance and tyre pressures within circuit/team/car constraints.
5. **Tyre response:** compound, age/wear, surface/carcass temperature, load, abrasion and wetness compatibility.
6. **Weather/track response:** water depth, wetness, surface grip, temperature and rubbering-in.
7. **Energy/aero systems:** DRS eligibility/activation and ERS deployment/energy state.
8. **Battle response:** eligible attack/defence context and pass-resolution events.
9. **Reliability/incidents:** deterministic risk checks, component attribution, time loss and retirement outcomes.
10. **Race-control response:** flag-specific pace/field/pit/restart rules.
11. **Deterministic variability:** seeded noise/variance under a versioned distribution.
12. **Committed result:** segment duration/state and immutable events.

Every stage must state its input units, output units, valid range, coefficient version and test oracle. The final segment duration must be finite and positive. Attribute/interaction effects must be bounded; invalid profiles fail closed.

**Important:** this is a pipeline design, not a numeric formula approval. The current linear distance-based baseline and synthetic coefficients are not accepted as final real-world physics.

## B5. Attribute influence design

- Keep the exact 24 stable IDs in `attributes.ts`: 8 Driver + 16 Car/Team.
- Keep the existing distinction between Aggression and Mistake Rate. Aggression belongs to eligible attack/defence decisions; Mistake Rate is a risk input.
- Reliability must reduce the calibrated probability/risk of relevant mechanical/engine/component failures, never increase it.
- Every applicable attribute needs a measurable influence path and an observable test. A non-zero coefficient in a synthetic fixture is not sufficient evidence.
- Calibration channels must be dimensionally explicit (e.g. ms/point, probability/km/point, degradation/point, energy/point). Current string channel names alone do not prove unit compatibility.
- Validate sign, magnitude, monotonicity where appropriate, caps, interactions, edge values and cross-effects.
- Preserve model profile snapshots and version identity in checkpoints. A resumed race cannot silently use a newer profile.
- No production coefficient is selected in Stage 1.

## B6. Session lifecycle and qualifying architecture

Introduce a versioned session-format/ruleset layer above the existing segment kernel. It should describe session kind, phase sequence, advancement/elimination rules, session duration/laps, grid derivation, tyre/energy restrictions, weather configuration, and result mapping.

Logical lifecycle:

`draft → ready → queued → running ↔ suspended → completed → provisional_result → ratified`

A rejected/cancelled/superseded state must be explicit and auditable. The precise persisted enum and transitions are to be mapped against existing Caleris tables before implementation.

Qualifying should be represented as a session workflow that can produce a validated grid input for the Race session. The engine must support the product's qualifying and sprint concepts without assuming that each Q segment is a separate race or that all sessions share the same rules.

Existing `caleris_race_input_sessions` supports `qualification`, `sprint`, and `race`; the official result confirmation path requires confirmed qualification before Sprint/Race. The adapter must preserve that contract.

**UNRESOLVED session decisions:**

- Exact Q1/Q2/Q3 participant elimination and progression rules.
- Whether qualifying sub-sessions are phases within one session or independently persisted sessions.
- Sprint shootout and sprint race progression and grid derivation.
- Pole, fastest lap, sprint points and official grid tie-break rules.
- Session time limits, lap limits and incomplete-session behavior.
- Exact mapping of each engine session to existing `caleris_race_input_sessions` and result-draft records.

Do not implement guessed Q1/Q2/Q3 cutoffs or points.

## B7. Event model

Use an append-only, strictly ordered, versioned event stream. Each event should carry:

- Event schema version and event type.
- Session/race ID and monotonic sequence.
- Simulation timestamp and recorded wall-clock timestamp.
- Actor/source identity where applicable.
- Driver/team/circuit revision references where relevant.
- Deterministic event ID/idempotency identity.
- Typed payload with evidence and model/ruleset references when required.

The event catalogue should explicitly represent session lifecycle, qualifying phase outcomes, grid formation, segment/sector/lap completion, pit entry/exit/tyre change, DRS/ERS state changes, overtaking/pass resolution, incidents/component failures, weather transitions, flags, suspension/restart, penalties, provisional classification, ratification and result supersession.

Existing `RaceEventType` is a good foundation but is not yet the complete catalogue. Do not encode materially different events as opaque text when a stable typed event is required.

## B8. Authoritative race state and persistence

The authoritative state is the committed database session record + last committed checkpoint + append-only event/control history. Timing projections, UI cards and 3D scenes are rebuildable read models.

Logical persistence entities:

- Session metadata and immutable input snapshot.
- Versioned checkpoint history.
- Ordered simulation event history.
- Authorized command/idempotency ledger.
- Append-only race-control evidence/penalty history.
- Rebuildable timing/telemetry projection.
- Official result linkage/version reference.

Keep the existing Testing `race_engine_test_*` tables for test infrastructure. Do not rename/delete them during Stage 2. Before official production persistence, map the logical entities against existing `caleris_race_input_sessions`, race-result drafts, `caleris_race_results` and result-entry structures. Add only the minimum required production schema through reviewed additive migrations. Do not create a duplicate official results table.

### Atomic commit contract

A worker commit must:

1. Validate lease owner and expiry.
2. Validate expected prior tick/version.
3. Validate checkpoint schema/engine/model/ruleset identity.
4. Validate monotonic next tick and event sequence.
5. Commit checkpoint, newly appended events, command idempotency record and projection update atomically.
6. Release/renew lease according to the bounded execution protocol.
7. Return conflict/retry state without duplicating already committed events.

Unique session/sequence and idempotency constraints remain mandatory. A stale worker must not overwrite a newer checkpoint.

## B9. Worker execution and fairness

Target flow:

`Cron → authenticated Edge dispatcher → bounded session claim → restore checkpoint → bounded simulation steps → atomic commit → exit`

- Keep the current managed Supabase architecture as the default.
- Use Postgres leases and expected-tick compare-and-swap.
- Dispatch fairly across eligible sessions; a long-running race must not monopolize the queue.
- Keep a bounded batch per invocation. The current three-session Edge batch is a safe prototype setting until measured.
- The PRD's 10 simultaneous races × supported entrant count is a benchmark target, not a reason to raise batch size without measurement.
- Worker credentials remain in Vault/Edge secrets and never enter browser bundles.
- The browser may submit commands and read projections; it never owns race progression.
- Optional Deno worker is for profiling/fault injection and must obey the same lease/checkpoint/event contracts.

**UNRESOLVED operational thresholds:** max concurrent workers, batch size, per-invocation step budget, CPU/time ceiling, lease/heartbeat interval under measured load, queue age SLO and telemetry write budget. Determine these through benchmarks, not guesses.

## B10. Recovery and determinism

A checkpoint must preserve:

- Engine/checkpoint schema version.
- Immutable race/session snapshot and complete model/ruleset snapshots.
- PRNG algorithm/version and serialized state.
- Tick, simulation clock and session status.
- Every entrant's segment/lap/time/finish/retirement/grid state.
- Tyre state, weather state, energy/DRS state, pit state and active flags.
- Last committed event sequence and any state needed to rebuild projections.

Stage 1 recommends a canonical serialization hash/checksum in addition to structural validation. The current checkpoint contract validates engine/model identity and stores PRNG/state, but the audit did not find an explicit persisted checkpoint content checksum.

On restore, reject incompatible or corrupted snapshots without resetting the race. Preserve the last valid checkpoint for investigation. Lease expiry/reclaim must resume from the last committed tick and must not duplicate events or final result submission.

## B11. Telemetry and replay

### Telemetry

- Keep telemetry as an explicit versioned contract.
- Emit only fields actually calculated or supplied by a validated simulation model.
- Label segment-derived average speed as a derived simulation metric, not measured GPS telemetry.
- Do not fabricate throttle, braking, gear, steering, continuous position, suspension, wheel slip or tyre deformation.
- Benchmark sample frequency, payload size, storage, retention and realtime projection before creating a telemetry table or broadcast stream.
- Persist only fields required for deterministic replay, authorized live timing, adjudication and product value.

### Replay

- Rebuild from immutable race snapshot + committed ordered events + required projections.
- Preserve exact circuit revision, model/ruleset version and event cursor.
- Viewer seek/playback speed remains local and cannot alter simulation state.
- Until validated intra-segment samples exist, describe the movement as segment-level/interpolated.
- Keep 2D as the functional fallback. 3D cannot block or corrupt the race.

## B12. Result integration and Caleris ownership

The engine produces provisional classification and evidence-backed race facts. The host adapter then submits them into the existing Caleris result draft/confirmation path.

- Preserve FIA/Admin authorization and qualification-before-sprint/race confirmation.
- Preserve immutable result history and superseding correction semantics.
- Publish standings/championship/statistics only through existing official Caleris result services.
- Do not directly write wallet balances, rewards, maintenance charges, tax, prizes or ledger transactions from the Race Engine worker.
- Keep Economy Engine as the only financial settlement owner.
- A failed official result transaction must be retryable/idempotent without rerunning or mutating the completed simulation.

## B13. Calibration and validation plan

Calibration evidence must be reproducible, versioned and reviewable.

1. **Input manifest:** record engine/ruleset/circuit/attribute/calibration versions, seed, exact inputs and environment.
2. **Baseline repeatability:** identical input/seed repeated at least three times; compare event/state/result equality.
3. **One-variable sensitivity:** vary one attribute or physical input at a time; measure direction and effect with paired runs.
4. **Interaction tests:** test meaningful pairs (driver/car, tyre/weather, setup/track, DRS/gap, ERS/energy, reliability/component).
5. **Distribution tests:** run 1,000+ seeded scenarios for each approved scenario family; report median, spread, outliers and confidence/uncertainty.
6. **Competitive balance:** define owner-approved acceptance bands before interpreting Monte Carlo output.
7. **Runtime tests:** 10 concurrent sessions with realistic entrant/lap/segment/event volume; fairness, CPU/time, database writes, forced termination, lease reclaim and replay consistency.
8. **Device tests:** Android physical-device UI/3D fallback, frame pacing, memory and repeated mount/unmount.
9. **External evidence:** FGC paired runtime tests only if a clean executable build/device capture becomes available. AOT vocabulary is not calibration data.

Every numeric coefficient without an approved data basis remains `UNRESOLVED`. A model can be structurally valid and still be physically unvalidated.

## B14. Outstanding decisions register

| ID | Decision | Status |
|---|---|---|
| D-01 | Q1/Q2/Q3 elimination/progression and grid rules | UNRESOLVED |
| D-02 | Sprint shootout/sprint session progression and points | UNRESOLVED |
| D-03 | DRS detection, eligibility, activation and closure rules | UNRESOLVED |
| D-04 | ERS energy capacity, deployment, recovery and limits | UNRESOLVED |
| D-05 | Production coefficients/units/caps for all 24 attributes | UNRESOLVED |
| D-06 | Tyre compound calibration, mandatory stops and minimum/maximum stop rules | UNRESOLVED |
| D-07 | Weather uncertainty/transition distribution and seeded evolution | UNRESOLVED |
| D-08 | Incident/component taxonomy, probabilities, severity and retirement thresholds | UNRESOLVED |
| D-09 | Full Safety Car/VSC/FCY/red-flag field, pit and restart procedures | UNRESOLVED |
| D-10 | Track-limit warning/penalty thresholds and evidence rules | UNRESOLVED |
| D-11 | Real circuit source acceptance, fidelity tolerance and reviewer qualification | UNRESOLVED |
| D-12 | Telemetry sampling frequency, retention granularity and broadcast fields | UNRESOLVED |
| D-13 | Exact production concurrency/batch/lease/queue SLOs | UNRESOLVED |
| D-14 | Official result payload mapping and retry semantics | UNRESOLVED |
| D-15 | Physical Android device matrix and 3D performance acceptance thresholds | UNRESOLVED |
| D-16 | Statistical target distributions and competitive balance bands | UNRESOLVED |

No Stage 1 design section fills these decisions with guessed values.

## B15. Stage 2 entry gate

Stage 2 may begin only after:

- Testing Edge deployment drift is corrected and live source parity is verified.
- The HQ effect snapshot and current Testing/Production configuration are read from the authoritative current schema; stale historical phase notes are not used as current configuration.
- The owner-approved session-format decisions needed by the first implementation slice are explicit.
- Physics integration tests are added for tyre grip/temperature and weather grip consumption before numeric tuning.
- Existing Caleris official result and Economy Engine ownership boundaries are preserved.
- A Testing-only implementation branch is created; no production race tables, functions, test data or Vercel DB settings are changed.
- All unresolved numeric formulas remain fail-closed until evidence and approval exist.

---

## Completion record

- [x] Stage 0: audited canonical Race Engine source modules and current API/UI/worker paths.
- [x] Stage 0: reviewed Race Engine PRD, FGC black-box audit, FGC integration readiness, circuit data policy and Phase 2–26 implementation notes.
- [x] Stage 0: inspected relevant repository migrations and both Supabase migration ledgers.
- [x] Stage 0: inspected Testing Edge Function, Cron dispatch, worker authentication, RLS/privileges and live deployment version.
- [x] Stage 0: reviewed Race Engine tests and latest CI run.
- [x] Stage 0: recorded missing/incomplete/unverified behavior, deployment drift, dependency map and P0/P1/P2 risks.
- [x] Stage 1: designed simulation architecture, physics pipeline, attribute influence, session lifecycle, event model, race state, persistence, worker execution, recovery, telemetry, replay and result integration.
- [x] Stage 1: registered unresolved formulas and product/ruleset decisions without inventing values.
- [x] No source code, SQL migration, Supabase data, Edge deployment, Vercel setting or official race state was changed in Stage 0–1.

**Stage 0–1 conclusion:** complete as an audit and architecture/calibration design deliverable. The engine remains a Testing prototype and is not approved for official race activation.


## A16. Live revalidation addendum — 22 December 2026

This addendum rechecks the Stage 0 findings against the current `main` tree after the original audit. Current `main` is `26c4dfb24d88d5c232efc9a9fb4227d41507be9d`. The only commit after the audited application baseline `2a9fb99c1497322b4060e7830ee5541ab731af62` adds this audit report and its `point.md` checkpoint; the application source tree is unchanged.

### Revalidated Testing runtime and data

- The Testing `race-engine-test-service` remains ACTIVE at deployed version 23. Production has no deployment of this test-only Edge Function.
- Exact deployed-to-repository content comparison confirms four mismatched deployed files: `index.ts`, `race-engine/circuit-geometry.ts`, `race-engine/hq.ts`, and `race-engine/test-profiles.ts`. The other 15 files present in the deployed function match the current repository copies exactly.
- Testing counts remain: 7 sessions, 85 checkpoints, 4,709 events, 80 commands, 1 control event, 0 penalties, 4 projections, 10 circuits and 0 circuit revisions.
- Session status remains 6 completed and 1 running. The running session is at tick 7/45, has no `last_error`, and its latest/only control event is `race_suspended` with `red_flag`. It must remain suspended until an authorized restart; do not clear or reset this test record as part of Stage 0–1.
- Testing Cron `race-engine-test-background` is active with a 30-second schedule.
- All seven `race_engine_test_*` tables have RLS enabled. Direct SELECT is denied to `anon` and `authenticated`; `service_role` has SELECT. This confirms the test-table direct-read boundary, not a complete penetration test.

### Newly explicit Testing/Production circuit schema drift

Both databases contain the earlier geometry-draft/provenance fields: `geometry_draft`, `source_provenance`, and `geometry_status`. However, Testing additionally has `circuit_geometry`, `geometry_revision`, and `circuit_kind` on `caleris_circuits` and exposes them through `caleris_circuit_pool`. Production does not have these three columns on the base table or view. The repository migration `20261120170000_race_engine_test_circuit_maker_revisions.sql` introduces these columns, the `caleris_circuit_revisions` table, and test-session circuit revision references; it is present in Testing's ledger and absent from Production's ledger. The previous audit correctly identified the revision-history migration as Testing-only, but did not spell out this base-table/view column gap.

**Impact:** the immutable circuit revision/geometry bundle designed in Stage 1 cannot be sourced from the current Production Circuit Pool schema as-is. Do not apply the Testing-only migration to Production. Before Stage 4 official integration, design and review a separate additive production migration that exposes only the required approved circuit snapshot fields and does not create Testing tables or revision-history behavior unintentionally.

### Supabase security-advisor clarification

The current Supabase issue reports show 21 `Security Definer View` lint findings in each environment, including `public.caleris_circuit_pool`. The view is owned by `postgres`, has no `security_invoker` reloption, and grants SELECT to `authenticated` but not `anon`. This is a platform security-advisor finding affecting existing public-schema views, not a finding on the `race_engine_test_*` tables themselves. No unauthenticated exposure was established by the checks in this audit; nevertheless, the view's definer semantics and underlying data visibility require a focused security review before the view is expanded or used as a privileged official race-data boundary. This review is a P1 integration gate, not permission to alter unrelated views during Stage 0–1.

### Updated Stage 0–1 conclusion

- The four-file deployed Testing Edge drift remains confirmed and unchanged.
- Production circuit geometry/revision schema parity is an explicit Stage 4 integration blocker; no production migration is authorized by this audit.
- Existing Security Definer View lint findings are recorded as a separate P1 review item; they do not establish an exploit in the Race Engine test-table boundary.
- No application source, migration, database data, Edge deployment, Vercel setting, or official race state was changed during this revalidation.

## B16. Stage 1 integration-design clarification

The host adapter must not assume that the current Production Circuit Pool exposes the full immutable geometry/revision bundle. It must validate the available schema and fail closed if the approved circuit geometry, provenance, revision identity or capability flags are unavailable. The production schema extension belongs to a separately reviewed, additive Stage 4 integration migration. Testing-only revision history and test-session references must remain Testing-only. The `caleris_circuit_pool` Security Definer View finding must be reviewed independently before any new privileged geometry fields are exposed through that view.
