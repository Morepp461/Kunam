-- Preserve incoming Human offers unless the canonical counter-offer limit is the only rejection reason.
create or replace function private.ai_execute_driver_market_activity(p_driver_member_id uuid,p_decision_seed bigint)
returns jsonb language plpgsql security definer set search_path=''
as $function$
declare
 v_driver public.members%rowtype; v_ai public.caleris_ai_drivers%rowtype; v_neg public.caleris_free_agent_contract_negotiations%rowtype;
 v_offer public.caleris_free_agent_contract_offers%rowtype; v_band public.caleris_driver_salary_bands%rowtype;
 v_risk numeric; v_consistency numeric; v_target numeric; v_range numeric; v_action text; v_result jsonb;
begin
 select * into v_driver from public.members where id=p_driver_member_id and role='Driver' for update;
 if not found then return jsonb_build_object('status','skipped','reason','driver_not_found'); end if;
 select * into v_ai from public.caleris_ai_drivers where member_id=p_driver_member_id;
 if not found then return jsonb_build_object('status','skipped','reason','not_ai_driver'); end if;
 if v_driver.team_id is not null then return jsonb_build_object('status','skipped','reason','driver_not_free_agent'); end if;
 select * into v_band from public.caleris_driver_salary_bands where lower(license_label)=lower(trim(coalesce(v_driver.license,'')));
 if not found then return jsonb_build_object('status','skipped','reason','salary_band_unavailable'); end if;
 select n.* into v_neg from public.caleris_free_agent_contract_negotiations n
 join public.teams t on t.id=n.team_id
 where n.driver_member_id=p_driver_member_id and n.status in ('offered','negotiating')
  and n.season_id=(select s.id from public.license_seasons s where s.status='active' limit 1)
  and not exists(select 1 from public.caleris_ai_teams at where at.team_id=n.team_id)
  and exists(select 1 from public.members om where om.id=n.initiated_by and om.role='Owner' and om.team_id=n.team_id)
  and exists(select 1 from public.caleris_free_agent_contract_offers o where o.negotiation_id=n.id
   and o.offered_by_member_id=n.initiated_by and o.response='pending'
   and o.id=(select o2.id from public.caleris_free_agent_contract_offers o2 where o2.negotiation_id=n.id order by o2.created_at desc,o2.id desc limit 1))
 order by n.updated_at desc,n.created_at desc,n.id limit 1 for update of n skip locked;
 if not found then return jsonb_build_object('status','skipped','reason','no_incoming_human_offer'); end if;
 select * into v_offer from public.caleris_free_agent_contract_offers where negotiation_id=v_neg.id
 order by created_at desc,id desc limit 1 for update;
 if not found or v_offer.response<>'pending' or v_offer.offered_by_member_id<>v_neg.initiated_by then
  return jsonb_build_object('status','skipped','reason','incoming_offer_not_pending');
 end if;
 if v_offer.annual_salary<v_band.salary_min_eur or v_offer.annual_salary>v_band.salary_max_eur then
  return jsonb_build_object('status','skipped','reason','incoming_offer_outside_salary_band');
 end if;
 if exists(select 1 from public.economy_driver_contracts where season_id=v_neg.season_id and member_id=p_driver_member_id) then
  return jsonb_build_object('status','skipped','reason','season_contract_already_exists');
 end if;
 v_risk:=greatest(0,least(100,coalesce(nullif(v_ai.personality_traits->>'risk_tolerance','')::numeric,50)));
 v_consistency:=greatest(0,least(100,coalesce(nullif(v_ai.personality_traits->>'consistency','')::numeric,50)));
 v_range:=greatest(0,v_band.salary_max_eur-v_band.salary_min_eur);
 v_target:=round(v_band.salary_min_eur+v_range*greatest(0.50,least(0.85,0.55+(v_risk/100)*0.20+(v_consistency/100)*0.05)),2);
 if v_offer.annual_salary>=v_target then v_action:='accept';
 elsif v_offer.annual_salary<v_band.salary_min_eur+v_range*0.25 then v_action:='reject';
 else v_action:='counter'; end if;
 perform pg_catalog.set_config('request.jwt.claim.role','service_role',true);
 begin
  v_result:=public.caleris_ai_respond_free_agent_contract_negotiation(v_neg.id,v_action,
   case when v_action='counter' then v_target else null end,
   'AI Driver response based on license salary band and individual personality.');
 exception when others then
  if v_action<>'counter' or position('Batas counter-offer negosiasi telah tercapai' in sqlerrm)=0 then
   perform pg_catalog.set_config('request.jwt.claim.role','authenticated',true);
   raise;
  end if;
  begin
   v_result:=public.caleris_ai_respond_free_agent_contract_negotiation(v_neg.id,'reject',null,
    'AI Driver declined after counter-offer limit validation.');
   v_action:='reject';
  exception when others then
   perform pg_catalog.set_config('request.jwt.claim.role','authenticated',true);
   raise;
  end;
 end;
 perform pg_catalog.set_config('request.jwt.claim.role','authenticated',true);
 return coalesce(v_result,'{}'::jsonb)||jsonb_build_object('action',v_action,'negotiation_id',v_neg.id,'offer_id',v_offer.id,
  'decision_seed',p_decision_seed,'target_salary',v_target);
end;
$function$;

revoke all on function private.ai_execute_driver_market_activity(uuid,bigint) from public,anon,authenticated;
grant execute on function private.ai_execute_driver_market_activity(uuid,bigint) to service_role;
