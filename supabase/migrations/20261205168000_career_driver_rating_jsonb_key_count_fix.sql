-- Use PostgreSQL's supported jsonb_object_keys() to validate the eight-key Driver source.
begin;

create or replace function public.caleris_get_driver_rating_status()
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
  v_attribute_keys integer:=0;
  v_attribute_source_ready boolean:=false;
begin
  if v_user is null then raise exception 'Authentication required.'; end if;

  select m.id,m.role into v_member_id,v_role
  from public.profiles p
  join public.members m on m.id=p.member_id
  where p.user_id=v_user;

  if v_member_id is null or v_role<>'Driver' then
    raise exception 'Driver Rating status is available to Driver accounts only.';
  end if;

  select count(distinct e.round_id)::integer into v_rounds
  from public.caleris_race_result_entries e
  join public.license_rounds r on r.id=e.round_id
  where e.member_id=v_member_id
    and r.race_lifecycle_status='completed';

  select coalesce(max((select count(*) from jsonb_object_keys(a.attributes))),0),
    coalesce(bool_and(
      (select count(*) from jsonb_object_keys(a.attributes))=8
      and a.attributes ?& array[
        'race_pace','qualifying_pace','experience','aggression',
        'defensive_strength','overtake_skill','mistake_rate','tyre_management'
      ]
      and jsonb_typeof(a.attributes->'race_pace')='number'
      and jsonb_typeof(a.attributes->'qualifying_pace')='number'
      and jsonb_typeof(a.attributes->'experience')='number'
      and jsonb_typeof(a.attributes->'aggression')='number'
      and jsonb_typeof(a.attributes->'defensive_strength')='number'
      and jsonb_typeof(a.attributes->'overtake_skill')='number'
      and jsonb_typeof(a.attributes->'mistake_rate')='number'
      and jsonb_typeof(a.attributes->'tyre_management')='number'
      and (a.attributes->>'race_pace')::numeric between 0 and 100
      and (a.attributes->>'qualifying_pace')::numeric between 0 and 100
      and (a.attributes->>'experience')::numeric between 0 and 100
      and (a.attributes->>'aggression')::numeric between 0 and 100
      and (a.attributes->>'defensive_strength')::numeric between 0 and 100
      and (a.attributes->>'overtake_skill')::numeric between 0 and 100
      and (a.attributes->>'mistake_rate')::numeric between 0 and 100
      and (a.attributes->>'tyre_management')::numeric between 0 and 100
    ),false)
  into v_attribute_keys,v_attribute_source_ready
  from public.caleris_driver_attributes a
  where a.member_id=v_member_id;

  return jsonb_build_object(
    'eligible',v_rounds>=5,
    'verified_race_rounds',v_rounds,
    'minimum_race_rounds',5,
    'driver_attribute_key_count',v_attribute_keys,
    'expected_driver_attribute_key_count',8,
    'driver_attribute_source_available',v_attribute_source_ready,
    'rating_formula_ready',false,
    'available',false,
    'unavailable_reason',case
      when v_rounds<5 then 'minimum_five_valid_race_rounds_not_met'
      when not v_attribute_source_ready then 'driver_attribute_source_incomplete'
      else 'rating_component_normalization_pending'
    end
  );
end;
$function$;

revoke all on function public.caleris_get_driver_rating_status() from public,anon;
grant execute on function public.caleris_get_driver_rating_status() to authenticated;

commit;
