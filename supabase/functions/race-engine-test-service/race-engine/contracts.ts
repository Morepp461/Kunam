import {
  ATTRIBUTE_SCHEMA_VERSION,
  validateAttributeValues
} from "./attributes.ts";
import { validateCircuitGeometryDefinition } from "./circuit-geometry.ts";
import type { CircuitGeometryDefinition } from "./circuit-geometry.ts";
import type {
  CarTeamAttributeValues,
  DriverAttributeValues
} from "./attributes.ts";
import type { CarSetupSnapshot } from "./setup.ts";
import { validateCarSetupSnapshot } from "./setup.ts";
import type { TeamHqRaceEffectSnapshot } from "./hq.ts";
import { validateTeamHqRaceEffectSnapshot } from "./hq.ts";

export const LEGACY_RACE_ENGINE_VERSION = "0.5.0" as const;
export const RACE_ENGINE_VERSION = "0.6.0";
export const LEGACY_RACE_START_SNAPSHOT_SCHEMA_VERSION = 2 as const;
export const RACE_START_SNAPSHOT_SCHEMA_VERSION = 3 as const;
export type RaceStartSnapshotSchemaVersion = typeof LEGACY_RACE_START_SNAPSHOT_SCHEMA_VERSION | typeof RACE_START_SNAPSHOT_SCHEMA_VERSION;
export const MAX_RACE_ENTRANTS = 25;

export type JsonValue = string | number | boolean | null | JsonValue[] | { [key: string]: JsonValue };

export interface CircuitSegmentSnapshot {
  readonly id: string;
  readonly sectorNumber: number;
  readonly distanceMeters: number;
  readonly gripFactor: number;
  readonly lowSpeedDemand: number;
  readonly highSpeedDemand: number;
  readonly tractionDemand: number;
  readonly brakingDemand?: number;
  readonly drsAvailable: boolean;
  readonly ersAvailable?: boolean;
  readonly overtakingOpportunity?: boolean;
  readonly defendingOpportunity?: boolean;
}

export interface RaceEntrantSnapshot {
  readonly driverId: string;
  readonly teamId: string;
  readonly driverNameSnapshot: string;
  readonly teamNameSnapshot: string;
  readonly driverAttributes: DriverAttributeValues;
  readonly carTeamAttributes: CarTeamAttributeValues;
  readonly hqEffects: Readonly<Record<string, number>>;
  /** Caleris host-only overall Mentality modifier, frozen at race start; not a base attribute. */
  readonly mentalityModifierPct?: number;
  readonly hqFacilitySnapshot?: TeamHqRaceEffectSnapshot;
  readonly startingGridPosition?: number;
  readonly carSetup?: CarSetupSnapshot;
}

export interface RaceStartSnapshot {
  readonly schemaVersion: RaceStartSnapshotSchemaVersion;
  readonly engineVersion: string;
  readonly attributeSchemaVersion: typeof ATTRIBUTE_SCHEMA_VERSION;
  readonly raceId: string;
  readonly seed: number;
  readonly createdAt: string;
  readonly circuit: CircuitGeometryDefinition;
  readonly entrants: readonly RaceEntrantSnapshot[];
}

export interface SnapshotValidationResult {
  readonly valid: boolean;
  readonly errors: readonly string[];
}

export interface DriverMentalityModifierResponse {
  readonly available?: boolean;
  readonly modifier_pct?: number | null;
}

/** Attaches server-fetched Caleris Mentality RPC values to immutable race-start entrants. */
export function attachDriverMentalityModifiers(
  snapshot: RaceStartSnapshot,
  modifiersByDriverId: Readonly<Record<string, DriverMentalityModifierResponse>>
): RaceStartSnapshot {
  return {
    ...snapshot,
    schemaVersion: RACE_START_SNAPSHOT_SCHEMA_VERSION,
    engineVersion: RACE_ENGINE_VERSION,
    entrants: snapshot.entrants.map((entrant) => {
      const response = modifiersByDriverId[entrant.driverId];
      const modifierPct = response?.available === true ? response.modifier_pct : 0;
      if (typeof modifierPct !== "number" || !Number.isFinite(modifierPct) || modifierPct < -3 || modifierPct > 3) {
        throw new RangeError(`Invalid Caleris Mentality modifier for entrant ${entrant.driverId}`);
      }
      return { ...entrant, mentalityModifierPct: modifierPct };
    })
  };
}

export function applyMentalityModifierToSegmentTime(durationMs: number, modifierPct: number): number {
  if (!Number.isFinite(durationMs) || durationMs < 0) {
    throw new RangeError("Segment duration must be a finite non-negative number");
  }
  if (!Number.isFinite(modifierPct) || modifierPct < -3 || modifierPct > 3) {
    throw new RangeError("Mentality modifier must be between -3 and 3 percent");
  }
  return Math.max(0, Math.round(durationMs * (1 - modifierPct / 100)));
}

export function validateRaceStartSnapshot(
  value: RaceStartSnapshot
): SnapshotValidationResult {
  const errors: string[] = [];

  if (
    value.schemaVersion !== RACE_START_SNAPSHOT_SCHEMA_VERSION
    && value.schemaVersion !== LEGACY_RACE_START_SNAPSHOT_SCHEMA_VERSION
  ) {
    errors.push("Unsupported race-start snapshot schema version");
  }
  if (value.attributeSchemaVersion !== ATTRIBUTE_SCHEMA_VERSION) {
    errors.push("Unsupported attribute schema version");
  }
  if (!value.engineVersion.trim()) errors.push("engineVersion is required");
  if (!value.raceId.trim()) errors.push("raceId is required");
  if (!Number.isInteger(value.seed) || value.seed < 0 || value.seed > 0xffff_ffff) {
    errors.push("seed must be an unsigned 32-bit integer");
  }
  if (!Number.isFinite(Date.parse(value.createdAt))) errors.push("createdAt must be a valid timestamp");
  const circuitValidation = validateCircuitGeometryDefinition(value.circuit);
  errors.push(...circuitValidation.errors.map((error) => `Circuit: ${error}`));

  if (value.entrants.length === 0) errors.push("Race must contain at least one entrant");
  if (value.entrants.length > MAX_RACE_ENTRANTS) {
    errors.push(`Race cannot contain more than ${MAX_RACE_ENTRANTS} drivers in one division`);
  }
  const driverIds = new Set<string>();
  const startingGridPositions = new Set<number>();
  for (const entrant of value.entrants) {
    if (!entrant.driverId.trim() || driverIds.has(entrant.driverId)) {
      errors.push("Entrant driver IDs must be present and unique");
    }
    driverIds.add(entrant.driverId);
    if (entrant.startingGridPosition !== undefined) {
      if (!Number.isInteger(entrant.startingGridPosition) || entrant.startingGridPosition < 1) {
        errors.push(`Entrant ${entrant.driverId} startingGridPosition must be a positive integer`);
      } else if (startingGridPositions.has(entrant.startingGridPosition)) {
        errors.push("Starting-grid positions must be unique");
      } else {
        startingGridPositions.add(entrant.startingGridPosition);
      }
    }
    if (!entrant.teamId.trim()) errors.push(`Entrant ${entrant.driverId} must have a teamId`);
    if (entrant.mentalityModifierPct !== undefined && (
      !Number.isFinite(entrant.mentalityModifierPct)
      || entrant.mentalityModifierPct < -3
      || entrant.mentalityModifierPct > 3
    )) {
      errors.push(`Entrant ${entrant.driverId} mentalityModifierPct must be between -3 and 3`);
    }
    if (!entrant.driverNameSnapshot.trim()) errors.push(`Entrant ${entrant.driverId} must have a driver name snapshot`);
    if (!entrant.teamNameSnapshot.trim()) errors.push(`Entrant ${entrant.driverId} must have a team name snapshot`);
    errors.push(...validateAttributeValues("driver", entrant.driverAttributes).errors.map((error) => `${entrant.driverId}: ${error}`));
    errors.push(...validateAttributeValues("car_team", entrant.carTeamAttributes).errors.map((error) => `${entrant.driverId}: ${error}`));
    if (entrant.carSetup) errors.push(...validateCarSetupSnapshot(entrant.carSetup).errors.map((error) => `${entrant.driverId}: ${error}`));
    if (entrant.hqFacilitySnapshot) {
      errors.push(...validateTeamHqRaceEffectSnapshot(entrant.hqFacilitySnapshot).map((error) => `${entrant.driverId}: ${error}`));
      for (const [key, effect] of Object.entries(entrant.hqFacilitySnapshot.effects)) {
        if (entrant.hqEffects[key] !== effect) errors.push(`${entrant.driverId}: HQ effect snapshot mismatch for ${key}`);
      }
    }
    for (const [key, effect] of Object.entries(entrant.hqEffects)) {
      if (!Number.isFinite(effect)) errors.push(`${entrant.driverId}: HQ effect ${key} must be finite`);
    }
  }

  const entrantsWithGridPosition = value.entrants.filter((entrant) => entrant.startingGridPosition !== undefined).length;
  if (entrantsWithGridPosition > 0 && entrantsWithGridPosition !== value.entrants.length) {
    errors.push("Starting-grid positions must be supplied for every entrant or none");
  }
  if (entrantsWithGridPosition === value.entrants.length && value.entrants.length > 0) {
    for (let position = 1; position <= value.entrants.length; position += 1) {
      if (!startingGridPositions.has(position)) errors.push("Starting-grid positions must be contiguous from 1");
    }
  }
  return { valid: errors.length === 0, errors };
}

function cloneSnapshotValue<T>(value: T): T {
  if (Array.isArray(value)) {
    return value.map((item) => cloneSnapshotValue(item)) as unknown as T;
  }
  if (value !== null && typeof value === "object") {
    const entries = Object.entries(value as Record<string, unknown>)
      .map(([key, child]) => [key, cloneSnapshotValue(child)]);
    return Object.fromEntries(entries) as T;
  }
  return value;
}

function deepFreeze<T>(value: T): T {
  if (value !== null && typeof value === "object" && !Object.isFrozen(value)) {
    Object.values(value as Record<string, unknown>).forEach((child) => deepFreeze(child));
    Object.freeze(value);
  }
  return value;
}

/**
 * Clones and deeply freezes the race-start inputs before the simulation begins.
 * Invalid snapshots fail closed rather than allowing partial race initialization.
 */
export function createImmutableRaceStartSnapshot(
  value: RaceStartSnapshot
): Readonly<RaceStartSnapshot> {
  const validation = validateRaceStartSnapshot(value);
  if (!validation.valid) {
    throw new Error(`Invalid race-start snapshot: ${validation.errors.join("; ")}`);
  }
  return deepFreeze(cloneSnapshotValue(value));
}
