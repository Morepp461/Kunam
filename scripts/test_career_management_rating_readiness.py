from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MIGRATION = ROOT / "supabase/migrations/20261205166000_career_driver_rating_official_attribute_source.sql"
COMPONENT = ROOT / "src/CareerManagement.tsx"

migration = MIGRATION.read_text(encoding="utf-8").lower()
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
assert "Sumber atribut tersedia · normalisasi komponen menunggu konfigurasi" in component
assert "Delapan Driver Attributes Race Engine belum lengkap" in component
print("Career Management Driver Rating official attribute source/readiness contract: PASS")
