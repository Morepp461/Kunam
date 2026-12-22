import { describe, expect, it } from "vitest";
import { RACE_ATTRIBUTE_DEFINITIONS } from "./attributes";
import { createCalibratedPerformanceModel } from "./calibration";
import type { RacePhysicsCalibrationProfile } from "./calibration";
import type { RaceEntrantSnapshot } from "./contracts";
import type { SegmentPerformanceContext } from "./simulation";
import { createIncidentModel } from "./incidents";
import type { IncidentCalibrationProfile } from "./incidents";
import { createSyntheticRaceFixture } from "./synthetic-fixture";
import { RaceSimulation } from "./simulation";
import { createRaceEngineTestModels } from "./test-profiles";
import { createInitialTyreState, advanceTyreState } from "./tyres";

const attributes = Object.fromEntries(RACE_ATTRIBUTE_DEFINITIONS.map(({ id }) => {
  if (id === "driver.aggression") return [id, { overtake_advantage_per_point: 0.01 }];
  if (id === "driver.mistake_rate") return [id, { mistake_probability_per_point: 0.001 }];
  if (id === "car_team.reliability") return [id, { mechanical_failure_probability_per_point: -0.001 }];
  if (id === "car_team.drs_efficiency") return [id, { drs_pace_ms_per_point: -1 }];
  if (id === "car_team.ers_efficiency") return [id, { ers_efficiency_per_point: -2 }];
  return [id, { segment_pace_ms_per_point: -0.001 }];
}));

const profile: RacePhysicsCalibrationProfile = {
  schemaVersion: 2,
  attributeSchemaVersion: 1,
  id: "environment-coupling-test",
  version: "1.0.0-test",
  baselineAttributeValue: 50,
  battleDetectionGapMs: 0,
  attributes,
  hqEffects: {},
  environmentalEffects: {
    tyreGripLossMsPerGripPoint: 0.2,
    weatherGripLossMsPerGripPoint: 0.3
  }
};

const entrant: RaceEntrantSnapshot = {
  driverId: "driver-1",
  teamId: "team-1",
  driverNameSnapshot: "Test Driver",
  teamNameSnapshot: "Test Team",
  driverAttributes: {
    race_pace: 50, qualifying_pace: 50, experience: 50, aggression: 50,
    defensive_strength: 50, overtake_skill: 50, mistake_rate: 50, tyre_management: 50
  },
  carTeamAttributes: {
    race_pace: 50, qualifying_pace: 50, engine_power: 50, aero_power: 50,
    low_speed_corners: 50, high_speed_corners: 50, traction: 50, mechanical_grip: 50,
    team_tyre_management: 50, strategy_quality: 50, team_morale: 50, reliability: 50,
    car_tyre_wear: 50, pit_stop_efficiency: 50, drs_efficiency: 60, ers_efficiency: 60
  },
  hqEffects: {}
};

const segment = {
  id: "segment-1",
  sectorNumber: 1,
  distanceMeters: 1000,
  gripFactor: 1,
  lowSpeedDemand: 0,
  highSpeedDemand: 0,
  tractionDemand: 0,
  drsAvailable: true,
  ersAvailable: true
};

const tyreState = {
  compound: "soft" as const,
  wearPercent: 0,
  distanceDrivenMeters: 0,
  surfaceTempC: 90,
  carcassTempC: 90,
  gripPercent: 100
};

const weatherState = {
  trackWaterDepthMm: 0,
  trackWetness: 0,
  gripPercent: 100,
  airTempC: 20,
  surfaceTempC: 20,
  relativeHumidityPercent: 50,
  rainfallMmPerHour: 0,
  windSpeedMps: 0,
  windDirectionDeg: 0,
  visibilityMeters: 10000
};

function context(overrides: Partial<SegmentPerformanceContext> = {}): SegmentPerformanceContext {
  return {
    entrant,
    lapNumber: 1,
    segmentIndex: 0,
    segmentDistanceMeters: 1000,
    segment,
    baseSegmentTimeMs: 60000,
    tyreState,
    weatherState,
    ...overrides
  };
}

describe("calibrated environmental and deployment effects", () => {
  const model = createCalibratedPerformanceModel(profile);

  it("applies tyre grip loss to segment pace using an explicit calibrated channel", () => {
    const adjustment = model.calculateAdjustmentMs(context({
      tyreState: { ...tyreState, gripPercent: 80 }
    }));
    expect(adjustment).toBeCloseTo(4, 8);
  });

  it("applies weather grip loss to segment pace using an explicit calibrated channel", () => {
    const adjustment = model.calculateAdjustmentMs(context({
      weatherState: { ...weatherState, gripPercent: 70 }
    }));
    expect(adjustment).toBeCloseTo(9, 8);
  });

  it("propagates tyre surface temperature through wear and grip into segment pace", () => {
    const snapshot = createSyntheticRaceFixture({ seed: 21, driverCount: 1, teamCount: 1, totalLaps: 2 });
    const tyreModel = createRaceEngineTestModels(snapshot).tyreModel;
    const initial = createInitialTyreState("soft", 0.05, 90, 85, tyreModel.profile);
    const sharedInput = {
      segmentDistanceMeters: 1000,
      carcassTempC: 85,
      trackWetness: 0.05,
      surfaceAbrasion: 0.4,
      loadFactor: 0.6,
      driverTyreManagement: 50,
      teamTyreManagement: 50,
      carTyreWear: 50
    };
    const coldTyres = advanceTyreState(initial, { ...sharedInput, surfaceTempC: 20 }, tyreModel.profile);
    const optimalTyres = advanceTyreState(initial, { ...sharedInput, surfaceTempC: 90 }, tyreModel.profile);

    expect(coldTyres.wearPercent).toBeGreaterThan(optimalTyres.wearPercent);
    expect(coldTyres.gripPercent).toBeLessThan(optimalTyres.gripPercent);
    expect(model.calculateAdjustmentMs(context({ tyreState: coldTyres })))
      .toBeGreaterThan(model.calculateAdjustmentMs(context({ tyreState: optimalTyres })));
  });

  it("uses the explicitly calibrated circuit grip factor in segment pace", () => {
    expect(model.calculateAdjustmentMs(context({
      segment: { ...segment, gripFactor: 0.8 }
    }))).toBeCloseTo(2, 8);
    expect(model.calculateAdjustmentMs(context({
      segment: { ...segment, gripFactor: 1.2 }
    }))).toBeCloseTo(-2, 8);
  });

  it("does not mistake DRS/ERS circuit availability for active deployment", () => {
    expect(model.calculateAdjustmentMs(context())).toBe(0);
  });

  it("applies DRS and ERS attribute effects only when explicit runtime state is active", () => {
    expect(model.calculateAdjustmentMs(context({ drsActive: true, ersActive: true }))).toBe(-30);
  });

  it("rejects DRS activation outside an available circuit segment", () => {
    expect(() => model.calculateAdjustmentMs(context({
      segment: { ...segment, drsAvailable: false },
      drsActive: true
    }))).toThrow(/DRS cannot be active/);
  });

  it("rejects ERS deployment without an explicit circuit capability", () => {
    expect(() => model.calculateAdjustmentMs(context({
      segment: { ...segment, ersAvailable: false },
      ersActive: true
    }))).toThrow(/ERS cannot be active/);
  });

  it("rejects negative environmental coefficients", () => {
    expect(() => createCalibratedPerformanceModel({
      ...profile,
      environmentalEffects: { tyreGripLossMsPerGripPoint: -0.1 }
    })).toThrow(/environmentalEffects.tyreGripLossMsPerGripPoint/);
  });
});

describe("incident facts without an optional race-control profile", () => {
  it("persists incidents and retirement outcomes even when race control is not configured", () => {
    const incidents: IncidentCalibrationProfile["incidents"] = {
      spin: { baseRatePerKm: 0, attributeRatePerPoint: {}, timeLossMs: 1000 },
      off_track: { baseRatePerKm: 0, attributeRatePerPoint: {}, timeLossMs: 1000 },
      collision: { baseRatePerKm: 0, attributeRatePerPoint: {}, timeLossMs: 1000 },
      crash: { baseRatePerKm: 0, attributeRatePerPoint: {}, timeLossMs: 1000 },
      mechanical_failure: { baseRatePerKm: 0, attributeRatePerPoint: {}, timeLossMs: 1000 },
      engine_failure: { baseRatePerKm: 100, attributeRatePerPoint: {}, timeLossMs: 1000, retiresDriver: true }
    };
    const incidentModel = createIncidentModel({
      schemaVersion: 1,
      id: "incident-without-control-test",
      version: "1.0.0-test",
      baselineAttributeValue: 50,
      maximumRatePerKm: 100,
      incidents
    });
    const simulation = new RaceSimulation(
      createSyntheticRaceFixture({ seed: 17, driverCount: 1, teamCount: 1, totalLaps: 1 }),
      { incidentModel }
    );

    const result = simulation.advanceOneSegment();
    expect(result.eventsAdded.some((event) => event.type === "incident" && event.incidentType === "engine_failure")).toBe(true);
    expect(result.eventsAdded.some((event) => event.type === "driver_retired" && event.incidentType === "engine_failure")).toBe(true);
    expect(result.eventsAdded.some((event) => event.type === "race_control")).toBe(false);
    expect(simulation.entrantStates[0].retired).toBe(true);
  });
});
