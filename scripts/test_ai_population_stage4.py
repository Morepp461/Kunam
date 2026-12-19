from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
RESET = (ROOT / "supabase/migrations/20261219075457_ai_population_stage4_season_reset.sql").read_text(encoding="utf-8")
RESET_PARITY = (ROOT / "supabase/migrations/20261219075900_ai_population_stage4_reset_function_parity.sql").read_text(encoding="utf-8")
ATTRIBUTE_FLOOR = (ROOT / "supabase/migrations/20261219080740_ai_population_stage4_reset_floor_function_fix.sql").read_text(encoding="utf-8")
SIM = (ROOT / "supabase/migrations/20261219075714_ai_population_stage4_simulation.sql").read_text(encoding="utf-8")
DECISION_PERSISTENCE = (ROOT / "supabase/migrations/20261219080358_ai_population_stage4_decision_persistence.sql").read_text(encoding="utf-8")
RESET_BONUS = (ROOT / "supabase/migrations/20261219081525_ai_population_stage4_reset_bonus_and_global_announcement.sql").read_text(encoding="utf-8")
BONUS_SPEND = (ROOT / "supabase/migrations/20261219081726_ai_population_stage4_bonus_spend_reporting.sql").read_text(encoding="utf-8")
BONUS_ACL = (ROOT / "supabase/migrations/20261219081829_ai_population_stage4_bonus_award_acl.sql").read_text(encoding="utf-8")
AI_BONUS_UPGRADE = (ROOT / "supabase/migrations/20261219082151_ai_population_stage4_ai_bonus_upgrade.sql").read_text(encoding="utf-8")
ACTIVITY_COUNTERS = (ROOT / "supabase/migrations/20261219082237_ai_population_stage4_activity_result_counters.sql").read_text(encoding="utf-8")
TEAM_TIMESTAMP = (ROOT / "supabase/migrations/20261219082448_ai_population_stage4_team_activity_timestamp.sql").read_text(encoding="utf-8")
BONUS_CYCLE = (ROOT / "supabase/migrations/20261219082725_ai_population_stage4_bonus_cycle_idempotency.sql").read_text(encoding="utf-8")
RETRY_STABLE = (ROOT / "supabase/migrations/20261219082631_ai_population_stage4_retry_stable_decisions.sql").read_text(encoding="utf-8")
DYNAMIC_DIVISION = (ROOT / "supabase/migrations/20261219083112_ai_population_stage4_dynamic_division_bonus_upgrade.sql").read_text(encoding="utf-8")
FAILURE_ISOLATION = (ROOT / "supabase/migrations/20261219083529_ai_population_stage4_per_entity_failure_isolation.sql").read_text(encoding="utf-8")
SALARY_POSITION = (ROOT / "supabase/migrations/20261219084620_ai_population_stage4_financial_discipline_salary_position.sql").read_text(encoding="utf-8")
PER_ENTITY_FAILURE = (ROOT / "supabase/migrations/20261219083529_ai_population_stage4_per_entity_failure_isolation.sql").read_text(encoding="utf-8")
APPROVED_SALARY = (ROOT / "supabase/migrations/20261219084552_ai_population_stage4_approved_salary_floor.sql").read_text(encoding="utf-8")
FINAL_SALARY = (ROOT / "supabase/migrations/20261219084918_ai_population_stage4_salary_band_minimum_final.sql").read_text(encoding="utf-8")
ADMIN = (ROOT / "src/AdminOperations.tsx").read_text(encoding="utf-8")
DEVELOPMENT_UI = (ROOT / "src/DevelopmentTokens.tsx").read_text(encoding="utf-8")
ECONOMY_WORKFLOW = (ROOT / "supabase/functions/economy-workflows/index.ts").read_text(encoding="utf-8")
POINT = (ROOT / "point.md").read_text(encoding="utf-8")
SCOPE = (ROOT / "docs/AI_POPULATION_AND_DIVISION_LIFECYCLE_SCOPE.md").read_text(encoding="utf-8")

# Reset mode, Off Season guard, attribute floor, and audit.
assert "admin_run_ai_stage4_season_reset" in RESET
assert "mod(v_season_number,5)=0" in RESET
assert "period_type='off_season'" in RESET
assert "greatest(50,v_old-v_reduction)" in RESET
assert "v_old>=55" in RESET
assert "5 + floor(random()*6)" in RESET
assert "caleris_ai_stage4_reset_events" in RESET
assert "exists(select 1 from public.site_admins" in RESET
assert "greatest(50,v_old-v_reduction)" in ATTRIBUTE_FLOOR
assert "v_old>=55" in ATTRIBUTE_FLOOR
assert "admin_run_ai_stage4_season_reset" in RESET_PARITY
assert "v_key text;" not in RESET_PARITY

# Global Reset bonus is separate, idempotent, instant-spendable, and globally announced once.
assert "caleris_development_reset_bonus_accounts" in RESET_BONUS
assert "caleris_development_reset_bonus_ledger" in RESET_BONUS
assert "private.award_development_reset_bonus" in RESET_BONUS
assert "public.member_get_development_reset_bonus" in RESET_BONUS
assert "insert into public.caleris_announcements" in RESET_BONUS
assert "private.enqueue_caleris_notification" not in RESET_BONUS
assert "last_awarded_source_id" in RESET_BONUS
assert "reset_bonus" in RESET_BONUS
assert "reset_bonus_spent" in BONUS_SPEND
assert "revoke all on function private.award_development_reset_bonus" in BONUS_ACL
assert "last_awarded_source_id" in BONUS_CYCLE
assert "v_bonus.last_awarded_source_id" in BONUS_CYCLE

# AI simulation uses dynamic cadence, stable decisions, safe existing workflows, and bonus upgrades.
assert "admin_run_ai_population_simulation" in SIM
assert "caleris_ai_activity_schedule" in SIM
assert "caleris_ai_simulation_decisions" in SIM
assert "activity_weight" in SIM and "personality_affinity" in SIM
assert "idle_probability_gate" in SIM
assert "private.caleris_ai_adjust_duration_seconds('driver'" in SIM
assert "training-roll" in SIM and "success_roll" in SIM
assert "existing_workflow_not_ai_safe" in SIM
assert "last_decision_seed=v_seed" in DECISION_PERSISTENCE
assert "set status=v_status,skip_reason=v_reason,activity_ref=v_attempt_id" in DECISION_PERSISTENCE
assert "public.caleris_ai_team_register_driver" in DECISION_PERSISTENCE
assert "ai_recruitment_workflow_rejected" in DECISION_PERSISTENCE
assert "public.caleris_ai_team_register_driver" in DECISION_PERSISTENCE
assert "private.ai_upgrade_development_reset_bonus" in AI_BONUS_UPGRADE
assert "ai_upgrade_development_reset_bonus('driver'" in AI_BONUS_UPGRADE
assert "ai_upgrade_development_reset_bonus('team'" in AI_BONUS_UPGRADE
assert "driver_bonus_upgrades" in ACTIVITY_COUNTERS
assert "team_bonus_upgrades" in ACTIVITY_COUNTERS
assert "team_recruitments" in ACTIVITY_COUNTERS
assert "last_activity_at=v_now" in TEAM_TIMESTAMP
assert "p_season_id::text||':driver:'" in RETRY_STABLE
assert "p_season_id::text||':team:'" in RETRY_STABLE
assert "coalesce(extract(epoch from v_schedule.last_processed_at)::bigint::text,'initial')" in RETRY_STABLE
assert "hashtextextended(v_seed::text||':'||m.id::text,0)" in RETRY_STABLE
assert "last_activity_at=v_now" in RETRY_STABLE
assert "v_training_completed" in RETRY_STABLE
assert "v_team_bonus_upgrades" in RETRY_STABLE
assert "v_driver_bonus_upgrades" in RETRY_STABLE
assert "v_team_division is null or btrim(v_team_division)=''" in DYNAMIC_DIVISION
assert "v_team_division not in ('premio','zwei')" not in DYNAMIC_DIVISION
assert RETRY_STABLE.count("pg_advisory_xact_lock") >= 1
assert "exists(select 1 from public.site_admins" in RETRY_STABLE
assert "v_phase is null" in RETRY_STABLE
assert FAILURE_ISOLATION.count("exception when others") >= 3
assert "ai_bonus_upgrade_rejected" in FAILURE_ISOLATION
assert "ai_recruitment_workflow_rejected" in FAILURE_ISOLATION
assert "jsonb_build_object('error',sqlerrm)" in FAILURE_ISOLATION
assert "v_financial_discipline:=greatest(0,least(100,coalesce(nullif(v_ai.personality_traits->>'financial_discipline','')::numeric,50)))" in SALARY_POSITION
assert "v_salary:=round(v_candidate.salary_min_eur+(v_candidate.salary_max_eur-v_candidate.salary_min_eur)*(1-(v_financial_discipline/100))*0.20,2)" in SALARY_POSITION
assert "v_salary:=v_candidate.salary_min_eur" not in SALARY_POSITION
assert "ai_bonus_upgrade_rejected" in PER_ENTITY_FAILURE
assert "v_salary:=v_candidate.salary_min_eur" in APPROVED_SALARY
assert "v_financial_discipline" not in APPROVED_SALARY
assert "v_salary:=v_candidate.salary_min_eur" in FINAL_SALARY
assert "v_financial_discipline:=" not in FINAL_SALARY

# Admin controls and member-facing instant bonus UI.
assert "Run AI Simulation" in ADMIN and "Jalankan Season Reset" in ADMIN
assert 'supabase.rpc("admin_run_ai_stage4_season_reset"' in ADMIN
assert 'supabase.rpc("admin_run_ai_population_simulation"' in ADMIN
assert "Driver instant upgrades" in ADMIN and "Team instant upgrades" in ADMIN
assert "member_get_development_reset_bonus" in DEVELOPMENT_UI
assert "Global Reset Bonus" in DEVELOPMENT_UI and "reset_bonus" in DEVELOPMENT_UI
assert 'body.paymentMethod==="reset_bonus"' in ECONOMY_WORKFLOW
assert "Stage 4 simulation cadence decision" in SCOPE
assert "activity-specific" in POINT.lower()

# Exercise approved reset selection, boundary rules, and cadence formula.
def reset_mode(season_number: int) -> str:
    return "global" if season_number > 0 and season_number % 5 == 0 else "seasonal"

assert [reset_mode(n) for n in range(1, 11)] == [
    "seasonal", "seasonal", "seasonal", "seasonal", "global",
    "seasonal", "seasonal", "seasonal", "seasonal", "global",
]

def seasonal_value(old_value: int, reduction: int) -> int:
    if old_value < 55:
        return old_value
    return max(50, old_value - reduction)

for old_value in range(50, 61):
    for reduction in range(5, 11):
        new_value = seasonal_value(old_value, reduction)
        assert new_value >= 50
        if old_value < 55:
            assert new_value == old_value
        else:
            assert 5 <= old_value - new_value <= 10 or new_value == 50

def cadence_hours(weight: float, affinity: float) -> float:
    return max(12, min(168, round(168 - 1.2 * weight - 0.3 * affinity, 2)))

assert cadence_hours(0, 0) == 168
assert cadence_hours(100, 100) == 18
assert cadence_hours(200, 100) == 12
assert cadence_hours(0, 200) == 108
assert cadence_hours(100, 0) == 48

print("AI population Stage 4 reset, bonus ledger, instant upgrades, deterministic cadence, recruitment safety, and Admin UI checks passed.")
