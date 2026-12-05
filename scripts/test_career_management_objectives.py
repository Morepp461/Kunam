from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MIGRATION = ROOT / "supabase/migrations/20261205161000_career_objective_metric_catalog_and_rewards.sql"
TARGETS = ROOT / "supabase/migrations/20261205188000_career_objective_observed_step_target_resolution.sql"
DEADLINE_FIX = ROOT / "supabase/migrations/20261205200000_career_objective_deadline_owner_context_fix.sql"
COMPONENT = ROOT / "src/CareerManagement.tsx"

migration = MIGRATION.read_text(encoding="utf-8")
targets = TARGETS.read_text(encoding="utf-8").lower()
deadline_fix = DEADLINE_FIX.read_text(encoding="utf-8").lower()
component = COMPONENT.read_text(encoding="utf-8")

objective_codes = [
    "driver_race_performance", "driver_championship", "driver_consistency",
    "driver_development", "driver_career_progression", "driver_team_contribution",
    "owner_team_performance", "owner_championship", "owner_recruitment",
    "owner_financial_management", "owner_sponsorship", "owner_infrastructure",
]
for code in objective_codes:
    for difficulty in ("easy", "normal", "hard"):
        assert f"('{code}_{difficulty}'" in migration, f"Missing objective catalog row: {code}_{difficulty}"

for token in [
    "'configuration_status','awaiting_target_formula'",
    "'deadline_rounds',case when v.difficulty='easy' then 3 when v.difficulty='normal' then 6 else null end",
    "'deadline_strategy',case when v.difficulty='hard' then 'season_end' else 'race_rounds' end",
    "'xp',case v.difficulty when 'easy' then 5 when 'normal' then 10 else 15 end",
    "'balance_eur',case v.difficulty when 'easy' then 100000 when 'normal' then 200000 else 400000 end",
    "'available',false",
    "'target_strategy_pending'",
    "Career Objective target strategy has not been approved",
    "public.caleris_refresh_career_objectives",
    "public.caleris_claim_career_objective_reward",
    "'career_objective'",
    "'vreeo_bank'",
    "'team_owner'",
    "reward_claimed_at is null",
    "Career Objective reward has already been claimed",
    "Only verified completed objectives can be claimed",
]:
    assert token in migration, f"Missing Career Objective safety/reward contract: {token}"

for token in [
    "caleris_refresh_career_objectives",
    "caleris_claim_career_objective_reward",
    "Target dihitung dari metrik resmi",
    "target_preview",
    "deadline_at",
    "Metric source tersedia",
    "Reward:",
    "Klaim Reward",
]:
    assert token in component, f"Missing Career Objective UI contract: {token}"

for token in [
    "private.caleris_resolve_career_objective_target_v2",
    "private.caleris_career_objective_deadline",
    "observed_same_division_progression",
    "easy_nearest_better_normal_midpoint_hard_best",
    "public.caleris_list_career_objective_catalog()",
    "create or replace function public.caleris_select_career_objective(",
    "public.caleris_refresh_career_objectives()",
    "insert into public.caleris_career_objective_milestones",
    "'career_objective_completed'",
    "'progress_pct',33.3333",
    "'progress_pct',66.6667",
    "'progress_pct',100",
    "drop function if exists private.caleris_resolve_career_objective_target(",
]:
    assert token in targets, f"Missing source-derived objective target/lifecycle contract: {token}"

for sql in (targets, deadline_fix):
    assert "select m.team_id,m.role into v_team_id,v_role" in sql, "Owner deadline lookup must bind role to v_role"
    assert "select m.team_id,m.role into v_team_id,v_division_key" not in sql, "Owner deadline lookup must not overwrite division context"
assert "private.caleris_career_objective_deadline" in deadline_fix
assert "v_team_id is null and v_role='owner'" in deadline_fix
assert "percentile_cont" not in targets and "difficulty_quantile" not in targets, "Objective targets must not use unapproved fixed quantiles"
assert "drop table" not in migration.lower() and "drop column" not in migration.lower(), "Objective migration must remain additive"
assert "drop table" not in targets and "drop column" not in targets, "Objective target migration must remain additive"
print("Career Objective catalog, source-derived targets, official deadlines, milestones, verification, history and rewards: PASS")
