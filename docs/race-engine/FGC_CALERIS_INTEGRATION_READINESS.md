# FGC Simulation V2 → CALERIS Race Engine Integration Readiness

**Audit date:** 29 November 2026  
**Repository:** `Morepp461/Kunam`  
**Branch:** `research/fgc-engine-integration-20261129`  
**Scope:** Map verified FGC observations/static identifiers to the existing Caleris Race Engine implementation. This is an independent implementation plan, not a port of FGC code.

## 1. Executive finding

CALERIS already has a substantial deterministic, segment-stepped race-engine prototype. The repository contains the same broad domain areas surfaced by the FGC Simulation V2 recording and AOT identifier inventory: seeded randomness, performance/attribute models, tyres, weather, pit strategy, incidents, race control, timing projections, checkpoints, replay, and circuit geometry.

The important distinction is calibration and operational readiness:

- The Caleris engine's module structure is suitable for implementing comparable race-simulation capabilities.
- The current Admin Race Engine Lab profiles are explicitly synthetic Testing fixtures. Their coefficients, tyre rates, weather inputs, pit losses, and incident rates are not FGC measurements and are not production calibration.
- The persistent worker and database lifecycle currently target `race_engine_test_sessions` and related test tables. This is not yet evidence of an official production race execution path.
- The FGC package is inspectable as an archive and compiled Flutter AOT metadata, but its private formulas/control flow are not available from these artifacts.
- Controlled FGC runtime experiments remain outstanding. No coefficient should be copied, inferred, or tuned from the single screen recording or AOT strings.

**Readiness decision:** proceed with a Caleris-native implementation using the existing engine core; do not activate it for official races or replace synthetic coefficients until paired FGC observations and Caleris validation gates are complete.

## 2. Repository evidence inspected

Main-branch source inspected for this mapping:

- `docs/race-engine/PRD.md`
- `src/lib/race-engine/{attributes,calibration,contracts,simulation,random,tyres,weather,pit-strategy,incidents,race-control,telemetry,replay}.ts`
- Canonical Edge mirror: `supabase/functions/race-engine-test-service/race-engine/`
- Test endpoint: `supabase/functions/race-engine-test-service/index.ts`
- Persistent worker: `workers/race-engine-worker/main.ts`
- Worker and test-session migrations beginning `20261120083016_race_engine_test_service.sql`, plus speed, dispatch, capacity, control-audit, queue/projection and Circuit Maker revisions.
- `docs/race-engine/PHASE_18_IMPLEMENTATION.md` through `PHASE_26_*` implementation notes.

The repository has a source-parity CI gate for the browser-facing engine, Edge Function mirror and Deno worker. Do not edit only one copy; follow `npm run sync:race-engine-edge` and the parity checks when engine source changes.

## 3. FGC-to-Caleris capability map

| FGC evidence / domain | Existing Caleris implementation | Readiness | Remaining work |
|---|---|---|---|
| Simulation/session lifecycle identifiers | `simulation.ts`: deterministic segment ticks, lap/sector/segment events, classification and completion | Core present | Verify qualifying/sprint session semantics and official lifecycle integration |
| Seed/custom seed vocabulary | `random.ts`: serializable xorshift32 PRNG; seed frozen in race-start snapshot and checkpoint | Core present | Compare repeated FGC runs with identical seed; document FGC seed semantics only if observable |
| Driver and team attributes | `attributes.ts`: exact 8 driver + 16 car/team stable IDs; 50–100 validation | Present | Keep IDs; calibrate effects from controlled samples, not labels |
| Performance/physics | `calibration.ts`: injected, versioned coefficient profiles and segment context | Architecture present | Replace synthetic profile only after measured sensitivity data; validate signs, magnitudes and interactions |
| Track geometry / circuit setup | `circuit-geometry.ts`, Circuit Maker, immutable circuit revisions | Core present | Map FGC track settings to Caleris segment demands only where definitions/units are known |
| Tyre compounds and wear | `tyres.ts`: Soft/Medium/Hard/Intermediate/Full Wet, wear/grip/temperature state | Core present | Capture compound allocations and controlled degradation samples; confirm FGC compound labels/semantics |
| Weather and transitions | `weather.ts`: per-lap/segment weather inputs and evolving state | Core present | Capture fixed/dynamic transitions; do not infer weather rates from AOT names |
| Pit decisions | `pit-strategy.ts`: calibrated candidate costs, pit windows, wear triggers and stop limits | Core present | Measure pit-lane loss, strategy choices, stop limits and undercut behavior |
| Incidents and race control | `incidents.ts`, `race-control.ts`: calibrated incident profiles and flags including yellow, FCY, VSC, SC and red | Core present | Compare event taxonomy, durations, neutralization effects and retirement outcomes |
| Overtake / attack / defence | Performance/battle channels in `calibration.ts` and simulation battle context | Partial / verify | Controlled head-to-head tests; separate aggression, defensive strength and overtake skill |
| DRS / ERS | Attribute influence channels and segment availability fields | Partial / verify | Confirm activation conditions, usage limits and lap-time effects against observations |
| Qualifying Q1/Q2/Q3, sprint shootout and sprint | FGC UI/AOT evidence confirms these formats exist | Not established in current race snapshot contract | Add explicit session-format model only after rules and progression are specified |
| Live timing / event log | Timing projection, persisted ordered events and race UI | Core present | Compare event ordering and timing semantics using complete FGC logs |
| Replay | Segment-level replay reconstructed from persisted events | Core present | FGC comparison is optional; do not fabricate continuous telemetry |
| Circuit map / custom map modes | Caleris Circuit Maker and versioned geometry | Separate implementation | No FGC map-generation logic is copied; define Caleris map presets independently |

“Core present” means the Caleris module supports that domain. It does not mean its numeric behavior matches FGC.

## 4. Confirmed technical constraints in current Caleris code

1. **Attribute contract:** exactly 24 attributes (8 driver, 16 car/team), with stable IDs and a 50–100 range. This already matches the attribute family in the supplied FGC recording/binary vocabulary.
2. **Entrant capacity:** the current race-start snapshot validates a maximum of 25 entrants per division.
3. **Determinism:** the engine uses a serializable xorshift32 random state. Checkpoints persist PRNG state, engine version, immutable input snapshot, model IDs/versions/snapshots, tick, entrants and events.
4. **Segment progression:** the simulation kernel advances one circuit segment per tick. Lap/sector completion and classification derive from that authoritative progression.
5. **Model injection:** performance, tyre, weather, pit, incident and race-control models are versioned and injected. This is the correct seam for measured calibration profiles.
6. **Synthetic profile warning:** `test-profiles.ts` explicitly describes its sensitivity map and all profile values as synthetic Testing fixtures, not production physics calibration. Values such as tyre wear, 22-second pit loss, incident rates and attribute coefficients must not be represented as FGC-derived.
7. **Testing-only operations:** the Edge Function and persistent worker currently claim/commit `race_engine_test_sessions` through test-specific RPCs/tables. Official race activation and production settlement remain separate release gates.
8. **Presentation truthfulness:** current replay is segment-level; the 3D viewer has a 10-car visual cap and is read-only. The simulation contract's 25-driver capacity must not be confused with the current 3D viewer's rendering cap.

## 5. Controlled FGC experiment plan

The newly supplied `2.zip` passes outer ZIP and all four nested APK ZIP CRC checks. It contains FGC 2.6.2, package `com.luxxel.f1_league`, version code 197. The arm64 Flutter AOT binary contains identifiers for lifecycle, seed/variance, physics/incidents, weather, pit/tyres, race control and session formats.

These are static metadata only. The following tests require FGC to be launched on an Android device and must preserve the same app build and all non-target inputs.

### Stage A — baseline and repeatability

- Record full driver/team attribute values, circuit properties, race/session configuration, seed/map mode, weather, grid and tyre allocation.
- Run the exact same configuration and seed at least three times.
- Compare complete lap timing, event log, pit decisions, retirements and final classification.
- Repeat with at least three different seeds while all other inputs remain fixed.
- Do not call FGC deterministic unless identical inputs and seed reproduce the same relevant outputs.

### Stage B — one-variable sensitivity

For every test, keep all other inputs fixed and record the actual changed value:

- Each of the 8 driver attributes independently at low/middle/high values.
- Each of the 16 car/team attributes independently at low/middle/high values.
- Track: lap count, grip, straight/corner mix, DRS zones, temperature, tyre wear and pit loss.
- Tyres: starting compound, allocation, degradation and pit timing.
- Weather: fixed dry, fixed wet and dynamic transition.
- Race control: safety-car probability and observed SC/VSC/FCY/yellow/red behavior where safely configurable.
- Session formats: qualifying, sprint shootout, sprint race and full race.

### Stage C — sample quality

- Preserve raw screenshots/video/export and the exact input sheet for every run.
- Keep token/usage counters separate from race outcomes.
- Use paired comparisons and distributions; never derive an effect size from a single race.
- Flag ambiguous or unreadable values as missing; do not fill them with guesses.
- Capture the complete result table. The current supplied recording does not show a verifiable full final classification.

## 6. Caleris implementation sequence

### Gate 0 — complete
- Verify the supplied archive and APK split integrity.
- Inventory observable FGC Simulation V2 UI and AOT identifier vocabulary.
- Document evidence boundaries and update the project audit.

### Gate 1 — in progress
- Map FGC domains to existing Caleris modules (this document).
- Audit session-format gaps, DRS/ERS semantics and battle behavior.
- Keep synthetic profiles isolated from production and label all test outputs.
- Maintain source/Edge/worker parity and deterministic regression coverage.

### Gate 2 — requires FGC device captures
- Run Stages A–C and store raw evidence with input manifests.
- Build an evidence-backed calibration dataset with source run IDs and confidence/quality notes.
- Estimate coefficient ranges and interaction terms from repeated paired samples.
- Reject any coefficient whose effect direction is inconsistent or whose uncertainty is too high.

### Gate 3 — Caleris validation
- Create a new versioned calibration profile; never overwrite old profile snapshots.
- Run deterministic replay tests, attribute sensitivity tests, 1,000+ seeded Monte Carlo scenarios, tyre/weather/pit/incident regression, 25-entrant tests and performance benchmarks.
- Establish owner-approved target distributions before setting statistical pass/fail thresholds.
- Validate multiple concurrent sessions, worker recovery, event idempotency, result governance and security.
- Verify Testing schema/migration parity before any production migration. Do not apply the existing Testing-only Race Engine migrations to Production.

### Gate 4 — official race integration
- Replace test-session-only lifecycle with the PRD-approved official schedule/queue/worker path.
- Freeze roster, 24 attributes, Team HQ effects, car setup, circuit revision, ruleset, calibration profile, seed and engine version into immutable race-start snapshots.
- Keep simulation worker separate from Economy Engine settlement. Emit validated result/maintenance facts; let existing Caleris settlement services handle wallets and rewards.
- Complete Admin/FIA authorization, recovery, duplicate-settlement and concurrent-race QA before enabling official sessions.

## 7. Explicit blockers (not to be bypassed)

- No controlled FGC runtime output has been captured yet. The current execution environment can inspect APK files but cannot launch the Android application through a device/emulator session.
- FGC's proprietary formulas are not available from the APK archive/AOT strings. No source extraction, private API assumption or formula reverse-engineering claim is made.
- Synthetic Caleris model coefficients are not production-ready and must not be promoted merely because the simulation runs.
- Current test worker/table lifecycle is not the official production race lifecycle.
- Real-world circuit fidelity, 3D device performance and the 10-car renderer limit have separate PRD acceptance gates.

## 8. Change and QA policy

- No application code, dependency, SQL migration, Testing/Production database data, environment variable or deployment setting is changed by this integration-readiness document.
- Any subsequent code work must start from a fresh branch, inspect the exact affected modules/dependencies, update canonical `src/lib/race-engine` and synchronize the Edge mirror, run type-check/build/unit/worker parity/schema tests, and update the phase notes and `point.md`.
- Database work must be additive and validated in Supabase Testing first. Never apply the Race Engine Testing migrations to Production.
- No production deployment until CI/QA and the PRD release gates pass.

## Mentality modifier RPC contract (5 Desember 2026)

The Career Management branch now exposes a stable server-to-server read contract for the overall Mentality modifier:

- RPC: `public.caleris_get_driver_mentality_modifier(p_member_id uuid)`
- Service access: `service_role` only for cross-member reads. An authenticated user may read only their own driver state.
- Response fields: `available`, `overall_score`, `modifier_pct`, `evaluation_version`.
- The RPC never returns the eight category scores. Only the weighted overall score and its linear modifier are exposed.
- Modifier range remains -3% to +3%, with score 50 producing 0%.
- The race worker should read this once when building an official race-start snapshot, then apply the returned modifier to the approved driver-performance calculation. Do not call the RPC per lap or expose the service-role credential to clients.
- The event/context engine and RPC are applied and verified in Supabase Testing. They are not yet promoted to Production.
- This repository now provides the stable RPC contract; the separate production Race Engine worker still needs to consume it. No Testing-only Race Engine schema, simulation profile, or synthetic race result is promoted by this change.
