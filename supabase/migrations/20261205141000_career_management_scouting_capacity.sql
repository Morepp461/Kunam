-- Expose the existing Data Analytics Center scouting capacity to its owning Team Owner.
begin;

create or replace function public.caleris_get_driver_scouting_capacity()
returns jsonb
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_user uuid := (select auth.uid());
  v_member public.members%rowtype;
  v_team_id uuid;
  v_team public.teams%rowtype;
  v_facility_level integer:=0;
  v_max_facility_level integer:=0;
  v_max_slots integer:=0;
  v_active integer:=0;
begin
  if v_user is null then raise exception 'Authentication required.'; end if;
  select m.* into v_member
  from public.profiles p join public.members m on m.id=p.member_id
  where p.user_id=v_user;
  if not found or v_member.role<>'Owner' then
    raise exception 'Only Team Owner can read scouting capacity.';
  end if;
  select t.team_id into v_team_id
  from public.caleris_team_owner_tenures t
  where t.owner_member_id=v_member.id and t.ended_at is null
  order by t.started_at desc limit 1;
  if v_team_id is null then raise exception 'Active Team Owner tenure required.'; end if;
  select * into v_team from public.teams where id=v_team_id;
  if not found then raise exception 'Team not found.'; end if;

  select c.max_level_premio,c.max_level_zwei
  into v_max_facility_level,v_max_facility_level
  from public.caleris_team_hq_facility_configs c
  where c.facility_key='data_analytics_center' and c.is_enabled;
  if lower(coalesce(v_team.division_key,'')) like '%zwei%' then
    select c.max_level_zwei into v_max_facility_level
    from public.caleris_team_hq_facility_configs c
    where c.facility_key='data_analytics_center' and c.is_enabled;
  else
    select c.max_level_premio into v_max_facility_level
    from public.caleris_team_hq_facility_configs c
    where c.facility_key='data_analytics_center' and c.is_enabled;
  end if;

  select f.level into v_facility_level
  from public.caleris_team_hq_facilities f
  where f.team_id=v_team_id and f.facility_key='data_analytics_center';
  v_facility_level:=coalesce(v_facility_level,0);
  v_max_slots:=case
    when v_facility_level between 1 and 2 then 1
    when v_facility_level between 3 and 4 then 2
    when v_facility_level between 5 and 6 then 3
    when v_facility_level between 7 and 8 then 4
    else 0 end;
  if v_facility_level>coalesce(v_max_facility_level,0) then v_max_slots:=0; end if;

  select count(*) into v_active
  from public.caleris_driver_scouting_reports s
  where s.team_id=v_team_id and s.status in ('pending','in_progress');

  return jsonb_build_object(
    'team_id',v_team_id,'division_key',v_team.division_key,
    'facility_key','data_analytics_center','facility_level',v_facility_level,
    'max_facility_level',coalesce(v_max_facility_level,0),
    'max_slots',v_max_slots,'active_slots',v_active,
    'available_slots',greatest(0,v_max_slots-v_active)
  );
end;
$function$;

revoke all on function public.caleris_get_driver_scouting_capacity() from public,anon;
grant execute on function public.caleris_get_driver_scouting_capacity() to authenticated;

commit;
