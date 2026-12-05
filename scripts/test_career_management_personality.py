from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PROVISIONAL = ROOT / "supabase/migrations/20261205192000_career_personality_scoring_and_mentality_effects.sql"
RESTORE = ROOT / "supabase/migrations/20261205194000_career_personality_restore_fail_closed.sql"
ENGINE = ROOT / "supabase/migrations/20261205202000_career_personality_formula_engine_v1.sql"
COMPONENT = ROOT / "src/CareerManagement.tsx"

provisional = PROVISIONAL.read_text(encoding="utf-8").lower()
restore = RESTORE.read_text(encoding="utf-8").lower()
engine = ENGINE.read_text(encoding="utf-8").lower()
component = COMPONENT.read_text(encoding="utf-8")

# The previously rejected prototype must remain a no-op and its cleanup stays intact.
assert "intentional no-op" in provisional
assert "create table" not in provisional
assert "create trigger" not in provisional
assert "0.05" not in provisional
assert "the perfectionist" not in provisional
assert "jsonb_build_object" not in provisional

for token in (
    "trg_caleris_driver_personality_mentality_effect",
    "trg_caleris_00_driver_personality_history_event",
    "personality-source-traits-v1",
    "drop function if exists private.caleris_apply_personality_mentality_effect()",
    "drop function if exists private.caleris_refresh_driver_personality_from_history()",
    "drop function if exists private.caleris_refresh_driver_personality(uuid,uuid)",
    "drop table if exists private.caleris_driver_personality_state",
    "drop column if exists active_traits",
    "drop column if exists evaluation_version",
    "trait_formula_ready',false",
    "archetype_formula_ready',false",
    "'available',false",
    "v_rounds>=5 or v_activities>=10",
    "trait_and_archetype_scoring_configuration_pending",
):
    assert token in restore, f"Missing fail-closed restoration: {token}"

# Locked formula implementation: private source rules, all 64 archetype weights,
# deterministic scoring, confidence/coverage gates, and safe public status output.
for token in (
    "personality-v1.0.0",
    "race_performance",
    "race_attendance",
    "official_fine",
    "driver_milestone",
    "career_objective",
    "completed_driver_move",
    "community_poll_vote",
    "source_trust",
    "relevance_weight",
    "recency_weight",
    "0.40*(c.trait_coverage::numeric/8)",
    "0.35*least(1::numeric,s.evidence_count::numeric/20)",
    "0.25*least(1::numeric,s.recency_weighted_evidence/10)",
    "c.trait_coverage>=5",
    "es.source_group_count>=2",
    "cf.confidence_score>=0.55",
    "ar.archetype_score-ar.second_score<2.5",
    "v_rounds>=5 or v_activities>=10",
    "r.published_at is not null",
    "r.id=h.source_id",
    "m.status in ('executed','loan_returned')",
    "p.status in ('closed','finalized','published')",
    "revoke all on function private.caleris_evaluate_driver_personality_v1(uuid) from public,anon,authenticated",
    "grant execute on function public.caleris_get_personality_status() to authenticated",
):
    assert token in engine, f"Missing Personality formula contract: {token}"

assert engine.count("('The Leader'") == 8
assert engine.count("('The Prodigy'") == 8
assert engine.count("('The Perfectionist'") == 8
assert engine.count("('The Challenger'") == 8
assert engine.count("('The Diplomat'") == 8
assert engine.count("('The Maverick'") == 8
assert engine.count("('The Strategist'") == 8
assert engine.count("('The Resilient'") == 8
assert "insert into public.caleris_driver_personality_profiles" not in engine
assert "insert into public.caleris_driver_personality_events" not in engine
assert "race_engine" not in engine
assert "personalityStatusNote(personalityStatus)" in component
assert "Formula trait/archetype menunggu konfigurasi" not in component
assert "profil baru tersedia setelah minimal lima trait memiliki bukti yang cukup" in component

print("Career Management Personality formula, evidence gates, privacy boundary, and UI regression: PASS")
