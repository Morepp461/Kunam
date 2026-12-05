import { describe, expect, it } from "vitest";
import {
  ATTRIBUTE_SCHEMA_VERSION,
  CAR_TEAM_ATTRIBUTE_DEFINITIONS,
  DRIVER_ATTRIBUTE_DEFINITIONS,
  RACE_ATTRIBUTE_DEFINITIONS,
  validateAttributeValues
} from "../../src/lib/race-engine/attributes";
import {
  applyMentalityModifierToSegmentTime,
  attachDriverMentalityModifiers,
  createImmutableRaceStartSnapshot,
  MAX_RACE_ENTRANTS,
  RACE_ENGINE_VERSION,
  validateRaceStartSnapshot
} from "../../src/lib/race-engine/contracts";
import type { RaceStartSnapshot } from "../../src/lib/race-engine/contracts";
import { SeededRandom } from "../../src/lib/race-engine/random";
import { createSyntheticRaceFixture } from "../../src/lib/race-engine/synthetic-fixture";
import { NEUTRAL_PERFORMANCE_MODEL, RaceSimulation } from "../../src/lib/race-engine/simulation";

const driverAttributes = Object.fromEntries(
  DRIVER_ATTRIBUTE_DEFINITIONS.map((definition) => [definition.key, 50])
) as Record<string, number>;
const carTeamAttributes = Object.fromEntries(
  CAR_TEAM_ATTRIBUTE_DEFINITIONS.map((definition) => [definition.key, 50])
) as Record<string, number>;

function validSnapshot(): RaceStartSnapshot {
  const fixture = createSyntheticRaceFixture({
    seed: 123456,
    totalLaps: 5,
    driverCount: 1,
    teamCount: 1
  });
  return {
    ...fixture,
    raceId: "race-test-001",
    createdAt: "2026-11-20T00:00:00.000Z",
    entrants: [{
      ...fixture.entrants[0],
      driverId: "driver-001",
      teamId: "team-001",
      driverNameSnapshot: "Test Driver",
      teamNameSnapshot: "Test Team",
      driverAttributes: driverAttributes as RaceStartSnapshot["entrants"][number]["driverAttributes"],
      carTeamAttributes: carTeamAttributes as RaceStartSnapshot["entrants"][number]["carTeamAttributes"]
    }]
  };
}

describe("Race Engine v1 attribute contract", () => {
  it("locks the initial catalog to 8 driver and 16 car/team attributes", () => {
    expect(DRIVER_ATTRIBUTE_DEFINITIONS).toHaveLength(8);
    expect(CAR_TEAM_ATTRIBUTE_DEFINITIONS).toHaveLength(16);
    expect(RACE_ATTRIBUTE_DEFINITIONS).toHaveLength(24);
    expect(new Set(RACE_ATTRIBUTE_DEFINITIONS.map((item) => item.id)).size).toBe(24);
  });

  it("preserves the explicitly confirmed risk direction for Mistake Rate", () => {
    expect(DRIVER_ATTRIBUTE_DEFINITIONS.find((item) => item.key === "mistake_rate")?.direction)
      .toBe("higher_is_riskier");
  });

  it("rejects missing, out-of-range, non-finite, and unknown attribute values", () => {
    expect(validateAttributeValues("driver", driverAttributes).valid).toBe(true);
    expect(validateAttributeValues("driver", { ...driverAttributes, race_pace: 101 }).valid).toBe(false);
    expect(validateAttributeValues("driver", { ...driverAttributes, race_pace: Number.NaN }).valid).toBe(false);
    const { race_pace: _ignored, ...missing } = driverAttributes;
    expect(validateAttributeValues("driver", missing).valid).toBe(false);
    expect(validateAttributeValues("driver", { ...driverAttributes, future_stat: 60 }).valid).toBe(false);
  });
});

describe("SeededRandom", () => {
  it("reproduces the same stream from the same seed", () => {
    const first = new SeededRandom(42);
    const second = new SeededRandom(42);
    expect(Array.from({ length: 20 }, () => first.nextUint32()))
      .toEqual(Array.from({ length: 20 }, () => second.nextUint32()));
  });

  it("restores the exact stream from a serialized state", () => {
    const original = new SeededRandom(98765);
    original.nextUint32();
    original.nextUint32();
    const restored = SeededRandom.restore(original.snapshot());
    expect(Array.from({ length: 10 }, () => original.nextUint32()))
      .toEqual(Array.from({ length: 10 }, () => restored.nextUint32()));
  });

  it("rejects invalid seeds and integer ranges", () => {
    expect(() => new SeededRandom(-1)).toThrow(RangeError);
    expect(() => new SeededRandom(1.5)).toThrow(RangeError);
    expect(() => new SeededRandom(0x1_0000_0000)).toThrow(RangeError);
    expect(() => new SeededRandom(1).nextInt(0)).toThrow(RangeError);
  });
});

describe("Race start snapshot validation", () => {
  it("accepts a versioned, complete race-start snapshot", () => {
    expect(validateRaceStartSnapshot(validSnapshot()).valid).toBe(true);
  });

  it("keeps legacy schema-v2 snapshots replayable while using the current schema for new starts", () => {
    const legacy = { ...validSnapshot(), schemaVersion: 2 as const };
    expect(validateRaceStartSnapshot(legacy).valid).toBe(true);
    expect(RACE_ENGINE_VERSION).toBe("0.6.0");
  });

  it("restores neutral v0.5 checkpoints without changing their historical engine version", () => {
    const current = validSnapshot();
    const legacy = {
      ...current,
      schemaVersion: 2 as const,
      engineVersion: "0.5.0",
      entrants: current.entrants.map(({ mentalityModifierPct: _modifier, ...entrant }) => entrant)
    };
    const checkpoint = new RaceSimulation(legacy).createCheckpoint();
    expect(checkpoint.engineVersion).toBe("0.5.0");
    const restored = RaceSimulation.restore(checkpoint, NEUTRAL_PERFORMANCE_MODEL);
    expect(restored.snapshot.schemaVersion).toBe(2);
    expect(restored.snapshot.engineVersion).toBe("0.5.0");
  });

  it("validates the frozen Caleris Mentality modifier without changing the 24 base attributes", () => {
    const snapshot = validSnapshot();
    const withModifier = {
      ...snapshot,
      entrants: snapshot.entrants.map((entrant) => ({ ...entrant, mentalityModifierPct: 3 }))
    };
    expect(validateRaceStartSnapshot(withModifier).valid).toBe(true);
    const invalid = {
      ...snapshot,
      entrants: snapshot.entrants.map((entrant) => ({ ...entrant, mentalityModifierPct: 3.01 }))
    };
    expect(validateRaceStartSnapshot(invalid).valid).toBe(false);
  });

  it("attaches server RPC values at race start and defaults unavailable drivers to neutral", () => {
    const snapshot = validSnapshot();
    const driverId = snapshot.entrants[0].driverId;
    const adapted = attachDriverMentalityModifiers(snapshot, {
      [driverId]: { available: true, modifier_pct: 2.5 }
    });
    expect(adapted.schemaVersion).toBe(3);
    expect(adapted.engineVersion).toBe("0.6.0");
    expect(adapted.entrants[0].mentalityModifierPct).toBe(2.5);

    const neutral = attachDriverMentalityModifiers(snapshot, {
      [driverId]: { available: false, modifier_pct: null }
    });
    expect(neutral.entrants[0].mentalityModifierPct).toBe(0);
    expect(() => attachDriverMentalityModifiers(snapshot, {
      [driverId]: { available: true, modifier_pct: 3.1 }
    })).toThrow(RangeError);
  });

  it("applies the approved -3% to +3% Mentality curve to segment time", () => {
    expect(applyMentalityModifierToSegmentTime(100_000, 3)).toBe(97_000);
    expect(applyMentalityModifierToSegmentTime(100_000, 0)).toBe(100_000);
    expect(applyMentalityModifierToSegmentTime(100_000, -3)).toBe(103_000);
    expect(() => applyMentalityModifierToSegmentTime(100_000, 3.01)).toThrow(RangeError);
    expect(() => applyMentalityModifierToSegmentTime(-1, 0)).toThrow(RangeError);
  });

  it("changes simulated segment duration using the frozen entrant Mentality snapshot", () => {
    const baseSnapshot = createSyntheticRaceFixture({
      seed: 8080,
      totalLaps: 1,
      driverCount: 1,
      teamCount: 1
    });
    const improvedSnapshot = {
      ...baseSnapshot,
      entrants: baseSnapshot.entrants.map((entrant) => ({ ...entrant, mentalityModifierPct: 3 }))
    };
    const baseSimulation = new RaceSimulation(baseSnapshot);
    const improvedSimulation = new RaceSimulation(improvedSnapshot);
    baseSimulation.advanceOneSegment();
    improvedSimulation.advanceOneSegment();
    const baseDuration = Number(baseSimulation.events.find((event) => event.type === "segment_completed")?.durationMs);
    const improvedDuration = Number(improvedSimulation.events.find((event) => event.type === "segment_completed")?.durationMs);
    expect(improvedDuration).toBeLessThan(baseDuration);
    expect(Math.abs(improvedDuration - baseDuration * 0.97)).toBeLessThanOrEqual(1);
  });

  it("creates a deep-frozen snapshot without retaining mutable input references", () => {
    const input = validSnapshot();
    const frozen = createImmutableRaceStartSnapshot(input);
    expect(frozen).not.toBe(input);
    expect(Object.isFrozen(frozen)).toBe(true);
    expect(Object.isFrozen(frozen.circuit)).toBe(true);
    expect(Object.isFrozen(frozen.circuit.segments)).toBe(true);
    expect(Object.isFrozen(frozen.circuit.layout)).toBe(true);
    expect(Object.isFrozen(frozen.entrants[0].driverAttributes)).toBe(true);
  });

  it("enforces the PRD maximum of 25 drivers per division", () => {
    expect(MAX_RACE_ENTRANTS).toBe(25);
    const snapshot = validSnapshot();
    const entrants = Array.from({ length: MAX_RACE_ENTRANTS + 1 }, (_, index) => ({
      ...snapshot.entrants[0],
      driverId: `driver-${index + 1}`,
      teamId: `team-${Math.floor(index / 2) + 1}`,
      driverNameSnapshot: `Driver ${index + 1}`,
      teamNameSnapshot: `Team ${Math.floor(index / 2) + 1}`,
      startingGridPosition: index + 1
    }));
    const result = validateRaceStartSnapshot({ ...snapshot, entrants });
    expect(result.valid).toBe(false);
    expect(result.errors).toContain("Race cannot contain more than 25 drivers in one division");
  });

  it("rejects duplicate drivers and unsupported schema versions", () => {
    const snapshot = validSnapshot();
    const invalid = {
      ...snapshot,
      schemaVersion: 99,
      entrants: [...snapshot.entrants, snapshot.entrants[0]]
    } as unknown as RaceStartSnapshot;
    const result = validateRaceStartSnapshot(invalid);
    expect(result.valid).toBe(false);
    expect(result.errors.some((error) => error.includes("schema version"))).toBe(true);
    expect(result.errors.some((error) => error.includes("unique"))).toBe(true);
  });

  it("rejects malformed circuit geometry and segments", () => {
    const snapshot = validSnapshot();
    const invalid = {
      ...snapshot,
      circuit: {
        ...snapshot.circuit,
        segments: snapshot.circuit.segments.map((segment, index) => index === 0 ? { ...segment, distanceMeters: 0 } : segment)
      }
    };
    expect(validateRaceStartSnapshot(invalid).valid).toBe(false);
  });
});
