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

create or replace function private.ai_complete_due_team_projects()
returns integer language plpgsql security definer set search_path=''
as $function$
declare
 v_job public.caleris_team_development_jobs%rowtype;
 v_project public.caleris_team_hq_projects%rowtype;
 v_count integer:=0; v_now timestamptz:=clock_timestamp(); v_error text;
begin
 for v_job in
  select j.* from public.caleris_team_development_jobs j
  join public.caleris_ai_teams ai on ai.team_id=j.team_id
  where j.status='running' and j.completes_at<=v_now order by j.completes_at,j.id for update of j skip locked
 loop
  begin
   update public.caleris_team_development_parts set current_value=v_job.new_value,updated_at=v_now,updated_by=null
    where team_id=v_job.team_id and part_key=v_job.part_key and current_value=v_job.previous_value;
   if not found then raise exception 'AI Development part value changed outside its job'; end if;
   insert into public.caleris_team_development_part_history(team_id,part_key,previous_value,new_value,tdp_spent,created_by,cash_eur_spent,payment_method,note)
   values(v_job.team_id,v_job.part_key,v_job.previous_value,v_job.new_value,v_job.token_spent,null,
    v_job.cash_eur_spent,v_job.payment_method,'Completed AI Team Development job '||v_job.id::text);
   update public.caleris_team_development_jobs set status='completed',completed_at=v_now where id=v_job.id and status='running';
   if not found then raise exception 'AI Development job state changed during completion'; end if;
   v_count:=v_count+1;
  exception when others then
   get stacked diagnostics v_error=message_text;
   raise warning 'AI Team Development job % remains pending after isolated completion failure: %',v_job.id,v_error;
  end;
 end loop;
 for v_project in
  select p.* from public.caleris_team_hq_projects p
  join public.caleris_ai_teams ai on ai.team_id=p.team_id
  where p.status='in_progress' and p.completes_at<=v_now order by p.completes_at,p.id for update of p skip locked
 loop
  begin
   update public.caleris_team_hq_facilities f
    set level=v_project.target_level,asset_value=f.asset_value+v_project.cost,
     maintenance_restore_level=case when f.condition=0 and f.maintenance_restore_level=v_project.target_level-1
      and f.level=v_project.target_level-2 then v_project.target_level else f.maintenance_restore_level end,updated_at=v_now
    where f.team_id=v_project.team_id and f.facility_key=v_project.facility_key
     and (f.level=v_project.target_level-1 or (f.condition=0 and f.maintenance_restore_level=v_project.target_level-1 and f.level=v_project.target_level-2));
   if not found then raise exception 'AI HQ facility level or maintenance state changed outside its project'; end if;
   update public.caleris_team_hq_projects set status='completed',completed_at=v_now
    where id=v_project.id and status='in_progress';
   if not found then raise exception 'AI HQ project state changed during completion'; end if;
   v_count:=v_count+1;
  exception when others then
   get stacked diagnostics v_error=message_text;
   raise warning 'AI Team HQ project % remains pending after isolated completion failure: %',v_project.id,v_error;
  end;
 end loop;
 return v_count;
end;
$function$;
