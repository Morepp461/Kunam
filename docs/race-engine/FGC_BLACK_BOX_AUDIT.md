# Formula Game Companion (FGC) — Black-Box Audit Notes

**Audit started:** 29 November 2026  
**Target:** Formula Game Companion Android 2.6.2 (package `com.luxxel.f1_league`)  
**Repository:** `Morepp461/Kunam`  
**Status:** In progress — observational black-box pass completed; controlled parameter experiments blocked by APK integrity issue.

## 1. Objective and boundaries

Investigate the observable race-simulation behavior of FGC Simulation V2 so Caleris can build an independently implemented engine with comparable capabilities. Caleris' 8 Driver Attributes and 16 Car/Team Attributes are already aligned to the FGC attribute model; do not treat FGC as a source that needs remapping to a different attribute schema.

This is a black-box study. Record only observable UI behavior, input/output relationships, app metadata, and public/legitimately accessible interface behavior. Do not claim access to FGC source code, private APIs, or proprietary formulas. Do not copy proprietary implementation code. Any Caleris implementation must be independently designed and calibrated.

## 2. Governing Caleris requirements

Read together with:
- `docs/race-engine/PRD.md`
- `point.md`
- Historical feature inventory: `FGC_FEATURE_MAP.md` (Library source; records earlier screen-recording observations, not engine internals).

PRD constraints relevant to this audit:
- Exactly 8 Driver Attributes + 16 Car/Team Attributes in the current 24-attribute baseline.
- Driver and car/team attributes are distinct; all applicable attributes must have measurable effects, with calibrated coefficients rather than guessed weights.
- Hybrid lap/sector/segment simulation, actual lap progression, weather, tyres, strategy, DRS/ERS, incidents, race control, classification and replay.
- Determinism requires storing seed, engine version, ruleset/configuration, circuit revision and immutable race input snapshots.
- Manual Admin start is permitted as an authorized operational override, including broadcast coordination; scheduled start remains automatic. A manual start must be readiness-checked, idempotent, and audited.
- Testing fixtures and experimental data belong in Supabase Testing only. No production race data or schema changes are part of this audit.
- Do not add a worker/runtime dependency merely to perform black-box research.

## 3. Evidence inventory

### 3.1 User-provided screen recording

- File: `617025.mp4`
- Container: MP4, H.264 video + AAC audio
- Duration: 332.824 seconds (about 5m 33s)
- Resolution: 720 × 1624
- Frame rate: 60000/1001 (~59.94 fps)
- Evidence extracted into 22 review frames under `/mnt/data/fgc_frames/` for this session. These extracted frames are analysis artifacts, not repository assets.
- The recording shows Team Properties, Track Properties, Simulation V2 Setup, Simulation V2 Live, a qualifying session, a 67-lap race, live leaderboard changes, an incident, and the finished simulation/result view.

### 3.2 User-provided XAPK

- File: `Formula+Game+Companion_2.6.2_APKPure.xapk`
- XAPK manifest reports:
  - App: Formula Game Companion
  - Package: `com.luxxel.f1_league`
  - Version name: `2.6.2`
  - Version code: `197`
  - min SDK: 29; target SDK: 37
  - Split APKs: base, arm64-v8a, English, xxhdpi
  - Permissions include Internet, network state, calendar read/write, wake lock, foreground service, advertising ID and Google Play Billing.
- The base APK fails CRC-32 verification against the XAPK central-directory checksum. Its own ZIP integrity check also reports a CRC failure in `classes3.dex`. It was not treated as a trustworthy installable binary.
- The `config.arm64_v8a.apk`, `config.en.apk`, and `config.xxhdpi.apk` split files pass CRC-32 verification.
- The arm64 split contains `lib/arm64-v8a/libapp.so` and `libflutter.so`. The extracted `libapp.so` SHA-256 is `7c9e78d20992b2bb2b3c6f836c777e300dab5d88ed5c4de045accf54cff1291d`.
- Flutter/Dart AOT strings were inspected as metadata/identifier evidence only. This is not source code and does not reveal the simulation formulas.

## 4. Direct observations from the recording

### 4.1 Team properties

- Team Properties exposes editable performance sliders.
- Visible labels include Race Pace, Qualifying Pace, Engine Power, Aero Power and Low Speed Corners; the recording scrolls through the property list.
- Values are displayed on a 0–100 scale in the visible controls.
- This confirms the user-facing team/car attribute editor is consistent with Caleris' existing attribute family. It does not establish the exact simulation coefficient for each attribute.

### 4.2 Track properties

The recording visibly configures:
- Laps: 67
- Predicted Stops: 2
- Lap Record Time: displayed as 01:12.000
- Average Pit Time Loss: displayed as 00:20.000 (20 seconds)
- Average Track Temperature: 25°C
- DRS Zones: 2
- Straights: 40%
- Low-Speed Corners: 30%
- High-Speed Corners: 30%
- Grip Level: 70
- Safety Car Probability: 100%

These are observed UI settings in the supplied recording, not independently verified units or engine formulas. The earlier draft's 22-second pit loss, 34°C temperature, tyre-wear values 50/96, and rain-probability label were not supported by the inspected frames and have been removed/corrected.

### 4.3 Simulation V2 setup

Visible setup includes:
- Weather Mode set to Fixed in the recording.
- Qualifying sessions Q1, Q2 and Q3.
- Sprint Shootout Q1/Q2/Q3 and Sprint Race options are present in the setup list.
- Session weather/condition choices are displayed for individual sessions.
- Simulation map type offers Automatic, Template and Custom Seed (Custom Seed label/help identifier also appears in the arm64 Flutter binary strings).

### 4.4 Live simulation

The recording shows:
- A qualifying session followed by a race session.
- Singapore circuit selected.
- Live circuit map with colored driver markers.
- Timing/leaderboard with positions, driver names, lap-time/gap-style values and status indicators.
- Race distance progression visibly includes 0/67, 10/67, 19/67, 30/67, 52/67, 59/67 and 67/67 across sampled frames.
- Session status indicators include GREEN and SAFETY CAR.
- At least one driver status is shown as Accident.
- Session log area is visible, but the supplied sampled frames do not provide a complete readable event log.
- A Simulation Finished state and a Driver Table/results view are shown at the end.

The sampled recording is one observed run. It does not establish whether the result is deterministic, how much each attribute changes lap time, or the probability distribution of incidents.

## 5. Binary identifier observations (not formula evidence)

The valid arm64 split's Flutter AOT string table contains names/labels associated with Simulation V2, including:
- `simV2RaceSession`, `simV2QualifyingQ3`, `simV2SprintShootoutQ1`
- `simV2MapTypeCustomSeed`, `simV2CustomSeedHint`
- `simV2WeatherMode`, `simV2WeatherDynamic`, `simV2LogWeatherChangeFrom`, `simV2LogWeatherChangeTo`, `simV2LogWeatherWetness`
- `simV2LogManualPitStopPrefix`, `simV2LogTyreChange`, `simV2LogSafetyCarDeployed`
- `simV2LogDriverErrorPrefix`, `simV2LogCrashPrefix`, `simV2LogMechanicalFailurePrefix`
- `_deploySafetyCar`, `_selectTyresForPitStop`, `_rollNextWeather`
- State-like names such as `tyreWear`, `m_overtakeActive`, `m_overtakeAvailable`, `m_numPitStops`, `m_pitStopShouldServePen`, `virtualSafetyCar`, and `WeatherStateV2`.

These strings support the existence of corresponding UI/domain concepts and code paths. They do not prove the precise runtime behavior, event frequency, formula, ordering, or coefficients.

## 6. First-pass black-box findings

| Question | Current evidence | Status |
|---|---|---|
| Does Simulation V2 expose driver/team attributes? | Team Properties and existing attribute names are visible | Confirmed at UI level |
| Does circuit configuration affect race setup? | Track Properties exposes lap count, wear, grip, weather and DRS parameters | Confirmed at UI level; causal effect untested |
| Does the app run qualifying and race sessions? | Both are shown in the recording | Confirmed |
| Does the live race progress lap-by-lap? | Multiple lap counters and changing leaderboard snapshots | Confirmed |
| Are weather, tyre and pit concepts present? | UI and AOT identifiers | Confirmed as exposed concepts; formulas unverified |
| Are Safety Car and incident states present? | SAFETY CAR and Accident visible; binary identifiers also present | Confirmed as observable states |
| Is Custom Seed available? | Setup option and binary UI identifier | Confirmed as UI option; repeatability untested |
| Is the simulation deterministic? | No same-input/same-seed repeated runs available | Unknown |
| What is each attribute's effect size? | No controlled paired runs | Unknown |
| What is the incident/overtake/pit probability model? | No controlled sample set | Unknown |

## 7. Controlled experiment protocol

When a clean, installable copy is available, execute and record these tests. Keep all inputs identical except the one named variable.

1. **Repeatability baseline:** run identical input/configuration/seed at least 3 times; compare complete classification, lap times, events and session log.
2. **Seed sensitivity:** same inputs with multiple distinct seeds; compare distribution and event variation.
3. **Driver attribute sensitivity:** vary one driver attribute at a time across low/mid/high values; preserve all other drivers, teams, track, weather, tyres and seed.
4. **Team attribute sensitivity:** vary one car/team attribute at a time; same controls as above.
5. **Track sensitivity:** vary one track property at a time (wear, grip, straights, corner mix, temperature, DRS zones, pit loss).
6. **Weather sensitivity:** compare fixed dry, fixed wet and dynamic weather with matched inputs; record transition timing and wetness.
7. **Tyre/pit sensitivity:** compare compounds and starting allocations; inspect degradation, pit timing, stop count and pace.
8. **Race control/incident sensitivity:** test safety-car, VSC, yellow, red, collision, crash, driver error and mechanical-failure observations where the app allows safe configuration.
9. **Session mode:** compare qualifying, sprint shootout, sprint race and full race independently.
10. **Grid scaling:** test several participant counts, including the intended Caleris maximum of 25 drivers, and record failures/limits/performance.

For every run capture: app version, device/build details, all driver/team attributes, track properties, session settings, seed, starting grid, tyre allocation, weather, full lap timing table, event/session log, final classification, and any token/usage counter change. Preserve raw exports/screenshots before analysis. Never infer a coefficient from one uncontrolled run.

## 8. Current blockers and next actions

- **Blocker:** the supplied XAPK's base APK fails CRC-32 validation. The app has not been installed or executed in this environment; no live interaction test was performed here.
- **Available evidence:** supplied screen recording plus valid arm64/English/xxhdpi split APKs and readable AOT identifier strings.
- **Next required input for controlled tests:** a clean XAPK/APK export whose base APK passes integrity verification, or user-run paired simulation recordings/data with controlled inputs and seed.
- Continue with observational analysis of the supplied recording and binary metadata; do not mark controlled formula calibration as complete.
- No Caleris application code, dependency, Supabase schema/data, migration, Vercel setting, or production race state is changed by this audit.

## 9. Audit change log

- 2026-11-29: Created this audit record before beginning black-box analysis, based on the user's supplied MP4/XAPK and current Caleris Race Engine PRD.
- 2026-11-29: Extracted video metadata and reviewed 22 sampled frames; recorded Team Properties, Track Properties, Simulation V2 Setup/Live, race progress, safety-car/incident state and finish view. Corrected visual transcription against full-resolution frames: average pit loss is 20 seconds, Safety Car Probability is 100%, and the visible track temperature is 25°C; unsupported earlier transcriptions were removed.
- 2026-11-29: Inspected XAPK manifest and split integrity. Base APK CRC failed; three configuration splits passed. Extracted arm64 Flutter AOT string identifiers as non-formula evidence.


## 10. Additional frame-by-frame observations (full-resolution review)

- Team Properties frame shows the team named "Audi" and visible values: Race Pace 78, Qualifying Pace 80, Engine Power 84, Aero Power 79, Low-Speed Corners 80, High-Speed Corners 83. These are one team's input values, not a sensitivity experiment.
- Track Properties frames show 67 laps, 2 predicted stops, lap record 01:12.000, average pit loss 00:20.000, average track temperature 25°C, 2 DRS zones, track composition 40% straights / 30% low-speed corners / 30% high-speed corners, grip level 70, and Safety Car Probability 100%.
- The prior rough transcription that described a 22-second pit loss, 34°C, tyre-wear values 50/96 and rain probability 100% was incorrect. Full-resolution frames instead show 20 seconds, 25°C, and Safety Car Probability 100%. No tyre-wear factor value is confirmed by the reviewed frames.
- The live race screen shows Singapore, race distance 67 laps, and sampled progress at lap 0, 10, 19, 30, 52, 59 and 67. The lap 19 sample shows SAFETY CAR; subsequent samples show GREEN. A late sample shows Kimi Antonelli with Accident / DNF - Accident.
- Sampled live speed values include 5.0x, 10.0x, 50.0x, 100.0x and 200.0x, with quick-preset buttons visible. Treat these as observed FGC playback/simulation controls; they do not change Caleris' PRD decision for 1x/5x/10x/15x.
- The run ends with "SIMULATION FINISHED", a Session Log action and "SAVE & FINISH"; a Driver Table view follows. The recording does not expose enough of the table's column headers to reconstruct the complete result schema.
- The run uses Fixed weather and shows 0% wetness in sampled Q1 and race views. A Safety Car occurs in the same run where the circuit Safety Car Probability was configured to 100%; this is consistent with the setting but does not establish the probability formula or prove causation.


## 11. Observed race-order snapshots (single run only)

The following positions are legible in the supplied recording:
- Race start (lap 0/67): Charles Leclerc P1, Lewis Hamilton P2 (+0.133), Lando Norris P3 (+0.267), George Russell P4 (+0.400).
- Lap 10/67: Kimi Antonelli P1, Lewis Hamilton P2 (+0.277), Charles Leclerc P3 (+0.546), Lando Norris P4 (+0.815).
- Lap 19/67: Lando Norris P1, Lewis Hamilton P2 (+1.076), Charles Leclerc P3 (+2.821), George Russell P4 (+4.004); status SAFETY CAR.
- Lap 52/67: Lando Norris P1, Max Verstappen P2 (+4.282), Oscar Piastri P3 (+5.966); status GREEN.
- Lap 59/67: the visible leaderboard is scrolled to lower positions and shows Kimi Antonelli as Accident / DNF - Accident. It does not show the complete top order.
- Lap 67/67: simulation finished; the visible table portion is positions 15–19, so the winner and complete final order cannot be verified from these sampled frames.

Order changes across these snapshots prove that the visible order evolves during the run. They do not identify which specific overtake events occurred, nor whether changes came from pit stops, penalties, incidents, or track position. No final winner is recorded from this evidence.

## 12. AOT event vocabulary inventory

The arm64 Flutter AOT string table exposes the following named Simulation V2 log/state categories:
- Session lifecycle: simulation init, session started/finished, duration, laps, best lap, flying lap complete.
- Overtaking: overtake attempt, overtake complete.
- Pit/tyres: enter pits, exit pits, manual pit stop, tyre change, tyre wear, number of pit stops, zero/one/two stops, undercut, Safety Car cheap stop.
- Incidents: collision, crash, driver error, gravel run, mechanical failure.
- Race control: green flag, yellow flag by sector 1/2/3, FCY, VSC, Safety Car, red flag.
- Weather: initialization, air, wetness, temperature suffix, weather change from/to, weather timeline.
- Session formats: qualifying Q1/Q2/Q3, sprint shootout Q1/Q2/Q3, sprint race, full race.
- Tyres: Soft, Medium, Hard, Intermediate, Wet.
- Circuit map modes: Automatic, Template, Custom Seed.

This is an inventory of identifiers/labels only. It does not establish the internal state machine, event probabilities, formulas, or whether every identifier is active in this particular app build.

## 13. Black-box test execution log

| Test ID | Test performed | Result | Limitation |
|---|---|---|---|
| OBS-01 | Inspect team attribute UI and visible values | PASS | One team/input snapshot only |
| OBS-02 | Inspect circuit setup and read exact values | PASS | UI values only; no causal comparison |
| OBS-03 | Inspect setup sessions, weather mode and map mode | PASS | No setting changed in a live app |
| OBS-04 | Observe race progression and leaderboard snapshots | PASS | One recorded run; sampled frames only |
| OBS-05 | Observe Safety Car and Accident/DNF state | PASS | Event causality/frequency unknown |
| BIN-01 | Read XAPK manifest and split metadata | PASS | Metadata only |
| BIN-02 | Verify XAPK split checksums | PARTIAL | Base APK fails CRC; arm64/en/xxhdpi pass |
| BIN-03 | Inspect arm64 Flutter AOT identifiers | PASS | Identifiers are not source/formulas |
| CTRL-01 | Install and execute supplied app for new controlled runs | BLOCKED | No Android emulator/ADB available in this environment and base APK integrity failure |
| CTRL-02 | Same seed, same inputs, repeated run | NOT RUN | Requires working app and controlled run capture |
| CTRL-03 | Single-attribute and circuit sensitivity | NOT RUN | Requires paired controlled runs |
| CTRL-04 | Seed distribution / Monte Carlo sample | NOT RUN | Requires working app and repeatable run capture |

No numerical attribute coefficients or incident probabilities are inferred from OBS-01 through OBS-05.


## 14. Attribute label cross-check from the arm64 AOT string table

All 24 baseline display labels were found in the valid arm64 Flutter AOT string table with the `(0-100)` range text. This is stronger evidence that the binary contains the same 8+16 attribute vocabulary already used by Caleris, although it still does not prove each attribute's internal weighting or actual effect:

**Driver (8):** Race Pace, Qualifying Pace, Experience, Aggression, Defensive Strength, Overtake Skill, Mistake Rate, Tyre Management.

**Car/Team (16):** Race Pace, Qualifying Pace, Engine Power, Aero Power, Low-Speed Corners, High-Speed Corners, Traction, Mechanical Grip, Team Tyre Management, Strategy Quality, Team Morale, Reliability, Car Tyre Wear, Pit Stop Efficiency, DRS Efficiency, ERS Efficiency.

The string-table check is a label/schema vocabulary check, not an executable input-output sensitivity test. The user-facing Team Properties screen independently shows a subset of the team labels and values.


## 15. Re-audit using the user's re-packaged APK extraction (29 November 2026)

### 15.1 Archive and split integrity

- New user upload: `2.zip`, containing the extracted XAPK directory and its four original split APK files.
- Outer ZIP verification: PASS; 1,471 entries; `ZipFile.testzip()` returned no corrupt member.
- XAPK manifest: package `com.luxxel.f1_league`, Formula Game Companion 2.6.2, version code 197, min SDK 29, target SDK 37.
- Nested split APKs independently opened and passed ZIP CRC verification:
  - `com.luxxel.f1_league.apk` (base), 72,643,179 bytes.
  - `config.arm64_v8a.apk`, 28,111,391 bytes.
  - `config.en.apk`, 94,418 bytes.
  - `config.xxhdpi.apk`, 70,905 bytes.
- The base APK includes seven DEX files and Android resources. The arm64 split contains `libapp.so` (16,122,760 bytes), `libflutter.so` (11,763,360 bytes), and supporting native libraries.
- `libapp.so` SHA-256: `7c9e78d20992b2bb2b3c6f836c777e300dab5d88ed5c4de045accf54cff1291d`.
- This re-upload resolves the earlier archive/base-APK integrity blocker: the supplied nested APKs now pass ZIP CRC checks. This verifies archive integrity, not app runtime correctness or the authenticity of the publisher's build.

### 15.2 Simulation V2 AOT identifier findings

The arm64 Flutter/Dart AOT binary contains identifiers consistent with a dedicated simulation lifecycle and domain pipeline. Observed identifiers include:

- Session lifecycle: `_startSimulation`, `_startRaceSession`, `_completeLap`, `_finishRaceSession`, `_buildSimulationLog`, `_formatLapTime`.
- Lap variability and seed handling: `_rollLapVariance`, `_hashSeed`, `_nextSeed`, `_initialSeed`, `activeSeed`, `customSeed`.
- Race physics and incidents: `_applyRacePhysics`, `_checkForMistakeOrDnf`, `_resolveCollision`, `_getLeaderLap`.
- Race control: `_deploySafetyCar`, `_applySafetyCarPhysics`, `_updateSafetyCar`; UI/domain identifiers also include SC, VSC, FCY, red flag, green flag and yellow flag by sector.
- Weather: `_rollNextWeather`, `_updateWeather`, `_applyFixedWeatherForSession`, `WeatherStateV2`, weather timeline and wetness/temperature log identifiers.
- Strategy and pit/tyres: `_processRaceStrategy`, `_processManualRaceStrategy`, `_handlePitStopStandstill`, `_selectTyresForPitStop`, `_initializeTyrePool`, `_determineBestTyre`, `_applyNewTyreSet`, `_exitPitLane`.
- Event vocabulary includes overtake attempt/completion, attack defended, collision, crash, lockup, slide, spin, technical DNF, gravel run, mechanical failure, tyre wear/change, manual pit, undercut, and Safety Car cheap stop.
- Session modes include qualifying Q1/Q2/Q3, sprint shootout Q1/Q2/Q3, sprint race and full race. Tyre labels include Soft, Medium, Hard, Intermediate and Wet.

These are recovered symbol/identifier strings from a compiled AOT binary. They are not source code, control-flow proof, or mathematical formulas. A named method does not by itself prove when it runs or the exact semantics of its implementation.

### 15.3 What this changes in the audit

- Binary integrity test BIN-02 is upgraded from PARTIAL to PASS for the newly supplied archive and all four nested APKs.
- The earlier blocker that prevented trusting the base APK's archive contents is resolved for this upload.
- Static inspection is expanded from the prior partial split check to the full base DEX/resource package plus arm64 native Flutter AOT library.
- Controlled runtime tests remain NOT RUN: this analysis environment has no Android emulator/ADB runtime, and static AOT identifiers cannot substitute for paired app executions.
- No controlled evidence yet establishes same-seed determinism, attribute effect sizes, weather/tyre/pit causal effects, or event probabilities.

### 15.4 Updated execution log

| Test ID | Test performed | Result | Limitation |
|---|---|---|---|
| BIN-04 | Verify newly uploaded outer ZIP | PASS | Archive integrity only |
| BIN-05 | Verify nested base/arm64/en/xxhdpi APK ZIP integrity | PASS | Does not prove runtime correctness |
| BIN-06 | Inspect base DEX inventory, manifest and arm64 native library presence | PASS | Static package inspection |
| BIN-07 | Inventory Simulation V2 AOT identifiers and method names | PASS | Identifiers do not reveal formulas/control flow |
| CTRL-01 | Install/execute app and capture new runtime session | NOT RUN | No Android emulator/ADB available in this environment |
| CTRL-02 | Repeat identical input and seed at least three times | NOT RUN | Requires runtime access and controlled capture |
| CTRL-03 | Single-attribute/circuit/weather/tyre sensitivity | NOT RUN | Requires paired controlled executions |

### 15.5 Next controlled-test capture requirements

Use the verified package on an Android device and preserve the exact same app build. For each run, record the full driver/team property tables, circuit properties, session configuration, seed/map mode, weather, starting grid and tyre allocation. Save the complete simulation log and result table. Start with three identical-seed baseline runs, then vary one input at a time. Do not change multiple variables between paired runs. Record token/usage counters separately from race outcome data.

- 2026-11-29: Re-audited the user's new `2.zip`; outer archive and all four nested split APKs pass CRC verification. Inspected base APK DEX inventory and arm64 Flutter AOT simulation identifiers. Controlled runtime experiments remain outstanding.
