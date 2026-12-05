from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ENGINE = ROOT / "supabase/migrations/20261205150000_career_management_rivalry_engine.sql"
GROUP_FIX = ROOT / "supabase/migrations/20261205151000_career_management_rivalry_group_deduplication.sql"
COMPONENT = ROOT / "src/CareerManagement.tsx"

engine = ENGINE.read_text(encoding="utf-8")
group_fix = GROUP_FIX.read_text(encoding="utf-8")
component = COMPONENT.read_text(encoding="utf-8")

for token in [
    "0.35*s.h2h_score",
    "0.20*s.standings_score",
    "0.20*s.championship_score",
    "0.15*s.frequency_score",
    "0.10*s.consistency_score",
    "0.30*s.results_score",
    "0.20*s.standings_score",
    "0.20*s.championship_score",
    "0.15*s.frequency_score",
    "0.15*s.consistency_score",
    "w.overall_score>=20",
    "having count(*)>=3",
    "round_rank<=6",
    "r.race_lifecycle_status='completed'",
    "rs.team_id_snapshot",
    "new.status='completed'",
    "new.status not in ('awaiting_compensation','frozen')",
    "new.status not in ('awaiting_compensation','frozen')",
    "r.status<>'ended'",
    "private.finalize_caleris_rivalries_for_season",
    "rivalry_official",
    "rivalry_ended",
    "REVOKE ALL ON FUNCTION private.refresh_caleris_rivalries_for_season",
]:
    assert token in engine, f"Missing Rivalry lifecycle contract: {token}"

for token in [
    "score>=50",
    "having count(*)>=3",
    "string_agg(cm.node_id::text,':' order by cm.node_id)",
    "'competitive_rivalry_component'",
    "statistics->>'source'='three_pairwise_rivalries'",
    "private.refresh_caleris_rivalries_for_season(v_season.id)",
]:
    assert token in group_fix, f"Missing multi-party group correction: {token}"

for token in [
    "rivalry_participants",
    "display_name_snapshot",
    "stats.score",
    "stats.encounters",
    "Participants unavailable",
]:
    assert token in component, f"Missing rivalry UI contract: {token}"

assert "'weights'" not in engine and "'h2h_score'" not in engine, "Internal factor weights/components must not be exposed in rivalry statistics"
print("Career Management Driver/Team/multi-party Rivalry engine and UI: PASS")
