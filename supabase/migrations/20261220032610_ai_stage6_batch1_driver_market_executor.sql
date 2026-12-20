-- Stage 6 Batch 1: AI Driver responses to incoming Human Team offers.
-- The existing canonical negotiation RPC remains the only contract mutation path.
create or replace function private.ai_execute_driver_market_activity(
  p_driver_member_id uuid,
  p_decision_seed bigint
) returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_driver public.members%rowtype;
  v_ai public.caleris_ai_drivers%rowtype;
  v_neg public.caleris_free_agent_contract_negotiations%rowtype;
  v_offer public.caleris_free_agent_contract_offers%rowtype;
  v_band public.caleris_driver_salary_bands%rowtype;
  v_risk numeric;
  v_consistency numeric;
  v_target numeric;
  v_range numeric;
  v_action text;
  v_result jsonb;
begin
  select * into v_driver from public.members
  where id=p_driver_member_id and role='Driver' for update;
  if not found then return jsonb_build_object('status','skipped','reason','driver_not_found'); end if;

  select * into v_ai from public.caleris_ai_drivers where member_id=p_driver_member_id;
  if not found then return jsonb_build_object('status','skipped','reason','not_ai_driver'); end if;
  if v_driver.team_id is not null then
    return jsonb_build_object('status','skipped','reason','driver_not_free_agent');
  end if;

  select * into v_band from public.caleris_driver_salary_bands
  where lower(license_label)=lower(trim(coalesce(v_driver.license,'')));
  if not found then return jsonb_build_object('status','skipped','reason','salary_band_unavailable'); end if;

  select n.* into v_neg
  from public.caleris_free_agent_contract_negotiations n
  join public.teams t on t.id=n.team_id
  where n.driver_member_id=p_driver_member_id
    and n.status in ('offered','negotiating')
    and not exists(select 1 from public.caleris_ai_teams at where at.team_id=n.team_id)
    and exists(select 1 from public.members owner_member
      where owner_member.id=n.initiated_by and owner_member.role='Owner' and owner_member.team_id=n.team_id)
    and exists(select 1 from public.caleris_free_agent_contract_offers o
      where o.negotiation_id=n.id and o.offered_by_member_id=n.initiated_by
        and o.response='pending'
        and o.created_at=(select max(o2.created_at) from public.caleris_free_agent_contract_offers o2 where o2.negotiation_id=n.id))
  order by n.updated_at desc,n.created_at desc,n.id
  limit 1 for update of n skip locked;

  if not found then return jsonb_build_object('status','skipped','reason','no_incoming_human_offer'); end if;

  select * into v_offer from public.caleris_free_agent_contract_offers
  where negotiation_id=v_neg.id and offered_by_member_id=v_neg.initiated_by
  order by created_at desc,id desc limit 1 for update;
  if not found or v_offer.response<>'pending' then
    return jsonb_build_object('status','skipped','reason','incoming_offer_not_pending');
  end if;

  if exists(select 1 from public.economy_driver_contracts
    where season_id=v_neg.season_id and member_id=p_driver_member_id) then
    return jsonb_build_object('status','skipped','reason','season_contract_already_exists');
  end if;

  v_risk:=greatest(0,least(100,coalesce(nullif(v_ai.personality_traits->>'risk_tolerance','')::numeric,50)));
  v_consistency:=greatest(0,least(100,coalesce(nullif(v_ai.personality_traits->>'consistency','')::numeric,50)));
  v_range:=greatest(0,v_band.salary_max_eur-v_band.salary_min_eur);
  v_target:=round(v_band.salary_min_eur+v_range*greatest(0.50,least(0.85,0.55+(v_risk/100)*0.20+(v_consistency/100)*0.05)),2);

  if v_offer.annual_salary>=v_target then
    v_action:='accept';
  elsif v_offer.annual_salary < v_band.salary_min_eur+v_range*0.25 then
    v_action:='reject';
  else
    v_action:='counter';
  end if;

  perform pg_catalog.set_config('request.jwt.claim.role','service_role',true);
  begin
    v_result:=public.caleris_ai_respond_free_agent_contract_negotiation(
      v_neg.id,v_action,
      case when v_action='counter' then v_target else null end,
      'AI Driver response based on license salary band and individual personality.'
    );
  exception when others then
    if v_action<>'counter' then
      perform pg_catalog.set_config('request.jwt.claim.role','authenticated',true);
      raise;
    end if;
    -- A counter may be disallowed by canonical negotiation limits. Safely reject
    -- through the same RPC rather than bypassing counter limits or mutating tables.
    v_result:=public.caleris_ai_respond_free_agent_contract_negotiation(
      v_neg.id,'reject',null,'AI Driver declined after counter-offer limit validation.'
    );
    v_action:='reject';
  end;
  perform pg_catalog.set_config('request.jwt.claim.role','authenticated',true);

  return coalesce(v_result,'{}'::jsonb)||jsonb_build_object(
    'action',v_action,'negotiation_id',v_neg.id,'offer_id',v_offer.id,
    'decision_seed',p_decision_seed,'target_salary',v_target
  );
end;
$function$;

revoke all on function private.ai_execute_driver_market_activity(uuid,bigint) from public, anon, authenticated;
grant execute on function private.ai_execute_driver_market_activity(uuid,bigint) to service_role;

do $migration$
declare
  v_definition text;
  v_old text := 'elsif v_activity.activity_key=''training'' then';
  v_new text := $replacement$elsif v_activity.activity_key='market' then
    begin
      v_action_result:=private.ai_execute_driver_market_activity(v_ai.member_id,v_seed);
      if coalesce(v_action_result->>'status','') in ('agreed','rejected','negotiating') then
        v_status:='completed';
      else
        v_status:='skipped';
        v_reason:=coalesce(v_action_result->>'reason','market_offer_not_actionable');
      end if;
    exception when others then
      v_status:='skipped';
      v_reason:='ai_market_response_rejected';
      v_action_result:=jsonb_build_object('error',sqlerrm);
    end;
   elsif v_activity.activity_key='feedback' then
    v_status:='skipped';
    v_reason:='no_supported_driver_feedback_workflow';
   elsif v_activity.activity_key='training' then$replacement$;
begin
  select pg_get_functiondef('public.admin_run_ai_population_simulation(uuid)'::regprocedure)
  into v_definition;
  if position(v_old in v_definition)=0 then
    raise exception 'Stage 6 Batch 1 migration guard failed: simulation insertion point not found.';
  end if;
  v_definition:=replace(v_definition,v_old,v_new);
  if position('private.ai_execute_driver_market_activity(v_ai.member_id,v_seed)' in v_definition)=0
    or position('no_supported_driver_feedback_workflow' in v_definition)=0 then
    raise exception 'Stage 6 Batch 1 migration guard failed: Driver Market/Feedback executor wiring was not applied.';
  end if;
  execute v_definition;
end;
$migration$;

comment on function private.ai_execute_driver_market_activity(uuid,bigint) is
'Stage 6 Batch 1: deterministic AI Free Agent response to incoming Human Team offers via canonical negotiation RPC only. No outbound applications or offers.';
