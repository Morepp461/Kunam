-- Service-role-only finalization path for AI Team recruitment from the shared AI Driver Free Agent pool.
-- It mirrors Human FIA registration side effects without fabricating an Owner/auth user for an AI Team.
CREATE OR REPLACE FUNCTION public.caleris_ai_team_register_driver(
 p_ai_team_id uuid,
 p_driver_member_id uuid,
 p_season_id uuid,
 p_annual_salary numeric
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
declare
 v_team public.teams%rowtype;
 v_driver public.members%rowtype;
 v_season public.license_seasons%rowtype;
 v_division public.license_season_divisions%rowtype;
 v_band public.caleris_driver_salary_bands%rowtype;
 v_contract public.economy_driver_contracts%rowtype;
 v_roster_count integer;
 v_existing public.economy_driver_contracts%rowtype;
begin
 if coalesce(current_setting('request.jwt.claim.role',true),'')<>'service_role'
   and current_user<>'service_role' then
  raise exception 'AI Team recruitment is restricted to the server-side simulation service.';
 end if;

 select * into v_team from public.teams where id=p_ai_team_id for update;
 if not found or not exists(
  select 1 from public.caleris_ai_teams ai
  where ai.team_id=v_team.id and ai.population_state='active'
 ) then
  raise exception 'AI Team is not active or does not exist.';
 end if;
 if v_team.division_key is null then raise exception 'AI Team has no active division.'; end if;

 select * into v_driver from public.members where id=p_driver_member_id and role='Driver' for update;
 if not found or not exists(select 1 from public.caleris_ai_drivers ai where ai.member_id=v_driver.id) then
  raise exception 'Candidate is not a canonical AI Driver.';
 end if;
 if v_driver.team_id is not null then raise exception 'AI Driver is not available in the shared Free Agent pool.'; end if;

 select * into v_season from public.license_seasons where id=p_season_id for update;
 if not found or v_season.status not in ('draft','active') then
  raise exception 'AI recruitment is only available for a draft or active season.';
 end if;
 select * into v_division from public.license_season_divisions
 where season_id=p_season_id and lower(division_key)=lower(v_team.division_key) limit 1;
 if not found then raise exception 'AI Team division is not configured for this season.'; end if;
 if v_division.status='completed' then raise exception 'AI Team recruitment is closed after division finalization.'; end if;

 select * into v_band from public.caleris_driver_salary_bands
 where lower(license_label)=lower(trim(coalesce(v_driver.license,'')));
 if not found or p_annual_salary is null or p_annual_salary<v_band.salary_min_eur
   or p_annual_salary>v_band.salary_max_eur or p_annual_salary<>round(p_annual_salary,2) then
  raise exception 'AI Driver salary must remain inside the existing license salary band.';
 end if;

 select * into v_existing from public.economy_driver_contracts
 where season_id=p_season_id and member_id=v_driver.id;
 if found then
  if v_existing.status='active' and v_existing.team_id=v_team.id then
   return jsonb_build_object('ok',true,'idempotent',true,'contract_id',v_existing.id,
     'member_id',v_driver.id,'team_id',v_team.id,'season_id',p_season_id);
  end if;
  raise exception 'AI Driver already has a contract record for this season.';
 end if;

 select count(*) into v_roster_count from public.members
 where team_id=v_team.id and role='Driver';
 if v_roster_count>=2 then raise exception 'AI Team roster already has two Drivers.'; end if;

 update public.members set team_id=v_team.id where id=v_driver.id and team_id is null;
 if not found then raise exception 'AI Driver was recruited by another Team concurrently.'; end if;

 insert into public.economy_driver_contracts(season_id,team_id,member_id,annual_salary,status)
 values(p_season_id,v_team.id,v_driver.id,p_annual_salary,'active')
 returning * into v_contract;

 insert into public.license_season_members(season_id,season_division_id,member_id,is_hiatus,preserved_license)
 values(p_season_id,v_division.id,v_driver.id,false,v_driver.license)
 on conflict(member_id,season_id) do update
 set season_division_id=excluded.season_division_id,
     is_hiatus=false,
     preserved_license=coalesce(excluded.preserved_license,public.license_season_members.preserved_license),
     consecutive_absent_rounds=0,
     economy_inactive_at=null,
     economy_inactive_round_id=null;

 if v_season.status='active' then
  insert into public.license_season_roster_snapshots(
   season_id,season_division_id,member_id,team_id,contract_id,
   driver_name_snapshot,team_name_snapshot,annual_salary_snapshot
  ) values(
   p_season_id,v_division.id,v_driver.id,v_team.id,v_contract.id,
   coalesce(v_driver.character_name,'Driver'),v_team.name,v_contract.annual_salary
  )
  on conflict(season_id,member_id) do update
  set season_division_id=excluded.season_division_id,
      team_id=excluded.team_id,
      contract_id=excluded.contract_id,
      driver_name_snapshot=excluded.driver_name_snapshot,
      team_name_snapshot=excluded.team_name_snapshot,
      annual_salary_snapshot=excluded.annual_salary_snapshot;

  insert into public.license_round_standings(
   round_id,member_id,points_total,driver_name_snapshot,team_id_snapshot,team_name_snapshot
  )
  select r.id,v_driver.id,0,coalesce(v_driver.character_name,'Driver'),v_team.id,v_team.name
  from public.license_rounds r
  where r.season_division_id=v_division.id and r.status<>'closed' and r.processed_at is null
  on conflict(round_id,member_id) do update
  set team_id_snapshot=excluded.team_id_snapshot,
      team_name_snapshot=excluded.team_name_snapshot;

  insert into public.license_final_standings(
   season_division_id,member_id,final_points,final_position,driver_name_snapshot,
   team_id_snapshot,team_name_snapshot,updated_by
  )
  select v_division.id,v_driver.id,0,
   coalesce((select max(fs.final_position)+1 from public.license_final_standings fs where fs.season_division_id=v_division.id),1),
   coalesce(v_driver.character_name,'Driver'),v_team.id,v_team.name,null
  on conflict(season_division_id,member_id) do nothing;
 end if;

 return jsonb_build_object('ok',true,'contract_id',v_contract.id,'member_id',v_driver.id,
   'team_id',v_team.id,'season_id',p_season_id,'season_status',v_season.status);
end;
$function$;

REVOKE ALL ON FUNCTION public.caleris_ai_team_register_driver(uuid,uuid,uuid,numeric) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.caleris_ai_team_register_driver(uuid,uuid,uuid,numeric) TO service_role;
