begin;

-- Stage 6 Batch 3: bounded, auditable exposure ledger for existing AI Team workflows.
create table if not exists public.caleris_ai_risk_exposure_ledger (
  id uuid primary key default gen_random_uuid(),
  run_id uuid not null references public.caleris_ai_simulation_runs(id) on delete restrict,
  season_id uuid not null references public.license_seasons(id) on delete restrict,
  team_id uuid not null references public.teams(id) on delete restrict,
  activity_key text not null check (activity_key in ('recruitment','hq','commercial','development')),
  decision_seed bigint not null,
  risk_budget numeric not null check (risk_budget between 0 and 100),
  risk_tolerance numeric not null check (risk_tolerance between 0 and 100),
  wallet_balance_snapshot numeric not null check (wallet_balance_snapshot >= 0),
  exposure_eur numeric not null check (exposure_eur >= 0),
  single_action_cap_eur numeric not null check (single_action_cap_eur >= 0),
  season_cap_eur numeric not null check (season_cap_eur >= 0),
  idempotency_key text not null unique,
  created_at timestamptz not null default clock_timestamp(),
  unique (run_id, team_id, activity_key)
);

alter table public.caleris_ai_risk_exposure_ledger enable row level security;
revoke all on public.caleris_ai_risk_exposure_ledger from public, anon, authenticated, service_role;
grant select on public.caleris_ai_risk_exposure_ledger to authenticated;
drop policy if exists caleris_ai_risk_exposure_admin_read on public.caleris_ai_risk_exposure_ledger;
create policy caleris_ai_risk_exposure_admin_read
  on public.caleris_ai_risk_exposure_ledger
  for select to authenticated
  using (exists (
    select 1 from public.site_admins a where a.user_id=(select auth.uid())
  ));

create or replace function private.ai_team_risk_begin(
  p_team_id uuid,
  p_season_id uuid,
  p_run_id uuid,
  p_activity_key text,
  p_decision_seed bigint
) returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_ai public.caleris_ai_teams%rowtype;
  v_wallet public.economy_wallet_accounts%rowtype;
  v_budget numeric;
  v_tolerance numeric;
  v_single_cap numeric;
  v_season_cap numeric;
begin
  if p_activity_key not in ('recruitment','hq','commercial','development') then
    return jsonb_build_object('allowed',false,'reason','risk_action_not_whitelisted');
  end if;

  select * into v_ai
  from public.caleris_ai_teams
  where team_id=p_team_id and population_state='active'
  for update;
  if not found then
    return jsonb_build_object('allowed',false,'reason','ai_team_not_active');
  end if;

  v_budget:=nullif(v_ai.activity_profile->>'risk_budget','')::numeric;
  v_tolerance:=nullif(v_ai.personality_traits->>'risk_tolerance','')::numeric;
  if v_budget is null or v_budget<0 or v_budget>100
     or v_tolerance is null or v_tolerance<0 or v_tolerance>100 then
    return jsonb_build_object('allowed',false,'reason','risk_profile_invalid');
  end if;
  if v_budget<=0 or v_tolerance<25 then
    return jsonb_build_object('allowed',false,'reason','risk_profile_below_action_threshold',
      'risk_budget',v_budget,'risk_tolerance',v_tolerance);
  end if;

  select * into v_wallet
  from public.economy_wallet_accounts
  where account_kind='team' and team_id=p_team_id and is_active
  for update;
  if not found or v_wallet.balance is null or v_wallet.balance<=0 then
    return jsonb_build_object('allowed',false,'reason','team_wallet_unavailable');
  end if;

  -- risk_budget is a 0-100 policy score, not a wallet grant:
  -- single action cap is 1%-5%; total season cap is 5%-20% of the current wallet.
  v_single_cap:=round(v_wallet.balance*(0.01+(0.04*v_budget/100)),2);
  v_season_cap:=round(v_wallet.balance*(0.05+(0.15*v_budget/100)),2);

  update public.caleris_ai_simulation_decisions
  set metadata=metadata||jsonb_build_object('risk_policy',jsonb_build_object(
    'status','pending',
    'activity_key',p_activity_key,
    'risk_budget',v_budget,
    'risk_tolerance',v_tolerance,
    'wallet_balance_snapshot',v_wallet.balance,
    'single_action_cap_eur',v_single_cap,
    'season_cap_eur',v_season_cap,
    'cooldown_hours',greatest(12,least(168,round(
      168-(coalesce(nullif(v_ai.activity_profile->>'risk_budget','')::numeric,0)*1.2)
        -(coalesce(nullif(v_ai.personality_traits->>'risk_tolerance','')::numeric,50)*0.3),2
    )))
  ))
  where run_id=p_run_id and entity_kind='team' and entity_id=p_team_id
    and activity_key=p_activity_key and decision_seed=p_decision_seed;

  if not found then
    return jsonb_build_object('allowed',false,'reason','risk_decision_not_persisted');
  end if;

  return jsonb_build_object(
    'allowed',true,'risk_budget',v_budget,'risk_tolerance',v_tolerance,
    'wallet_balance_snapshot',v_wallet.balance,
    'single_action_cap_eur',v_single_cap,'season_cap_eur',v_season_cap
  );
end;
$function$;

create or replace function private.ai_team_risk_commit(
  p_team_id uuid,
  p_season_id uuid,
  p_run_id uuid,
  p_activity_key text,
  p_decision_seed bigint,
  p_exposure_eur numeric
) returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_policy jsonb;
  v_budget numeric;
  v_tolerance numeric;
  v_wallet_balance numeric;
  v_single_cap numeric;
  v_season_cap numeric;
  v_exposure numeric;
  v_prior numeric:=0;
  v_key text;
  v_existing public.caleris_ai_risk_exposure_ledger%rowtype;
begin
  if p_activity_key not in ('recruitment','hq','commercial','development') then
    return jsonb_build_object('allowed',false,'reason','risk_action_not_whitelisted');
  end if;
  if p_exposure_eur is null or p_exposure_eur<0 then
    return jsonb_build_object('allowed',false,'reason','risk_exposure_invalid');
  end if;

  select metadata->'risk_policy' into v_policy
  from public.caleris_ai_simulation_decisions
  where run_id=p_run_id and entity_kind='team' and entity_id=p_team_id
    and activity_key=p_activity_key and decision_seed=p_decision_seed
  for update;
  if v_policy is null or v_policy->>'status'<>'pending' then
    return jsonb_build_object('allowed',false,'reason','risk_policy_snapshot_missing');
  end if;

  v_budget:=(v_policy->>'risk_budget')::numeric;
  v_tolerance:=(v_policy->>'risk_tolerance')::numeric;
  v_wallet_balance:=(v_policy->>'wallet_balance_snapshot')::numeric;
  v_single_cap:=(v_policy->>'single_action_cap_eur')::numeric;
  v_season_cap:=(v_policy->>'season_cap_eur')::numeric;
  v_exposure:=round(p_exposure_eur,2);

  v_key:='ai-risk:'||p_season_id::text||':'||p_team_id::text||':'||
    p_activity_key||':'||p_decision_seed::text;

  select * into v_existing
  from public.caleris_ai_risk_exposure_ledger
  where idempotency_key=v_key
  for update;
  if found then
    return jsonb_build_object(
      'allowed',v_existing.exposure_eur=v_exposure,
      'reason',case when v_existing.exposure_eur=v_exposure then 'risk_decision_already_committed' else 'risk_idempotency_conflict' end,
      'exposure_eur',v_existing.exposure_eur
    );
  end if;

  select coalesce(sum(exposure_eur),0) into v_prior
  from public.caleris_ai_risk_exposure_ledger
  where team_id=p_team_id and season_id=p_season_id;

  if v_exposure>v_single_cap then
    return jsonb_build_object('allowed',false,'reason','risk_single_action_cap_exceeded',
      'exposure_eur',v_exposure,'single_action_cap_eur',v_single_cap);
  end if;
  if v_prior+v_exposure>v_season_cap then
    return jsonb_build_object('allowed',false,'reason','risk_season_exposure_cap_exceeded',
      'exposure_eur',v_exposure,'prior_exposure_eur',v_prior,'season_cap_eur',v_season_cap);
  end if;

  insert into public.caleris_ai_risk_exposure_ledger(
    run_id,season_id,team_id,activity_key,decision_seed,risk_budget,risk_tolerance,
    wallet_balance_snapshot,exposure_eur,single_action_cap_eur,season_cap_eur,idempotency_key
  ) values (
    p_run_id,p_season_id,p_team_id,p_activity_key,p_decision_seed,v_budget,v_tolerance,
    v_wallet_balance,v_exposure,v_single_cap,v_season_cap,v_key
  );

  update public.caleris_ai_simulation_decisions
  set metadata=metadata||jsonb_build_object('risk_policy',
    v_policy||jsonb_build_object('status','approved','exposure_eur',v_exposure,
      'prior_season_exposure_eur',v_prior,'idempotency_key',v_key))
  where run_id=p_run_id and entity_kind='team' and entity_id=p_team_id
    and activity_key=p_activity_key and decision_seed=p_decision_seed;

  return jsonb_build_object('allowed',true,'exposure_eur',v_exposure,
    'single_action_cap_eur',v_single_cap,'season_cap_eur',v_season_cap,
    'prior_season_exposure_eur',v_prior);
end;
$function$;

revoke all on function private.ai_team_risk_begin(uuid,uuid,uuid,text,bigint)
  from public,anon,authenticated,service_role;
revoke all on function private.ai_team_risk_commit(uuid,uuid,uuid,text,bigint,numeric)
  from public,anon,authenticated,service_role;

do $migration$
declare
  v_definition text;
  v_declaration_old text:='v_action_result jsonb;';
  v_declaration_new text:='v_action_result jsonb;'||chr(10)||
    ' v_risk_policy jsonb;'||chr(10)||
    ' v_risk_result jsonb;'||chr(10)||
    ' v_risk_exposure numeric:=0;';
  v_dev_call text:='v_action_result:=private.ai_start_team_development_job(v_ai.team_id,v_seed);';
  v_dev_call_new text:='v_risk_policy:=private.ai_team_risk_begin(v_ai.team_id,p_season_id,v_run.id,''development'',v_seed);'||chr(10)||
    '      if not coalesce((v_risk_policy->>''allowed'')::boolean,false) then v_risk_result:=v_risk_policy;raise exception ''AI risk policy denied'';end if;'||chr(10)||
    '      v_action_result:=private.ai_start_team_development_job(v_ai.team_id,v_seed);';
  v_dev_result text:='if v_action_result->>''status''=''started'' then v_status:=''started''; else v_status:=''skipped'';v_reason:=coalesce(v_action_result->>''reason'',''team_development_not_started'');end if;';
  v_dev_result_new text:=v_dev_result||chr(10)||
    '      if v_status=''started'' then v_risk_exposure:=coalesce(nullif(v_action_result->>''cash_spent'','''')::numeric,0);'||
    ' v_risk_result:=private.ai_team_risk_commit(v_ai.team_id,p_season_id,v_run.id,''development'',v_seed,v_risk_exposure);'||
    ' if not coalesce((v_risk_result->>''allowed'')::boolean,false) then raise exception ''AI risk exposure denied'';end if;end if;';
  v_hq_call text:='v_action_result:=private.ai_start_team_hq_project(v_ai.team_id,v_seed);';
  v_hq_call_new text:='v_risk_policy:=private.ai_team_risk_begin(v_ai.team_id,p_season_id,v_run.id,''hq'',v_seed);'||chr(10)||
    '     if not coalesce((v_risk_policy->>''allowed'')::boolean,false) then v_risk_result:=v_risk_policy;raise exception ''AI risk policy denied'';end if;'||chr(10)||
    '     v_action_result:=private.ai_start_team_hq_project(v_ai.team_id,v_seed);';
  v_hq_result text:='if v_action_result->>''status''=''started'' then v_status:=''started'';elsif v_action_result->>''status''=''maintained'' then v_status:=''completed'';else v_status:=''skipped'';v_reason:=coalesce(v_action_result->>''reason'',''hq_project_not_started'');end if;';
  v_hq_result_new text:=v_hq_result||chr(10)||
    '     if v_status in (''started'',''completed'') then v_risk_exposure:=coalesce(nullif(v_action_result->>''cost'','''')::numeric,nullif(v_action_result->>''amount'','''')::numeric,0);'||
    ' v_risk_result:=private.ai_team_risk_commit(v_ai.team_id,p_season_id,v_run.id,''hq'',v_seed,v_risk_exposure);'||
    ' if not coalesce((v_risk_result->>''allowed'')::boolean,false) then raise exception ''AI risk exposure denied'';end if;end if;';
  v_commercial_call text:='v_action_result:=private.ai_execute_team_commercial_activity(v_ai.team_id,p_season_id,v_seed,v_affinity);';
  v_commercial_call_new text:='v_risk_policy:=private.ai_team_risk_begin(v_ai.team_id,p_season_id,v_run.id,''commercial'',v_seed);'||chr(10)||
    '     if not coalesce((v_risk_policy->>''allowed'')::boolean,false) then v_risk_result:=v_risk_policy;raise exception ''AI risk policy denied'';end if;'||chr(10)||
    '     v_action_result:=private.ai_execute_team_commercial_activity(v_ai.team_id,p_season_id,v_seed,v_affinity);';
  v_commercial_result text:='if v_action_result->>''status'' in (''accepted'',''rejected'') then v_status:=''completed''; else v_status:=''skipped'';v_reason:=coalesce(v_action_result->>''reason'',''commercial_offer_not_actionable'');end if;';
  v_commercial_result_new text:=v_commercial_result||chr(10)||
    '     if v_status=''completed'' then v_risk_exposure:=coalesce(nullif(v_action_result->>''risk_exposure'','''')::numeric,0);'||
    ' v_risk_result:=private.ai_team_risk_commit(v_ai.team_id,p_season_id,v_run.id,''commercial'',v_seed,v_risk_exposure);'||
    ' if not coalesce((v_risk_result->>''allowed'')::boolean,false) then raise exception ''AI risk exposure denied'';end if;end if;';
  v_recruit_call text:='v_action_result:=public.caleris_ai_team_register_driver(v_ai.team_id,v_candidate.member_id,p_season_id,v_salary);';
  v_recruit_call_new text:='v_risk_policy:=private.ai_team_risk_begin(v_ai.team_id,p_season_id,v_run.id,''recruitment'',v_seed);'||chr(10)||
    '       if not coalesce((v_risk_policy->>''allowed'')::boolean,false) then v_risk_result:=v_risk_policy;raise exception ''AI risk policy denied'';end if;'||chr(10)||
    '       v_action_result:=public.caleris_ai_team_register_driver(v_ai.team_id,v_candidate.member_id,p_season_id,v_salary);';
  v_recruit_result text:='v_status:=''completed'';v_team_recruitments:=v_team_recruitments+1;';
  v_recruit_result_new text:='v_status:=''completed'';'||chr(10)||
    '       v_risk_exposure:=v_salary;'||
    ' v_risk_result:=private.ai_team_risk_commit(v_ai.team_id,p_season_id,v_run.id,''recruitment'',v_seed,v_risk_exposure);'||
    ' if not coalesce((v_risk_result->>''allowed'')::boolean,false) then raise exception ''AI risk exposure denied'';end if;'||
    ' v_team_recruitments:=v_team_recruitments+1;';
  v_risk_anchor text:='elsif v_activity.activity_key=''race_weekend'' then'||chr(10)||
    '    v_status:=''skipped'';'||chr(10)||
    '    v_reason:=''no_supported_race_weekend_preparation_contract'';'||chr(10)||
    '    v_action_result:=jsonb_build_object(''phase'',v_phase,''reason'',v_reason);';
  v_risk_branch text:='elsif v_activity.activity_key=''risk'' then'||chr(10)||
    '    v_status:=''completed'';'||chr(10)||
    '    v_action_result:=jsonb_build_object(''status'',''assessed'',''risk_budget'',coalesce(nullif(v_ai.activity_profile->>''risk_budget'','''')::numeric,0),'||
    '''risk_tolerance'',coalesce(nullif(v_ai.personality_traits->>''risk_tolerance'','''')::numeric,50),'||
    '''whitelist'',jsonb_build_array(''recruitment'',''hq'',''commercial'',''development''),'||
    '''single_action_cap_pct_min'',1,''single_action_cap_pct_max'',5,'||
    '''season_exposure_cap_pct_min'',5,''season_exposure_cap_pct_max'',20,'||
    '''cooldown_hours'',v_interval);';
  v_tail text;
  v_team_marker text:='-- Team activity decisions are persisted and explicitly skipped until a validated AI executor exists.';
begin
  if position(v_declaration_new in v_definition)>0 then
    raise exception 'Stage 6 Batch 3 simulation declarations already exist.';
  end if;
  select pg_get_functiondef('public.admin_run_ai_population_simulation(uuid)'::regprocedure)
    into v_definition;
  if position(v_declaration_old in v_definition)=0 then
    raise exception 'Stage 6 Batch 3 simulation declaration insertion point not found.';
  end if;
  v_definition:=replace(v_definition,v_declaration_old,v_declaration_new);

  if position(v_dev_call in v_definition)=0 or position(v_dev_result in v_definition)=0
     or position(v_hq_call in v_definition)=0 or position(v_hq_result in v_definition)=0
     or position(v_commercial_call in v_definition)=0 or position(v_commercial_result in v_definition)=0
     or position(v_recruit_call in v_definition)=0 or position(v_recruit_result in v_definition)=0 then
    raise exception 'Stage 6 Batch 3 executor insertion points not found.';
  end if;

  v_definition:=replace(v_definition,v_dev_call,v_dev_call_new);
  v_definition:=replace(v_definition,v_dev_result,v_dev_result_new);
  v_definition:=replace(v_definition,v_hq_call,v_hq_call_new);
  v_definition:=replace(v_definition,v_hq_result,v_hq_result_new);
  v_definition:=replace(v_definition,v_commercial_call,v_commercial_call_new);
  v_definition:=replace(v_definition,v_commercial_result,v_commercial_result_new);
  v_definition:=replace(v_definition,v_recruit_call,v_recruit_call_new);
  v_definition:=replace(v_definition,v_recruit_result,v_recruit_result_new);

  if position(v_team_marker in v_definition)=0 then
    raise exception 'Stage 6 Batch 3 Team activity marker not found.';
  end if;
  v_tail:=substring(v_definition from position(v_team_marker in v_definition));
  v_tail:=replace(v_tail,
    'v_status:=''started'';v_reason:=null;v_attempt_id:=null;v_action_result:=null;',
    'v_status:=''started'';v_reason:=null;v_attempt_id:=null;v_action_result:=null;v_risk_policy:=null;v_risk_result:=null;v_risk_exposure:=0;');
  if position(v_risk_anchor in v_tail)=0 then
    raise exception 'Stage 6 Batch 3 Team Risk activity insertion point not found.';
  end if;
  v_tail:=replace(v_tail,v_risk_anchor,v_risk_branch||chr(10)||'   '||v_risk_anchor);
  v_definition:=substring(v_definition from 1 for position(v_team_marker in v_definition)-1)||v_tail;

  if position('private.ai_team_risk_begin(v_ai.team_id,p_season_id,v_run.id,''development'',v_seed)' in v_definition)=0
     or position('private.ai_team_risk_commit(v_ai.team_id,p_season_id,v_run.id,''recruitment'',v_seed,v_risk_exposure)' in v_definition)=0
     or position('v_activity.activity_key=''risk'' then' in v_definition)=0 then
    raise exception 'Stage 6 Batch 3 risk executor verification failed.';
  end if;

  execute v_definition;
end;
$migration$;

-- The existing Sponsor Pool is the sole source of sponsorship exposure. This is not a new liability or cash flow.
do $migration$
declare
  v_definition text;
  v_old text:='''contract_id'',v_contract_id,''duration_seasons'',v_duration';
  v_new text:='''contract_id'',v_contract_id,''duration_seasons'',v_duration,''risk_exposure'',v_required';
begin
  select pg_get_functiondef(
    'private.ai_execute_team_commercial_activity(uuid,uuid,bigint,numeric)'::regprocedure
  ) into v_definition;
  if position(v_new in v_definition)>0 then return; end if;
  if position(v_old in v_definition)=0 then
    raise exception 'Stage 6 Batch 3 commercial risk exposure return insertion point not found.';
  end if;
  v_definition:=replace(v_definition,v_old,v_new);
  execute v_definition;
end;
$migration$;


-- Preserve an explicit risk outcome even when a denied action is rolled back inside its savepoint.
do $migration$
declare
  v_definition text;
  v_old text:='metadata=metadata||jsonb_build_object(''result'',coalesce(v_action_result,''{}''::jsonb))';
  v_new text:='metadata=metadata||jsonb_build_object(''result'',coalesce(v_action_result,''{}''::jsonb),''risk_result'',coalesce(v_risk_result,''{}''::jsonb))';
begin
  select pg_get_functiondef('public.admin_run_ai_population_simulation(uuid)'::regprocedure)
    into v_definition;
  if position(v_new in v_definition)>0 then return; end if;
  if position(v_old in v_definition)=0 then
    raise exception 'Stage 6 Batch 3 risk result audit insertion point not found.';
  end if;
  v_definition:=replace(v_definition,v_old,v_new);
  execute v_definition;
end;
$migration$;

comment on table public.caleris_ai_risk_exposure_ledger is
'Approved, deterministic per-season exposure records for the Stage 6 AI Team risk whitelist. Exposures are policy caps over existing canonical actions, not new money or liabilities.';
comment on function private.ai_team_risk_begin(uuid,uuid,uuid,text,bigint) is
'Captures the AI Team risk profile and wallet-derived exposure caps on the already-persisted simulation decision before the existing canonical action executes.';
comment on function private.ai_team_risk_commit(uuid,uuid,uuid,text,bigint,numeric) is
'Commits an approved risk exposure only when single-action and cumulative season caps pass; caller runs in the same subtransaction as the canonical action so rejection rolls back the action.';

commit;
