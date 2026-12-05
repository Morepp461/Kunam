from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MIGRATION = ROOT / "supabase/migrations/20261205130000_career_management_plan_verified_progress.sql"
REGEX_FIX = ROOT / "supabase/migrations/20261205131000_career_management_plan_progress_regex_fix.sql"
LIFECYCLE = ROOT / "supabase/migrations/20261205132000_career_management_plan_lifecycle_refresh.sql"
COMPONENT = ROOT / "src/CareerManagement.tsx"

migration = MIGRATION.read_text(encoding="utf-8")
component = COMPONENT.read_text(encoding="utf-8")
regex_fix = REGEX_FIX.read_text(encoding="utf-8")
lifecycle = LIFECYCLE.read_text(encoding="utf-8")

for token in [
    "p_status IS NULL OR p_status NOT IN ('not_started', 'in_progress', 'on_track', 'at_risk')",
    "Plan completion and failure are system-verified states.",
    "v_plan.deadline + interval '7 days'",
    "v_expected - v_progress >= 20",
    "'self_reported', true",
    "'verified', false",
    "self_reported_progress_updated",
    "REVOKE ALL ON FUNCTION public.caleris_update_management_plan_progress",
    "GRANT EXECUTE ON FUNCTION public.caleris_update_management_plan_progress",
]:
    assert token in migration, f"Missing verified-plan progress contract: {token}"

for token in [
    "progress_pct:Number(planUpdate.progress)",
    "Progress (%)",
    "plan.progress_snapshot?.progress_pct",
    "Dilaporkan selesai · menunggu verifikasi",
    "penyelesaian final hanya melalui verifikasi sistem",
]:
    assert token in component, f"Missing plan progress UI contract: {token}"

assert '<option value="completed">Completed</option>' not in component
assert '<option value="failed">Failed</option>' not in component

assert "([.][0-9]{1,3})?" in regex_fix, "Progress decimal validation must not depend on SQL backslash escaping"
assert "([.][0-9]{1,3})?" in regex_fix, "Progress decimal validation must not depend on SQL backslash escaping"
assert "caleris_refresh_management_plan_lifecycle" in lifecycle
assert "v_plan.deadline + interval '7 days'" in lifecycle
assert "expected_progress_pct" in lifecycle
assert "GRANT EXECUTE ON FUNCTION public.caleris_refresh_management_plan_lifecycle() TO authenticated" in lifecycle
assert 'caleris_refresh_management_plan_lifecycle' in component
print("Career Management plan manual progress and verification contract: PASS")
