-- Restore Career Objective and Mentality engines to the approved fail-closed state.
-- The preceding 1860/1861/1862/1870 prototypes introduced unsupported target and event mappings.
begin;

drop trigger if exists caleris_driver_mentality_history_event on public.caleris_career_history_events;
drop trigger if exists caleris_driver_mentality_final_standing on public.license_final_standings;
drop trigger if exists caleris_driver_mentality_division_finalize on public.license_season_divisions;

drop function if exists private.caleris_apply_driver_mentality_history_event(uuid);
drop function if exists private.caleris_backfill_driver_mentality_events();
drop function if exists private.caleris_apply_driver_mentality_signal(uuid,text,uuid,text,jsonb,jsonb);
drop function if exists private.caleris_driver_mentality_division_finalize_trigger();

drop table if exists private.caleris_driver_mentality_evidence;

-- Restore the exact objective fail-closed RPC from the approved rollback migration.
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

insert into public.caleris_career_management_audit(
  actor_user_id,actor_member_id,entity_type,entity_id,action,after_state
) values (
  null,null,'career_formula_configuration',null,'unsupported_formula_prototypes_disabled',
  jsonb_build_object('objective_target','disabled','mentality_event_mapping','disabled',
    'reason','Prototype cohort targets and event-category mappings were not part of the approved locked numeric specification.')
);

commit;