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

print("Career Management dashboard payload contract: PASS")
