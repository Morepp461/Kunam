from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PROVISIONAL = ROOT / "supabase/migrations/20261205192000_career_personality_scoring_and_mentality_effects.sql"
RESTORE = ROOT / "supabase/migrations/20261205194000_career_personality_restore_fail_closed.sql"
BASELINE = ROOT / "supabase/migrations/20261205162000_career_mentality_baseline_and_readiness_status.sql"
COMPONENT = ROOT / "src/CareerManagement.tsx"

provisional = PROVISIONAL.read_text(encoding="utf-8").lower()
restore = RESTORE.read_text(encoding="utf-8").lower()
baseline = BASELINE.read_text(encoding="utf-8").lower()
component = COMPONENT.read_text(encoding="utf-8")

assert "intentional no-op" in provisional
assert "create table" not in provisional
assert "create trigger" not in provisional
assert "0.05" not in provisional
assert "the perfectionist" not in provisional
assert "jsonb_build_object" not in provisional

for token in (
    "trait_formula_ready',false",
    "archetype_formula_ready',false",
    "'available',false",
    "trait_and_archetype_scoring_configuration_pending",
    "v_rounds>=5 or v_activities>=10",
):
    assert token in baseline, f"Missing approved Personality readiness gate: {token}"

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
):
    assert token in restore, f"Missing fail-closed restoration: {token}"

assert "Formula trait/archetype menunggu konfigurasi" in component
assert "personalitySummary(personalityStatus)" not in component
assert "The Perfectionist" not in component
assert "drop table public.caleris_driver_personality_profiles" not in restore
assert "drop table public.caleris_driver_personality_events" not in restore

print("Career Management Personality fail-closed eligibility, cleanup scope, and UI regression: PASS")
