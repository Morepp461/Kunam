from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MIGRATION = (ROOT / "supabase/migrations/20261221090000_ai_stage6_batch3_risk_intelligence.sql").read_text(encoding="utf-8")
STATE_RESET = (ROOT / "supabase/migrations/20261221105000_ai_stage6_batch3_risk_activity_state_reset.sql").read_text(encoding="utf-8")
BATCH1 = (ROOT / "scripts/test_ai_population_stage6_batch1.py").read_text(encoding="utf-8")
BATCH2 = (ROOT / "scripts/test_ai_population_stage6_batch2.py").read_text(encoding="utf-8")
SIMULATION = (ROOT / "supabase/migrations/20261219075714_ai_population_stage4_simulation.sql").read_text(encoding="utf-8")

# Only existing canonical Team workflows are eligible for the bounded risk whitelist.
for action in ("recruitment", "hq", "commercial", "development"):
    assert f"'{action}'" in MIGRATION
assert "risk_action_not_whitelisted" in MIGRATION
assert "private.ai_team_risk_begin" in MIGRATION
assert "private.ai_team_risk_commit" in MIGRATION
assert "v_activity.activity_key=''risk'' then" in MIGRATION

# Risk inputs are scores, not authorization to create new money or financial instruments.
assert "activity_profile->>'risk_budget'" in MIGRATION
assert "personality_traits->>'risk_tolerance'" in MIGRATION
assert "risk_profile_invalid" in MIGRATION
assert "risk_profile_below_action_threshold" in MIGRATION
assert "v_single_cap:=round(v_wallet.balance*(0.01+(0.04*v_budget/100)),2);" in MIGRATION
assert "v_season_cap:=round(v_wallet.balance*(0.05+(0.15*v_budget/100)),2);" in MIGRATION
assert "risk_single_action_cap_exceeded" in MIGRATION
assert "risk_season_exposure_cap_exceeded" in MIGRATION
assert "risk_exposure_ledger" in MIGRATION
assert "unique (run_id, team_id, activity_key)" in MIGRATION
assert "idempotency_key text not null unique" in MIGRATION
assert "for update" in MIGRATION.lower()
assert "risk_policy" in MIGRATION
assert "risk_result" in MIGRATION
assert "cooldown_hours" in MIGRATION
assert "greatest(12,least(168" in MIGRATION

# The risk decision is based on a persisted simulation decision before an action;
# a cap failure is raised inside the existing executor savepoint and rolls back that action.
assert "insert into public.caleris_ai_simulation_decisions" in SIMULATION
assert "private.ai_team_risk_begin(v_ai.team_id,p_season_id,v_run.id" in MIGRATION
assert "private.ai_team_risk_commit(v_ai.team_id,p_season_id,v_run.id" in MIGRATION
assert "raise exception ''AI risk exposure denied''" in MIGRATION
assert "v_risk_result:=v_risk_policy" in MIGRATION

# Existing canonical workflows remain the only execution paths.
assert "private.ai_start_team_development_job(v_ai.team_id,v_seed)" in MIGRATION
assert "private.ai_start_team_hq_project(v_ai.team_id,v_seed)" in MIGRATION
assert "private.ai_execute_team_commercial_activity(v_ai.team_id,p_season_id,v_seed,v_affinity)" in MIGRATION
assert "public.caleris_ai_team_register_driver(v_ai.team_id,v_candidate.member_id,p_season_id,v_salary)" in MIGRATION
assert "private.post_economy_transaction" not in MIGRATION
assert "economy_cash_loans" not in MIGRATION
assert "cash_advance" not in MIGRATION.lower()
assert "create sponsorship offer" not in MIGRATION.lower()
assert "caleris_race_input_sessions" not in MIGRATION.lower()
assert "caleris_race_result_drafts" not in MIGRATION.lower()
assert "caleris_race_result_entries" not in MIGRATION.lower()
assert "license_round_standings" not in MIGRATION.lower()

# Existing executor regressions remain in the release gate.
assert "ai_start_team_development_job" in BATCH1
assert "ai_start_team_hq_project" in BATCH1
assert "ai_execute_team_commercial_activity" in BATCH2
assert "no_supported_race_weekend_preparation_contract" in BATCH2

# Private-only writes and Admin-only read access.
assert "alter table public.caleris_ai_risk_exposure_ledger enable row level security" in MIGRATION
assert "grant select on public.caleris_ai_risk_exposure_ledger to authenticated" in MIGRATION
assert "caleris_ai_risk_exposure_admin_read" in MIGRATION
assert "revoke all on function private.ai_team_risk_begin" in MIGRATION
assert "revoke all on function private.ai_team_risk_commit" in MIGRATION

print("AI Stage 6 Batch 3 risk whitelist, exposure caps, deterministic audit, fail-closed rollback, and executor boundaries passed.")
