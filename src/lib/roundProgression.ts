export type RoundProgressionSeries = {
  id: string;
  name: string;
  color: string;
  imageUrl: string | null;
  characterGender?: number | string | null;
  positions: Array<number | null>;
  points: Array<number | null>;
};

type Row = Record<string, any>;
type ProgressionInput = {
  divisionId: string;
  divisionKey?: string;
  rounds: Row[];
  roundPoints: Row[];
  registrations: Row[];
  members: Row[];
  teams: Row[];
  teamProfiles: Row[];
  resultEntries: Row[];
  raceResults: Row[];
};

const validColor = (value: unknown): value is string => typeof value === "string" && /^#[0-9a-f]{6}$/i.test(value);
const numberValue = (value: unknown) => Number.isFinite(Number(value)) ? Number(value) : 0;
const divisionMatches = (value: unknown, divisionKey: string) => {
  if (!divisionKey) return true;
  const actual = String(value || "").toLowerCase();
  const expected = divisionKey.toLowerCase();
  return actual.includes(expected) || expected.includes(actual);
};
const orderedRounds = (input: ProgressionInput) => input.rounds
  .filter((round) => String(round.season_division_id) === input.divisionId)
  .slice()
  .sort((a, b) => numberValue(a.round_number) - numberValue(b.round_number));
const pointsByRound = (rows: Row[], rounds: Row[]) => {
  const validIds = new Set(rounds.map((round) => String(round.id)));
  const map = new Map<string, Map<string, Row>>();
  rows.forEach((row) => {
    const roundId = String(row.round_id || "");
    const memberId = String(row.member_id || "");
    if (!validIds.has(roundId) || !memberId) return;
    const round = map.get(roundId) || new Map<string, Row>();
    round.set(memberId, row);
    map.set(roundId, round);
  });
  return map;
};
const hasRoundPoints = (rows: Map<string, Map<string, Row>>, roundId: string) => (rows.get(roundId)?.size || 0) > 0;
const isCompletedRound = (round: Row) => String(round.status || "").toLowerCase() === "closed"
  && String(round.race_lifecycle_status || "").toLowerCase() === "completed"
  && Boolean(round.processed_at);

export function buildDriverProgressionSeries(input: ProgressionInput): RoundProgressionSeries[] {
  const rounds = orderedRounds(input);
  if (!rounds.length) return [];
  const teamById = new Map(input.teams.map((team) => [String(team.id), team]));
  // Season registrations and round-point rows are the historical Driver roster.
  // Do not drop a Driver just because their current Team/division assignment changed or they are on hiatus.
  const driverIds = new Set(input.registrations
    .filter((registration) => String(registration.season_division_id) === input.divisionId)
    .map((registration) => String(registration.member_id)));
  input.roundPoints.forEach((row) => {
    if (rounds.some((round) => String(round.id) === String(row.round_id)) && row.member_id) driverIds.add(String(row.member_id));
  });
  const memberById = new Map(input.members.map((member) => [String(member.id), member]));
  const latestRoundTeamByDriver = new Map<string, string>();
  const pointNameByDriver = new Map<string, string>();
  const rowsByRoundForIdentity = pointsByRound(input.roundPoints, rounds);
  const entryByRoundMemberForIdentity = new Map<string, Row>();
  input.resultEntries.forEach((entry) => {
    if (rounds.some((round) => String(round.id) === String(entry.round_id)) && entry.member_id) {
      entryByRoundMemberForIdentity.set(String(entry.round_id) + ":" + String(entry.member_id), entry);
    }
  });
  rounds.forEach((round) => {
    const roundId = String(round.id);
    rowsByRoundForIdentity.get(roundId)?.forEach((row, memberId) => {
      const entry = entryByRoundMemberForIdentity.get(roundId + ":" + memberId);
      const teamId = String(entry?.team_id || row.team_id_snapshot || "");
      if (teamId) latestRoundTeamByDriver.set(memberId, teamId);
      if (row.driver_name_snapshot || entry?.driver_name_snapshot) pointNameByDriver.set(memberId, String(row.driver_name_snapshot || entry?.driver_name_snapshot));
    });
  });
  const drivers = [...driverIds].map((id) => {
    const member = memberById.get(id);
    const teamId = String(member?.team_id || latestRoundTeamByDriver.get(id) || "");
    const team = teamById.get(teamId);
    const name = String(member?.character_name || pointNameByDriver.get(id) || "Driver");
    return {
      id,
      name,
      color: validColor(team?.main_color) ? team.main_color : "#8b929b",
      imageUrl: null,
      characterGender: member?.gender ?? member?.character_gender ?? null,
    };
  }).sort((a, b) => a.name.localeCompare(b.name));
  if (!drivers.length) return [];

  const rowsByRound = pointsByRound(input.roundPoints, rounds);
  const winsByRound = new Map<string, Set<string>>();
  input.raceResults.forEach((result) => {
    const roundId = String(result.round_id || "");
    const winnerId = String(result.winner_member_id || "");
    if (!rounds.some((round) => String(round.id) === roundId) || !winnerId) return;
    const winners = winsByRound.get(roundId) || new Set<string>();
    winners.add(winnerId);
    winsByRound.set(roundId, winners);
  });

  const totals = new Map(drivers.map((driver) => [driver.id, 0]));
  const wins = new Map(drivers.map((driver) => [driver.id, 0]));
  const positions = new Map(drivers.map((driver) => [driver.id, [] as Array<number | null>]));
  const pointHistory = new Map(drivers.map((driver) => [driver.id, [] as Array<number | null>]));

  rounds.forEach((round) => {
    const roundId = String(round.id);
    const roundRows = rowsByRound.get(roundId);
    if (!isCompletedRound(round) || !hasRoundPoints(rowsByRound, roundId)) {
      drivers.forEach((driver) => {
        positions.get(driver.id)!.push(null);
        pointHistory.get(driver.id)!.push(null);
      });
      return;
    }
    drivers.forEach((driver) => {
      const earned = numberValue(roundRows?.get(driver.id)?.points_total);
      totals.set(driver.id, (totals.get(driver.id) || 0) + earned);
      pointHistory.get(driver.id)!.push(totals.get(driver.id)!);
      if (winsByRound.get(roundId)?.has(driver.id)) wins.set(driver.id, (wins.get(driver.id) || 0) + 1);
    });
    const ranked = drivers.slice().sort((a, b) =>
      (totals.get(b.id)! - totals.get(a.id)!) ||
      (wins.get(a.id)! - wins.get(b.id)!) ||
      a.name.localeCompare(b.name)
    );
    const rankById = new Map(ranked.map((driver, index) => [driver.id, index + 1]));
    drivers.forEach((driver) => positions.get(driver.id)!.push(rankById.get(driver.id) || null));
  });

  return drivers.map((driver) => ({
    ...driver,
    positions: positions.get(driver.id)!,
    points: pointHistory.get(driver.id)!,
  }));
}

export function buildTeamProgressionSeries(input: ProgressionInput): RoundProgressionSeries[] {
  const rounds = orderedRounds(input);
  if (!rounds.length) return [];
  const validRoundIds = new Set(rounds.map((round) => String(round.id)));
  const profileByTeam = new Map(input.teamProfiles.map((profile) => [String(profile.team_id), profile]));
  const teamById = new Map<string, Row>();
  input.teams.filter((team) => divisionMatches(team.division_key, input.divisionKey || "")).forEach((team) => {
    teamById.set(String(team.id), team);
  });
  input.resultEntries.forEach((entry) => {
    if (!validRoundIds.has(String(entry.round_id)) || !entry.team_id) return;
    const id = String(entry.team_id);
    if (!teamById.has(id)) teamById.set(id, { id, name: entry.team_name_snapshot || "Team" });
  });
  input.roundPoints.forEach((row) => {
    if (!validRoundIds.has(String(row.round_id)) || !row.team_id_snapshot) return;
    const id = String(row.team_id_snapshot);
    if (!teamById.has(id)) teamById.set(id, { id, name: row.team_name_snapshot || "Team" });
  });
  const teams = [...teamById.values()].map((team) => {
    const profile = profileByTeam.get(String(team.id));
    const color = validColor(team.main_color) ? team.main_color : validColor(profile?.main_color) ? profile.main_color : "#8b929b";
    return {
      id: String(team.id),
      name: String(team.name || profile?.team_name_snapshot || "Team"),
      color,
      imageUrl: typeof profile?.logo_url === "string" ? profile.logo_url : null,
    };
  }).sort((a, b) => a.name.localeCompare(b.name));
  if (!teams.length) return [];

  const rowsByRound = pointsByRound(input.roundPoints, rounds);
  const entryByRoundMember = new Map<string, Row>();
  input.resultEntries.forEach((entry) => {
    const key = String(entry.round_id || "") + ":" + String(entry.member_id || "");
    if (validRoundIds.has(String(entry.round_id)) && entry.member_id) entryByRoundMember.set(key, entry);
  });
  const totals = new Map(teams.map((team) => [team.id, 0]));
  const positions = new Map(teams.map((team) => [team.id, [] as Array<number | null>]));
  const pointHistory = new Map(teams.map((team) => [team.id, [] as Array<number | null>]));

  rounds.forEach((round) => {
    const roundId = String(round.id);
    const roundRows = rowsByRound.get(roundId);
    if (!isCompletedRound(round) || !hasRoundPoints(rowsByRound, roundId)) {
      teams.forEach((team) => {
        positions.get(team.id)!.push(null);
        pointHistory.get(team.id)!.push(null);
      });
      return;
    }
    const roundTeamPoints = new Map<string, number>();
    roundRows?.forEach((row, memberId) => {
      const entry = entryByRoundMember.get(roundId + ":" + memberId);
      // Team attribution must come from the race-entry snapshot or the historical standings snapshot.
      // Never assign old points to a driver's current team when the round snapshot is missing.
      const teamId = String(entry?.team_id || row.team_id_snapshot || "");
      if (!teamId || !totals.has(teamId)) return;
      roundTeamPoints.set(teamId, (roundTeamPoints.get(teamId) || 0) + numberValue(row.points_total));
    });
    teams.forEach((team) => {
      totals.set(team.id, (totals.get(team.id) || 0) + (roundTeamPoints.get(team.id) || 0));
      pointHistory.get(team.id)!.push(totals.get(team.id)!);
    });
    const ranked = teams.slice().sort((a, b) =>
      (totals.get(b.id)! - totals.get(a.id)!) || a.name.localeCompare(b.name)
    );
    const rankById = new Map(ranked.map((team, index) => [team.id, index + 1]));
    teams.forEach((team) => positions.get(team.id)!.push(rankById.get(team.id) || null));
  });

  return teams.map((team) => ({
    ...team,
    positions: positions.get(team.id)!,
    points: pointHistory.get(team.id)!,
  }));
}
