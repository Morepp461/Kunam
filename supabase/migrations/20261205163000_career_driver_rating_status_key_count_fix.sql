-- Correct the JSONB attribute-key count used by the Driver Rating readiness RPC.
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
begin
  if v_user is null then raise exception 'Authentication required.'; end if;
  select m.id,m.role into v_member_id,v_role
  from public.profiles p join public.members m on m.id=p.member_id
  where p.user_id=v_user;
  if v_member_id is null or v_role<>'Driver' then
    raise exception 'Driver Rating status is available to Driver accounts only.';
  end if;

  select count(distinct e.round_id)::integer into v_rounds
  from public.caleris_race_result_entries e
  join public.license_rounds r on r.id=e.round_id
  where e.member_id=v_member_id and r.race_lifecycle_status='completed';

  select count(*)::integer into v_attribute_keys
  from public.caleris_driver_attributes a
  cross join lateral jsonb_object_keys(a.attributes) as attribute_key
  where a.member_id=v_member_id;

  return jsonb_build_object(
    'eligible',v_rounds>=5,
    'verified_race_rounds',v_rounds,
    'minimum_race_rounds',5,
    'legacy_attribute_key_count',coalesce(v_attribute_keys,0),
    'authoritative_24_attribute_source_available',coalesce(v_attribute_keys=24,false),
    'available',false,
    'unavailable_reason',case
      when v_rounds<5 then 'minimum_five_valid_race_rounds_not_met'
      when coalesce(v_attribute_keys,0)<>24 then 'authoritative_24_attribute_source_unavailable'
      else 'component_normalization_configuration_pending'
    end
  );
end;
$function$;

revoke all on function public.caleris_get_driver_rating_status() from public,anon;
grant execute on function public.caleris_get_driver_rating_status() to authenticated;

commit;
