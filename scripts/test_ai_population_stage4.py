from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
RESET = (ROOT / "supabase/migrations/20261219075457_ai_population_stage4_season_reset.sql").read_text(encoding="utf-8")
SIM = (ROOT / "supabase/migrations/20261219075714_ai_population_stage4_simulation.sql").read_text(encoding="utf-8")
RESET_PARITY = (ROOT / "supabase/migrations/20261219075900_ai_population_stage4_reset_function_parity.sql").read_text(encoding="utf-8")
DECISION_PERSISTENCE = (ROOT / "supabase/migrations/20261219080358_ai_population_stage4_decision_persistence.sql").read_text(encoding="utf-8")
RESET_BONUS = (ROOT / "supabase/migrations/20261219081525_ai_population_stage4_reset_bonus_and_global_announcement.sql").read_text(encoding="utf-8")
BONUS_SPEND = (ROOT / "supabase/migrations/20261219081726_ai_population_stage4_bonus_spend_reporting.sql").read_text(encoding="utf-8")
BONUS_ACL = (ROOT / "supabase/migrations/20261219081829_ai_population_stage4_bonus_award_acl.sql").read_text(encoding="utf-8")
AI_BONUS_UPGRADE = (ROOT / "supabase/migrations/20261219082151_ai_population_stage4_ai_bonus_upgrade.sql").read_text(encoding="utf-8")
ACTIVITY_COUNTERS = (ROOT / "supabase/migrations/20261219082237_ai_population_stage4_activity_result_counters.sql").read_text(encoding="utf-8")
TEAM_TIMESTAMP = (ROOT / "supabase/migrations/20261219082448_ai_population_stage4_team_activity_timestamp.sql").read_text(encoding="utf-8")
TEAM_ACTIVITY = (ROOT / "supabase/migrations/20261219082448_ai_population_stage4_team_activity_timestamp.sql").read_text(encoding="utf-8")
BONUS_CYCLE = (ROOT / "supabase/migrations/20261219082725_ai_population_stage4_bonus_cycle_idempotency.sql").read_text(encoding="utf-8")
RETRY_STABLE = (ROOT / "supabase/migrations/20261219082500_ai_population_stage4_retry_stable_decisions.sql").read_text(encoding="utf-8")
ADMIN = (ROOT / "src/AdminOperations.tsx").read_text(encoding="utf-8")
POINT = (ROOT / "point.md").read_text(encoding="utf-8")
SCOPE = (ROOT / "docs/AI_POPULATION_AND_DIVISION_LIFECYCLE_SCOPE.md").read_text(encoding="utf-8")

assert "admin_run_ai_stage4_season_reset" in RESET
assert "mod(v_season_number,5)=0" in RESET
assert "period_type='off_season'" in RESET
assert "greatest(50,v_old-v_reduction)" in RESET
assert "v_old>=55" in RESET
assert "5 + floor(random()*6)" in RESET
assert "'TDP',null,v_team_id,20,'admin_adjustment'" in RESET
assert "'DDP',v_member_id,null,20,'admin_adjustment'" in RESET
assert "ai-stage4-global-reset:" in RESET
assert "caleris_ai_stage4_reset_events" in RESET
assert "private.enqueue_caleris_notification" in RESET
assert "exists(select 1 from public.site_admins" in RESET
assert "admin_run_ai_stage4_season_reset" in RESET_PARITY
assert "v_key text;" not in RESET_PARITY
ATTRIBUTE_FLOOR = (ROOT / "supabase/migrations/20261219080740_ai_population_stage4_reset_floor_function_fix.sql").read_text(encoding="utf-8")
assert "greatest(50,v_old-v_reduction)" in ATTRIBUTE_FLOOR
assert "v_old>=55" in ATTRIBUTE_FLOOR
assert "admin_run_ai_population_simulation" in SIM
assert "caleris_ai_activity_schedule" in SIM
assert "caleris_ai_simulation_decisions" in SIM
assert "activity_weight" in SIM and "personality_affinity" in SIM
assert "idle_probability_gate" in SIM
assert "private.caleris_ai_adjust_duration_seconds('driver'" in SIM
assert "training-roll" in SIM and "success_roll" in SIM
assert "existing_workflow_not_ai_safe" in SIM
assert "caleris_ai_simulation_decisions" in DECISION_PERSISTENCE
assert "last_decision_seed=v_seed" in DECISION_PERSISTENCE
assert "set status=v_status,skip_reason=v_reason,activity_ref=v_attempt_id" in DECISION_PERSISTENCE
assert "public.caleris_ai_team_register_driver" in DECISION_PERSISTENCE
assert "caleris_development_reset_bonus_accounts" in RESET_BONUS
assert "caleris_development_reset_bonus_ledger" in RESET_BONUS
assert "private.award_development_reset_bonus" in RESET_BONUS
assert "public.member_get_development_reset_bonus" in RESET_BONUS
assert "reset_bonus" in RESET_BONUS
assert "insert into public.caleris_announcements" in RESET_BONUS
assert "reset_bonus_spent" in BONUS_SPEND
assert "revoke all on function private.award_development_reset_bonus" in BONUS_ACL
assert "last_awarded_source_id" in BONUS_CYCLE
assert "v_bonus.last_awarded_source_id" in BONUS_CYCLE
assert "ai_recruitment_workflow_rejected" in DECISION_PERSISTENCE
assert "financial_discipline" in DECISION_PERSISTENCE
assert "private.ai_upgrade_development_reset_bonus" in AI_BONUS_UPGRADE
assert "ai_upgrade_development_reset_bonus('driver'" in AI_BONUS_UPGRADE
assert "ai_upgrade_development_reset_bonus('team'" in AI_BONUS_UPGRADE
assert "driver_bonus_upgrades" in ACTIVITY_COUNTERS
assert "team_bonus_upgrades" in ACTIVITY_COUNTERS
assert "team_recruitments" in ACTIVITY_COUNTERS
assert "update public.caleris_ai_teams set last_activity_at=v_now,updated_at=v_now" in TEAM_TIMESTAMP
assert "update public.caleris_ai_teams set last_activity_at=v_now,updated_at=v_now" in RETRY_STABLE
assert "last_activity_at=v_now" in TEAM_ACTIVITY
assert "p_season_id::text||':driver:'" in RETRY_STABLE
assert "p_season_id::text||':team:'" in RETRY_STABLE
assert "coalesce(extract(epoch from v_schedule.last_processed_at)::bigint::text,'initial')" in RETRY_STABLE
assert "hashtextextended(v_seed::text||':'||m.id::text,0)" in RETRY_STABLE
assert "p_human_duration_seconds" not in SIM
assert "Run AI Simulation" in ADMIN and "Jalankan Season Reset" in ADMIN
assert 'supabase.rpc("admin_run_ai_stage4_season_reset"' in ADMIN
assert 'supabase.rpc("admin_run_ai_population_simulation"' in ADMIN
DEVELOPMENT_UI = (ROOT / "src/DevelopmentTokens.tsx").read_text(encoding="utf-8")
ECONOMY_WORKFLOW = (ROOT / "supabase/functions/economy-workflows/index.ts").read_text(encoding="utf-8")
assert "member_get_development_reset_bonus" in DEVELOPMENT_UI
assert "Driver instant upgrades" in ADMIN and "Team instant upgrades" in ADMIN
assert "Global Reset Bonus" in DEVELOPMENT_UI and "reset_bonus" in DEVELOPMENT_UI
assert 'body.paymentMethod==="reset_bonus"' in ECONOMY_WORKFLOW
assert "Stage 4 simulation cadence decision" in SCOPE
assert "activity intervals differ" in POINT.lower() or "activity-specific" in POINT.lower()

print("AI population Stage 4 reset, deterministic cadence, AI training, skip-safety, and Admin UI checks passed.")
