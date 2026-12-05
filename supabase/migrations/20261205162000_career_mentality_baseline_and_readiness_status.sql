-- CALERIS Career Management: approved Mentality baseline/modifier and honest readiness status for unfinished formulas.
begin;

create or replace function private.caleris_initialize_driver_mentality()
returns trigger
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_scores jsonb:=jsonb_build_object(
    'confidence',50,
    'motivation',50,
    'pressure_management',50,
    'morale',50,
    'focus',50,
    'frustration',50,
    'team_satisfaction',50,
    'career_satisfaction',50
  );
  v_inserted uuid;
begin
  if new.role<>'Driver' then return new; end if;
  insert into public.caleris_driver_mentality_states(
    member_id,category_scores,overall_score,evaluated_at,evaluation_version
  )
  values(new.id,v_scores,50,now(),'mentality-baseline-v1')
  on conflict(member_id) do nothing
  returning member_id into v_inserted;

  if v_inserted is not null then
    insert into public.caleris_driver_mentality_history(
      member_id,previous_overall,new_overall,category_snapshot,source_type,source_ref,reason,evaluation_version
    ) values(
      new.id,null,50,v_scores,'initialization',null,
      'Initial Mentality baseline: all eight categories start at 50.',
      'mentality-baseline-v1'
    );
  end if;
  return new;
end;
$function$;

revoke all on function private.caleris_initialize_driver_mentality() from public,anon,authenticated;

drop trigger if exists trg_caleris_driver_mentality_baseline_seed on public.members;
create trigger trg_caleris_driver_mentality_baseline_seed
after insert or update of role on public.members
for each row execute function private.caleris_initialize_driver_mentality();

with baseline as (
  select jsonb_build_object(
    'confidence',50,'motivation',50,'pressure_management',50,'morale',50,
    'focus',50,'frustration',50,'team_satisfaction',50,'career_satisfaction',50
  ) as scores
), inserted as (
  insert into public.caleris_driver_mentality_states(
    member_id,category_scores,overall_score,evaluated_at,evaluation_version
  )
  select m.id,b.scores,50,now(),'mentality-baseline-v1'
  from public.members m cross join baseline b
  where m.role='Driver'
  on conflict(member_id) do nothing
  returning member_id,category_scores,overall_score
)
insert into public.caleris_driver_mentality_history(
  member_id,previous_overall,new_overall,category_snapshot,source_type,source_ref,reason,evaluation_version
)
select i.member_id,null,i.overall_score,i.category_scores,'initialization',null,
  'Initial Mentality baseline: all eight categories start at 50.','mentality-baseline-v1'
from inserted i;

create or replace function private.caleris_driver_mentality_modifier(p_member_id uuid)
returns numeric
language sql
stable
security definer
set search_path=''
as $function$
  select case when s.overall_score is null then null
    else round((least(100,greatest(0,s.overall_score))-50)*0.06,2)
  end
  from public.caleris_driver_mentality_states s
  where s.member_id=p_member_id
$function$;
revoke all on function private.caleris_driver_mentality_modifier(uuid) from public,anon,authenticated;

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
    'unavailable_reason',case when not v_eligible then 'minimum_data_not_met' else 'trait_and_archetype_scoring_configuration_pending' end
  );
end;
$function$;
revoke all on function public.caleris_get_personality_status() from public,anon;
grant execute on function public.caleris_get_personality_status() to authenticated;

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
  v_has_attribute_row boolean:=false;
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

  select jsonb_object_length(a.attributes),true
  into v_attribute_keys,v_has_attribute_row
  from public.caleris_driver_attributes a where a.member_id=v_member_id;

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
