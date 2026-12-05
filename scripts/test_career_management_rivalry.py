from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]
migration = ROOT / "supabase/migrations/20261205150000_career_management_rivalry_engine.sql"
source = migration.read_text(encoding="utf-8").lower()

required = [
    "team rivalry: weights 30/20/20/15/15",
    "0.30*s.results_score",
    "0.20*s.standings_score",
    "0.20*s.championship_score",
    "0.15*s.frequency_score",
    "0.15*s.consistency_score",
    "rs.team_id_snapshot as team_id",
    "rs.team_id_snapshot is not null",
    "having count(*)>=3",
    "round_rank<=6",
    "private.caleris_rivalry_round_completed_trigger",
    "private.caleris_rivalry_season_finalization_trigger",
    "private.caleris_rivalry_team_inactive_trigger",
    "set status='ended'",
    "'ended_reason','team_inactive'",
    "'team_rivalry_ended_inactive_team'",
    "private.finalize_caleris_rivalries_for_season",
    "private.refresh_caleris_rivalries_for_season",
    "rivalry-v1",
]
missing = [token for token in required if token not in source]
assert not missing, f"Rivalry migration is missing required behavior: {missing}"

# Driver rivalry is deliberately separate from Team Rivalry's inactivity lifecycle.
inactive_trigger = source.split("create or replace function private.caleris_rivalry_team_inactive_trigger()", 1)[1]
inactive_trigger = inactive_trigger.split("$function$;", 1)[0]
assert "r.rivalry_type in ('team','multi_party')" in inactive_trigger
assert "participant_type='team'" in inactive_trigger

# Team Rivalry must use the historical team snapshot, never current roster affiliation.
team_section = source.split("-- team rivalry:", 1)[1].split("-- three-way", 1)[0]
assert "members.team_id" not in team_section
assert "rs.team_id_snapshot" in team_section
assert "team_id_snapshot" in team_section

# Round and season triggers only act on official lifecycle transitions.
assert "new.race_lifecycle_status<>'completed'" in source
assert "new.status='completed' and old.status is distinct from new.status" in source

# The official result entry is the only safe fallback for round-team attribution.
snapshot_migration = ROOT / "supabase/migrations/20261205165000_career_team_standing_snapshot_from_official_results.sql"
snapshot_source = snapshot_migration.read_text(encoding="utf-8").lower()
for token in [
    "private.snapshot_season_standing_identity",
    "public.caleris_race_result_entries",
    "e.team_id",
    "rs.team_id_snapshot is null",
    "never read",
    "current members.team_id",
]:
    assert token in snapshot_source, f"Missing official Team snapshot safeguard: {token}"
snapshot_sql = "\\n".join(line for line in snapshot_source.splitlines() if not line.lstrip().startswith("--"))
assert "members.team_id" not in snapshot_sql, "Historical attribution must not use current member affiliation"


refresh_migration = ROOT / "supabase/migrations/20261205170000_career_rivalry_refresh_official_team_snapshots.sql"
refresh_source = refresh_migration.read_text(encoding="utf-8").lower()
assert "private.refresh_caleris_rivalries_for_season(v_season.id)" in refresh_source
assert "r.race_lifecycle_status='completed'" in refresh_source

acl_migration = ROOT / "supabase/migrations/20261205173000_career_private_trigger_acl_hardening.sql"
acl_source = acl_migration.read_text(encoding="utf-8").lower()
for signature in (
    "private.snapshot_season_standing_identity()",
    "private.caleris_rivalry_round_completed_trigger()",
    "private.caleris_rivalry_season_finalization_trigger()",
    "private.caleris_rivalry_team_inactive_trigger()",
    "private.caleris_initialize_driver_mentality()",
):
    assert f"revoke all on function {signature} from public,anon,authenticated" in acl_source

print("Career Management Team/Driver Rivalry, official snapshots, refresh and ACL contract: PASS")
