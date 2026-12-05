from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MIGRATION = ROOT / "supabase/migrations/20261205160000_career_management_metric_sources_and_plan_templates.sql"
COMPONENT = ROOT / "src/CareerManagement.tsx"

migration = MIGRATION.read_text(encoding="utf-8")
component = COMPONENT.read_text(encoding="utf-8")

metrics = [
    "driver_race_performance", "driver_championship", "driver_consistency",
    "driver_development", "driver_career_progression", "driver_team_contribution",
    "team_performance", "team_championship", "team_recruitment",
    "team_financial_management", "team_sponsorship", "team_infrastructure",
    "driver_verified_career_activities",
]
for metric in metrics:
    assert f"when '{metric}'" in migration, f"Missing authoritative metric source: {metric}"

templates = [
    "driver_race_performance", "driver_consistency", "driver_championship",
    "driver_attribute_development", "driver_career_advancement", "driver_professional_development",
    "owner_team_performance", "owner_championship", "owner_financial_stability",
    "owner_recruitment", "owner_sponsorship", "owner_infrastructure",
]
for template in templates:
    assert f"('{template}'" in migration, f"Missing approved Plan template: {template}"

for token in [
    "create table if not exists public.caleris_management_plan_templates",
    "private.caleris_read_career_metric",
    "public.caleris_list_management_plan_templates",
    "public.caleris_create_management_plan_v2",
    "v_expected-v_progress>=20",
    "v_plan.deadline+interval '7 days'<now()",
    "v_verified and v_progress>=100",
    "Metric-backed Plan progress is server-verified",
    "Metric-backed Plan milestones are automatically verified",
    "'progress_threshold_pct'",
    "'sort_order'",
    "roster_limit',2",
    "source','self_reported','self_reported',true,'verified',false",
]:
    assert token in migration, f"Missing Plan metric lifecycle contract: {token}"

for token in [
    "caleris_list_management_plan_templates",
    "caleris_create_management_plan_v2",
    "Custom Plan · Self-reported",
    "Target metric (opsional)",
    "Automatic · Verified",
    "Self-reported",
    "Boolean(plan.progress_snapshot?.metric_key)",
]:
    assert token in component, f"Missing Plan metric UI contract: {token}"

assert "drop table" not in migration.lower() and "drop column" not in migration.lower(), "Metric/Plan migration must remain additive"
print("Career Management authoritative metrics, Plan templates, verified progress and self-reported fallback: PASS")
