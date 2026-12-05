from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MIGRATION = ROOT / "supabase/migrations/20261205161000_career_objective_metric_catalog_and_rewards.sql"
COMPONENT = ROOT / "src/CareerManagement.tsx"

migration = MIGRATION.read_text(encoding="utf-8")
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
    "target strategy dinamis",
    "Metric source tersedia",
    "Reward:",
    "Klaim Reward",
]:
    assert token in component, f"Missing Career Objective UI contract: {token}"

assert "drop table" not in migration.lower() and "drop column" not in migration.lower(), "Objective migration must remain additive"
print("Career Objective catalog, target fail-closed behavior, deadlines, XP/EUR reward and claim UI: PASS")
