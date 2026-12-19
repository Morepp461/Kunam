export type RoundProgressionSeries = {
  id: string;
  name: string;
  color: string;
  imageUrl: string | null;
  characterGender?: number | string | null;
  isAI?: boolean;
  positions: Array<number | null>;
  points: Array<number | null>;
};

type Row = Record<string, any>;
type ProgressionInput = {
  divisionId: string;
  divisionKey?: string;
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

export function buildRoundProgressionSlots(rounds: Row[], divisionId: string): Row[] {
  const actualByNumber = new Map<number, Row>();
  rounds.forEach((round) => {
    if (String(round.season_division_id) !== divisionId) return;
    const roundNumber = numberValue(round.round_number);
    if (Number.isInteger(roundNumber) && roundNumber >= 1 && roundNumber <= 25) actualByNumber.set(roundNumber, round);
  });
  return Array.from({ length: 25 }, (_, index) => {
    const roundNumber = index + 1;
    return actualByNumber.get(roundNumber) || {
      id: "pending-" + divisionId + "-r" + roundNumber,
      season_division_id: divisionId,
      round_number: roundNumber,
      status: "scheduled",
      race_lifecycle_status: "scheduled",
      processed_at: null,
    };
  });
}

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
  const teamById = new Map(input.teams.map((team) => [String(team.id), team]));
  const drivers = input.members.filter((member) => {
    const team = teamById.get(String(member.team_id || ""));
    return String(member.role || "").toLowerCase() === "driver" && !!team
      && (!input.divisionKey || String(team.division_key || "").toLowerCase() === input.divisionKey.toLowerCase());
  }).map((member) => {
    const team = teamById.get(String(member.team_id || ""));
    return {
      id: String(member.id),
      name: String(member.character_name || "Driver"),
      isAI: Boolean(member.is_ai),
      color: validColor(team?.main_color) ? team.main_color : "#8b929b",
      imageUrl: null,
      characterGender: member.gender ?? member.character_gender ?? null,
      firstSeen: 0,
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
    isAI: driver.isAI,
    positions: positions.get(driver.id)!,
    points: pointHistory.get(driver.id)!,
  }));
}

export function buildTeamProgressionSeries(input: ProgressionInput): RoundProgressionSeries[] {
  const rounds = orderedRounds(input);
  if (!rounds.length) return [];
  const rowsByRound = pointsByRound(input.roundPoints, rounds);
  const entryByRoundMember = entryMapForRounds(input.resultEntries, rounds);
  const profileByTeam = new Map(input.teamProfiles.map((profile) => [String(profile.team_id), profile]));
  const teams = input.teams.filter((team) =>
    !input.divisionKey || String(team.division_key || "").toLowerCase() === input.divisionKey.toLowerCase()
  ).map((team) => {
    const profile = profileByTeam.get(String(team.id));
    return {
      id: String(team.id),
      name: String(team.name || "Team"),
      isAI: Boolean(team.is_ai),
      color: validColor(team.main_color) ? team.main_color : validColor(profile?.main_color) ? profile.main_color : "#8b929b",
      imageUrl: typeof profile?.logo_url === "string" ? profile.logo_url : null,
      firstSeen: 0,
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
    isAI: team.isAI,
    positions: positions.get(team.id)!,
    points: pointHistory.get(team.id)!,
  }));
}


/** Sort identity labels by their latest plotted championship position (P1 first). */
export function sortProgressionSeriesByLatestPosition(series: RoundProgressionSeries[]): RoundProgressionSeries[] {
  const latestPosition = (item: RoundProgressionSeries) => {
    for (let index = item.positions.length - 1; index >= 0; index--) {
      const position = item.positions[index];
      if (position !== null && Number.isFinite(position)) return position;
    }
    return null;
  };
  return series.slice().sort((a, b) => {
    const rankA = latestPosition(a);
    const rankB = latestPosition(b);
    if (rankA === null && rankB !== null) return 1;
    if (rankA !== null && rankB === null) return -1;
    if (rankA !== null && rankB !== null && rankA !== rankB) return rankA - rankB;
    return a.name.localeCompare(b.name);
  });
}
