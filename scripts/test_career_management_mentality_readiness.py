from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BASELINE = ROOT / "supabase/migrations/20261205162000_career_mentality_baseline_and_readiness_status.sql"
RATING_FIX = ROOT / "supabase/migrations/20261205163000_career_driver_rating_status_key_count_fix.sql"
RATING_EXCLUSION = ROOT / "supabase/migrations/20261205164000_career_rating_legacy_attribute_exclusion.sql"
COMPONENT = ROOT / "src/CareerManagement.tsx"

baseline = BASELINE.read_text(encoding="utf-8")
rating_fix = RATING_FIX.read_text(encoding="utf-8")
rating_exclusion = RATING_EXCLUSION.read_text(encoding="utf-8")
component = COMPONENT.read_text(encoding="utf-8")

for category in (
    "confidence", "motivation", "pressure_management", "morale",
    "focus", "frustration", "team_satisfaction", "career_satisfaction",
):
    assert f"'{category}',50" in baseline, f"Mentality baseline missing {category}"

for token in (
    "after insert or update of role on public.members",
    "on conflict(member_id) do nothing",
    "Initial Mentality baseline: all eight categories start at 50.",
    "mentality-baseline-v1",
    "round((least(100,greatest(0,s.overall_score))-50)*0.06,2)",
    "v_rounds>=5 or v_activities>=10",
    "minimum_race_rounds',5",
    "minimum_verified_activities',10",
    "trait_formula_ready',false",
    "archetype_formula_ready',false",
):
    assert token in baseline, f"Missing Mentality/Personality readiness contract: {token}"

for migration in (baseline, rating_fix, rating_exclusion):
    assert "authoritative_24_attribute_source_available',false" in migration, "Legacy attributes must never be treated as the 24 Race Engine attributes"
    assert "caleris_driver_attributes" in migration, "Legacy attribute diagnostic source should be explicit"

assert "jsonb_object_keys(a.attributes)" in rating_fix
assert "jsonb_object_keys(a.attributes)" in rating_exclusion
assert "component_normalization_configuration_pending" not in rating_exclusion

for token in (
    "caleris_get_personality_status",
    "caleris_get_driver_rating_status",
    "Baseline 50",
    "integrasi Race Engine menunggu sumber simulasi resmi",
    "Formula trait/archetype menunggu konfigurasi",
):
    assert token in component, f"Missing Driver readiness UI: {token}"

assert "drop table" not in baseline.lower() and "drop column" not in baseline.lower()
print("Mentality baseline/modifier and Driver Rating/Personality readiness gates: PASS")
