from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MARKET = (ROOT / "supabase/migrations/20261220032610_ai_stage6_batch1_driver_market_executor.sql").read_text(encoding="utf-8")
TEAM = (ROOT / "supabase/migrations/20261220032759_ai_stage6_batch1_team_development_hq_executors.sql").read_text(encoding="utf-8")
SERVICE_ACTOR = (ROOT / "supabase/migrations/20261220032826_ai_team_development_service_actor.sql").read_text(encoding="utf-8")
HARDENING = (ROOT / "supabase/migrations/20261220033825_ai_team_executor_idempotency_concurrency.sql").read_text(encoding="utf-8")
OWNER_GUARD = (ROOT / "supabase/migrations/20261118191500_restrict_free_agent_contract_negotiation_to_owner.sql").read_text(encoding="utf-8")
ISOLATION = (ROOT / "supabase/migrations/20261220033104_ai_stage6_batch1_executor_failure_isolation.sql").read_text(encoding="utf-8")
MAINTENANCE_STATUS = (ROOT / "supabase/migrations/20261220034213_ai_team_hq_maintenance_result_status.sql").read_text(encoding="utf-8")
MARKET_RETRY_GUARD = (ROOT / "supabase/migrations/20261220034540_ai_market_counter_limit_fallback_guard.sql").read_text(encoding="utf-8")
MARKET_ACTIVE_SEASON = (ROOT / "supabase/migrations/20261220034733_ai_driver_market_active_season_guard.sql").read_text(encoding="utf-8")
JOB_SEARCH = (ROOT / "src/JobSearch.tsx").read_text(encoding="utf-8")
DRIVER_MARKET = (ROOT / "src/DriverTransferMarket.tsx").read_text(encoding="utf-8")

# Incoming Human Team offer responses are Free-Agent-only and use the canonical RPC.
assert "v_driver.team_id is not null" in MARKET
assert "not exists(select 1 from public.caleris_ai_teams at where at.team_id=n.team_id)" in MARKET
assert "owner_member.role='Owner'" in MARKET
assert "o.response='pending'" in MARKET
assert "public.caleris_ai_respond_free_agent_contract_negotiation" in MARKET
assert "v_action:='accept'" in MARKET and "v_action:='reject'" in MARKET and "v_action:='counter'" in MARKET
assert "v_band.salary_min_eur" in MARKET and "v_band.salary_max_eur" in MARKET
assert "no_supported_driver_feedback_workflow" in MARKET
assert "private.ai_execute_driver_market_activity(v_ai.member_id,v_seed)" in MARKET
assert "v_actor.role<>'Owner'" in OWNER_GUARD
assert "Hanya Team Owner yang dapat mengajukan kontrak Free Agent." in OWNER_GUARD

# No AI Driver outbound application/offer flow; Human Team recruitment can still see AI Free Agents.
assert 'const freeAgents=useMemo(()=>members.filter(m=>m.role==="Driver"&&!m.team_id' in DRIVER_MARKET
assert 'm.is_ai' not in DRIVER_MARKET[DRIVER_MARKET.index("const freeAgents="):DRIVER_MARKET.index("const teamDriverCount=")]
assert ".rpc(" not in JOB_SEARCH

# Regular AI Team Development uses canonical pricing, economy, jobs, completion and history.
assert "public.caleris_team_development_division_pricing" in TEAM
assert "private.post_economy_transaction" in TEAM
assert "development_upgrade" in TEAM
assert "public.caleris_team_development_jobs" in TEAM
assert "public.caleris_team_development_part_history" in TEAM
assert "private.caleris_ai_adjust_duration_seconds('team'" in TEAM
assert "private.ai_start_team_development_job(v_ai.team_id,v_seed)" in TEAM
assert "team_development_already_charged" in HARDENING
assert "j.part_key=p.part_key and j.status='running'" in HARDENING
assert "part_key=v_key and status='running'" in HARDENING
assert "hq_project_already_charged" in HARDENING
assert "maintenance_by_level" in HARDENING
assert "caleris_team_hq_audit_logs" in HARDENING
assert "condition=100" in HARDENING
assert "maintenance_restore_level=null" in HARDENING
assert "v_action_result->>''status''=''maintained'' then v_status:=''completed''" in TEAM
assert "v_new" in MAINTENANCE_STATUS and "maintained" in MAINTENANCE_STATUS
assert "v_action_result->>''status''=''maintained''" in TEAM
assert "hashtextextended('team-hq:'||p_team_id::text,0)" in HARDENING
assert "v_status:=''skipped'';v_reason:=''no_global_reset_bonus'';" in TEAM
assert "v_action_result:=private.ai_start_team_development_job(v_ai.team_id,v_seed)" in TEAM

# AI Team HQ respects configured focus, facility state, capacity, canonical money/project records.
assert "development_profile->>'hq_focus'" in TEAM
assert "unlock_rules='{}'::jsonb" in TEAM
assert "maintenance_restore_level is not null" in TEAM
assert "v_facility.condition<=v_days" in TEAM
assert "v_limit:=least(3,2+least(1,greatest(0,v_factory_bonus)))" in TEAM
assert "'team_hq_upgrade'" in TEAM and "account_kind='vreeo_bank'" in TEAM
assert "public.caleris_team_hq_projects" in TEAM
assert "private.ai_start_team_hq_project(v_ai.team_id,v_seed)" in TEAM
assert "private.ai_complete_due_team_projects()" in TEAM

# Service-owned AI work never impersonates a Human requester.
assert "alter column requested_by drop not null" in SERVICE_ACTOR
assert "values(p_team_id,v_key,null," in TEAM
assert "created_by)" in TEAM and "values(v_project,p_team_id,v_facility_key,v_level,'in_progress'" in TEAM

# Due completions isolate failures per entity and keep failed work pending.
assert ISOLATION.count("exception when others then") >= 2
assert "remains pending after isolated completion failure" in ISOLATION
assert "private.ai_execute_driver_market_activity" in ISOLATION
assert "Batas counter-offer negosiasi telah tercapai" in MARKET_RETRY_GUARD
assert "position('Batas counter-offer negosiasi telah tercapai' in sqlerrm)=0" in MARKET_RETRY_GUARD
assert "incoming_offer_outside_salary_band" in MARKET_RETRY_GUARD
assert "n.season_id=(select s.id from public.license_seasons s where s.status='active' limit 1)" in MARKET_ACTIVE_SEASON
assert "and ai.population_state='active'" not in ISOLATION
assert "ai.team_id=j.team_id" in ISOLATION and "ai.team_id=p.team_id" in ISOLATION

print("AI Stage 6 Batch 1 market, feedback fail-closed, Development, HQ, authorization and failure-isolation checks passed.")
