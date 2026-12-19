begin;
create or replace function private.ai_upgrade_development_reset_bonus(
 p_entity_kind text,p_entity_id uuid,p_attribute_key text,p_actor_id uuid,p_run_id uuid
) returns jsonb
language plpgsql security definer set search_path='' as $function$
declare
 v_member_id uuid;v_team_id uuid;v_asset_type text;v_old numeric(5,2);v_new numeric(5,2);
 v_delta numeric(5,2);v_cost numeric(20,2);v_discount numeric:=0;v_team_division text;
 v_bonus public.caleris_development_reset_bonus_accounts%rowtype;
 v_history_id uuid;v_idempotency text;
begin
 if p_actor_id is null or not exists(select 1 from public.site_admins a where a.user_id=p_actor_id) then
  raise exception 'Admin authorization required for AI reset bonus upgrade.';
 end if;
 if p_entity_kind='driver' then
  select m.id,m.team_id into v_member_id,v_team_id
  from public.caleris_ai_drivers ai join public.members m on m.id=ai.member_id and m.role='Driver'
  where ai.member_id=p_entity_id for update of m;
  if not found then raise exception 'AI Driver entity not found.'; end if;
  select current_value into v_old from public.caleris_driver_development_attributes
   where member_id=v_member_id and attribute_key=p_attribute_key for update;
  v_asset_type:='DDP';
  if v_team_id is not null then
   v_discount:=coalesce((private.team_hq_effects_for_team(v_team_id)->>'driver_development_efficiency_bonus_percent')::numeric,0);
  end if;
 elsif p_entity_kind='team' then
  select team_id into v_team_id from public.caleris_ai_teams
   where team_id=p_entity_id and population_state='active' for update;
  if not found then raise exception 'Active AI Team entity not found.'; end if;
  select lower(regexp_replace(coalesce(t.division_key,''),'[^a-z]','','g')) into v_team_division from public.teams t where t.id=v_team_id;
  if v_team_division not in ('premio','zwei') then raise exception 'AI Team division is not eligible for Development upgrade.'; end if;
  select current_value into v_old from public.caleris_team_development_parts
   where team_id=v_team_id and part_key=p_attribute_key for update;
  v_asset_type:='TDP';
  v_discount:=coalesce((private.team_hq_effects_for_team(v_team_id)->>'research_efficiency_bonus_percent')::numeric,0);
 else raise exception 'AI entity kind is invalid.'; end if;
 if v_old is null or v_old<50 or v_old>=100 then raise exception 'AI development attribute is not eligible for instant upgrade.'; end if;
 v_new:=least(100,v_old+1);
 v_delta:=v_new-v_old;
 v_cost:=greatest(0.01,round(v_delta*(1-least(50,greatest(0,v_discount))/100),2));
 if v_asset_type='DDP' then
  select * into v_bonus from public.caleris_development_reset_bonus_accounts where asset_type='DDP' and member_id=v_member_id for update;
 else
  select * into v_bonus from public.caleris_development_reset_bonus_accounts where asset_type='TDP' and team_id=v_team_id for update;
 end if;
 if v_bonus.id is null or v_bonus.balance<v_cost then raise exception 'AI Global Reset bonus balance is insufficient.'; end if;
 v_idempotency:='ai-reset-bonus-upgrade:'||p_run_id::text||':'||p_entity_kind||':'||p_entity_id::text||':'||p_attribute_key;
 if exists(select 1 from public.caleris_development_reset_bonus_ledger where idempotency_key=v_idempotency) then
  return jsonb_build_object('status','duplicate','attribute_key',p_attribute_key);
 end if;
 update public.caleris_development_reset_bonus_accounts set balance=balance-v_cost,updated_at=now() where id=v_bonus.id;
 insert into public.caleris_development_reset_bonus_ledger(account_id,delta,source_type,source_id,idempotency_key,description,created_by,metadata)
 values(v_bonus.id,-v_cost,'attribute_upgrade',p_run_id,v_idempotency,
  'AI '||initcap(p_entity_kind)||' Global Reset instant upgrade: '||p_attribute_key,p_actor_id,
  jsonb_build_object('entity_kind',p_entity_kind,'entity_id',p_entity_id,'attribute_key',p_attribute_key,'previous_value',v_old,'new_value',v_new,'point_cost',v_cost,'payment_method','reset_bonus','instant',true));
 if p_entity_kind='driver' then
  update public.caleris_driver_development_attributes set current_value=v_new,updated_at=now(),updated_by=p_actor_id
   where member_id=v_member_id and attribute_key=p_attribute_key;
  insert into public.caleris_driver_development_history(member_id,attribute_key,previous_value,new_value,ddp_spent,created_by,cash_eur_spent,payment_method)
   values(v_member_id,p_attribute_key,v_old,v_new,v_cost,p_actor_id,0,'reset_bonus') returning id into v_history_id;
 else
  update public.caleris_team_development_parts set current_value=v_new,updated_at=now(),updated_by=p_actor_id
   where team_id=v_team_id and part_key=p_attribute_key;
  insert into public.caleris_team_development_part_history(team_id,part_key,previous_value,new_value,tdp_spent,created_by,cash_eur_spent,payment_method)
   values(v_team_id,p_attribute_key,v_old,v_new,v_cost,p_actor_id,0,'reset_bonus') returning id into v_history_id;
 end if;
 return jsonb_build_object('status','completed','entity_kind',p_entity_kind,'entity_id',p_entity_id,
  'attribute_key',p_attribute_key,'previous_value',v_old,'new_value',v_new,'point_cost',v_cost,
  'history_id',v_history_id,'remaining_reset_bonus',v_bonus.balance-v_cost,'instant',true);
end;
$function$;
revoke all on function private.ai_upgrade_development_reset_bonus(text,uuid,text,uuid,uuid) from public,anon,authenticated;
grant execute on function private.ai_upgrade_development_reset_bonus(text,uuid,text,uuid,uuid) to service_role;

CREATE OR REPLACE FUNCTION public.admin_run_ai_population_simulation(p_season_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
 v_actor uuid := (select auth.uid());
 v_season public.license_seasons%rowtype;
 v_phase text;
 v_now timestamptz:=clock_timestamp();
 v_run public.caleris_ai_simulation_runs%rowtype;
 v_ai record;
 v_activity record;
 v_schedule public.caleris_ai_activity_schedule%rowtype;
 v_weight numeric;
 v_affinity numeric;
 v_idle numeric;
 v_interval numeric;
 v_seed bigint;
 v_roll numeric;
 v_status text;
 v_reason text;
 v_training public.caleris_driver_training_catalog%rowtype;
 v_mode public.caleris_driver_training_modes%rowtype;
 v_attribute numeric;
 v_attempt_id uuid;
 v_target_key text;
 v_mode_key text;
 v_due_attempt record;
 v_before numeric;
 v_after numeric;
 v_delta numeric;
 v_success boolean;
 v_completed integer:=0;
 v_started integer:=0;
 v_skipped integer:=0;
 v_decisions integer:=0;
 v_result jsonb;
 v_action_result jsonb;
 v_candidate record;
 v_salary numeric;
 v_roster_count integer;
 v_financial_discipline numeric;
 v_contract_id uuid;
 v_bonus_balance numeric:=0;
 v_target_attribute text;
 v_upgrade_result jsonb;
 v_training_completed integer:=0;
 v_driver_bonus_upgrades integer:=0;
 v_team_bonus_upgrades integer:=0;
 v_team_recruitments integer:=0;
begin
 if v_actor is null or not exists(select 1 from public.site_admins a where a.user_id=v_actor) then
  raise exception 'Akses Admin diperlukan.';
 end if;
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('ai-population-simulation:'||p_season_id::text,0));
 select * into v_season from public.license_seasons where id=p_season_id;
 if not found or v_season.status<>'active' then raise exception 'Simulation hanya dapat dijalankan untuk season aktif.'; end if;
 select p.period_type into v_phase from public.season_calendar_periods p
 where p.season_id=p_season_id and v_now::date between p.starts_on and p.ends_on
 order by p.sort_order limit 1;
 if v_phase is null then raise exception 'Season aktif tidak memiliki periode kalender yang cocok dengan tanggal saat ini.'; end if;
 insert into public.caleris_ai_simulation_runs(season_id,triggered_by) values(p_season_id,v_actor) returning * into v_run;

 -- Resolve already-started AI Driver training attempts whose timer has elapsed.
 for v_due_attempt in
  select a.*,c.attribute_key,m.success_gain,m.failure_loss,m.cooldown_seconds
  from public.caleris_driver_training_attempts a
  join public.caleris_ai_drivers ai on ai.member_id=a.member_id
  join public.caleris_driver_training_catalog c on c.training_key=a.training_key
  join public.caleris_driver_training_modes m on m.training_key=a.training_key and m.mode_key=a.mode_key
  where a.status='started' and a.completes_at<=v_now and a.expires_at>=v_now
  order by a.completes_at,a.id for update of a skip locked
 loop
  select current_value into v_before from public.caleris_driver_development_attributes
   where member_id=v_due_attempt.member_id and attribute_key=v_due_attempt.attribute_key for update;
  if v_before is null then
   update public.caleris_driver_training_attempts set status='expired',resolved_at=v_now where id=v_due_attempt.id;
   continue;
  end if;
  v_success:=coalesce(v_due_attempt.success_roll,100)<=v_due_attempt.success_chance;
  if v_due_attempt.attribute_key='mistake_rate' then
   v_delta:=case when v_success then -v_due_attempt.success_gain else v_due_attempt.failure_loss end;
  else
   v_delta:=case when v_success then v_due_attempt.success_gain else -v_due_attempt.failure_loss end;
  end if;
  v_after:=greatest(50,least(100,v_before+v_delta));
  v_delta:=v_after-v_before;
  update public.caleris_driver_development_attributes set current_value=v_after,updated_at=v_now
   where member_id=v_due_attempt.member_id and attribute_key=v_due_attempt.attribute_key;
  insert into public.caleris_driver_development_history(member_id,attribute_key,previous_value,new_value,ddp_spent,created_by,cash_eur_spent,payment_method)
   values(v_due_attempt.member_id,v_due_attempt.attribute_key,v_before,v_after,0,v_actor,0,'token');
  update public.caleris_driver_training_attempts
   set status=case when v_success then 'success' else 'failed' end,resolved_at=v_now,
       cooldown_until=v_now+make_interval(secs=>v_due_attempt.cooldown_seconds),
       attribute_before=v_before,attribute_after=v_after,attribute_delta=v_delta
   where id=v_due_attempt.id;
  v_completed:=v_completed+1;
  v_training_completed:=v_training_completed+1;
 end loop;

 -- Driver activity decisions use the entity's own personality and activity profile.
 for v_ai in
  select ai.member_id,ai.ai_code,ai.decision_seed,ai.personality_traits,ai.activity_profile,ai.development_profile
  from public.caleris_ai_drivers ai join public.members m on m.id=ai.member_id and m.role='Driver'
  order by ai.ai_code
 loop
  for v_activity in
   select * from (values
    ('training','training_frequency','focus'),
    ('market','market_activity','risk_tolerance'),
    ('feedback','feedback_frequency','pressure_response'),
    ('race_weekend','race_weekend_focus','focus')
   ) as x(activity_key,weight_key,trait_key)
  loop
   v_weight:=coalesce(nullif(v_ai.activity_profile->>v_activity.weight_key,'')::numeric,0);
   v_affinity:=coalesce(nullif(v_ai.personality_traits->>v_activity.trait_key,'')::numeric,50);
   v_idle:=greatest(0,least(100,coalesce(nullif(v_ai.activity_profile->>'idle_probability','')::numeric,0)));
   v_interval:=greatest(12,least(168,round(168-(v_weight*1.2)-(v_affinity*0.3),2)));
   insert into public.caleris_ai_activity_schedule(entity_kind,entity_id,activity_key,next_due_at)
    values('driver',v_ai.member_id,v_activity.activity_key,v_now)
    on conflict(entity_kind,entity_id,activity_key) do nothing;
   select * into v_schedule from public.caleris_ai_activity_schedule
    where entity_kind='driver' and entity_id=v_ai.member_id and activity_key=v_activity.activity_key for update;
   if v_schedule.next_due_at>v_now then continue; end if;
   v_seed:=pg_catalog.hashtextextended(v_ai.decision_seed::text||':'||v_run.id::text||':driver:'||v_ai.member_id::text||':'||v_activity.activity_key,0);
   v_roll:=mod(abs(v_seed::numeric),10000)::numeric/100;
   v_status:='started';v_reason:=null;v_attempt_id:=null;v_action_result:=null;
   insert into public.caleris_ai_simulation_decisions(run_id,entity_kind,entity_id,activity_key,decision_seed,
    activity_weight,personality_affinity,idle_probability,interval_hours,status,metadata)
   values(v_run.id,'driver',v_ai.member_id,v_activity.activity_key,v_seed,v_weight,v_affinity,v_idle,v_interval,
    'started',jsonb_build_object('ai_code',v_ai.ai_code,'phase',v_phase))
   on conflict(run_id,entity_kind,entity_id,activity_key) do nothing;
   update public.caleris_ai_activity_schedule set next_due_at=v_now+make_interval(secs=>(v_interval*3600)::double precision),
    last_processed_at=v_now,last_decision_seed=v_seed,updated_at=v_now
   where entity_kind='driver' and entity_id=v_ai.member_id and activity_key=v_activity.activity_key;
   if v_roll<v_idle then
    v_status:='skipped';v_reason:='idle_probability_gate';
   elsif v_activity.activity_key='race_weekend' and v_phase not in ('race_period','race_break') then
    v_status:='skipped';v_reason:='season_phase_not_eligible';
   elsif v_activity.activity_key='training' then
    select balance into v_bonus_balance from public.caleris_development_reset_bonus_accounts
     where asset_type='DDP' and member_id=v_ai.member_id;
    if coalesce(v_bonus_balance,0)>0 then
     select d.attribute_key into v_target_attribute
     from jsonb_array_elements_text(coalesce(v_ai.development_profile->'priority_order','[]'::jsonb)) with ordinality x(value,ord)
     join public.caleris_driver_development_attributes d on d.member_id=v_ai.member_id and d.attribute_key=x.value and d.current_value<100
     order by x.ord limit 1;
     if v_target_attribute is null then
      v_status:='skipped';v_reason:='no_eligible_driver_bonus_attribute';
     else
      v_upgrade_result:=private.ai_upgrade_development_reset_bonus('driver',v_ai.member_id,v_target_attribute,v_actor,v_run.id);
      v_attempt_id:=nullif(v_upgrade_result->>'history_id','')::uuid;
      v_action_result:=v_upgrade_result;v_status:='completed';v_driver_bonus_upgrades:=v_driver_bonus_upgrades+1;
     end if;
    else
     select c.* into v_training
    from public.caleris_driver_training_catalog c
    where c.is_active
    order by case when c.attribute_key=(
      select value from jsonb_array_elements_text(coalesce(v_ai.development_profile->'priority_order','[]'::jsonb)) with ordinality x(value,ord) order by ord limit 1
    ) then 0 else 1 end,c.training_key limit 1;
    if not found then
     v_status:='skipped';v_reason:='training_catalog_unavailable';
    else
     select * into v_mode from public.caleris_driver_training_modes
      where training_key=v_training.training_key and is_active
      order by case when mode_key=case
       when coalesce((v_ai.personality_traits->>'risk_tolerance')::numeric,50)>=70 then 'hard'
       when coalesce((v_ai.personality_traits->>'risk_tolerance')::numeric,50)>=40 then 'normal'
       else 'light' end then 0 else 1 end,mode_key limit 1;
     if not found then v_status:='skipped';v_reason:='training_mode_unavailable'; end if;
     select current_value into v_attribute from public.caleris_driver_development_attributes
      where member_id=v_ai.member_id and attribute_key=v_training.attribute_key for update;
     if v_reason is not null then null;
     elsif not found or (v_training.attribute_key='mistake_rate' and v_attribute<=50)
       or (v_training.attribute_key<>'mistake_rate' and v_attribute>=100) then
      v_status:='skipped';v_reason:='training_attribute_at_limit';
     elsif exists(select 1 from public.caleris_driver_training_attempts where member_id=v_ai.member_id and status='started' and expires_at>v_now) then
      v_status:='skipped';v_reason:='training_already_running';
     elsif exists(select 1 from public.caleris_driver_training_attempts where member_id=v_ai.member_id and training_key=v_training.training_key and status in ('success','failed') and cooldown_until>v_now) then
      v_status:='skipped';v_reason:='training_cooldown';
     else
      v_roll:=mod(abs(pg_catalog.hashtextextended(v_seed::text||':training-roll',0)::numeric),1000000)::numeric/10000;
      insert into public.caleris_driver_training_attempts(member_id,training_key,mode_key,started_at,completes_at,expires_at,
       success_roll,success_chance,attribute_before,mode_snapshot)
      values(v_ai.member_id,v_training.training_key,v_mode.mode_key,v_now,
       v_now+make_interval(secs=>private.caleris_ai_adjust_duration_seconds('driver',v_ai.member_id,v_mode.duration_seconds)),
       v_now+make_interval(secs=>private.caleris_ai_adjust_duration_seconds('driver',v_ai.member_id,v_mode.duration_seconds)+900),
       v_roll,v_mode.success_chance,v_attribute,
       jsonb_build_object('duration_seconds',private.caleris_ai_adjust_duration_seconds('driver',v_ai.member_id,v_mode.duration_seconds),
        'cooldown_seconds',v_mode.cooldown_seconds,'success_chance',v_mode.success_chance,
        'success_gain',v_mode.success_gain,'failure_loss',v_mode.failure_loss,'ai_simulation_run_id',v_run.id))
      returning id into v_attempt_id;
      v_status:='started';
     end if;
    end if;
    end if;
   else
    v_status:='skipped';v_reason:='existing_workflow_not_ai_safe';
   end if;
   update public.caleris_ai_simulation_decisions
    set status=v_status,skip_reason=v_reason,activity_ref=v_attempt_id,
        metadata=metadata||jsonb_build_object('result',coalesce(v_action_result,'{}'::jsonb))
    where run_id=v_run.id and entity_kind='driver' and entity_id=v_ai.member_id and activity_key=v_activity.activity_key;
   v_decisions:=v_decisions+1;
   if v_status='started' then v_started:=v_started+1; elsif v_status='completed' then v_completed:=v_completed+1; else v_skipped:=v_skipped+1; end if;
   update public.caleris_ai_drivers set last_activity_at=v_now,updated_at=v_now where member_id=v_ai.member_id;
  end loop;
 end loop;

 -- Team activity decisions are persisted and explicitly skipped until a validated AI executor exists.
 for v_ai in
  select ai.team_id,ai.ai_code,ai.decision_seed,ai.personality_traits,ai.activity_profile,ai.development_profile
  from public.caleris_ai_teams ai where ai.population_state='active' order by ai.ai_code
 loop
  for v_activity in
   select * from (values
    ('development','development_weight','technical_focus'),
    ('hq','hq_weight','financial_discipline'),
    ('recruitment','recruitment_weight','scouting_focus'),
    ('commercial','commercial_weight','commercial_focus'),
    ('risk','risk_budget','risk_tolerance')
   ) as x(activity_key,weight_key,trait_key)
  loop
   v_weight:=coalesce(nullif(v_ai.activity_profile->>v_activity.weight_key,'')::numeric,0);
   v_affinity:=coalesce(nullif(v_ai.personality_traits->>v_activity.trait_key,'')::numeric,50);
   v_idle:=greatest(0,least(100,coalesce(nullif(v_ai.activity_profile->>'idle_probability','')::numeric,0)));
   v_interval:=greatest(12,least(168,round(168-(v_weight*1.2)-(v_affinity*0.3),2)));
   insert into public.caleris_ai_activity_schedule(entity_kind,entity_id,activity_key,next_due_at)
    values('team',v_ai.team_id,v_activity.activity_key,v_now)
    on conflict(entity_kind,entity_id,activity_key) do nothing;
   select * into v_schedule from public.caleris_ai_activity_schedule
    where entity_kind='team' and entity_id=v_ai.team_id and activity_key=v_activity.activity_key for update;
   if v_schedule.next_due_at>v_now then continue; end if;
   v_seed:=pg_catalog.hashtextextended(v_ai.decision_seed::text||':'||v_run.id::text||':team:'||v_ai.team_id::text||':'||v_activity.activity_key,0);
   v_roll:=mod(abs(v_seed::numeric),10000)::numeric/100;
   v_status:='started';v_reason:=null;v_action_result:=null;v_contract_id:=null;
   insert into public.caleris_ai_simulation_decisions(run_id,entity_kind,entity_id,activity_key,decision_seed,
    activity_weight,personality_affinity,idle_probability,interval_hours,status,metadata)
   values(v_run.id,'team',v_ai.team_id,v_activity.activity_key,v_seed,v_weight,v_affinity,v_idle,v_interval,
    'started',jsonb_build_object('ai_code',v_ai.ai_code,'phase',v_phase))
   on conflict(run_id,entity_kind,entity_id,activity_key) do nothing;
   update public.caleris_ai_activity_schedule set next_due_at=v_now+make_interval(secs=>(v_interval*3600)::double precision),
    last_processed_at=v_now,last_decision_seed=v_seed,updated_at=v_now
   where entity_kind='team' and entity_id=v_ai.team_id and activity_key=v_activity.activity_key;

   if v_roll<v_idle then
    v_status:='skipped';v_reason:='idle_probability_gate';
   elsif v_activity.activity_key='development' then
    select balance into v_bonus_balance from public.caleris_development_reset_bonus_accounts
     where asset_type='TDP' and team_id=v_ai.team_id;
    if coalesce(v_bonus_balance,0)<=0 then
     v_status:='skipped';v_reason:='no_global_reset_bonus';
    else
     select p.part_key into v_target_attribute
     from jsonb_array_elements_text(coalesce(v_ai.development_profile->'priority_order','[]'::jsonb)) with ordinality x(value,ord)
     join public.caleris_team_development_parts p on p.team_id=v_ai.team_id and p.part_key=x.value and p.current_value<100
     order by x.ord limit 1;
     if v_target_attribute is null then
      v_status:='skipped';v_reason:='no_eligible_team_bonus_attribute';
     else
      v_upgrade_result:=private.ai_upgrade_development_reset_bonus('team',v_ai.team_id,v_target_attribute,v_actor,v_run.id);
      v_contract_id:=nullif(v_upgrade_result->>'history_id','')::uuid;
      v_action_result:=v_upgrade_result;v_status:='completed';v_team_bonus_upgrades:=v_team_bonus_upgrades+1;
     end if;
    end if;
   elsif v_activity.activity_key='recruitment' then
    select count(*) into v_roster_count from public.members
     where team_id=v_ai.team_id and role='Driver';
    if v_roster_count>=2 then
     v_status:='skipped';v_reason:='ai_team_roster_full';
    else
     select m.id as member_id,b.salary_min_eur,b.salary_max_eur
      into v_candidate
      from public.caleris_ai_drivers ai
      join public.members m on m.id=ai.member_id and m.role='Driver' and m.team_id is null
      join public.caleris_driver_salary_bands b on lower(b.license_label)=lower(trim(coalesce(m.license,'')))
      order by pg_catalog.hashtextextended(v_ai.decision_seed::text||':'||v_run.id::text||':'||m.id::text,0),ai.ai_code
      limit 1 for update of m skip locked;
     if not found then
      v_status:='skipped';v_reason:='no_eligible_ai_free_agent';
     else
      v_financial_discipline:=greatest(0,least(100,coalesce(nullif(v_ai.personality_traits->>'financial_discipline','')::numeric,50)));
      v_salary:=round(v_candidate.salary_min_eur+
       (v_candidate.salary_max_eur-v_candidate.salary_min_eur)*(1-(v_financial_discipline/100))*0.20,2);
      begin
       perform pg_catalog.set_config('request.jwt.claim.role','service_role',true);
       v_action_result:=public.caleris_ai_team_register_driver(v_ai.team_id,v_candidate.member_id,p_season_id,v_salary);
       perform pg_catalog.set_config('request.jwt.claim.role','authenticated',true);
       v_contract_id:=nullif(v_action_result->>'contract_id','')::uuid;
       v_status:='completed';v_team_recruitments:=v_team_recruitments+1;
      exception when others then
       perform pg_catalog.set_config('request.jwt.claim.role','authenticated',true);
       v_status:='skipped';v_reason:='ai_recruitment_workflow_rejected';
       v_action_result:=jsonb_build_object('error',sqlerrm);
      end;
     end if;
    end if;
   else
    v_status:='skipped';v_reason:='existing_workflow_not_ai_safe';
   end if;

   update public.caleris_ai_simulation_decisions
    set status=v_status,skip_reason=v_reason,activity_ref=v_contract_id,
        metadata=metadata||jsonb_build_object('result',coalesce(v_action_result,'{}'::jsonb))
    where run_id=v_run.id and entity_kind='team' and entity_id=v_ai.team_id and activity_key=v_activity.activity_key;
   v_decisions:=v_decisions+1;
   if v_status='completed' then v_completed:=v_completed+1;
   elsif v_status='started' then v_started:=v_started+1;
   else v_skipped:=v_skipped+1; end if;
   update public.caleris_ai_teams set last_activity_at=v_now,updated_at=v_now where team_id=v_ai.team_id;
  end loop;
 end loop;

 v_result:=jsonb_build_object('status','completed','run_id',v_run.id,'season_id',p_season_id,'phase',v_phase,
  'decisions',v_decisions,'training_started',v_started,'training_completed',v_training_completed,'driver_bonus_upgrades',v_driver_bonus_upgrades,'team_bonus_upgrades',v_team_bonus_upgrades,'team_recruitments',v_team_recruitments,'skipped',v_skipped,
  'note','Unsupported AI activities are explicitly skipped; the game calendar is not advanced.');
 update public.caleris_ai_simulation_runs set status='completed',decisions_created=v_decisions,
  activities_started=v_started,activities_completed=v_completed,activities_skipped=v_skipped,result=v_result where id=v_run.id;
 return v_result;
end;
$function$
;
revoke all on function public.admin_run_ai_population_simulation(uuid) from public,anon;
grant execute on function public.admin_run_ai_population_simulation(uuid) to authenticated,service_role;
commit;
