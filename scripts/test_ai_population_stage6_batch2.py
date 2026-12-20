from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MIGRATION = (ROOT / "supabase/migrations/20261220052215_ai_stage6_batch2_commercial_race_weekend_impl.sql").read_text(encoding="utf-8")
SPONSOR_WORKFLOW = (ROOT / "supabase/migrations/20261112185035_sponsorship_lifecycle_workflows.sql").read_text(encoding="utf-8")
BUDGET_ORDER = (ROOT / "supabase/migrations/20261220052421_ai_stage6_batch2_commercial_decision_before_budget.sql").read_text(encoding="utf-8")
CONTRACT_LINEBREAK = (ROOT / "supabase/migrations/20261220052503_ai_stage6_batch2_contract_creator_linebreak.sql").read_text(encoding="utf-8")
FULL_BUDGET = (ROOT / "supabase/migrations/20261220052912_ai_stage6_batch2_full_sponsor_commitment_budget.sql").read_text(encoding="utf-8")
SIMULATION = (ROOT / "supabase/migrations/20261219075714_ai_population_stage4_simulation.sql").read_text(encoding="utf-8")

# AI commercial responses use a distinct, attributable actor and do not impersonate an Owner/Admin.
assert "actor_team_id uuid references public.teams(id)" in MIGRATION
assert "actor_kind in ('admin','member','ai')" in MIGRATION
assert "(actor_kind='ai' and actor_member_id is null and actor_team_id is not null)" in MIGRATION
assert "private.ai_execute_team_commercial_activity" in MIGRATION
assert "private.create_sponsorship_contract_from_offer(v_offer.id)" in MIGRATION
assert "owner_respond_sponsorship_offer(" not in MIGRATION
assert "member_respond_sponsorship_offer(" not in MIGRATION
assert "auth.uid()" not in MIGRATION

# Existing sponsor data and workflows remain canonical: no invented offer/contract/payout amounts.
for token in (
    "public.caleris_sponsors",
    "public.caleris_sponsorship_offers",
    "public.caleris_sponsorship_offer_revisions",
    "public.caleris_sponsorship_contracts",
    "public.caleris_sponsorship_payment_schedule",
    "public.caleris_sponsorship_season_bonus_pools",
    "public.caleris_sponsorship_targets",
    "public.caleris_sponsorship_offer_revisions",
    "v_revision.amount",
    "v_sponsor.default_duration_seasons",
):
    assert token in MIGRATION, token

# AI sponsorship decisions are deterministic, locked, and budget checked.
assert "pg_advisory_xact_lock" in MIGRATION
assert "for update of o skip locked" in MIGRATION
assert "hashtextextended(p_decision_seed::text||':'||v_offer.id::text||':commercial-response',0)" in MIGRATION
assert "greatest(0,least(100,coalesce(p_commercial_focus,50)))" in MIGRATION
assert "sponsor_budget_insufficient" in MIGRATION
assert "if v_roll>=v_focus_score then" in BUDGET_ORDER
assert "if v_sponsor.available_budget is null" in BUDGET_ORDER
assert "v_definition:=replace(v_definition,v_budget_guard,'');" in BUDGET_ORDER
assert "v_definition:=replace(v_definition,v_marker,v_replacement)" in BUDGET_ORDER
assert "position('if v_roll>=v_focus_score then' in v_definition)>" in BUDGET_ORDER
assert "v_contract_id:=private.create_sponsorship_contract_from_offer(v_offer.id);" in CONTRACT_LINEBREAK
assert "v_required:=(v_revision.amount+v_bonus)*v_duration;" in FULL_BUDGET
assert "sum(ps.amount)" in FULL_BUDGET
assert "sum(bp.pool_total-bp.pool_paid)" in FULL_BUDGET
assert "v_definition:=replace(v_definition,v_duration_old,'');" in FULL_BUDGET
assert "v_definition:=replace(v_definition,v_guard_old,v_guard_new)" in FULL_BUDGET
assert "||chr(10)||" in CONTRACT_LINEBREAK
assert "no_available_sponsorship_offer" in MIGRATION
assert "'ai',p_team_id" in MIGRATION
assert "private.ai_execute_team_commercial_activity(v_ai.team_id,p_season_id,v_seed,v_affinity)" in MIGRATION

# Race Weekend has no supported AI pre-race write contract. Keep it phase-gated and fail closed.
assert "no_supported_race_weekend_preparation_contract" in MIGRATION
assert "jsonb_build_object('phase',v_phase,'reason',v_reason)" in MIGRATION
for forbidden in (
    "insert into public.caleris_race_input_sessions",
    "update public.caleris_race_input_sessions",
    "insert into public.caleris_race_result_drafts",
    "update public.caleris_race_result_drafts",
    "insert into public.caleris_race_results",
    "update public.caleris_race_results",
    "insert into public.caleris_race_result_entries",
    "update public.caleris_race_result_entries",
    "insert into public.license_round_standings",
    "update public.license_round_standings",
    "fia_confirm_qualification_input(",
    "fia_confirm_race_result_draft(",
):
    assert forbidden not in MIGRATION.lower(), forbidden

# The canonical Human sponsor and race-result workflows remain unchanged.
assert "public.member_respond_sponsorship_offer" in SPONSOR_WORKFLOW
assert "public.admin_respond_sponsorship_offer" in SPONSOR_WORKFLOW
assert "public.admin_pay_sponsorship_contract" in SPONSOR_WORKFLOW
assert "public.caleris_sponsorship_targets" in SPONSOR_WORKFLOW
assert "caleris_race_input_sessions" not in MIGRATION.lower()
assert "private.ai_execute_team_commercial_activity" not in SIMULATION

print("AI Stage 6 Batch 2 commercial executor, sponsor budget/audit, deterministic decisions and Race Weekend fail-closed checks passed.")
