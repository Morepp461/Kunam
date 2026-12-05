-- Restore the approved Personality readiness gate.
-- Remove only the provisional profile rows and helper objects created by the unapproved v1 scoring attempt.
begin;

drop trigger if exists trg_caleris_driver_personality_mentality_effect
  on public.caleris_driver_mentality_history;
drop trigger if exists trg_caleris_00_driver_personality_history_event
  on public.caleris_career_history_events;

delete from public.caleris_driver_personality_events
where source_type in (
  'personality_evaluation',
  'personality_archetype_evaluation',
  'personality_active_traits_evaluation'
)
and metadata->>'evaluation_version'='personality-source-traits-v1';

do $profile_cleanup$
begin
  if exists (
    select 1 from information_schema.columns
    where table_schema='public'
      and table_name='caleris_driver_personality_profiles'
      and column_name='evaluation_version'
  ) then
    delete from public.caleris_driver_personality_profiles
    where evaluation_version='personality-source-traits-v1';
  end if;
end;
$profile_cleanup$;

drop function if exists private.caleris_apply_personality_mentality_effect();
drop function if exists private.caleris_refresh_driver_personality_from_history();
drop function if exists private.caleris_refresh_driver_personality(uuid,uuid);

drop index if exists public.caleris_driver_personality_events_member_created_idx;
drop table if exists private.caleris_driver_personality_state;

alter table public.caleris_driver_personality_profiles
  drop constraint if exists caleris_personality_active_traits_check,
  drop column if exists active_traits,
  drop column if exists evaluation_version;

create or replace function public.caleris_get_personality_status()
returns jsonb
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_user uuid:=(select auth.uid());
  v_member_id uuid;
  v_role text;
  v_rounds integer:=0;
  v_activities integer:=0;
  v_eligible boolean:=false;
begin
  if v_user is null then raise exception 'Authentication required.'; end if;
  select m.id,m.role into v_member_id,v_role
  from public.profiles p join public.members m on m.id=p.member_id
  where p.user_id=v_user;
  if v_member_id is null or v_role<>'Driver' then
    raise exception 'Personality status is available to Driver accounts only.';
  end if;

  select count(distinct e.round_id)::integer into v_rounds
  from public.caleris_race_result_entries e
  join public.license_rounds r on r.id=e.round_id
  where e.member_id=v_member_id and r.race_lifecycle_status='completed';

  select count(*)::integer into v_activities
  from public.caleris_career_history_events h
  where h.member_id=v_member_id and h.source_table is not null;

  v_eligible:=v_rounds>=5 or v_activities>=10;
  return jsonb_build_object(
    'eligible',v_eligible,
    'verified_race_rounds',v_rounds,
    'verified_career_activities',v_activities,
    'minimum_race_rounds',5,
    'minimum_verified_activities',10,
    'trait_formula_ready',false,
    'archetype_formula_ready',false,
    'available',false,
    'unavailable_reason',case
      when not v_eligible then 'minimum_data_not_met'
      else 'trait_and_archetype_scoring_configuration_pending'
    end
  );
end;
$function$;

revoke all on function public.caleris_get_personality_status() from public,anon;
grant execute on function public.caleris_get_personality_status() to authenticated;

commit;
