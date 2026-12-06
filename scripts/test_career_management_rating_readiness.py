from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MIGRATION = ROOT / "supabase/migrations/20261205166000_career_driver_rating_official_attribute_source.sql"
SOURCE = ROOT / "supabase/migrations/20261205189000_career_driver_rating_source_normalization_v3.sql"
COMPONENT = ROOT / "src/CareerManagement.tsx"

migration = MIGRATION.read_text(encoding="utf-8").lower()
source = SOURCE.read_text(encoding="utf-8").lower()
component = COMPONENT.read_text(encoding="utf-8")

driver_attributes = [
    "race_pace", "qualifying_pace", "experience", "aggression",
    "defensive_strength", "overtake_skill", "mistake_rate", "tyre_management",
]
for key in driver_attributes:
    assert f"'{key}'" in migration, f"Missing official Race Engine Driver attribute: {key}"

for token in [
    "from public.caleris_driver_attributes",
    "'driver_attribute_source_available'",
    "'rating_formula_ready',false",
    "'minimum_five_valid_race_rounds_not_met'",
    "'rating_component_normalization_pending'",
    "revoke all on function public.caleris_get_driver_rating_status() from public,anon",
    "grant execute on function public.caleris_get_driver_rating_status() to authenticated",
]:
    assert token in migration, f"Missing Driver Rating readiness contract: {token}"

assert "Sumber 24 atribut Race Engine belum tersedia" not in component
for token in [
    "caleris_race_points_rules",
    "max_available_points",
    "150.0-(kv.value#>>'{}')::numeric",
    "least(v_career_starts,12)",
    "driver-rating-source-normalization-v3",
    "70% absolute score + 30% same-division percentile",
    "algorithm_version='driver-rating-source-normalization-v3'",
    "algorithm_v3_backfill",
]:
    assert token in source, f"Missing Driver Rating v3 source normalization: {token}"

assert "Sumber atribut tersedia · normalisasi komponen menunggu konfigurasi" not in component
assert "Statistik resmi dan benchmark divisi sudah dihitung" in component
assert "Delapan Driver Attributes Race Engine belum lengkap" in component
print("Career Management Driver Rating official source normalization v3 and status UI: PASS")
