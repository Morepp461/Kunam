-- Server-side response executor for Human Team offers made to AI Drivers.
-- AI Simulation supplies accept/reject/counter; this function preserves the existing negotiation and FIA-registration lifecycle.
CREATE OR REPLACE FUNCTION public.caleris_ai_respond_free_agent_contract_negotiation(
 p_negotiation_id uuid,
 p_action text,
 p_annual_salary numeric DEFAULT NULL,
 p_note text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
declare
 v_neg public.caleris_free_agent_contract_negotiations%rowtype;
 v_driver public.members%rowtype;
 v_owner public.members%rowtype;
 v_team public.teams%rowtype;
 v_last public.caleris_free_agent_contract_offers%rowtype;
 v_band public.caleris_driver_salary_bands%rowtype;
 v_salary numeric(20,2);
 v_max_total integer;
 v_max_side integer;
 v_total_counters integer;
 v_side_counters integer;
begin
 if coalesce(current_setting('request.jwt.claim.role',true),'')<>'service_role'
   and current_user<>'service_role' then
  raise exception 'AI Driver negotiation response is restricted to the server-side simulation service.';
 end if;
 if p_action not in ('accept','reject','counter') then raise exception 'Aksi negosiasi AI tidak valid.'; end if;

 select * into v_neg from public.caleris_free_agent_contract_negotiations
 where id=p_negotiation_id for update;
 if not found or v_neg.status not in ('offered','negotiating') then
  raise exception 'Negosiasi kontrak tidak lagi aktif.';
 end if;

 select * into v_driver from public.members where id=v_neg.driver_member_id and role='Driver' for update;
 if not found or not exists(select 1 from public.caleris_ai_drivers ai where ai.member_id=v_driver.id) then
  raise exception 'Negosiasi ini bukan milik AI Driver.';
 end if;
 if v_driver.team_id is not null then raise exception 'AI Driver sudah tidak tersedia sebagai Free Agent.'; end if;

 select * into v_team from public.teams where id=v_neg.team_id;
 if not found or exists(select 1 from public.caleris_ai_teams ai where ai.team_id=v_team.id) then
  raise exception 'Penawaran ini bukan berasal dari Human Team.';
 end if;
 select * into v_owner from public.members
 where id=v_neg.initiated_by and role='Owner' and team_id=v_neg.team_id;
 if not found then raise exception 'Pemilik Human Team pemrakarsa negosiasi tidak valid.'; end if;

 select * into v_last from public.caleris_free_agent_contract_offers
 where negotiation_id=v_neg.id order by created_at desc,id desc limit 1 for update;
 if v_last.id is null or v_last.offered_by_member_id<>v_owner.id then
  raise exception 'AI Driver hanya dapat merespons penawaran terbaru dari Human Team.';
 end if;

 if p_action='reject' then
  update public.caleris_free_agent_contract_offers set response='rejected' where id=v_last.id;
  update public.caleris_free_agent_contract_negotiations set status='rejected',updated_at=now() where id=v_neg.id;
  return jsonb_build_object('status','rejected','driver_member_id',v_driver.id);
 elsif p_action='accept' then
  v_salary:=v_last.annual_salary;
  if exists(select 1 from public.economy_driver_contracts where season_id=v_neg.season_id and member_id=v_driver.id) then
   raise exception 'Kontrak season untuk AI Driver sudah ada.';
  end if;
  update public.caleris_free_agent_contract_offers set response='accepted' where id=v_last.id;
  update public.caleris_free_agent_contract_negotiations
  set status='agreed',annual_salary=v_salary,updated_at=now() where id=v_neg.id;
  insert into public.economy_driver_contracts(season_id,team_id,member_id,annual_salary,status)
  values(v_neg.season_id,v_neg.team_id,v_neg.driver_member_id,v_salary,'pending_registration');
  return jsonb_build_object('status','agreed','annual_salary',v_salary,'season_id',v_neg.season_id,
    'driver_member_id',v_driver.id,'team_id',v_neg.team_id);
 else
  select
   coalesce((payload->>'max_total_counters')::integer,0),
   coalesce((payload->>'max_counters_per_side')::integer,0)
  into v_max_total,v_max_side
  from public.caleris_configurations
  where category='economy' and config_key='driver-move-negotiation-limits' and is_active
  limit 1;
  if not found or v_max_total<1 or v_max_side<1 then
   raise exception 'Konfigurasi batas negosiasi kontrak belum aktif.';
  end if;
  select count(*) into v_total_counters from public.caleris_free_agent_contract_offers
  where negotiation_id=v_neg.id and is_counter;
  select count(*) into v_side_counters from public.caleris_free_agent_contract_offers
  where negotiation_id=v_neg.id and offered_by_member_id=v_driver.id and is_counter;
  if v_total_counters>=v_max_total or v_side_counters>=v_max_side then
   raise exception 'Batas counter-offer negosiasi telah tercapai.';
  end if;
  v_salary:=p_annual_salary;
  select * into v_band from public.caleris_driver_salary_bands
  where lower(license_label)=lower(trim(coalesce(v_driver.license,'')));
  if not found or v_salary is null or v_salary<v_band.salary_min_eur
   or v_salary>v_band.salary_max_eur or v_salary<>round(v_salary,2) then
   raise exception 'Counter-offer AI wajib berada dalam rentang gaji lisensi Driver.';
  end if;
  update public.caleris_free_agent_contract_offers set response='countered' where id=v_last.id;
  insert into public.caleris_free_agent_contract_offers(negotiation_id,offered_by_member_id,annual_salary,note,is_counter)
  values(v_neg.id,v_driver.id,v_salary,nullif(trim(p_note),''),true);
  update public.caleris_free_agent_contract_negotiations
  set status='negotiating',annual_salary=v_salary,updated_at=now() where id=v_neg.id;
  return jsonb_build_object('status','negotiating','annual_salary',v_salary,
    'total_counters',v_total_counters+1,'side_counters',v_side_counters+1,'driver_member_id',v_driver.id);
 end if;
end;
$function$;

REVOKE ALL ON FUNCTION public.caleris_ai_respond_free_agent_contract_negotiation(uuid,text,numeric,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.caleris_ai_respond_free_agent_contract_negotiation(uuid,text,numeric,text) TO service_role;
