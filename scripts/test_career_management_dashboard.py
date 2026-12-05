from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MIGRATION = ROOT / "supabase/migrations/20261205100000_career_management_dashboard_history_payload.sql"
COMPONENT = ROOT / "src/CareerManagement.tsx"

migration = MIGRATION.read_text(encoding="utf-8")
component = COMPONENT.read_text(encoding="utf-8")

required_sql = [
    "CREATE OR REPLACE FUNCTION public.caleris_get_career_management_dashboard()",
    "'team_history'",
    "'livery_revisions'",
    "REVOKE ALL ON FUNCTION public.caleris_get_career_management_dashboard() FROM PUBLIC, anon",
    "GRANT EXECUTE ON FUNCTION public.caleris_get_career_management_dashboard() TO authenticated",
]
for token in required_sql:
    assert token in migration, f"Missing dashboard SQL contract: {token}"

assert "team_history?:Array<Record<string,unknown>>" in component
assert "livery_revisions?:Array<Record<string,unknown>>" in component
assert "const teamHistory=data.team_history??[]" in component
assert "const liveryRevisions=data.livery_revisions??[]" in component
assert "teamHistory.length?teamHistory.map" in component
assert "liveryRevisions.length?liveryRevisions.map" in component


PRIVACY = ROOT / "supabase/migrations/20261205172000_career_dashboard_formula_privacy.sql"
privacy = PRIVACY.read_text(encoding="utf-8").lower()
for token in (
    "'overall_rating',x.overall_rating",
    "'division_key',x.division_key",
    "'sample_count',x.sample_count",
    "'calculated_at',x.calculated_at",
    "'score',r.statistics->'score'",
    "'encounters',r.statistics->'encounters'",
    "'rolling_window_rounds',r.statistics->'rolling_window_rounds'",
    "'category_scores',x.category_scores",
):
    assert token in privacy, f"Missing safe dashboard field: {token}"
for token in ("'algorithm_version'","'public_explanation'","'source_version'","'evaluation_version'"):
    assert token not in privacy, f"Internal formula metadata leaked into dashboard payload: {token}"

print("Career Management dashboard payload and formula privacy contract: PASS")
