import {
  applyMentalityModifierToSegmentTime,
  createImmutableRaceStartSnapshot,
  LEGACY_RACE_ENGINE_VERSION,
  RACE_ENGINE_VERSION,
  validateRaceStartSnapshot
} from "./contracts.ts";
import type {
  CircuitSegmentSnapshot,
  JsonValue,
  RaceEntrantSnapshot,
  RaceStartSnapshot
} from "./contracts.ts";
import { SeededRandom } from "./random.ts";
import type { RandomGeneratorState } from "./random.ts";
import {
  advanceTyreState,
  createInitialTyreState,
  createTyreSegmentInput,
  getTyreSegmentEnvironment,
  replaceTyreSet
} from "./tyres.ts";
import { TYRE_COMPOUNDS } from "./tyres.ts";
import type { TyreSimulationModel, TyreState } from "./tyres.ts";
import { advanceWeatherState, createInitialWeatherState, getWeatherInput } from "./weather.ts";
import type { WeatherSimulationModel, WeatherState } from "./weather.ts";
import { choosePitDecision } from "./pit-strategy.ts";
import type { PitStrategyModel } from "./pit-strategy.ts";
import { evaluateSegmentIncident, resolveRaceControl, validateRaceControlProfile } from "./incidents.ts";
import type { IncidentModel, RaceControlProfile, RaceControlFlag, IncidentType } from "./incidents.ts";

export const SIMULATION_CHECKPOINT_SCHEMA_VERSION = 6;
export const WEATHER_SIMULATION_CHECKPOINT_SCHEMA_VERSION = 4;
export const PIT_SIMULATION_CHECKPOINT_SCHEMA_VERSION = 5;
export const LEGACY_SIMULATION_CHECKPOINT_SCHEMA_VERSION = 3;

export type RaceSimulationStatus = "running" | "completed";
export type RaceEventType =
  | "segment_completed"
  | "sector_completed"
  | "lap_completed"
  | "race_completed"
  | "pit_stop"
  | "incident"
  | "race_control"
  | "driver_retired";

export interface SegmentPerformanceContext {
  readonly entrant: RaceEntrantSnapshot;
  readonly lapNumber: number;
  readonly segmentIndex: number;
  readonly segmentDistanceMeters: number;
  readonly segment: CircuitSegmentSnapshot;
  readonly baseSegmentTimeMs: number;
  readonly tyreState: TyreState | null;
  readonly weatherState?: WeatherState | null;
  readonly battleContext?: { readonly attackingGapMs?: number; readonly defendingGapMs?: number };
  readonly consistencySample?: number;
  readonly simulationClockMs?: number;
  readonly activeRaceControlFlags?: readonly ActiveRaceControlFlag[];
}

export interface SegmentPerformanceModel {
  /** Implementations must be pure and deterministic for the same context, version, and snapshot. */
  readonly id: string;
  readonly version: string;
  readonly snapshot: JsonValue;
  readonly battleDetectionGapMs?: number;
  calculateAdjustmentMs(context: SegmentPerformanceContext): number;
  validateEntrant?(entrant: RaceEntrantSnapshot): void;
  calculatePitStrategyAdjustments?(entrant: RaceEntrantSnapshot): {
    readonly strategyQualityRiskMultiplier: number;
    readonly pitStopTimeAdjustmentMs: number;
  };
}

export const NEUTRAL_PERFORMANCE_MODEL: SegmentPerformanceModel = Object.freeze({
  id: "neutral",
  version: "1",
  snapshot: { model: "neutral", version: 1 },
  calculateAdjustmentMs: () => 0
});

export interface RaceSimulationConfig {
  readonly noiseAmplitudeMs: number;
  readonly performanceModelId: string;
  readonly performanceModelVersion: string;
  readonly performanceModelSnapshot: JsonValue;
  readonly tyreModelId: string | null;
  readonly tyreModelVersion: string | null;
  readonly tyreModelSnapshot: JsonValue | null;
  readonly weatherModelId?: string | null;
  readonly weatherModelVersion?: string | null;
  readonly weatherModelSnapshot?: JsonValue | null;
  readonly pitModelId?: string | null;
  readonly pitModelVersion?: string | null;
  readonly pitModelSnapshot?: JsonValue | null;
  readonly incidentModelId?: string | null;
  readonly incidentModelVersion?: string | null;
  readonly incidentModelSnapshot?: JsonValue | null;
  readonly raceControlProfileId?: string | null;
  readonly raceControlProfileVersion?: string | null;
  readonly raceControlProfileSnapshot?: JsonValue | null;
}

export interface RaceSimulationEvent {
  readonly sequence: number;
  readonly type: RaceEventType;
  readonly driverId?: string;
  readonly lapNumber: number;
  readonly sectorNumber?: number;
  readonly segmentId?: string;
  readonly simulationTimeMs: number;
  readonly durationMs?: number;
  readonly selectedCompound?: string;
  readonly pitReason?: string;
  readonly incidentId?: string;
  readonly incidentType?: IncidentType;
  readonly maintenanceCostEligible?: boolean;
  readonly retiresDriver?: boolean;
  readonly raceControlFlag?: RaceControlFlag;
  readonly restartMode?: "standing" | "rolling";
  readonly restartPolicy?: "last_valid_classification";
  readonly controlAction?: string;
}

export interface EntrantSimulationState {
  readonly driverId: string;
  readonly teamId: string;
  readonly lapCompleted: number;
  readonly segmentIndex: number;
  readonly elapsedMs: number;
  readonly finished: boolean;
  readonly tyreState?: TyreState;
  readonly pitStopCount?: number;
  readonly lastPitLap?: number | null;
  readonly retired?: boolean;
  readonly startingGridPosition?: number;
}

export interface RaceClassificationEntry {
  readonly position: number;
  readonly driverId: string;
  readonly teamId: string;
  readonly lapCompleted: number;
  readonly elapsedMs: number;
  readonly finished: boolean;
  readonly pitStopCount?: number;
  readonly retired?: boolean;
}

interface MutableEntrantState {
  driverId: string;
  teamId: string;
  lapCompleted: number;
  segmentIndex: number;
  elapsedMs: number;
  finished: boolean;
  tyreState?: TyreState;
  pitStopCount: number;
  lastPitLap: number | null;
  retired: boolean;
  startingGridPosition: number;
}

export interface RaceSimulationCheckpoint {
  readonly schemaVersion: typeof SIMULATION_CHECKPOINT_SCHEMA_VERSION | typeof WEATHER_SIMULATION_CHECKPOINT_SCHEMA_VERSION | typeof PIT_SIMULATION_CHECKPOINT_SCHEMA_VERSION | typeof LEGACY_SIMULATION_CHECKPOINT_SCHEMA_VERSION;
  readonly engineVersion: string;
  readonly raceId: string;
  readonly snapshot: RaceStartSnapshot;
  readonly config: RaceSimulationConfig;
  readonly randomState: RandomGeneratorState;
  readonly status: RaceSimulationStatus;
  readonly tick: number;
  readonly entrants: readonly EntrantSimulationState[];
  readonly events: readonly RaceSimulationEvent[];
  readonly weatherState?: WeatherState | null;
  readonly simulationClockMs?: number;
  readonly activeRaceControlFlags?: readonly ActiveRaceControlFlag[];
}

export interface ActiveRaceControlFlag {
  readonly flag: Exclude<RaceControlFlag, "green">;
  readonly incidentId: string;
  readonly expiresAtSimulationTimeMs: number;
}

export interface AdvanceResult {
  readonly status: RaceSimulationStatus;
  readonly tick: number;
  readonly eventsAdded: readonly RaceSimulationEvent[];
  readonly classification: readonly RaceClassificationEntry[];
}

function assertConfig(config: RaceSimulationConfig): void {
  if (!Number.isInteger(config.noiseAmplitudeMs) || config.noiseAmplitudeMs < 0 || config.noiseAmplitudeMs > 1000) {
    throw new RangeError("noiseAmplitudeMs must be an integer from 0 to 1000");
  }
  if (!config.performanceModelId.trim() || !config.performanceModelVersion.trim()) {
    throw new Error("Performance model ID and version are required");
  }
  const tyreFields = [
    config.tyreModelId,
    config.tyreModelVersion,
    config.tyreModelSnapshot
  ];
  const allTyreFieldsNull = tyreFields.every((value) => value === null);
  const allTyreFieldsPresent = tyreFields.every((value) => value !== null);
  if (!allTyreFieldsNull && !allTyreFieldsPresent) {
    throw new Error("Tyre model configuration is invalid");
  }
  if (
    config.tyreModelId !== null && !config.tyreModelId.trim() ||
    config.tyreModelVersion !== null && !config.tyreModelVersion.trim()
  ) {
    throw new Error("Tyre model ID and version must not be empty");
  }
}

function cloneJsonValue<T extends JsonValue>(value: T): T {
  if (Array.isArray(value)) return value.map((item) => cloneJsonValue(item)) as T;
  if (value !== null && typeof value === "object") {
    return Object.fromEntries(
      Object.entries(value).map(([key, child]) => [key, cloneJsonValue(child as JsonValue)])
    ) as T;
  }
  return value;
}

function canonicalJson(value: JsonValue): string {
  if (Array.isArray(value)) return `[${value.map(canonicalJson).join(",")}]`;
  if (value !== null && typeof value === "object") {
    return `{${Object.keys(value).sort().map((key) => `${JSON.stringify(key)}:${canonicalJson(value[key])}`).join(",")}}`;
  }
  return JSON.stringify(value) ?? "null";
}

function deepFreeze<T>(value: T): T {
  if (value !== null && typeof value === "object" && !Object.isFrozen(value)) {
    Object.values(value as Record<string, unknown>).forEach((child) => deepFreeze(child));
    Object.freeze(value);
  }
  return value;
}

function copyEvent(event: RaceSimulationEvent): RaceSimulationEvent {
  return { ...event };
}

function copyEntrantState(state: MutableEntrantState): EntrantSimulationState {
  return { ...state };
}

/**
 * Deterministic segment-stepped race kernel.
 * Physics is injected through a versioned performance model; the default model
 * is intentionally neutral until the game-specific coefficients are calibrated.
 * Each segment tick is staged and committed atomically in memory.
 */
export class RaceSimulation {
  readonly snapshot: Readonly<RaceStartSnapshot>;
  readonly config: RaceSimulationConfig;

  private random: SeededRandom;
  private readonly performanceModel: SegmentPerformanceModel;
  private readonly tyreModel?: TyreSimulationModel;
  private readonly weatherModel?: WeatherSimulationModel;
  private weatherStateValue?: WeatherState;
  private readonly pitModel?: PitStrategyModel;
  private readonly incidentModel?: IncidentModel;
  private readonly raceControlProfile?: RaceControlProfile;
  private simulationClockMsValue = 0;
  private activeRaceControlFlagsValue: ActiveRaceControlFlag[] = [];
  private readonly mutableEntrants: MutableEntrantState[];
  private readonly mutableEvents: RaceSimulationEvent[] = [];
  private statusValue: RaceSimulationStatus = "running";
  private tickValue = 0;

  constructor(
    snapshot: RaceStartSnapshot,
    options?: {
      config?: Partial<RaceSimulationConfig>;
      performanceModel?: SegmentPerformanceModel;
      randomState?: RandomGeneratorState;
      tyreModel?: TyreSimulationModel;
      weatherModel?: WeatherSimulationModel;
      pitModel?: PitStrategyModel;
      incidentModel?: IncidentModel;
      raceControlProfile?: RaceControlProfile;
    }
  ) {
    const immutableSnapshot = createImmutableRaceStartSnapshot(snapshot);
    this.snapshot = immutableSnapshot;
    this.performanceModel = options?.performanceModel ?? NEUTRAL_PERFORMANCE_MODEL;
    for (const entrant of immutableSnapshot.entrants) {
      if (entrant.carSetup && !this.performanceModel.validateEntrant) {
        throw new Error("Car setup snapshots require a calibrated performance model");
      }
      this.performanceModel.validateEntrant?.(entrant);
    }
    this.tyreModel = options?.tyreModel;
    this.weatherModel = options?.weatherModel;
    this.pitModel = options?.pitModel;
    this.incidentModel = options?.incidentModel;
    this.raceControlProfile = options?.raceControlProfile;
    if (Boolean(this.incidentModel) !== Boolean(this.raceControlProfile)) throw new Error("Incident model and race-control profile must be configured together");
    if (this.raceControlProfile) {
      const validation = validateRaceControlProfile(this.raceControlProfile);
      if (!validation.valid) throw new Error(`Invalid race-control profile: ${validation.errors.join("; ")}`);
    }
    if (this.pitModel && !this.tyreModel) throw new Error("Pit strategy requires an active tyre simulation model");
    if (this.pitModel) {
      for (let lap = this.pitModel.profile.pitWindowStartLap; lap <= Math.min(this.pitModel.profile.pitWindowEndLap, immutableSnapshot.circuit.totalLaps); lap += 1) {
        if (!this.pitModel.candidatesByLap[String(lap)] && !this.pitModel.candidatesByLap.default) {
          throw new Error(`Pit strategy is missing calibrated candidates for lap ${lap}`);
        }
      }
    }
    const config: RaceSimulationConfig = {
      noiseAmplitudeMs: options?.config?.noiseAmplitudeMs ?? 0,
      performanceModelId: this.performanceModel.id,
      performanceModelVersion: this.performanceModel.version,
      performanceModelSnapshot: cloneJsonValue(this.performanceModel.snapshot),
      tyreModelId: this.tyreModel?.id ?? null,
      tyreModelVersion: this.tyreModel?.version ?? null,
      tyreModelSnapshot: this.tyreModel ? cloneJsonValue(this.tyreModel.snapshot) : null,
      weatherModelId: this.weatherModel?.id ?? null,
      weatherModelVersion: this.weatherModel?.version ?? null,
      weatherModelSnapshot: this.weatherModel ? cloneJsonValue(this.weatherModel.snapshot) : null,
      pitModelId: this.pitModel?.id ?? null,
      pitModelVersion: this.pitModel?.version ?? null,
      pitModelSnapshot: this.pitModel ? cloneJsonValue(this.pitModel.snapshot) : null,
      incidentModelId: this.incidentModel?.id ?? null,
      incidentModelVersion: this.incidentModel?.version ?? null,
      incidentModelSnapshot: this.incidentModel ? cloneJsonValue(this.incidentModel.snapshot) : null,
      raceControlProfileId: this.raceControlProfile?.id ?? null,
      raceControlProfileVersion: this.raceControlProfile?.version ?? null,
      raceControlProfileSnapshot: this.raceControlProfile ? cloneJsonValue(this.raceControlProfile as unknown as JsonValue) : null
    };
    if (options?.config?.performanceModelId && options.config.performanceModelId !== config.performanceModelId) {
      throw new Error("Configured performance model ID does not match the injected model");
    }
    if (options?.config?.performanceModelVersion && options.config.performanceModelVersion !== config.performanceModelVersion) {
      throw new Error("Configured performance model version does not match the injected model");
    }
    if (
      options?.config?.performanceModelSnapshot !== undefined &&
      canonicalJson(options.config.performanceModelSnapshot) !== canonicalJson(config.performanceModelSnapshot)
    ) {
      throw new Error("Configured performance model snapshot does not match the injected model");
    }
    if (
      options?.config?.tyreModelId !== undefined &&
      options.config.tyreModelId !== config.tyreModelId
    ) {
      throw new Error("Configured tyre model ID does not match the injected model");
    }
    if (
      options?.config?.tyreModelVersion !== undefined &&
      options.config.tyreModelVersion !== config.tyreModelVersion
    ) {
      throw new Error("Configured tyre model version does not match the injected model");
    }
    if (
      options?.config?.tyreModelSnapshot !== undefined &&
      canonicalJson(options.config.tyreModelSnapshot) !== canonicalJson(config.tyreModelSnapshot)
    ) {
      throw new Error("Configured tyre model snapshot does not match the injected model");
    }
    const weatherFields = [config.weatherModelId ?? null, config.weatherModelVersion ?? null, config.weatherModelSnapshot ?? null];
    const allWeatherNull = weatherFields.every((value) => value === null);
    const allWeatherPresent = weatherFields.every((value) => value !== null);
    if (!allWeatherNull && !allWeatherPresent) throw new Error("Weather model configuration is invalid");
    if (this.weatherModel && (
      config.weatherModelId !== this.weatherModel.id ||
      config.weatherModelVersion !== this.weatherModel.version ||
      canonicalJson(config.weatherModelSnapshot as JsonValue) !== canonicalJson(this.weatherModel.snapshot)
    )) throw new Error("Configured weather model does not match the injected model");
    if (!this.weatherModel && !allWeatherNull) throw new Error("Weather model configuration requires an injected weather model");
    assertConfig(config);
    this.config = deepFreeze(config);
    if (this.weatherModel) {
      const firstInput = getWeatherInput(this.weatherModel, 1, immutableSnapshot.circuit.segments[0].id);
      this.weatherStateValue = createInitialWeatherState(firstInput, this.weatherModel.profile);
      for (let lap = 1; lap <= immutableSnapshot.circuit.totalLaps; lap += 1) {
        for (const segment of immutableSnapshot.circuit.segments) getWeatherInput(this.weatherModel, lap, segment.id);
      }
    }
    this.random = options?.randomState
      ? SeededRandom.restore(options.randomState)
      : new SeededRandom(immutableSnapshot.seed);
    if (this.tyreModel) {
      const entrantIds = new Set(immutableSnapshot.entrants.map((entrant) => entrant.driverId));
      const configuredIds = Object.keys(this.tyreModel.startingCompounds);
      if (
        configuredIds.length !== entrantIds.size ||
        configuredIds.some((id) => !entrantIds.has(id))
      ) {
        throw new Error("Tyre model must define exactly one starting compound for every race entrant");
      }
      for (let lap = 1; lap <= immutableSnapshot.circuit.totalLaps; lap += 1) {
        for (const segment of immutableSnapshot.circuit.segments) {
          getTyreSegmentEnvironment(this.tyreModel, lap, segment.id);
        }
      }
    }
    const pitFields = [config.pitModelId ?? null, config.pitModelVersion ?? null, config.pitModelSnapshot ?? null];
    const allPitNull = pitFields.every((value) => value === null);
    const allPitPresent = pitFields.every((value) => value !== null);
    if (!allPitNull && !allPitPresent) throw new Error("Pit model configuration is invalid");
    if (this.pitModel && (
      config.pitModelId !== this.pitModel.id ||
      config.pitModelVersion !== this.pitModel.version ||
      canonicalJson(config.pitModelSnapshot as JsonValue) !== canonicalJson(this.pitModel.snapshot)
    )) throw new Error("Configured pit model does not match the injected model");
    if (!this.pitModel && !allPitNull) throw new Error("Pit model configuration requires an injected pit model");
    const incidentFields = [config.incidentModelId ?? null, config.incidentModelVersion ?? null, config.incidentModelSnapshot ?? null,
      config.raceControlProfileId ?? null, config.raceControlProfileVersion ?? null, config.raceControlProfileSnapshot ?? null];
    const allIncidentNull = incidentFields.every((value) => value === null);
    const allIncidentPresent = incidentFields.every((value) => value !== null);
    if (!allIncidentNull && !allIncidentPresent) throw new Error("Incident/race-control model configuration is invalid");
    if (this.incidentModel && this.raceControlProfile && (
      config.incidentModelId !== this.incidentModel.id ||
      config.incidentModelVersion !== this.incidentModel.version ||
      canonicalJson(config.incidentModelSnapshot as JsonValue) !== canonicalJson(this.incidentModel.snapshot) ||
      config.raceControlProfileId !== this.raceControlProfile.id ||
      config.raceControlProfileVersion !== this.raceControlProfile.version ||
      canonicalJson(config.raceControlProfileSnapshot as JsonValue) !== canonicalJson(this.raceControlProfile as unknown as JsonValue)
    )) throw new Error("Configured incident/race-control models do not match the injected models");
    if (!this.incidentModel && !allIncidentNull) throw new Error("Incident configuration requires injected incident and race-control models");
    this.mutableEntrants = immutableSnapshot.entrants.map((entrant, entrantIndex) => {
      const firstSegment = immutableSnapshot.circuit.segments[0];
      const firstEnvironment = this.tyreModel
        ? getTyreSegmentEnvironment(this.tyreModel, 1, firstSegment.id)
        : undefined;
      const tyreState = this.tyreModel && firstEnvironment
        ? createInitialTyreState(
            this.tyreModel.startingCompounds[entrant.driverId],
            firstEnvironment.trackWetness,
            firstEnvironment.surfaceTempC,
            firstEnvironment.carcassTempC,
            this.tyreModel.profile
          )
        : undefined;
      return {
        driverId: entrant.driverId,
        teamId: entrant.teamId,
        lapCompleted: 0,
        segmentIndex: 0,
        elapsedMs: 0,
        finished: false,
        pitStopCount: 0,
        lastPitLap: null,
        retired: false,
        startingGridPosition: entrant.startingGridPosition ?? entrantIndex + 1,
        ...(tyreState ? { tyreState } : {})
      };
    });
  }

  static restore(
    checkpoint: RaceSimulationCheckpoint,
    performanceModel: SegmentPerformanceModel = NEUTRAL_PERFORMANCE_MODEL,
    tyreModel?: TyreSimulationModel,
    weatherModel?: WeatherSimulationModel,
    pitModel?: PitStrategyModel,
    incidentModel?: IncidentModel,
    raceControlProfile?: RaceControlProfile
  ): RaceSimulation {
    if (checkpoint.schemaVersion !== SIMULATION_CHECKPOINT_SCHEMA_VERSION &&
        checkpoint.schemaVersion !== WEATHER_SIMULATION_CHECKPOINT_SCHEMA_VERSION &&
        checkpoint.schemaVersion !== PIT_SIMULATION_CHECKPOINT_SCHEMA_VERSION &&
        checkpoint.schemaVersion !== LEGACY_SIMULATION_CHECKPOINT_SCHEMA_VERSION) {
      throw new Error("Unsupported simulation checkpoint schema version");
    }
    const isLegacyNeutralCheckpoint =
      checkpoint.engineVersion === LEGACY_RACE_ENGINE_VERSION
      && checkpoint.snapshot.engineVersion === LEGACY_RACE_ENGINE_VERSION
      && checkpoint.snapshot.schemaVersion === 2
      && checkpoint.snapshot.entrants.every((entrant) =>
        entrant.mentalityModifierPct === undefined || entrant.mentalityModifierPct === 0
      );
    if (checkpoint.engineVersion !== RACE_ENGINE_VERSION && !isLegacyNeutralCheckpoint) {
      throw new Error("Checkpoint engine version does not match this runtime");
    }
    if (checkpoint.raceId !== checkpoint.snapshot.raceId) {
      throw new Error("Checkpoint race ID does not match its input snapshot");
    }
    if (
      checkpoint.config.performanceModelId !== performanceModel.id ||
      checkpoint.config.performanceModelVersion !== performanceModel.version ||
      canonicalJson(checkpoint.config.performanceModelSnapshot) !== canonicalJson(performanceModel.snapshot)
    ) {
      throw new Error("Checkpoint requires the same performance model ID and version");
    }
    const checkpointHasTyreModel = checkpoint.config.tyreModelId !== null;
    if (checkpointHasTyreModel !== Boolean(tyreModel)) {
      throw new Error("Checkpoint requires the same tyre simulation model");
    }
    if (tyreModel && (
      checkpoint.config.tyreModelId !== tyreModel.id ||
      checkpoint.config.tyreModelVersion !== tyreModel.version ||
      canonicalJson(checkpoint.config.tyreModelSnapshot) !== canonicalJson(tyreModel.snapshot)
    )) {
      throw new Error("Checkpoint tyre model ID, version, or snapshot does not match");
    }
    const checkpointHasWeatherModel = (checkpoint.config.weatherModelId ?? null) !== null;
    if (checkpointHasWeatherModel !== Boolean(weatherModel)) throw new Error("Checkpoint requires the same weather simulation model");
    if (weatherModel && (
      checkpoint.config.weatherModelId !== weatherModel.id ||
      checkpoint.config.weatherModelVersion !== weatherModel.version ||
      canonicalJson(checkpoint.config.weatherModelSnapshot as JsonValue) !== canonicalJson(weatherModel.snapshot)
    )) throw new Error("Checkpoint weather model ID, version, or snapshot does not match");
    const checkpointHasPitModel = (checkpoint.config.pitModelId ?? null) !== null;
    if (checkpointHasPitModel !== Boolean(pitModel)) throw new Error("Checkpoint requires the same pit strategy model");
    if (pitModel && (
      checkpoint.config.pitModelId !== pitModel.id ||
      checkpoint.config.pitModelVersion !== pitModel.version ||
      canonicalJson(checkpoint.config.pitModelSnapshot as JsonValue) !== canonicalJson(pitModel.snapshot)
    )) throw new Error("Checkpoint pit model ID, version, or snapshot does not match");
    const checkpointHasIncidentModel = (checkpoint.config.incidentModelId ?? null) !== null;
    if (checkpointHasIncidentModel !== Boolean(incidentModel) || checkpointHasIncidentModel !== Boolean(raceControlProfile)) {
      throw new Error("Checkpoint requires the same incident and race-control models");
    }
    if (incidentModel && raceControlProfile && (
      checkpoint.config.incidentModelId !== incidentModel.id ||
      checkpoint.config.incidentModelVersion !== incidentModel.version ||
      canonicalJson(checkpoint.config.incidentModelSnapshot as JsonValue) !== canonicalJson(incidentModel.snapshot) ||
      checkpoint.config.raceControlProfileId !== raceControlProfile.id ||
      checkpoint.config.raceControlProfileVersion !== raceControlProfile.version ||
      canonicalJson(checkpoint.config.raceControlProfileSnapshot as JsonValue) !== canonicalJson(raceControlProfile as unknown as JsonValue)
    )) throw new Error("Checkpoint incident/race-control model snapshot does not match");
    if (checkpoint.schemaVersion !== SIMULATION_CHECKPOINT_SCHEMA_VERSION && incidentModel) {
      throw new Error("Legacy checkpoints cannot be restored with pit or incident models");
    }
    if (checkpoint.schemaVersion !== SIMULATION_CHECKPOINT_SCHEMA_VERSION &&
        checkpoint.schemaVersion !== PIT_SIMULATION_CHECKPOINT_SCHEMA_VERSION && pitModel) {
      throw new Error("Legacy checkpoints cannot be restored with a pit strategy model");
    }
    if (checkpoint.schemaVersion === LEGACY_SIMULATION_CHECKPOINT_SCHEMA_VERSION && weatherModel) {
      throw new Error("Legacy checkpoints cannot be restored with a weather model");
    }
    const validation = validateRaceStartSnapshot(checkpoint.snapshot);
    if (!validation.valid) throw new Error(`Checkpoint snapshot is invalid: ${validation.errors.join("; ")}`);

    const simulation = new RaceSimulation(checkpoint.snapshot, {
      config: checkpoint.config,
      performanceModel,
      tyreModel,
      weatherModel,
      pitModel,
      incidentModel,
      raceControlProfile,
      randomState: checkpoint.randomState
    });
    const maxTicks = simulation.snapshot.circuit.totalLaps * simulation.snapshot.circuit.segments.length;
    if (!Number.isInteger(checkpoint.tick) || checkpoint.tick < 0 || checkpoint.tick > maxTicks) {
      throw new Error("Checkpoint tick is invalid");
    }
    if (checkpoint.entrants.length !== simulation.mutableEntrants.length) {
      throw new Error("Checkpoint entrant count does not match input snapshot");
    }
    if (checkpoint.status !== "running" && checkpoint.status !== "completed") {
      throw new Error("Checkpoint status is invalid");
    }

    const expectedIds = new Set(simulation.mutableEntrants.map((entrant) => entrant.driverId));
    const restoredIds = new Set<string>();
    for (const state of checkpoint.entrants) {
      if (!expectedIds.has(state.driverId) || restoredIds.has(state.driverId)) {
        throw new Error("Checkpoint contains an unknown or duplicate driver");
      }
      restoredIds.add(state.driverId);
      if (
        !Number.isInteger(state.lapCompleted) ||
        state.lapCompleted < 0 ||
        state.lapCompleted > simulation.snapshot.circuit.totalLaps ||
        !Number.isInteger(state.segmentIndex) ||
        state.segmentIndex < 0 ||
        state.segmentIndex >= simulation.snapshot.circuit.segments.length ||
        !Number.isFinite(state.elapsedMs) ||
        state.elapsedMs < 0 ||
        (state.pitStopCount !== undefined && (!Number.isInteger(state.pitStopCount) || state.pitStopCount < 0)) ||
        (state.retired !== undefined && typeof state.retired !== "boolean") ||
        (state.lastPitLap !== undefined && state.lastPitLap !== null && (!Number.isInteger(state.lastPitLap) || state.lastPitLap < 1 || state.lastPitLap > state.lapCompleted))
      ) {
        throw new Error(`Checkpoint state for ${state.driverId} is invalid`);
      }
      if (simulation.tyreModel) {
        if (!state.tyreState || !(TYRE_COMPOUNDS as readonly string[]).includes(state.tyreState.compound)) {
          throw new Error(`Checkpoint tyre state for ${state.driverId} is missing or has an unexpected compound`);
        }
        if (
          !Number.isFinite(state.tyreState.wearPercent) || state.tyreState.wearPercent < 0 || state.tyreState.wearPercent > 100 ||
          !Number.isFinite(state.tyreState.distanceDrivenMeters) || state.tyreState.distanceDrivenMeters < 0 ||
          !Number.isFinite(state.tyreState.surfaceTempC) || !Number.isFinite(state.tyreState.carcassTempC) ||
          !Number.isFinite(state.tyreState.gripPercent) || state.tyreState.gripPercent < 0 || state.tyreState.gripPercent > 100
        ) {
          throw new Error(`Checkpoint tyre state for ${state.driverId} is invalid`);
        }
      } else if (state.tyreState !== undefined) {
        throw new Error(`Checkpoint contains unexpected tyre state for ${state.driverId}`);
      }
      if (state.finished && state.lapCompleted !== simulation.snapshot.circuit.totalLaps) {
        throw new Error(`Finished driver ${state.driverId} has not completed the race distance`);
      }
      if (!state.finished && state.lapCompleted === simulation.snapshot.circuit.totalLaps) {
        throw new Error(`Unfinished driver ${state.driverId} has completed the configured distance`);
      }
      const segmentCount = simulation.snapshot.circuit.segments.length;
      const completedSegments = state.lapCompleted * segmentCount + state.segmentIndex;
      const expectedSegments = state.finished ? maxTicks : checkpoint.tick;
      if (state.retired ? completedSegments > checkpoint.tick : completedSegments !== expectedSegments) {
        throw new Error(`Checkpoint progress for ${state.driverId} does not match the simulation tick`);
      }
    }

    for (let index = 0; index < simulation.mutableEntrants.length; index += 1) {
      const state = checkpoint.entrants.find((item) => item.driverId === simulation.mutableEntrants[index].driverId);
      if (!state) throw new Error("Checkpoint is missing an entrant state");
      simulation.mutableEntrants[index] = {
        ...state,
        pitStopCount: state.pitStopCount ?? 0,
        lastPitLap: state.lastPitLap ?? null,
        retired: state.retired ?? false,
        startingGridPosition: state.startingGridPosition ?? simulation.mutableEntrants[index].startingGridPosition
      };
    }

    checkpoint.events.forEach((event, index) => {
      if (event.sequence !== index + 1 || !Number.isFinite(event.simulationTimeMs) || event.simulationTimeMs < 0) {
        throw new Error("Checkpoint event log has an invalid sequence or timestamp");
      }
      if (event.driverId && !expectedIds.has(event.driverId)) {
        throw new Error("Checkpoint event references an unknown driver");
      }
    });
    if (simulation.weatherModel) {
      if (!checkpoint.weatherState) throw new Error("Checkpoint weather state is missing");
      const weather = checkpoint.weatherState;
      if (![weather.trackWaterDepthMm, weather.trackWetness, weather.gripPercent, weather.airTempC,
        weather.surfaceTempC, weather.relativeHumidityPercent, weather.rainfallMmPerHour,
        weather.windSpeedMps, weather.windDirectionDeg, weather.visibilityMeters].every(Number.isFinite) ||
        weather.trackWaterDepthMm < 0 || weather.trackWetness < 0 || weather.trackWetness > 1 ||
        weather.gripPercent < 0 || weather.gripPercent > 100) throw new Error("Checkpoint weather state is invalid");
      simulation.weatherStateValue = Object.freeze({ ...weather });
    } else if (checkpoint.weatherState != null) {
      throw new Error("Checkpoint contains unexpected weather state");
    }
    if (checkpoint.simulationClockMs !== undefined) {
      if (!Number.isFinite(checkpoint.simulationClockMs) || checkpoint.simulationClockMs < 0) throw new Error("Checkpoint simulation clock is invalid");
      simulation.simulationClockMsValue = checkpoint.simulationClockMs;
    }
    if (checkpoint.activeRaceControlFlags) {
      for (const active of checkpoint.activeRaceControlFlags) {
        if (!active.incidentId.trim() || !Number.isFinite(active.expiresAtSimulationTimeMs) ||
            active.expiresAtSimulationTimeMs < simulation.simulationClockMsValue) {
          throw new Error("Checkpoint active race-control flag is invalid");
        }
      }
      simulation.activeRaceControlFlagsValue = checkpoint.activeRaceControlFlags.map((item) => ({ ...item }));
    }
    simulation.mutableEvents.push(...checkpoint.events.map(copyEvent));
    simulation.statusValue = checkpoint.status;
    simulation.tickValue = checkpoint.tick;

    if (simulation.statusValue === "completed" && (
      simulation.mutableEntrants.some((entrant) => !entrant.finished && !entrant.retired) ||
      (simulation.mutableEntrants.every((entrant) => entrant.finished) && checkpoint.tick !== maxTicks)
    )) {
      throw new Error("Completed checkpoint contains an unfinished or incomplete race");
    }
    if (simulation.statusValue === "running" && (
      checkpoint.tick >= maxTicks ||
      simulation.mutableEntrants.every((entrant) => entrant.finished || entrant.retired)
    )) {
      throw new Error("Running checkpoint has invalid race progress");
    }
    return simulation;
  }

  get status(): RaceSimulationStatus {
    return this.statusValue;
  }

  get tick(): number {
    return this.tickValue;
  }

  get simulationClockMs(): number {
    return this.simulationClockMsValue;
  }

  /** Adds a persisted FIA/Admin control flag to the deterministic simulation timeline. */
  applyExternalRaceControlFlag(
    flag: Exclude<RaceControlFlag, "green" | "red_flag">,
    commandId: string,
    expiresAtSimulationTimeMs: number
  ): void {
    if (!commandId.trim()) throw new Error("External race-control command ID is required");
    if (!Number.isFinite(expiresAtSimulationTimeMs) || expiresAtSimulationTimeMs <= this.simulationClockMsValue) {
      throw new RangeError("External race-control flag expiry must be after the current simulation clock");
    }
    const incidentId = `manual:${commandId}`;
    this.clearExternalRaceControlFlags();
    this.activeRaceControlFlagsValue.push({
      flag,
      incidentId,
      expiresAtSimulationTimeMs
    });
  }

  /** Removes only externally commanded flags; incident-generated flags remain intact. */
  clearExternalRaceControlFlags(): void {
    this.activeRaceControlFlagsValue = this.activeRaceControlFlagsValue.filter(
      (flag) => !flag.incidentId.startsWith("manual:")
    );
  }

  recordRaceRestart(
    mode: "standing" | "rolling",
    commandId: string,
    policy: "last_valid_classification" = "last_valid_classification"
  ): void {
    if (!commandId.trim()) throw new Error("Race restart command ID is required");
    const incidentId = `manual-restart:${commandId}`;
    if (this.mutableEvents.some((event) => event.incidentId === incidentId)) return;
    const leader = this.classification[0];
    this.mutableEvents.push({
      sequence: this.mutableEvents.length + 1,
      type: "race_control",
      lapNumber: leader?.lapCompleted ?? 0,
      simulationTimeMs: this.simulationClockMsValue,
      raceControlFlag: "green",
      incidentId,
      restartMode: mode,
      restartPolicy: policy
    });
  }

  recordExternalRaceControlEvent(input: {
    readonly id: string;
    readonly action: string;
    readonly flag?: RaceControlFlag;
    readonly flagDurationMs?: number;
    readonly restartMode?: "standing" | "rolling";
    readonly restartPolicy?: "last_valid_classification";
  }): void {
    if (!input.id.trim() || !input.action.trim()) throw new Error("Race-control event ID and action are required");
    const incidentId = `manual-control:${input.id}`;
    if (this.mutableEvents.some((event) => event.incidentId === incidentId)) return;
    const leader = this.classification[0];
    this.mutableEvents.push({
      sequence: this.mutableEvents.length + 1,
      type: "race_control",
      lapNumber: leader?.lapCompleted ?? 0,
      simulationTimeMs: this.simulationClockMsValue,
      ...(input.flag ? { raceControlFlag: input.flag } : {}),
      ...(input.flagDurationMs !== undefined ? { durationMs: input.flagDurationMs } : {}),
      ...(input.restartMode ? { restartMode: input.restartMode } : {}),
      ...(input.restartPolicy ? { restartPolicy: input.restartPolicy } : {}),
      controlAction: input.action,
      incidentId
    });
  }

  get weatherState(): WeatherState | null {
    return this.weatherStateValue ? { ...this.weatherStateValue } : null;
  }

  get activeRaceControlFlags(): readonly ActiveRaceControlFlag[] {
    return this.activeRaceControlFlagsValue.map((flag) => ({ ...flag }));
  }

  get events(): readonly RaceSimulationEvent[] {
    return this.mutableEvents.map(copyEvent);
  }

  get entrantStates(): readonly EntrantSimulationState[] {
    return this.mutableEntrants.map(copyEntrantState);
  }

  applyStartingGridOrder(
    grid: readonly { readonly driverId: string; readonly gridPosition: number }[]
  ): void {
    if (this.tickValue !== 0 || this.simulationClockMsValue !== 0) {
      throw new Error("Starting grid can only be changed before the first simulation tick");
    }
    if (grid.length !== this.mutableEntrants.length) throw new Error("Starting grid must include every race entrant");
    const positions = new Set<number>();
    const order = new Map<string, number>();
    for (const entry of grid) {
      if (!entry.driverId.trim() || !Number.isInteger(entry.gridPosition) || entry.gridPosition < 1) {
        throw new Error("Starting-grid entries require a driver ID and positive integer position");
      }
      if (positions.has(entry.gridPosition) || order.has(entry.driverId)) {
        throw new Error("Starting-grid driver IDs and positions must be unique");
      }
      positions.add(entry.gridPosition);
      order.set(entry.driverId, entry.gridPosition);
    }
    if (order.size !== this.mutableEntrants.length || this.mutableEntrants.some((entrant) => !order.has(entrant.driverId))) {
      throw new Error("Starting grid must match the active race entrants");
    }
    for (let position = 1; position <= grid.length; position += 1) {
      if (!positions.has(position)) throw new Error("Starting-grid positions must be contiguous");
    }
    for (const entrant of this.mutableEntrants) {
      entrant.startingGridPosition = order.get(entrant.driverId)!;
    }
  }

  get classification(): readonly RaceClassificationEntry[] {
    const totalDistance = this.snapshot.circuit.segments.reduce((sum, segment) => sum + segment.distanceMeters, 0);
    const segments = this.snapshot.circuit.segments;
    const progress = (entrant: MutableEntrantState) => {
      if (entrant.finished) return this.snapshot.circuit.totalLaps * totalDistance;
      const completedThisLap = segments.slice(0, entrant.segmentIndex)
        .reduce((sum, segment) => sum + segment.distanceMeters, 0);
      return entrant.lapCompleted * totalDistance + completedThisLap;
    };

    return [...this.mutableEntrants]
      .sort((a, b) => {
        const distanceDifference = progress(b) - progress(a);
        if (distanceDifference !== 0) return distanceDifference;
        if (a.elapsedMs !== b.elapsedMs) return a.elapsedMs - b.elapsedMs;
        if (a.startingGridPosition !== b.startingGridPosition) return a.startingGridPosition - b.startingGridPosition;
        if (a.driverId < b.driverId) return -1;
        if (a.driverId > b.driverId) return 1;
        return 0;
      })
      .map((entrant, index) => ({
        position: index + 1,
        driverId: entrant.driverId,
        teamId: entrant.teamId,
        lapCompleted: entrant.lapCompleted,
        elapsedMs: entrant.elapsedMs,
        finished: entrant.finished,
        retired: entrant.retired,
        pitStopCount: entrant.pitStopCount
      }));
  }

  advanceOneSegment(): AdvanceResult {
    if (this.statusValue === "completed") {
      return { status: this.statusValue, tick: this.tickValue, eventsAdded: [], classification: this.classification };
    }

    const segments = this.snapshot.circuit.segments;
    const totalDistance = segments.reduce((sum, segment) => sum + segment.distanceMeters, 0);
    const stagedEntrants = this.mutableEntrants.map((entrant) => ({ ...entrant }));
    const stagedRandom = SeededRandom.restore(this.random.snapshot());
    const stagedEvents: RaceSimulationEvent[] = [];
    let stagedRaceControlFlags = this.activeRaceControlFlagsValue.map((flag) => ({ ...flag }));
    let stagedSimulationClockMs = this.simulationClockMsValue;
    let stagedWeatherState = this.weatherStateValue;
    const appendEvent = (event: Omit<RaceSimulationEvent, "sequence">) => {
      stagedEvents.push({
        sequence: this.mutableEvents.length + stagedEvents.length + 1,
        ...event
      });
    };

    const activeRedFlags = stagedRaceControlFlags.filter((flag) => flag.flag === "red_flag");
    if (activeRedFlags.length > 0) {
      const resumeAtSimulationTimeMs = Math.max(stagedSimulationClockMs, ...activeRedFlags.map((flag) => flag.expiresAtSimulationTimeMs));
      const suspensionDurationMs = Math.max(0, resumeAtSimulationTimeMs - stagedSimulationClockMs);
      for (const state of stagedEntrants) {
        if (!state.finished && !state.retired) state.elapsedMs += suspensionDurationMs;
      }
      if (this.weatherModel && stagedWeatherState && suspensionDurationMs > 0) {
        const weatherDriver = stagedEntrants.find((entrant) => !entrant.finished && !entrant.retired);
        if (weatherDriver) {
          const weatherLap = weatherDriver.lapCompleted + 1;
          const weatherSegment = segments[weatherDriver.segmentIndex];
          const weatherInput = getWeatherInput(this.weatherModel, weatherLap, weatherSegment.id);
          stagedWeatherState = advanceWeatherState(
            stagedWeatherState, weatherInput, suspensionDurationMs / 1000, this.weatherModel.profile
          );
        }
      }
      const expiredFlags = stagedRaceControlFlags.filter(
        (flag) => flag.expiresAtSimulationTimeMs <= resumeAtSimulationTimeMs
      );
      for (const flag of expiredFlags) {
        appendEvent({
          type: "race_control",
          lapNumber: stagedEntrants.find((entrant) => !entrant.finished && !entrant.retired)?.lapCompleted ?? 0,
          simulationTimeMs: resumeAtSimulationTimeMs,
          durationMs: suspensionDurationMs,
          incidentId: flag.incidentId,
          raceControlFlag: "green"
        });
      }
      stagedRaceControlFlags = stagedRaceControlFlags.filter(
        (flag) => flag.expiresAtSimulationTimeMs > resumeAtSimulationTimeMs
      );
      stagedSimulationClockMs = resumeAtSimulationTimeMs;
    }
    const activeFlagsForTick = stagedRaceControlFlags.map((flag) => ({ ...flag }));
    const activeFlagCountAtTickStart = stagedRaceControlFlags.length;
    const weatherReferenceState = this.mutableEntrants.find((entrant) => !entrant.finished && !entrant.retired);
    const weatherLap = weatherReferenceState ? weatherReferenceState.lapCompleted + 1 : this.snapshot.circuit.totalLaps;
    const weatherSegment = weatherReferenceState
      ? segments[weatherReferenceState.segmentIndex]
      : segments[segments.length - 1];
    const weatherInputForTick = this.weatherModel
      ? getWeatherInput(this.weatherModel, weatherLap, weatherSegment.id)
      : undefined;
    let globalTickDurationMs = 0;
    for (const state of stagedEntrants) {
      if (state.finished || state.retired) continue;
      const entrant = this.snapshot.entrants.find((item) => item.driverId === state.driverId);
      if (!entrant) throw new Error(`Missing immutable entrant snapshot for ${state.driverId}`);

      const segment = segments[state.segmentIndex];
      const baseSegmentTimeMs = this.snapshot.circuit.targetLapTimeMs * segment.distanceMeters / totalDistance;
      const orderedEntrants = [...this.mutableEntrants]
        .filter((item) => !item.finished && !item.retired)
        .sort((a, b) => a.elapsedMs - b.elapsedMs || a.driverId.localeCompare(b.driverId));
      const orderIndex = orderedEntrants.findIndex((item) => item.driverId === state.driverId);
      const ahead = orderIndex > 0 ? orderedEntrants[orderIndex - 1] : undefined;
      const behind = orderIndex >= 0 && orderIndex < orderedEntrants.length - 1 ? orderedEntrants[orderIndex + 1] : undefined;
      const attackingGapMs = ahead ? state.elapsedMs - ahead.elapsedMs : undefined;
      const defendingGapMs = behind ? behind.elapsedMs - state.elapsedMs : undefined;
      const battleGapThreshold = this.performanceModel.battleDetectionGapMs ?? 0;
      const battleContext = {
        ...(attackingGapMs !== undefined && attackingGapMs <= battleGapThreshold && segment.overtakingOpportunity === true
          ? { attackingGapMs } : {}),
        ...(defendingGapMs !== undefined && defendingGapMs <= battleGapThreshold && segment.defendingOpportunity === true
          ? { defendingGapMs } : {})
      };
      const noiseMs = this.config.noiseAmplitudeMs === 0
        ? 0
        : stagedRandom.nextInt(this.config.noiseAmplitudeMs * 2 + 1) - this.config.noiseAmplitudeMs;
      const adjustmentMs = this.performanceModel.calculateAdjustmentMs({
        entrant,
        lapNumber: state.lapCompleted + 1,
        segmentIndex: state.segmentIndex,
        segmentDistanceMeters: segment.distanceMeters,
        segment,
        baseSegmentTimeMs,
        tyreState: state.tyreState ?? null,
        weatherState: stagedWeatherState ?? null,
        battleContext,
        consistencySample: this.config.noiseAmplitudeMs > 0 ? noiseMs / this.config.noiseAmplitudeMs : 0
      });
      if (!Number.isFinite(adjustmentMs)) {
        throw new Error(`Performance model returned a non-finite adjustment for ${state.driverId}`);
      }
      const raceControlTimeMultiplier = activeFlagsForTick.reduce((maximum, active) => {
        const multiplier = this.raceControlProfile?.paceTimeMultiplierByFlag?.[active.flag] ?? 1;
        return Math.max(maximum, multiplier);
      }, 1);
      const raceControlAdjustmentMs = baseSegmentTimeMs * (raceControlTimeMultiplier - 1);
      const driverAdjustedDurationMs = applyMentalityModifierToSegmentTime(
        baseSegmentTimeMs + adjustmentMs + noiseMs,
        entrant.mentalityModifierPct ?? 0
      );
      const durationMs = Math.round(driverAdjustedDurationMs + raceControlAdjustmentMs);
      let incident: ReturnType<typeof evaluateSegmentIncident> = null;
      if (this.incidentModel) {
        const attributes: Record<string, number> = {};
        Object.entries(entrant.driverAttributes).forEach(([key, value]) => { attributes[`driver.${key}`] = value; });
        Object.entries(entrant.carTeamAttributes).forEach(([key, value]) => { attributes[`car_team.${key}`] = value; });
        incident = evaluateSegmentIncident({
          model: this.incidentModel,
          raceSeed: this.snapshot.seed,
          raceId: this.snapshot.raceId,
          driverId: state.driverId,
          lapNumber: state.lapCompleted + 1,
          segmentId: segment.id,
          distanceMeters: segment.distanceMeters,
          attributes
        });
      }
      globalTickDurationMs = Math.max(globalTickDurationMs, durationMs);
      if (durationMs <= 0) throw new Error(`Segment duration must be positive for ${state.driverId}`);

      if (this.tyreModel && state.tyreState) {
        const environment = getTyreSegmentEnvironment(
          this.tyreModel,
          state.lapCompleted + 1,
          segment.id
        );
        const tyreInput = createTyreSegmentInput(
          stagedWeatherState
            ? { ...environment, trackWetness: stagedWeatherState.trackWetness, surfaceTempC: stagedWeatherState.surfaceTempC }
            : environment,
          segment.distanceMeters,
          entrant.driverAttributes.tyre_management,
          entrant.carTeamAttributes.team_tyre_management,
          entrant.carTeamAttributes.car_tyre_wear
        );
        state.tyreState = advanceTyreState(state.tyreState, tyreInput, this.tyreModel.profile);
      }

      state.elapsedMs += durationMs + (incident?.timeLossMs ?? 0);
      if (incident && this.raceControlProfile) {
        appendEvent({
          type: "incident",
          driverId: state.driverId,
          lapNumber: state.lapCompleted + 1,
          segmentId: segment.id,
          simulationTimeMs: state.elapsedMs,
          durationMs: incident.timeLossMs,
          incidentId: incident.id,
          incidentType: incident.type,
          maintenanceCostEligible: incident.maintenanceCostEligible,
          retiresDriver: incident.retiresDriver
        });
        const control = resolveRaceControl(incident, this.raceControlProfile);
        appendEvent({
          type: "race_control",
          driverId: state.driverId,
          lapNumber: state.lapCompleted + 1,
          segmentId: segment.id,
          simulationTimeMs: state.elapsedMs,
          durationMs: control.durationMs,
          incidentId: incident.id,
          raceControlFlag: control.flag
        });
        if (control.flag !== "green" && control.durationMs > 0) {
          stagedRaceControlFlags.push({
            flag: control.flag,
            incidentId: incident.id,
            expiresAtSimulationTimeMs: stagedSimulationClockMs + globalTickDurationMs + control.durationMs
          });
        }
      }
      appendEvent({
        type: "segment_completed",
        driverId: state.driverId,
        lapNumber: state.lapCompleted + 1,
        sectorNumber: segment.sectorNumber,
        segmentId: segment.id,
        simulationTimeMs: state.elapsedMs,
        durationMs
      });

      const nextSegment = segments[state.segmentIndex + 1];
      if (!nextSegment || nextSegment.sectorNumber !== segment.sectorNumber) {
        appendEvent({
          type: "sector_completed",
          driverId: state.driverId,
          lapNumber: state.lapCompleted + 1,
          sectorNumber: segment.sectorNumber,
          segmentId: segment.id,
          simulationTimeMs: state.elapsedMs
        });
      }

      if (state.segmentIndex === segments.length - 1) {
        state.lapCompleted += 1;
        state.segmentIndex = 0;
        appendEvent({
          type: "lap_completed",
          driverId: state.driverId,
          lapNumber: state.lapCompleted,
          simulationTimeMs: state.elapsedMs
        });
          if (this.pitModel && state.tyreState && state.lapCompleted < this.snapshot.circuit.totalLaps) {
            const candidates = this.pitModel.candidatesByLap[String(state.lapCompleted)] ?? this.pitModel.candidatesByLap.default ?? [];
            const trackWetness = stagedWeatherState?.trackWetness ??
              getTyreSegmentEnvironment(this.tyreModel as TyreSimulationModel, state.lapCompleted, segments[segments.length - 1].id).trackWetness;
            const decision = choosePitDecision(this.pitModel, {
              currentLap: state.lapCompleted,
              totalLaps: this.snapshot.circuit.totalLaps,
              currentWearPercent: state.tyreState.wearPercent,
              currentCompound: state.tyreState.compound,
              currentStopCount: state.pitStopCount,
              lastStopLap: state.lastPitLap,
              trackWetness,
              candidates,
              ...(this.performanceModel.calculatePitStrategyAdjustments?.(entrant) ?? {})
            });
            if (decision.shouldPit && decision.selectedCompound) {
              const candidate = candidates.find((item) => item.compound === decision.selectedCompound);
              if (!candidate) throw new Error("Pit strategy selected a compound without a calibrated candidate");
              const pitAdjustments = this.performanceModel.calculatePitStrategyAdjustments?.(entrant);
              const actualPitLaneLossMs = Math.max(
                0, candidate.pitLaneLossMs + (pitAdjustments?.pitStopTimeAdjustmentMs ?? 0)
              );
              state.elapsedMs += actualPitLaneLossMs;
              state.tyreState = replaceTyreSet(
                candidate.compound,
                trackWetness,
                state.tyreState.surfaceTempC,
                state.tyreState.carcassTempC,
                (this.tyreModel as TyreSimulationModel).profile
              );
              state.pitStopCount += 1;
              state.lastPitLap = state.lapCompleted;
              appendEvent({
                type: "pit_stop",
                driverId: state.driverId,
                lapNumber: state.lapCompleted,
                segmentId: segment.id,
                simulationTimeMs: state.elapsedMs,
                durationMs: actualPitLaneLossMs,
                selectedCompound: candidate.compound,
                pitReason: decision.reason
              });
            }
          }
        if (state.lapCompleted >= this.snapshot.circuit.totalLaps) {
          state.finished = true;
          appendEvent({
            type: "race_completed",
            driverId: state.driverId,
            lapNumber: state.lapCompleted,
            simulationTimeMs: state.elapsedMs
          });
        }
      } else {
        state.segmentIndex += 1;
      }
      if (incident?.retiresDriver && !state.finished) {
        state.retired = true;
        appendEvent({
          type: "driver_retired",
          driverId: state.driverId,
          lapNumber: state.lapCompleted + 1,
          segmentId: segment.id,
          simulationTimeMs: state.elapsedMs,
          incidentId: incident.id,
          incidentType: incident.type
        });
      }
    }

    for (let index = activeFlagCountAtTickStart; index < stagedRaceControlFlags.length; index += 1) {
      const flag = stagedRaceControlFlags[index];
      const durationMs = this.raceControlProfile?.durationMsByFlag[flag.flag] ?? 0;
      stagedRaceControlFlags[index] = {
        ...flag,
        expiresAtSimulationTimeMs: stagedSimulationClockMs + globalTickDurationMs + durationMs
      };
    }

    const nextSimulationClockMs = stagedSimulationClockMs + globalTickDurationMs;
    const expiredAtTickEnd = stagedRaceControlFlags.filter(
      (flag) => flag.expiresAtSimulationTimeMs <= nextSimulationClockMs
    );
    for (const flag of expiredAtTickEnd) {
      appendEvent({
        type: "race_control",
        lapNumber: stagedEntrants.find((entrant) => !entrant.finished && !entrant.retired)?.lapCompleted ?? 0,
        simulationTimeMs: nextSimulationClockMs,
        incidentId: flag.incidentId,
        raceControlFlag: "green"
      });
    }
    stagedRaceControlFlags = stagedRaceControlFlags.filter(
      (flag) => flag.expiresAtSimulationTimeMs > nextSimulationClockMs
    );
    if (this.weatherModel && stagedWeatherState) {
      if (!weatherInputForTick) throw new Error("Weather input for the current simulation tick is missing");
      stagedWeatherState = advanceWeatherState(
        stagedWeatherState, weatherInputForTick, globalTickDurationMs / 1000, this.weatherModel.profile
      );
    }

    // Commit the tick only after every entrant and shared lifecycle state advanced successfully.
    this.mutableEntrants.splice(0, this.mutableEntrants.length, ...stagedEntrants);
    this.mutableEvents.push(...stagedEvents);
    this.random = stagedRandom;
    this.weatherStateValue = stagedWeatherState;
    this.simulationClockMsValue = nextSimulationClockMs;
    this.activeRaceControlFlagsValue = stagedRaceControlFlags;
    this.tickValue += 1;
    if (this.mutableEntrants.every((entrant) => entrant.finished || entrant.retired)) {
      this.statusValue = "completed";
    }

    return {
      status: this.statusValue,
      tick: this.tickValue,
      eventsAdded: stagedEvents.map(copyEvent),
      classification: this.classification
    };
  }

  runToCompletion(maxTicks = this.snapshot.circuit.totalLaps * this.snapshot.circuit.segments.length): readonly RaceClassificationEntry[] {
    if (!Number.isInteger(maxTicks) || maxTicks < 0) throw new RangeError("maxTicks must be a non-negative integer");
    let advanced = 0;
    while (this.statusValue === "running" && advanced < maxTicks) {
      this.advanceOneSegment();
      advanced += 1;
    }
    if (this.statusValue !== "completed") {
      throw new Error("Simulation did not complete within maxTicks");
    }
    return this.classification;
  }

  createCheckpoint(): RaceSimulationCheckpoint {
    return {
      schemaVersion: SIMULATION_CHECKPOINT_SCHEMA_VERSION,
      engineVersion: this.snapshot.engineVersion,
      raceId: this.snapshot.raceId,
      snapshot: this.snapshot as RaceStartSnapshot,
      config: {
        ...this.config,
        performanceModelSnapshot: cloneJsonValue(this.config.performanceModelSnapshot),
        tyreModelSnapshot: this.config.tyreModelSnapshot === null
          ? null
          : cloneJsonValue(this.config.tyreModelSnapshot)
      },
      randomState: this.random.snapshot(),
      status: this.statusValue,
      tick: this.tickValue,
      entrants: this.entrantStates,
      events: this.events,
      weatherState: this.weatherStateValue ? { ...this.weatherStateValue } : null,
      simulationClockMs: this.simulationClockMsValue,
      activeRaceControlFlags: this.activeRaceControlFlags
    };
  }
}
