-- Stage 6 Batch 1 hardening: per-part Development capacity, HQ maintenance, retry idempotency, and canonical HQ lock.
create or replace function private.ai_start_team_development_job(p_team_id uuid,p_decision_seed bigint)
returns jsonb language plpgsql security definer set search_path=''
as $function$
declare
 v_team public.teams%rowtype; v_ai public.caleris_ai_teams%rowtype;
 v_part public.caleris_team_development_parts%rowtype;
 v_price public.caleris_team_development_division_pricing%rowtype;
 v_wallet public.economy_wallet_accounts%rowtype; v_treasury public.economy_wallet_accounts%rowtype;
 v_key text; v_delta numeric:=1; v_new numeric; v_cost numeric; v_seconds numeric;
 v_pit_bonus numeric:=0; v_tx jsonb; v_job uuid; v_idempotency_key text; v_now timestamptz:=clock_timestamp();
begin
 select * into v_team from public.teams where id=p_team_id for update;
 if not found then return jsonb_build_object('status','skipped','reason','team_not_found'); end if;
 select * into v_ai from public.caleris_ai_teams where team_id=p_team_id and population_state='active';
 if not found then return jsonb_build_object('status','skipped','reason','team_not_active_ai'); end if;
 select p.part_key into v_key
 from jsonb_array_elements_text(coalesce(v_ai.development_profile->'priority_order','[]'::jsonb)) with ordinality x(value,ord)
 join public.caleris_team_development_parts p on p.team_id=p_team_id and p.part_key=x.value and p.current_value<100
 where not exists(select 1 from public.caleris_team_development_jobs j
  where j.team_id=p_team_id and j.part_key=p.part_key and j.status='running')
 order by x.ord limit 1;
 if v_key is null then return jsonb_build_object('status','skipped','reason','no_eligible_team_development_part'); end if;
 select * into v_part from public.caleris_team_development_parts
 where team_id=p_team_id and part_key=v_key for update;
 v_new:=least(100,v_part.current_value+v_delta);
 select * into v_price from public.caleris_team_development_division_pricing
 where lower(division_key)=lower(coalesce(v_team.division_key,'')) and part_key=v_key and is_configured;
 if not found or v_price.cash_eur_per_point is null or v_price.cash_eur_per_point<=0 then
  return jsonb_build_object('status','skipped','reason','team_development_cash_price_unavailable');
 end if;
 v_cost:=round((v_new-v_part.current_value)*v_price.cash_eur_per_point,2);
 if v_key='pit_stop_efficiency' then
  select least(8,greatest(0,coalesce((private.team_hq_effects_for_team(p_team_id)->>'pit_stop_efficiency_bonus')::numeric,0))) into v_pit_bonus;
  if v_pit_bonus>0 then v_cost:=round(v_cost*power(0.9::numeric,v_pit_bonus),2); end if;
 end if;
 select * into v_wallet from public.economy_wallet_accounts where account_kind='team' and team_id=p_team_id and is_active for update;
 if not found then return jsonb_build_object('status','skipped','reason','team_wallet_unavailable'); end if;
 select * into v_treasury from public.economy_wallet_accounts where account_kind='development_shop' and is_active order by created_at limit 1 for update;
 if not found then return jsonb_build_object('status','skipped','reason','development_treasury_unavailable'); end if;
 if exists(select 1 from public.caleris_team_development_jobs where team_id=p_team_id and part_key=v_key and status='running') then
  return jsonb_build_object('status','skipped','reason','team_development_part_already_running');
 end if;
 v_idempotency_key:='ai-team-development:'||p_team_id::text||':'||v_key||':'||v_part.current_value::text||':'||v_new::text;
 if exists(select 1 from public.economy_transactions where idempotency_key=v_idempotency_key) then
  return jsonb_build_object('status','skipped','reason','team_development_already_charged');
 end if;
 if v_wallet.balance<v_cost then return jsonb_build_object('status','skipped','reason','team_development_cash_insufficient'); end if;
 v_tx:=private.post_economy_transaction(v_wallet.id,v_treasury.id,v_cost,'development_upgrade',
  'AI Team Development · '||v_key,
  v_idempotency_key,
  null,jsonb_build_object('team_id',p_team_id,'scope','team','attribute_key',v_key,
   'previous_value',v_part.current_value,'new_value',v_new,'point_delta',v_new-v_part.current_value,
   'payment_method','cash','ai_decision_seed',p_decision_seed),null,false);
 v_seconds:=private.caleris_ai_adjust_duration_seconds('team',p_team_id,((v_new-v_part.current_value)*3*3600)::numeric);
 v_seconds:=ceil(v_seconds/60)*60;
 insert into public.caleris_team_development_jobs(team_id,part_key,requested_by,previous_value,new_value,point_delta,
  payment_method,cash_eur_spent,token_spent,started_at,completes_at,status)
 values(p_team_id,v_key,null,v_part.current_value,v_new,v_new-v_part.current_value,'cash',v_cost,0,
  v_now,v_now+make_interval(secs=>v_seconds::integer),'running') returning id into v_job;
 return jsonb_build_object('status','started','job_id',v_job,'part_key',v_key,'previous_value',v_part.current_value,
  'new_value',v_new,'cash_spent',v_cost,'completes_at',v_now+make_interval(secs=>v_seconds::integer),
  'transaction_id',v_tx->>'transaction_id');
end;
$function$;

create or replace function private.ai_start_team_hq_project(p_team_id uuid,p_decision_seed bigint)
returns jsonb language plpgsql security definer set search_path=''
as $function$
declare
 v_team public.teams%rowtype; v_ai public.caleris_ai_teams%rowtype;
 v_config public.caleris_team_hq_facility_configs%rowtype; v_facility public.caleris_team_hq_facilities%rowtype;
 v_wallet public.economy_wallet_accounts%rowtype; v_bank public.economy_wallet_accounts%rowtype;
 v_facility_key text; v_level integer; v_max integer; v_cost numeric; v_days integer; v_idempotency_key text;
 v_restore_level integer; v_base_cost numeric; v_amount numeric;
 v_active integer; v_limit integer; v_factory_bonus integer:=0; v_seconds numeric;
 v_project uuid:=gen_random_uuid(); v_tx jsonb; v_now timestamptz:=clock_timestamp();
begin
 select * into v_team from public.teams where id=p_team_id for update;
 if not found then return jsonb_build_object('status','skipped','reason','team_not_found'); end if;
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('team-hq:'||p_team_id::text,0));
 select * into v_ai from public.caleris_ai_teams where team_id=p_team_id and population_state='active';
 if not found then return jsonb_build_object('status','skipped','reason','team_not_active_ai'); end if;
 v_facility_key:=nullif(v_ai.development_profile->>'hq_focus','');
 if v_facility_key is null then return jsonb_build_object('status','skipped','reason','hq_focus_not_configured'); end if;
 select * into v_config from public.caleris_team_hq_facility_configs
 where facility_key=v_facility_key and is_enabled and unlock_rules='{}'::jsonb;
 if not found then return jsonb_build_object('status','skipped','reason','hq_facility_unavailable_or_locked'); end if;
 select * into v_facility from public.caleris_team_hq_facilities
 where team_id=p_team_id and facility_key=v_facility_key for update;
 if not found then return jsonb_build_object('status','skipped','reason','hq_facility_record_missing'); end if;
 if v_facility.condition<50 then
  v_restore_level:=coalesce(v_facility.maintenance_restore_level,v_facility.level);
  if v_restore_level<1 then return jsonb_build_object('status','skipped','reason','hq_maintenance_restore_level_invalid'); end if;
  v_base_cost:=nullif(v_config.maintenance_by_level->>v_restore_level::text,'')::numeric;
  if v_base_cost is null or v_base_cost<=0 then return jsonb_build_object('status','skipped','reason','hq_maintenance_cost_unconfigured'); end if;
  v_amount:=round(v_base_cost*(100-v_facility.condition)/100,2);
  if v_amount<=0 then return jsonb_build_object('status','skipped','reason','hq_maintenance_cost_invalid'); end if;
  v_idempotency_key:='ai-team-hq-maintenance:'||p_team_id::text||':'||v_facility_key||':'||v_restore_level::text||':'||v_facility.condition::text;
  if exists(select 1 from public.economy_transactions where idempotency_key=v_idempotency_key) then
   return jsonb_build_object('status','skipped','reason','hq_maintenance_already_charged');
  end if;
  select * into v_wallet from public.economy_wallet_accounts where account_kind='team' and team_id=p_team_id and is_active for update;
  if not found then return jsonb_build_object('status','skipped','reason','team_wallet_unavailable'); end if;
  select * into v_bank from public.economy_wallet_accounts where account_kind='vreeo_bank' and is_active for update;
  if not found then return jsonb_build_object('status','skipped','reason','vreeobank_unavailable'); end if;
  if v_wallet.balance<v_amount then return jsonb_build_object('status','skipped','reason','hq_maintenance_cash_insufficient'); end if;
  v_tx:=private.post_economy_transaction(v_wallet.id,v_bank.id,v_amount,'team_hq_upgrade',
   'AI Team HQ maintenance: '||v_config.title||' level '||v_restore_level,v_idempotency_key,null,
   jsonb_build_object('operation','maintenance','team_id',p_team_id,'facility_key',v_facility_key,
    'maintenance_level',v_restore_level,'condition_before',v_facility.condition,'condition_after',100,
    'base_cost',v_base_cost,'ai_decision_seed',p_decision_seed),null,false);
  update public.caleris_team_hq_facilities
   set level=v_restore_level,condition=100,maintenance_restore_level=null,last_maintenance_at=v_now,
    last_condition_decay_at=v_now,updated_at=v_now where id=v_facility.id;
  insert into public.caleris_team_hq_audit_logs(team_id,facility_key,event_type,previous_level,new_level,
   previous_condition,new_condition,amount,metadata,actor_id)
  values(p_team_id,v_facility_key,'maintenance',v_facility.level,v_restore_level,v_facility.condition,100,v_amount,
   jsonb_build_object('transaction_id',v_tx->>'transaction_id','base_cost',v_base_cost,
    'missing_condition_percent',100-v_facility.condition,'ai_decision_seed',p_decision_seed),null);
  return jsonb_build_object('status','maintained','facility_key',v_facility_key,'amount',v_amount,
   'restored_level',v_restore_level,'condition',100,'transaction_id',v_tx->>'transaction_id');
 end if;
 v_level:=v_facility.level+1;
 v_max:=case when lower(coalesce(v_team.division_key,'')) like '%zwei%' then v_config.max_level_zwei else v_config.max_level_premio end;
 if v_level>v_max or v_level>8 then return jsonb_build_object('status','skipped','reason','hq_facility_at_max_level'); end if;
 if v_facility.maintenance_restore_level is not null then return jsonb_build_object('status','skipped','reason','hq_maintenance_restore_required'); end if;
 v_cost:=nullif(v_config.construction_cost_by_level->>v_level::text,'')::numeric;
 v_days:=nullif(v_config.construction_days_by_level->>v_level::text,'')::integer;
 if v_cost is null or v_cost<=0 or v_days is null or v_days<=0 then
  return jsonb_build_object('status','skipped','reason','hq_cost_or_duration_unconfigured');
 end if;
 if v_facility.condition<=v_days then return jsonb_build_object('status','skipped','reason','hq_condition_too_low'); end if;
 v_idempotency_key:='ai-team-hq:'||p_team_id::text||':'||v_facility_key||':'||v_level::text;
 if exists(select 1 from public.economy_transactions where idempotency_key=v_idempotency_key) then
  return jsonb_build_object('status','skipped','reason','hq_project_already_charged');
 end if;
 if exists(select 1 from public.caleris_team_hq_projects where team_id=p_team_id and facility_key=v_facility_key and status in ('queued','in_progress')) then
  return jsonb_build_object('status','skipped','reason','hq_facility_project_already_running');
 end if;
 select count(*) into v_active from public.caleris_team_hq_projects where team_id=p_team_id and status in ('queued','in_progress');
 select round(greatest(0,coalesce((private.team_hq_effects_for_team(p_team_id)->>'factory_production_capacity_bonus')::numeric,0)))::integer into v_factory_bonus;
 v_limit:=least(3,2+least(1,greatest(0,v_factory_bonus)));
 if v_active>=v_limit then return jsonb_build_object('status','skipped','reason','hq_project_capacity_full'); end if;
 select * into v_wallet from public.economy_wallet_accounts where account_kind='team' and team_id=p_team_id and is_active for update;
 if not found then return jsonb_build_object('status','skipped','reason','team_wallet_unavailable'); end if;
 select * into v_bank from public.economy_wallet_accounts where account_kind='vreeo_bank' and is_active for update;
 if not found then return jsonb_build_object('status','skipped','reason','vreeobank_unavailable'); end if;
 if v_wallet.balance<v_cost then return jsonb_build_object('status','skipped','reason','team_hq_cash_insufficient'); end if;
 v_tx:=private.post_economy_transaction(v_wallet.id,v_bank.id,v_cost,'team_hq_upgrade',
  'AI Team HQ upgrade: '||v_config.title||' ke level '||v_level,
  v_idempotency_key,null,
  jsonb_build_object('team_id',p_team_id,'facility_key',v_facility_key,'target_level',v_level,
   'project_id',v_project,'ai_decision_seed',p_decision_seed),null,false);
 v_seconds:=private.caleris_ai_adjust_duration_seconds('team',p_team_id,(v_days*86400)::numeric);
 v_seconds:=ceil(v_seconds/60)*60;
 insert into public.caleris_team_hq_projects(id,team_id,facility_key,target_level,status,cost,started_at,completes_at,created_by)
 values(v_project,p_team_id,v_facility_key,v_level,'in_progress',v_cost,v_now,
  v_now+make_interval(secs=>v_seconds::integer),null);
 return jsonb_build_object('status','started','project_id',v_project,'facility_key',v_facility_key,
  'target_level',v_level,'cost',v_cost,'completes_at',v_now+make_interval(secs=>v_seconds::integer),
  'transaction_id',v_tx->>'transaction_id');
end;
$function$;

revoke all on function private.ai_start_team_development_job(uuid,bigint) from public,anon,authenticated;
revoke all on function private.ai_start_team_hq_project(uuid,bigint) from public,anon,authenticated;
grant execute on function private.ai_start_team_development_job(uuid,bigint) to service_role;
grant execute on function private.ai_start_team_hq_project(uuid,bigint) to service_role;
