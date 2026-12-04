from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MIGRATION = ROOT / "supabase/migrations/20261205120000_career_management_plan_milestone_progress.sql"
COMPONENT = ROOT / "src/CareerManagement.tsx"

migration = MIGRATION.read_text(encoding="utf-8")
component = COMPONENT.read_text(encoding="utf-8")

for token in [
    "caleris_update_management_plan_milestone",
    "p.owner_member_id = v_member_id",
    "p.status NOT IN ('completed', 'failed', 'cancelled')",
    "management_plan_milestone",
    "'milestones'",
    "caleris_career_objective_milestones",
    "caleris_management_plan_milestones",
    "REVOKE ALL ON FUNCTION public.caleris_update_management_plan_milestone",
    "GRANT EXECUTE ON FUNCTION public.caleris_update_management_plan_milestone",
]:
    assert token in migration, f"Missing milestone SQL contract: {token}"

for token in [
    "type PlanMilestone =",
    "type ObjectiveMilestone =",
    "togglePlanMilestone",
    "caleris_update_management_plan_milestone",
    "plan.milestones?.length",
    "item.milestones?.length",
    "Tandai selesai",
]:
    assert token in component, f"Missing milestone UI contract: {token}"

print("Career management milestone payload and owner-scoped progress contract: PASS")
