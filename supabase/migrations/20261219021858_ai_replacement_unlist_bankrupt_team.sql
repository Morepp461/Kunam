CREATE OR REPLACE FUNCTION private.caleris_replace_ai_team_with_human_team(p_new_team_id uuid, p_division_key text, p_registration_id uuid, p_actor_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_active_count integer;v_ai_team_id uuid;v_ai_code text;v_season public.license_seasons%rowtype;v_division_id uuid;
 v_points numeric:=0;v_standing_position integer;v_next_position integer;v_team_name text;v_driver record;v_assignment_id uuid;
 v_existing public.caleris_ai_team_replacement_events%rowtype;
begin
 select * into v_existing from public.caleris_ai_team_replacement_events where registration_id=p_registration_id;
 if found then return jsonb_build_object('replaced',true,'displaced_ai_team_id',v_existing.displaced_ai_team_id,'new_team_id',v_existing.new_team_id,'idempotent',true); end if;
 if p_division_key not in ('premio','zwei') then raise exception 'Divisi penggantian AI tidak valid.'; end if;
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('main-event-division:'||p_division_key,0));
 select count(*) into v_active_count from public.teams t where lower(t.division_key)=p_division_key
  and not exists(select 1 from public.caleris_ai_fixture_archives fa where fa.team_id=t.id)
  and not exists(select 1 from public.caleris_ai_teams ai where ai.team_id=t.id and ai.population_state='bankrupt');
 if v_active_count<=12 then return jsonb_build_object('replaced',false,'active_team_count',v_active_count); end if;
 if v_active_count<>13 then raise exception 'Slot divisi tidak konsisten. Penggantian AI dibatalkan.'; end if;
 select * into v_season from public.license_seasons where status='active' order by starts_on desc,created_at desc limit 1;
 select d.id into v_division_id from public.license_season_divisions d where d.season_id=v_season.id and lower(d.division_key)=p_division_key limit 1;
 select t.id,ai.ai_code,coalesce(fs.final_points,0),fs.final_position into v_ai_team_id,v_ai_code,v_points,v_standing_position
 from public.teams t join public.caleris_ai_teams ai on ai.team_id=t.id and ai.population_state='active'
 left join public.license_team_final_standings fs on fs.team_id=t.id and fs.season_division_id=v_division_id
 where lower(t.division_key)=p_division_key
 order by coalesce(fs.final_points,0) asc,coalesce(fs.final_position,2147483647) desc,ai.ai_code desc limit 1 for update of t,ai;
 if v_ai_team_id is null then raise exception 'Tidak ada AI Team aktif yang dapat digantikan pada divisi ini.'; end if;
 select name into v_team_name from public.teams where id=v_ai_team_id;
 if v_division_id is not null then
  insert into public.license_season_team_snapshots(season_id,season_division_id,team_id,team_name_snapshot) values(v_season.id,v_division_id,v_ai_team_id,v_team_name) on conflict(season_id,team_id) do nothing;
  select coalesce(max(final_position),0)+1 into v_next_position from public.license_team_final_standings where season_division_id=v_division_id;
  insert into public.license_team_final_standings(season_division_id,team_id,final_points,final_position,team_name_snapshot) values(v_division_id,v_ai_team_id,0,v_next_position,v_team_name) on conflict(season_division_id,team_id) do nothing;
 end if;
 update public.caleris_ai_teams set population_state='bankrupt',bankrupt_at=now(),bankrupt_reason='Replaced by approved Human Team registration',updated_at=now() where team_id=v_ai_team_id and population_state='active';
 if not found then raise exception 'Status AI Team berubah saat proses penggantian.'; end if;
 update public.teams set takeover_listed=false where id=v_ai_team_id;
 if exists(select 1 from public.members m join public.caleris_ai_drivers ai on ai.member_id=m.id where m.team_id=v_ai_team_id and m.role='Driver'
  and not exists(select 1 from public.economy_driver_contracts c where c.member_id=m.id and c.team_id=v_ai_team_id and c.season_id=v_season.id and c.status='active')) then
  raise exception 'AI Driver pada tim yang digantikan tidak memiliki kontrak Season aktif. Penggantian dibatalkan.';
 end if;
 for v_driver in
  select m.id member_id,c.id contract_id,c.season_id,c.annual_salary,legacy.id legacy_contract_id,coalesce(legacy.ends_on,v_season.ends_on) contract_end_date
  from public.members m join public.caleris_ai_drivers ai on ai.member_id=m.id
  join public.economy_driver_contracts c on c.member_id=m.id and c.team_id=v_ai_team_id and c.season_id=v_season.id and c.status='active'
  left join lateral(select ct.id,ct.ends_on from public.contracts ct where ct.member_id=m.id and ct.team_id=v_ai_team_id and ct.status='active'
   order by ct.ends_on desc nulls last,ct.created_at desc limit 1) legacy on true
  where m.team_id=v_ai_team_id and m.role='Driver' order by m.created_at,m.id for update of m,c
 loop
  insert into public.caleris_ai_driver_continuity_assignments(driver_member_id,source_ai_team_id,receiving_team_id,season_id,economy_contract_id,legacy_contract_id,contract_end_date,annual_salary,status,created_by)
  values(v_driver.member_id,v_ai_team_id,p_new_team_id,v_driver.season_id,v_driver.contract_id,v_driver.legacy_contract_id,coalesce(v_driver.contract_end_date,current_date),v_driver.annual_salary,'pending',p_actor_id) returning id into v_assignment_id;
  update public.members set team_id=p_new_team_id where id=v_driver.member_id and team_id=v_ai_team_id;
  if not found then raise exception 'AI Driver berubah saat continuity assignment.'; end if;
  update public.economy_driver_contracts set team_id=p_new_team_id,updated_by=p_actor_id,updated_at=now() where id=v_driver.contract_id and team_id=v_ai_team_id;
  if not found then raise exception 'Kontrak ekonomi AI Driver gagal dipindahkan.'; end if;
  update public.caleris_driver_contract_terms set team_id=p_new_team_id where member_id=v_driver.member_id and team_id=v_ai_team_id and status='active';
  update public.contracts set team_id=p_new_team_id where member_id=v_driver.member_id and team_id=v_ai_team_id and status='active';
  update public.caleris_ai_driver_continuity_assignments set status='active',activated_at=now() where id=v_assignment_id and status='pending';
 end loop;
 if v_division_id is not null then
  select name into v_team_name from public.teams where id=p_new_team_id;
  select coalesce(max(final_position),0)+1 into v_next_position from public.license_team_final_standings where season_division_id=v_division_id;
  insert into public.license_season_team_snapshots(season_id,season_division_id,team_id,team_name_snapshot) values(v_season.id,v_division_id,p_new_team_id,v_team_name) on conflict(season_id,team_id) do nothing;
  insert into public.license_team_final_standings(season_division_id,team_id,final_points,final_position,team_name_snapshot) values(v_division_id,p_new_team_id,0,v_next_position,v_team_name) on conflict(season_division_id,team_id) do nothing;
 end if;
 insert into public.caleris_ai_team_replacement_events(registration_id,displaced_ai_team_id,new_team_id,division_key,season_id,standing_points,standing_position,created_by)
 values(p_registration_id,v_ai_team_id,p_new_team_id,p_division_key,v_season.id,v_points,v_standing_position,p_actor_id);
 return jsonb_build_object('replaced',true,'displaced_ai_team_id',v_ai_team_id,'displaced_ai_code',v_ai_code,'new_team_id',p_new_team_id,
  'division_key',p_division_key,'standing_points',v_points,'standing_position',v_standing_position,
  'continuity_assignments',(select count(*) from public.caleris_ai_driver_continuity_assignments where source_ai_team_id=v_ai_team_id and receiving_team_id=p_new_team_id and status in ('active','bench')));
end;
$function$
;
