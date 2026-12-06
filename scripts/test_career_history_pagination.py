from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MIGRATION = ROOT / "supabase/migrations/20261205110000_career_history_pagination_api.sql"
COMPONENT = ROOT / "src/CareerManagement.tsx"

migration = MIGRATION.read_text(encoding="utf-8")
component = COMPONENT.read_text(encoding="utf-8")

for token in [
    "caleris_get_career_history_page",
    "caleris_team_owner_tenures",
    "visibility IN ('team', 'public')",
    "p_before_at",
    "p_before_id",
    "REVOKE ALL ON FUNCTION public.caleris_get_career_history_page",
    "GRANT EXECUTE ON FUNCTION public.caleris_get_career_history_page",
]:
    assert token in migration, f"Missing history API contract: {token}"

for token in [
    "caleris_get_career_history_page",
    "type HistoryPage=",
    "const loadMoreHistory=async()=>",
    "Muat Riwayat Berikutnya",
    "event_scope",
]:
    assert token in component, f"Missing timeline UI contract: {token}"

print("Career/team history pagination contract: PASS")
