begin;

-- AI sponsorship responses need an auditable non-human actor identity.
alter table public.caleris_sponsorship_offer_revisions
  add column if not exists actor_team_id uuid references public.teams(id) on delete restrict;

alter table public.caleris_sponsorship_offer_revisions
  drop constraint if exists caleris_sponsorship_offer_revisions_actor_kind_check;
alter table public.caleris_sponsorship_offer_revisions
  drop constraint if exists caleris_sponsorship_offer_revisions_check;

alter table public.caleris_sponsorship_offer_revisions
  add constraint caleris_sponsorship_offer_revisions_actor_kind_check
  check (actor_kind in ('admin','member','ai'));
alter table public.caleris_sponsorship_offer_revisions
  add constraint caleris_sponsorship_offer_revisions_check
  check (
    (actor_kind='admin' and actor_member_id is null and actor_team_id is null)
    or (actor_kind='member' and actor_member_id is not null and actor_team_id is null)
    or (actor_kind='ai' and actor_member_id is null and actor_team_id is not null)
  );

create or replace function private.ai_execute_team_commercial_activity(
  p_team_id uuid,
  p_season_id uuid,
  p_decision_seed bigint,
  p_commercial_focus numeric
) returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_ai public.caleris_ai_teams%rowtype;
  v_team public.teams%rowtype;
  v_offer public.caleris_sponsorship_offers%rowtype;
  v_sponsor public.caleris_sponsors%rowtype;
  v_revision public.caleris_sponsorship_offer_revisions%rowtype;
  v_contract_id uuid;
  v_duration integer;
  v_bonus numeric;
  v_tier text;
  v_focus text;
  v_metric text;
  v_target_value numeric;
  v_targets jsonb;
  v_season_start date;
  v_contract_season record;
  v_focus_score numeric;
  v_roll numeric;
  v_now timestamptz := clock_timestamp();
begin
  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('ai-commercial-team:'||p_team_id::text,0)
  );

  select * into v_ai
  from public.caleris_ai_teams
  where team_id=p_team_id and population_state='active'
  for update;
  if not found then
    return jsonb_build_object('status','skipped','reason','ai_team_not_active');
  end if;

  select * into v_team from public.teams where id=p_team_id for update;
  if not found then
    return jsonb_build_object('status','skipped','reason','team_not_found');
  end if;

  if not exists (
    select 1 from public.license_seasons
    where id=p_season_id and status='active'
  ) then
    return jsonb_build_object('status','skipped','reason','season_not_active');
  end if;

  select o.* into v_offer
  from public.caleris_sponsorship_offers o
  join public.caleris_sponsors s on s.id=o.sponsor_id and s.is_active
  where o.target_kind='team'
    and o.target_team_id=p_team_id
    and o.season_id=p_season_id
    and o.status in ('offered','negotiating')
    and (o.expires_at is null or o.expires_at>=v_now)
    and not exists (
      select 1 from public.caleris_sponsorship_contracts c
      where c.offer_id=o.id or (
        c.sponsor_id=o.sponsor_id and c.target_team_id=p_team_id
        and c.season_id=p_season_id and c.status='active'
      )
    )
  order by pg_catalog.hashtextextended(p_decision_seed::text||':'||o.id::text,0),o.created_at,o.id
  limit 1
  for update of o skip locked;

  if not found then
    return jsonb_build_object('status','skipped','reason','no_available_sponsorship_offer');
  end if;

  select * into v_sponsor
  from public.caleris_sponsors
  where id=v_offer.sponsor_id and is_active
  for update;
  if not found then
    return jsonb_build_object('status','skipped','reason','sponsor_inactive');
  end if;

  select * into v_revision
  from public.caleris_sponsorship_offer_revisions
  where offer_id=v_offer.id
  order by created_at desc,id desc
  limit 1
  for update;
  if not found or v_revision.actor_kind<>'admin' then
    return jsonb_build_object('status','skipped','reason','sponsorship_offer_waiting_for_sponsor');
  end if;

  if v_revision.amount<=0 then
    return jsonb_build_object('status','skipped','reason','sponsorship_offer_amount_invalid');
  end if;
  if v_sponsor.available_budget is null or v_sponsor.available_budget<v_revision.amount then
    return jsonb_build_object('status','skipped','reason','sponsor_budget_insufficient');
  end if;

  v_focus_score:=greatest(0,least(100,coalesce(p_commercial_focus,50)));
  v_roll:=mod(
    abs(pg_catalog.hashtextextended(p_decision_seed::text||':'||v_offer.id::text||':commercial-response',0)::numeric),
    10000
  )/100;

  if v_roll>=v_focus_score then
    update public.caleris_sponsorship_offer_revisions
      set response='rejected' where id=v_revision.id;
    update public.caleris_sponsorship_offers
      set status='rejected' where id=v_offer.id;
    insert into public.caleris_sponsorship_offer_revisions(
      offer_id,actor_kind,actor_team_id,amount,terms,response,created_at
    ) values (
      v_offer.id,'ai',p_team_id,v_revision.amount,coalesce(v_revision.terms,'{}'::jsonb),
      'rejected',clock_timestamp()
    );
    return jsonb_build_object(
      'status','rejected','offer_id',v_offer.id,'sponsor_id',v_sponsor.id,
      'reason','ai_commercial_decision'
    );
  end if;

  -- Reuse the canonical contract creator; it validates the open offer and its latest sponsor revision.
  v_contract_id:=private.create_sponsorship_contract_from_offer(v_offer.id);

  insert into public.caleris_sponsorship_offer_revisions(
    offer_id,actor_kind,actor_team_id,amount,terms,response,created_at
  ) values (
    v_offer.id,'ai',p_team_id,v_revision.amount,coalesce(v_revision.terms,'{}'::jsonb),
    'accepted',clock_timestamp()
  );

  v_duration:=greatest(1,least(5,coalesce(
    nullif(v_revision.terms->>'duration_seasons','')::integer,
    v_sponsor.default_duration_seasons,1
  )));
  v_bonus:=round(
    v_revision.amount*coalesce((
      select (config_value->>'value')::numeric
      from public.caleris_brand_ecosystem_config
      where config_key='bonus_pool_percent'
    ),50)/100,2
  );

  update public.caleris_sponsorship_contracts
  set duration_seasons=v_duration,
      annual_contract_amount=v_revision.amount,
      bonus_pool_total=v_bonus*v_duration,
      bonus_pool_paid=0
  where id=v_contract_id;

  v_tier:=coalesce(v_sponsor.tier_key,'T5');
  v_focus:=coalesce(v_sponsor.focus_key,'Finish');
  v_metric:=case v_focus
    when 'Poin' then 'points_round_rate'
    when 'Podium' then 'podium_round_rate'
    when 'Menang' then 'win_round_rate'
    when 'Finish' then 'finish_rate'
    else 'driver_popularity'
  end;
  select config_value into v_targets
  from public.caleris_brand_ecosystem_config
  where config_key='sponsor_focus_targets';
  v_target_value:=coalesce((
    v_targets->v_tier->>case v_metric
      when 'points_round_rate' then 'points'
      when 'podium_round_rate' then 'podium'
      when 'win_round_rate' then 'win'
      when 'finish_rate' then 'finish'
      else 'popularity'
    end
  )::numeric,0);

  select starts_on into v_season_start
  from public.license_seasons where id=v_offer.season_id;

  for v_contract_season in
    select id,starts_on,ends_on
    from public.license_seasons
    where starts_on>=v_season_start
    order by starts_on
    limit v_duration
  loop
    insert into public.caleris_sponsorship_payment_schedule(
      contract_id,season_id,amount,due_at
    ) values (
      v_contract_id,v_contract_season.id,v_revision.amount,
      case when v_contract_season.id=v_offer.season_id then v_now
        else (v_contract_season.starts_on::timestamp at time zone 'UTC') end
    ) on conflict(contract_id,season_id) do nothing;

    insert into public.caleris_sponsorship_season_bonus_pools(
      contract_id,season_id,pool_total
    ) values (
      v_contract_id,v_contract_season.id,v_bonus
    ) on conflict(contract_id,season_id) do nothing;

    insert into public.caleris_sponsorship_targets(
      contract_id,season_id,title,description,metric_key,target_value,current_value,
      bonus_amount,due_at,status
    ) values (
      v_contract_id,v_contract_season.id,'Sponsor target · '||v_focus,
      'Target performa berdasarkan Pool Sponsor v1.1 · '||v_tier,
      v_metric,v_target_value,0,v_bonus,
      (v_contract_season.ends_on::timestamp at time zone 'UTC'),'in_progress'
    );
  end loop;

  return jsonb_build_object(
    'status','accepted','offer_id',v_offer.id,'sponsor_id',v_sponsor.id,
    'contract_id',v_contract_id,'duration_seasons',v_duration
  );
end;
$function$;

revoke all on function private.ai_execute_team_commercial_activity(uuid,uuid,bigint,numeric)
  from public,anon,authenticated,service_role;

comment on function private.ai_execute_team_commercial_activity(uuid,uuid,bigint,numeric) is
'Stage 6 Batch 2 AI Team sponsorship offer response. Uses existing sponsor offers, canonical contract creator, existing schedule/target/bonus records, budget guard and AI actor revision audit. No Human identity is impersonated.';

do $migration$
declare
  v_definition text;
  v_team_anchor text := 'elsif v_activity.activity_key=''recruitment'' then';
  v_team_replacement text :=
    'elsif v_activity.activity_key=''commercial'' then'||chr(10)||
    '    begin'||chr(10)||
    '     v_action_result:=private.ai_execute_team_commercial_activity(v_ai.team_id,p_season_id,v_seed,v_affinity);'||chr(10)||
    '     v_contract_id:=nullif(v_action_result->>''contract_id'','''')::uuid;'||chr(10)||
    '     if v_action_result->>''status'' in (''accepted'',''rejected'') then v_status:=''completed'';'||
    ' else v_status:=''skipped'';v_reason:=coalesce(v_action_result->>''reason'',''commercial_offer_not_actionable'');end if;'||chr(10)||
    '    exception when others then v_status:=''skipped'';v_reason:=''ai_team_commercial_rejected'';v_action_result:=jsonb_build_object(''error'',sqlerrm);end;'||chr(10)||
    '   elsif v_activity.activity_key=''recruitment'' then';
  v_driver_old text := $old$
    else
     v_status:='skipped';v_reason:='existing_workflow_not_ai_safe';
    end if;$old$;
  v_driver_new text := $new$
    elsif v_activity.activity_key='race_weekend' then
     v_status:='skipped';
     v_reason:='no_supported_race_weekend_preparation_contract';
     v_action_result:=jsonb_build_object('phase',v_phase,'reason',v_reason);
    else
     v_status:='skipped';v_reason:='existing_workflow_not_ai_safe';
    end if;$new$;
begin
  select pg_get_functiondef('public.admin_run_ai_population_simulation(uuid)'::regprocedure)
  into v_definition;

  if position('private.ai_execute_team_commercial_activity(v_ai.team_id,p_season_id,v_seed,v_affinity)' in v_definition)>0
     or position('no_supported_race_weekend_preparation_contract' in v_definition)>0 then
    raise exception 'Stage 6 Batch 2 simulation wiring already exists.';
  end if;

  if position(v_team_anchor in v_definition)=0 then
    raise exception 'Stage 6 Batch 2 Team Commercial insertion point not found.';
  end if;
  if position(v_driver_old in v_definition)=0 then
    raise exception 'Stage 6 Batch 2 Driver Race Weekend insertion point not found.';
  end if;

  v_definition:=replace(v_definition,v_team_anchor,v_team_replacement);
  v_definition:=replace(v_definition,v_driver_old,v_driver_new);

  if position('private.ai_execute_team_commercial_activity(v_ai.team_id,p_season_id,v_seed,v_affinity)' in v_definition)=0
     or position('no_supported_race_weekend_preparation_contract' in v_definition)=0 then
    raise exception 'Stage 6 Batch 2 simulation wiring verification failed.';
  end if;

  execute v_definition;
end;
$migration$;

comment on function public.admin_run_ai_population_simulation(uuid) is
'Admin-only deterministic AI simulation. Stage 6 Batch 2 adds AI Team Commercial sponsorship decisions and explicitly fail-closed Race Weekend preparation when no supported pre-race contract exists.';

commit;
