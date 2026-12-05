-- Revert unapproved prototype target/rating formulas to the project's required fail-closed state.
-- Keep source readiness visible; do not publish invented target or rating numbers.
begin;

drop trigger if exists caleris_refresh_driver_ratings_after_publish on public.caleris_race_results;
drop trigger if exists caleris_refresh_driver_ratings_after_round_completed on public.license_rounds;
drop trigger if exists caleris_refresh_driver_rating_after_entry_change on public.caleris_race_result_entries;

delete from public.caleris_driver_ratings where algorithm_version='driver-rating-v1';

create or replace function public.caleris_list_career_objective_catalog()
returns jsonb language plpgsql security definer set search_path=''
as $function$
declare
  v_user uuid:=(select auth.uid()); v_member public.members%rowtype; v_team_id uuid; v_season_id uuid; v_result jsonb;
begin
  if v_user is null then raise exception 'Authentication required.'; end if;
  select m.* into v_member from public.profiles p join public.members m on m.id=p.member_id where p.user_id=v_user;
  if not found or v_member.role not in ('Driver','Owner') then raise exception 'Only Driver and Team Owner can list Career Objectives.'; end if;
  if v_member.role='Owner' then
    select t.team_id into v_team_id from public.caleris_team_owner_tenures t where t.owner_member_id=v_member.id and t.ended_at is null order by t.started_at desc limit 1;
  else v_team_id:=v_member.team_id; end if;
  select s.id into v_season_id from public.license_seasons s where s.status='active' order by s.starts_on desc limit 1;
  select coalesce(jsonb_agg(to_jsonb(c)||jsonb_build_object(
    'metric_source_available',coalesce((metric.snapshot->>'available')::boolean,false),
    'available',false,
    'unavailable_reason',case
      when not coalesce((metric.snapshot->>'available')::boolean,false) then metric.snapshot->>'reason'
      else 'target_strategy_pending'
    end,
    'target_preview',null,
    'deadline_label',case when c.difficulty='easy' then '3 race rounds' when c.difficulty='normal' then '6 race rounds' else 'End of active season' end
  ) order by c.category,case c.difficulty when 'easy' then 1 when 'normal' then 2 else 3 end),'[]'::jsonb)
  into v_result
  from public.caleris_career_objective_catalog c
  cross join lateral (select private.caleris_read_career_metric(v_member.id,v_team_id,c.source_metric,v_season_id,now()) snapshot) metric
  where c.is_active and c.eligible_role=case when v_member.role='Owner' then 'Team Owner' else 'Driver' end;
  return v_result;
end;
$function$;
revoke all on function public.caleris_list_career_objective_catalog() from public,anon;
grant execute on function public.caleris_list_career_objective_catalog() to authenticated;

drop function if exists public.caleris_select_career_objective(uuid,timestamptz);
create function public.caleris_select_career_objective(p_catalog_id uuid,p_deadline timestamptz)
returns uuid language plpgsql security definer set search_path=''
as $function$
declare
  v_user uuid:=(select auth.uid()); v_member public.members%rowtype; v_catalog public.caleris_career_objective_catalog%rowtype;
begin
  if v_user is null then raise exception 'Authentication required.'; end if;
  select m.* into v_member from public.profiles p join public.members m on m.id=p.member_id where p.user_id=v_user;
  if not found or v_member.role not in ('Driver','Owner') then raise exception 'Only Driver and Team Owner can select Career Objectives.'; end if;
  select c.* into v_catalog from public.caleris_career_objective_catalog c where c.id=p_catalog_id and c.is_active;
  if not found then raise exception 'Career Objective catalog entry is unavailable.'; end if;
  if v_catalog.eligible_role<>(case when v_member.role='Owner' then 'Team Owner' else 'Driver' end) then raise exception 'Career Objective is not available for this role.'; end if;
  raise exception 'Career Objective target formulas are not approved. This objective remains unavailable.';
end;
$function$;
revoke all on function public.caleris_select_career_objective(uuid,timestamptz) from public,anon;
grant execute on function public.caleris_select_career_objective(uuid,timestamptz) to authenticated;

create or replace function public.caleris_refresh_career_objectives()
returns jsonb language plpgsql security definer set search_path=''
as $function$
declare v_user uuid:=(select auth.uid()); v_member_id uuid;
begin
  if v_user is null then raise exception 'Authentication required.'; end if;
  select m.id into v_member_id from public.profiles p join public.members m on m.id=p.member_id where p.user_id=v_user;
  if v_member_id is null then raise exception 'Member profile not found.'; end if;
  return jsonb_build_object('evaluated_count',0,'updated_count',0,'available',false,'reason','objective_target_formula_pending');
end;
$function$;
revoke all on function public.caleris_refresh_career_objectives() from public,anon;
grant execute on function public.caleris_refresh_career_objectives() to authenticated;

update public.caleris_career_objective_catalog
set target_definition=(target_definition-'target_strategy'-'source_version'-'context_adaptive'-'server_verified')
  ||jsonb_build_object('configuration_status','awaiting_target_formula'),
  updated_at=now()
where is_active;

create or replace function public.caleris_get_driver_rating_status()
returns jsonb language plpgsql security definer set search_path=''
as $function$
declare
  v_user uuid:=(select auth.uid()); v_member uuid; v_role text; v_rounds integer:=0;
  v_keys integer:=0; v_ready boolean:=false; v_division text;
begin
  if v_user is null then raise exception 'Authentication required.'; end if;
  select m.id,m.role,t.division_key into v_member,v_role,v_division
  from public.profiles p join public.members m on m.id=p.member_id left join public.teams t on t.id=m.team_id
  where p.user_id=v_user;
  if v_member is null or v_role<>'Driver' then raise exception 'Driver Rating status is available to Driver accounts only.'; end if;
  select count(distinct e.round_id)::integer into v_rounds
  from public.caleris_race_result_entries e
  join public.caleris_race_results rr on rr.round_id=e.round_id and rr.published_at is not null
  join public.license_rounds r on r.id=e.round_id and r.race_lifecycle_status='completed'
  join public.license_season_divisions d on d.id=r.season_division_id and d.division_key=v_division
  where e.member_id=v_member;
  select coalesce(max((select count(*) from jsonb_object_keys(a.attributes))),0),
    coalesce(bool_and((select count(*) from jsonb_object_keys(a.attributes))=8
      and a.attributes ?& array['race_pace','qualifying_pace','experience','aggression','defensive_strength','overtake_skill','mistake_rate','tyre_management']
      and (select count(*) from jsonb_each(a.attributes) kv where jsonb_typeof(kv.value)='number' and (kv.value#>>'{}')::numeric between 0 and 100)=8),false)
  into v_keys,v_ready from public.caleris_driver_attributes a where a.member_id=v_member;
  return jsonb_build_object('eligible',v_rounds>=5,'verified_race_rounds',v_rounds,'minimum_race_rounds',5,
    'driver_attribute_key_count',v_keys,'expected_driver_attribute_key_count',8,
    'driver_attribute_source_available',v_ready,'rating_formula_ready',false,'available',false,
    'unavailable_reason',case when v_rounds<5 then 'minimum_five_valid_race_rounds_not_met'
      when not v_ready then 'driver_attribute_source_incomplete'
      else 'rating_component_normalization_pending' end);
end;
$function$;
revoke all on function public.caleris_get_driver_rating_status() from public,anon;
grant execute on function public.caleris_get_driver_rating_status() to authenticated;

drop function if exists private.caleris_refresh_driver_rating_for_entry();
drop function if exists private.caleris_refresh_driver_ratings_after_round_completed();
drop function if exists private.caleris_refresh_driver_ratings_for_round();
drop function if exists private.caleris_refresh_driver_rating(uuid);
drop function if exists private.caleris_driver_rating_absolute(uuid);
drop function if exists private.caleris_build_career_objective_target(jsonb,text);

insert into public.caleris_career_management_audit(
  actor_user_id,actor_member_id,entity_type,entity_id,action,after_state
) values (
  null,null,'career_formula_configuration',null,'unapproved_prototype_formulas_disabled',
  jsonb_build_object('objective_target_version','career-objective-target-v2','driver_rating_version','driver-rating-v1',
    'reason','No explicit user-approved numeric/source normalization formula exists in the locked decision record.')
);

commit;