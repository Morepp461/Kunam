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
  rounds: Row[];
  roundPoints: Row[];
  members: Row[];
  teams: Row[];
  teamProfiles: Row[];
  resultEntries: Row[];
  raceResults: Row[];
};

const validColor = (value: unknown): value is string => typeof value === "string" && /^#[0-9a-f]{6}$/i.test(value);
const numberValue = (value: unknown) => Number.isFinite(Number(value)) ? Number(value) : 0;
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

const entryMapForRounds = (entries: Row[], rounds: Row[]) => {
  const validIds = new Set(rounds.map((round) => String(round.id)));
  const map = new Map<string, Row>();
  entries.forEach((entry) => {
    if (validIds.has(String(entry.round_id)) && entry.member_id) {
      map.set(String(entry.round_id) + ":" + String(entry.member_id), entry);
    }
  });
  return map;
};

export function buildDriverProgressionSeries(input: ProgressionInput): RoundProgressionSeries[] {
  const rounds = orderedRounds(input);
  if (!rounds.length) return [];
  const rowsByRound = pointsByRound(input.roundPoints, rounds);
  const entryByRoundMember = entryMapForRounds(input.resultEntries, rounds);
  const memberById = new Map(input.members.map((member) => [String(member.id), member]));
  const teamById = new Map(input.teams.map((team) => [String(team.id), team]));
  const firstSeenRound = new Map<string, number>();
  const pointNameByDriver = new Map<string, string>();
  const latestRoundTeamByDriver = new Map<string, string>();

  rounds.forEach((round, roundIndex) => {
    const roundId = String(round.id);
    if (!isCompletedRound(round) || !hasRoundPoints(rowsByRound, roundId)) return;
    rowsByRound.get(roundId)?.forEach((row, memberId) => {
      if (!firstSeenRound.has(memberId)) firstSeenRound.set(memberId, roundIndex);
      const entry = entryByRoundMember.get(roundId + ":" + memberId);
      const teamId = String(entry?.team_id || row.team_id_snapshot || "");
      if (teamId) latestRoundTeamByDriver.set(memberId, teamId);
      if (row.driver_name_snapshot || entry?.driver_name_snapshot) {
        pointNameByDriver.set(memberId, String(row.driver_name_snapshot || entry?.driver_name_snapshot));
      }
    });
  });

  const drivers = [...firstSeenRound.keys()].map((id) => {
    const member = memberById.get(id);
    const team = teamById.get(String(member?.team_id || latestRoundTeamByDriver.get(id) || ""));
    return {
      id,
      name: String(member?.character_name || pointNameByDriver.get(id) || "Driver"),
      color: validColor(team?.main_color) ? team.main_color : "#8b929b",
      imageUrl: null,
      characterGender: member?.gender ?? member?.character_gender ?? null,
      firstSeen: firstSeenRound.get(id)!,
    };
  }).sort((a, b) => a.name.localeCompare(b.name));
  if (!drivers.length) return [];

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

  rounds.forEach((round, roundIndex) => {
    const roundId = String(round.id);
    const roundRows = rowsByRound.get(roundId);
    if (!isCompletedRound(round) || !hasRoundPoints(rowsByRound, roundId)) {
      drivers.forEach((driver) => {
        positions.get(driver.id)!.push(null);
        pointHistory.get(driver.id)!.push(null);
      });
      return;
    }
    const eligible = drivers.filter((driver) => driver.firstSeen <= roundIndex);
    eligible.forEach((driver) => {
      const earned = numberValue(roundRows?.get(driver.id)?.points_total);
      totals.set(driver.id, (totals.get(driver.id) || 0) + earned);
      if (winsByRound.get(roundId)?.has(driver.id)) wins.set(driver.id, (wins.get(driver.id) || 0) + 1);
      pointHistory.get(driver.id)!.push(totals.get(driver.id)!);
    });
    const ranked = eligible.slice().sort((a, b) =>
      (totals.get(b.id)! - totals.get(a.id)!) ||
      (wins.get(a.id)! - wins.get(b.id)!) ||
      a.name.localeCompare(b.name)
    );
    const rankById = new Map(ranked.map((driver, index) => [driver.id, index + 1]));
    drivers.forEach((driver) => positions.get(driver.id)!.push(
      driver.firstSeen <= roundIndex ? rankById.get(driver.id) || null : null
    ));
  });

  return drivers.map((driver) => ({
    id: driver.id,
    name: driver.name,
    color: driver.color,
    imageUrl: null,
    characterGender: driver.characterGender,
    positions: positions.get(driver.id)!,
    points: pointHistory.get(driver.id)!,
  }));
}

export function buildTeamProgressionSeries(input: ProgressionInput): RoundProgressionSeries[] {
  const rounds = orderedRounds(input);
  if (!rounds.length) return [];
  const rowsByRound = pointsByRound(input.roundPoints, rounds);
  const entryByRoundMember = entryMapForRounds(input.resultEntries, rounds);
  const teamById = new Map(input.teams.map((team) => [String(team.id), team]));
  const profileByTeam = new Map(input.teamProfiles.map((profile) => [String(profile.team_id), profile]));
  const firstSeenRound = new Map<string, number>();
  const snapshotNameByTeam = new Map<string, string>();

  rounds.forEach((round, roundIndex) => {
    const roundId = String(round.id);
    if (!isCompletedRound(round) || !hasRoundPoints(rowsByRound, roundId)) return;
    rowsByRound.get(roundId)?.forEach((row, memberId) => {
      const entry = entryByRoundMember.get(roundId + ":" + memberId);
      const teamId = String(entry?.team_id || row.team_id_snapshot || "");
      if (!teamId) return;
      if (!firstSeenRound.has(teamId)) firstSeenRound.set(teamId, roundIndex);
      const snapshotName = entry?.team_name_snapshot || row.team_name_snapshot;
      if (snapshotName) snapshotNameByTeam.set(teamId, String(snapshotName));
    });
  });

  const teams = [...firstSeenRound.keys()].map((id) => {
    const team = teamById.get(id);
    const profile = profileByTeam.get(id);
    return {
      id,
      name: String(team?.name || snapshotNameByTeam.get(id) || "Team"),
      color: validColor(team?.main_color) ? team.main_color : validColor(profile?.main_color) ? profile.main_color : "#8b929b",
      imageUrl: typeof profile?.logo_url === "string" ? profile.logo_url : null,
      firstSeen: firstSeenRound.get(id)!,
    };
  }).sort((a, b) => a.name.localeCompare(b.name));
  if (!teams.length) return [];

  const totals = new Map(teams.map((team) => [team.id, 0]));
  const positions = new Map(teams.map((team) => [team.id, [] as Array<number | null>]));
  const pointHistory = new Map(teams.map((team) => [team.id, [] as Array<number | null>]));

  rounds.forEach((round, roundIndex) => {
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
      // Team attribution comes from the historical race-entry or standings snapshot, never the current roster.
      const teamId = String(entry?.team_id || row.team_id_snapshot || "");
      if (!teamId || !totals.has(teamId)) return;
      roundTeamPoints.set(teamId, (roundTeamPoints.get(teamId) || 0) + numberValue(row.points_total));
    });
    const eligible = teams.filter((team) => team.firstSeen <= roundIndex);
    eligible.forEach((team) => {
      totals.set(team.id, (totals.get(team.id) || 0) + (roundTeamPoints.get(team.id) || 0));
      pointHistory.get(team.id)!.push(totals.get(team.id)!);
    });
    const ranked = eligible.slice().sort((a, b) =>
      (totals.get(b.id)! - totals.get(a.id)!) || a.name.localeCompare(b.name)
    );
    const rankById = new Map(ranked.map((team, index) => [team.id, index + 1]));
    teams.forEach((team) => positions.get(team.id)!.push(
      team.firstSeen <= roundIndex ? rankById.get(team.id) || null : null
    ));
  });

  return teams.map((team) => ({
    id: team.id,
    name: team.name,
    color: team.color,
    imageUrl: team.imageUrl,
    positions: positions.get(team.id)!,
    points: pointHistory.get(team.id)!,
  }));
}
