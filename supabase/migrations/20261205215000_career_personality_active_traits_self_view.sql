-- Return only the Driver's own published archetype and five active trait labels.
begin;

CREATE OR REPLACE FUNCTION public.caleris_get_personality_status()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_user uuid:=(select auth.uid());
  v_member_id uuid;
  v_role text;
  v_evaluation jsonb;
  v_profile_exists boolean:=false;
  v_active_traits text[];
  v_archetype text;
begin
  if v_user is null then raise exception 'Authentication required.'; end if;

  select m.id,m.role into v_member_id,v_role
  from public.profiles p
  join public.members m on m.id=p.member_id
  where p.user_id=v_user;

  if v_member_id is null or v_role<>'Driver' then
    raise exception 'Personality status is available to Driver accounts only.';
  end if;

  perform private.caleris_refresh_driver_personality_v1(v_member_id,'driver_status_view');
  v_evaluation:=private.caleris_evaluate_driver_personality_v1(v_member_id);

  select p.active_traits,p.archetype into v_active_traits,v_archetype
  from public.caleris_driver_personality_profiles p
  where p.member_id=v_member_id and p.evaluation_version='personality-v1.0.0';
  v_profile_exists:=found;

  return jsonb_build_object(
    'eligible',coalesce((v_evaluation->>'eligible')::boolean,false),
    'verified_race_rounds',coalesce((v_evaluation->>'verified_race_rounds')::integer,0),
    'verified_career_activities',coalesce((v_evaluation->>'verified_career_activities')::integer,0),
    'minimum_race_rounds',5,
    'minimum_verified_activities',10,
    'trait_coverage',coalesce((v_evaluation->>'trait_coverage')::integer,0),
    'required_trait_coverage',5,
    'evidence_count',coalesce((v_evaluation->>'evidence_count')::integer,0),
    'source_group_count',coalesce((v_evaluation->>'source_group_count')::integer,0),
    'available',v_profile_exists,
    'archetype',case when v_profile_exists then v_archetype else null end,
    'active_traits',case when v_profile_exists then to_jsonb(v_active_traits) else '[]'::jsonb end,
    'unavailable_reason',case when v_profile_exists then null
      else coalesce(v_evaluation->>'unavailable_reason','profile_not_ready') end,
    'formula_version','personality-v1.0.0'
  );
end;
$function$
;

commit;
