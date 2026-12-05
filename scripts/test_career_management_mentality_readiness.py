from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BASELINE = ROOT / "supabase/migrations/20261205162000_career_mentality_baseline_and_readiness_status.sql"
RATING_SOURCE = ROOT / "supabase/migrations/20261205168000_career_driver_rating_jsonb_key_count_fix.sql"
RECOVERY = ROOT / "supabase/migrations/20261205169000_career_mentality_weighted_natural_recovery.sql"
COMPONENT = ROOT / "src/CareerManagement.tsx"

baseline = BASELINE.read_text(encoding="utf-8").lower()
rating_source = RATING_SOURCE.read_text(encoding="utf-8").lower()
recovery = RECOVERY.read_text(encoding="utf-8").lower()
component = COMPONENT.read_text(encoding="utf-8")

for category in (
    "confidence", "motivation", "pressure_management", "morale",
    "focus", "frustration", "team_satisfaction", "career_satisfaction",
):
    assert f"'{category}',50" in baseline, f"Mentality baseline missing {category}"

for token in (
    "after insert or update of role on public.members",
    "on conflict(member_id) do nothing",
    "initial mentality baseline: all eight categories start at 50.",
    "mentality-baseline-v1",
    "round((least(100,greatest(0,s.overall_score))-50)*0.06,2)",
    "v_rounds>=5 or v_activities>=10",
    "minimum_race_rounds',5",
    "minimum_verified_activities',10",
    "trait_formula_ready',false",
    "archetype_formula_ready',false",
):
    assert token in baseline, f"Missing Mentality/Personality readiness contract: {token}"

for key in (
    "race_pace", "qualifying_pace", "experience", "aggression",
    "defensive_strength", "overtake_skill", "mistake_rate", "tyre_management",
):
    assert f"'{key}'" in rating_source, f"Missing official Driver Attribute: {key}"

for token in (
    "jsonb_object_keys(a.attributes)",
    "'driver_attribute_source_available'",
    "'rating_formula_ready',false",
    "'rating_component_normalization_pending'",
    "revoke all on function public.caleris_get_driver_rating_status() from public,anon",
    "grant execute on function public.caleris_get_driver_rating_status() to authenticated",
):
    assert token in rating_source, f"Missing Driver Rating source/readiness contract: {token}"

for token in (
    "last_recovery_at",
    "natural recovery",
    "'natural_recovery'",
    "'mentality-weighted-recovery-v1'",
    "0.15", "0.12", "0.10", "0.11",
    "cron.schedule",
    "caleris-driver-mentality-natural-recovery",
    "revoke all on function private.caleris_apply_driver_mentality_natural_recovery() from public,anon,authenticated",
):
    assert token in recovery, f"Missing Mentality weighted recovery contract: {token}"

assert "Sumber 24 atribut Race Engine belum tersedia" not in component
assert "Sumber atribut tersedia · normalisasi komponen menunggu konfigurasi" in component
assert "Delapan Driver Attributes Race Engine belum lengkap" in component
assert "Formula trait/archetype menunggu konfigurasi" in component
assert "drop table" not in baseline and "drop column" not in baseline
print("Mentality weighted baseline/recovery and Driver Rating/Personality readiness gates: PASS")
