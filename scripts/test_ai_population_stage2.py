from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]

def read(path: str) -> str:
    return (ROOT / path).read_text(encoding="utf-8")

POINT = read("point.md")
SEED = read("supabase/seed/ai_population_testing.sql")
IDENTITY = read("supabase/migrations/20261218171521_ai_population_identity_foundation.sql")
DURATION = read("supabase/migrations/20261218180017_ai_duration_human_preserve.sql")
CONTINUITY = read("supabase/migrations/20261219015956_ai_continuity_contract_end.sql")
PUBLIC_IDENTITY = read("supabase/migrations/20261219020235_ai_public_directory_identity.sql")
FIXTURE_RETIREMENT = read("supabase/migrations/20261219020610_ai_fixture_roster_deactivation.sql")
AI_TEAM_RECRUITMENT = read("supabase/migrations/20261219021146_ai_team_recruitment_idempotency.sql")
AI_TEAM_FINALIZATION = read("supabase/migrations/20261219021100_ai_team_recruitment_finalization_guard.sql")
AI_DRIVER_RESPONSE = read("supabase/migrations/20261219021254_ai_driver_negotiation_response.sql")
AI_BANKRUPTCY = read("supabase/migrations/20261219021706_ai_bankruptcy_reserve_replacement.sql")
AI_BANKRUPTCY_COLUMN_FIX = read("supabase/migrations/20261219021750_ai_bankruptcy_reason_column_fix.sql")
AI_REPLACEMENT_UNLIST = read("supabase/migrations/20261219021858_ai_replacement_unlist_bankrupt_team.sql")

team_array = re.search(r"v_team_names text\[\]:=ARRAY\[(.*?)\];", SEED, re.S)
first_array = re.search(r"v_first text\[\]:=ARRAY\[(.*?)\];", SEED, re.S)
last_array = re.search(r"v_last text\[\]:=ARRAY\[(.*?)\];", SEED, re.S)
assert team_array and first_array and last_array
count_literals = lambda value: len(re.findall(r"'[^']+'", value))
assert count_literals(team_array.group(1)) == 36, "Testing seed must define 36 unique AI Team names"
assert count_literals(first_array.group(1)) * count_literals(last_array.group(1)) == 84, "Testing seed must define exactly 84 AI Driver identities"
assert "v_division:=case when v_i<=12 then 'premio' when v_i<=24 then 'zwei' else null end" in SEED
assert "v_state:=case when v_i<=24 then 'active' else 'reserve' end" in SEED
assert "testing_only" in SEED and "v_total_teams<>13" in SEED and "v_fixture_count<>13" in SEED
assert "public.caleris_ai_teams" in IDENTITY and "public.caleris_ai_drivers" in IDENTITY
assert "1.10" in POINT and "round upward to the next whole minute" in POINT

assert "private.caleris_ai_adjust_duration_seconds" in DURATION
assert "ceil((p_human_duration_seconds*v_multiplier)/60.0)*60" in DURATION
assert "return p_human_duration_seconds::integer" in DURATION

assert "completion_reason='ai_driver_contract_expired'" in CONTINUITY
assert "completion_reason='human_driver_recruited'" in CONTINUITY
assert "set team_id=null" in CONTINUITY
assert "set is_hiatus=true" in CONTINUITY
assert "set status='ended'" in CONTINUITY

assert "true AS is_ai" in PUBLIC_IDENTITY
assert "caleris_public_member_directory" in PUBLIC_IDENTITY
assert "caleris_public_race_participants" in PUBLIC_IDENTITY
assert "caleris_public_team_profiles" in PUBLIC_IDENTITY
assert "team_is_ai" in PUBLIC_IDENTITY

assert "SET division_key = NULL" in FIXTURE_RETIREMENT
assert "takeover_listed = false" in FIXTURE_RETIREMENT
assert "FROM public.caleris_ai_fixture_archives" in FIXTURE_RETIREMENT

assert "caleris_ai_team_register_driver" in AI_TEAM_RECRUITMENT
assert "request.jwt.claim.role" in AI_TEAM_RECRUITMENT and "service_role" in AI_TEAM_RECRUITMENT
assert "caleris_driver_salary_bands" in AI_TEAM_RECRUITMENT
assert "v_roster_count>=2" in AI_TEAM_RECRUITMENT
assert "for update" in AI_TEAM_RECRUITMENT.lower()
assert "license_season_roster_snapshots" in AI_TEAM_RECRUITMENT
assert "on conflict(round_id,member_id) do update" in AI_TEAM_RECRUITMENT
assert "v_division.status='completed'" in AI_TEAM_FINALIZATION
assert "REVOKE ALL ON FUNCTION" in AI_TEAM_RECRUITMENT

assert "caleris_ai_respond_free_agent_contract_negotiation" in AI_DRIVER_RESPONSE
assert "pending_registration" in AI_DRIVER_RESPONSE
assert "p_action not in ('accept','reject','counter')" in AI_DRIVER_RESPONSE
assert "v_total_counters" in AI_DRIVER_RESPONSE and "is_counter" in AI_DRIVER_RESPONSE
assert "caleris_driver_salary_bands" in AI_DRIVER_RESPONSE
assert "REVOKE ALL ON FUNCTION" in AI_DRIVER_RESPONSE

assert "caleris_ai_fill_bankruptcy_vacancy" in AI_BANKRUPTCY
assert "pending_admin_review" in AI_BANKRUPTCY and "needs_reserve" in AI_BANKRUPTCY
assert "admin_alert" in AI_BANKRUPTCY and "caleris_notifications" in AI_BANKRUPTCY
assert "ai_bankruptcy_reserve_required" in AI_BANKRUPTCY
assert "ai.population_state='bankrupt'" in AI_BANKRUPTCY
assert "license_season_team_snapshots" in AI_BANKRUPTCY
assert "license_team_final_standings" in AI_BANKRUPTCY
assert "bankrupt_reason" in AI_BANKRUPTCY_COLUMN_FIX
assert "takeover_listed=false" in AI_REPLACEMENT_UNLIST
assert "for update of ai,t skip locked" in AI_BANKRUPTCY.lower()
assert "bankrupt_team_id uuid not null unique" in AI_BANKRUPTCY.lower()
assert "for update" in AI_DRIVER_RESPONSE.lower()

print("AI population Stage 1–2 seed, identity, duration, continuity, public directory, fixture retirement, AI Team recruitment, and AI Driver negotiation checks passed.")
