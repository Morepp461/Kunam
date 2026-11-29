import { describe, expect, it } from "vitest";
import { buildDriverProgressionSeries, buildTeamProgressionSeries, buildRoundProgressionSlots, sortProgressionSeriesByLatestPosition } from "../../src/lib/roundProgression";
import { buildDriverCharacterInput } from "../../src/lib/driverCharacter";

const rounds = [
  { id: "p-r1", season_division_id: "premio", round_number: 1, status: "closed", race_lifecycle_status: "completed", processed_at: "2026-11-01T00:00:00Z" },
  { id: "p-r2", season_division_id: "premio", round_number: 2, status: "closed", race_lifecycle_status: "completed", processed_at: "2026-11-02T00:00:00Z" },
  { id: "z-r1", season_division_id: "zwei", round_number: 1, status: "closed", race_lifecycle_status: "completed", processed_at: "2026-11-01T00:00:00Z" },
];
const registrations = [
  { season_division_id: "premio", member_id: "d1", is_hiatus: false },
  { season_division_id: "premio", member_id: "d2", is_hiatus: false },
  { season_division_id: "premio", member_id: "d3", is_hiatus: true },
];
const members = [
  { id: "d1", role: "Driver", character_name: "Alpha", team_id: "t1", avatar_url: "https://profile.test/alpha.jpg" },
  { id: "d2", role: "Driver", character_name: "Bravo", team_id: "t2" },
  { id: "d3", role: "Driver", character_name: "Charlie", team_id: "t1" },
];
const teams = [
  { id: "t1", name: "Team One", division_key: "premio", main_color: "#aa0000" },
  { id: "t2", name: "Team Two", division_key: "premio", main_color: "#0000aa" },
  { id: "t3", name: "Team Three", division_key: "premio", main_color: "#aaaa00" },
  { id: "tz", name: "Zwei Team", division_key: "zwei", main_color: "#00aa00" },
];
const resultEntries = [
  { round_id: "p-r1", member_id: "d1", team_id: "t1" },
  { round_id: "p-r1", member_id: "d2", team_id: "t2" },
  { round_id: "p-r2", member_id: "d1", team_id: "t2" },
  { round_id: "p-r2", member_id: "d2", team_id: "t2" },
];
const roundPoints = [
  { round_id: "p-r1", member_id: "d1", points_total: 10 },
  { round_id: "p-r1", member_id: "d2", points_total: 8 },
  { round_id: "p-r2", member_id: "d1", points_total: 2 },
  { round_id: "p-r2", member_id: "d2", points_total: 12 },
  { round_id: "z-r1", member_id: "d3", points_total: 25 },
];

describe("round progression reconstruction", () => {
  it("sorts identity labels by latest plotted rank, not source/name order", () => {
    const unsorted = [
      { id: "d13", name: "Admin Driver", color: "#111111", imageUrl: null, positions: [13, 13], points: [0, 0] },
      { id: "d1", name: "Aiden Mercer", color: "#111111", imageUrl: null, positions: [2, 1], points: [10, 20] },
      { id: "d11", name: "Enzo Moreau", color: "#111111", imageUrl: null, positions: [1, 11], points: [20, 20] },
      { id: "d2", name: "Bravo", color: "#111111", imageUrl: null, positions: [3, 2], points: [5, 15] },
      { id: "d-empty", name: "Future Driver", color: "#111111", imageUrl: null, positions: [null, null], points: [null, null] },
    ];
    expect(sortProgressionSeriesByLatestPosition(unsorted).map((item) => item.id))
      .toEqual(["d1", "d2", "d11", "d13", "d-empty"]);
  });

  it("uses the latest non-null rank when the final round slot is still blank", () => {
    const unsorted = [
      { id: "d2", name: "Bravo", color: "#111111", imageUrl: null, positions: [2, null], points: [10, null] },
      { id: "d1", name: "Alpha", color: "#111111", imageUrl: null, positions: [1, null], points: [20, null] },
    ];
    expect(sortProgressionSeriesByLatestPosition(unsorted).map((item) => item.id)).toEqual(["d1", "d2"]);
  });


  it("always returns 25 ordered round slots and preserves scheduled rounds", () => {
    const slots = buildRoundProgressionSlots([rounds[0]], "premio");
    expect(slots).toHaveLength(25);
    expect(slots.map((round) => round.round_number)).toEqual(Array.from({ length: 25 }, (_, index) => index + 1));
    expect(slots[0].id).toBe("p-r1");
    expect(slots[1].id).toBe("pending-premio-r2");
    expect(slots[1].status).toBe("scheduled");
    expect(slots[24].id).toBe("pending-premio-r25");
  });


  it("builds stable in-game Ara3D character identity without reading profile-photo fields", () => {
    const first = buildDriverCharacterInput({ id: "d1", name: "Alpha", avatar_url: "https://profile.test/one.jpg" });
    const second = buildDriverCharacterInput({ id: "d1", name: "Alpha", avatar_url: "https://profile.test/two.jpg" });
    expect(first).toEqual(second);
    expect(first.params.name).toBe("Alpha");
    expect(first.params.outfitTint).toBe("#8b202b");
  });


  it("calculates Driver positions against all 25 fixed round slots", () => {
    const slots = buildRoundProgressionSlots([rounds[0]], "premio");
    const series = buildDriverProgressionSeries({
      divisionId: "premio", divisionKey: "premio", rounds: slots, roundPoints, registrations, members, teams,
      teamProfiles: [], resultEntries, raceResults: [],
    });
    expect(series.find((item) => item.id === "d1")?.positions).toEqual([1, ...Array(24).fill(null)]);
  });

  it("builds cumulative Driver positions from per-round points and isolates divisions", () => {
    const series = buildDriverProgressionSeries({
      divisionId: "premio", divisionKey: "premio", rounds, roundPoints, registrations, members, teams,
      teamProfiles: [], resultEntries, raceResults: [],
    });
    expect(series.map((item) => item.id)).toEqual(["d1", "d2", "d3"]);
    expect(series.find((item) => item.id === "d1")?.points).toEqual([10, 12]);
    expect(series.find((item) => item.id === "d1")?.imageUrl).toBeNull();
    expect(series.find((item) => item.id === "d1")?.positions).toEqual([1, 2]);
    expect(series.find((item) => item.id === "d2")?.positions).toEqual([2, 1]);
    expect(series.find((item) => item.id === "d3")?.positions).toEqual([3, 3]);
  });


  it("recalculates later positions when an earlier round result is corrected", () => {
    const correctedPoints = roundPoints.map((row) =>
      row.round_id === "p-r2" && row.member_id === "d2" ? { ...row, points_total: 1 } : row
    );
    const series = buildDriverProgressionSeries({
      divisionId: "premio", divisionKey: "premio", rounds, roundPoints: correctedPoints, registrations, members, teams,
      teamProfiles: [], resultEntries, raceResults: [],
    });
    expect(series.find((item) => item.id === "d1")?.positions).toEqual([1, 1]);
    expect(series.find((item) => item.id === "d2")?.positions).toEqual([2, 2]);
  });

  it("uses the same Driver tie-break ordering as the official standings", () => {
    const tiedPoints = [
      { round_id: "p-r1", member_id: "d1", points_total: 10 },
      { round_id: "p-r1", member_id: "d2", points_total: 10 },
    ];
    const series = buildDriverProgressionSeries({
      divisionId: "premio", divisionKey: "premio", rounds: [rounds[0]], roundPoints: tiedPoints, registrations, members, teams,
      teamProfiles: [], resultEntries, raceResults: [{ round_id: "p-r1", winner_member_id: "d2" }],
    });
    expect(series.find((item) => item.id === "d1")?.positions).toEqual([1]);
    expect(series.find((item) => item.id === "d2")?.positions).toEqual([2]);
  });



  it("uses alphabetical character-name order when points and wins are tied", () => {
    const tiedPoints = [
      { round_id: "p-r1", member_id: "d1", points_total: 10 },
      { round_id: "p-r1", member_id: "d2", points_total: 10 },
    ];
    const series = buildDriverProgressionSeries({
      divisionId: "premio", divisionKey: "premio", rounds: [rounds[0]], roundPoints: tiedPoints,
      registrations, members, teams, teamProfiles: [], resultEntries, raceResults: [],
    });
    expect(series.find((item) => item.id === "d1")?.positions).toEqual([1]);
    expect(series.find((item) => item.id === "d2")?.positions).toEqual([2]);
  });

  it("keeps positions blank until the round is officially processed", () => {
    const unprocessed = [{ ...rounds[0], status: "scheduled", race_lifecycle_status: "scheduled", processed_at: null }];
    const series = buildDriverProgressionSeries({
      divisionId: "premio", divisionKey: "premio", rounds: unprocessed, roundPoints: [roundPoints[0]], registrations, members, teams,
      teamProfiles: [], resultEntries, raceResults: [],
    });
    expect(series.find((item) => item.id === "d1")?.positions).toEqual([null]);
  });

  it("attributes Team points to the historical team on each race entry", () => {
    const series = buildTeamProgressionSeries({
      divisionId: "premio", divisionKey: "premio", rounds, roundPoints, registrations, members, teams,
      teamProfiles: [{ team_id: "t1", logo_url: "https://assets.test/team-one.webp" }], resultEntries, raceResults: [],
    });
    expect(series.map((item) => item.id)).toEqual(["t1", "t3", "t2"]);
    expect(series.find((item) => item.id === "t1")?.points).toEqual([10, 10]);
    expect(series.find((item) => item.id === "t2")?.points).toEqual([8, 22]);
    expect(series.find((item) => item.id === "t3")?.points).toEqual([0, 0]);
    expect(series.find((item) => item.id === "t3")?.positions).toEqual([3, 3]);
    expect(series.find((item) => item.id === "t1")?.imageUrl).toBe("https://assets.test/team-one.webp");
    expect(series.find((item) => item.id === "t1")?.color).toBe("#aa0000");
  });

  it("does not assign a driver's old points to their current team without a round snapshot", () => {
    const series = buildTeamProgressionSeries({
      divisionId: "premio", divisionKey: "premio", rounds: [rounds[0]], roundPoints: [roundPoints[0]],
      registrations, members, teams, teamProfiles: [], resultEntries: [], raceResults: [],
    });
    expect(series.find((item) => item.id === "t1")?.points).toEqual([0]);
  });

  it("leaves future rounds blank instead of fabricating positions", () => {
    const series = buildDriverProgressionSeries({
      divisionId: "premio", divisionKey: "premio", rounds, roundPoints: [roundPoints[0]], registrations, members, teams,
      teamProfiles: [], resultEntries, raceResults: [],
    });
    expect(series.find((item) => item.id === "d1")?.positions).toEqual([1, null]);
  });
});
