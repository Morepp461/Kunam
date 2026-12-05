-- CALERIS Career: source-backed Driver Rating v2.
-- Formula is derived from the approved 30/30/15/15/10 component weights,
-- official 12-round window, 5-round minimum, and 70/30 division normalization.
-- No Race Engine base attribute is modified and no private component breakdown is exposed.
begin;

create or replace function private.caleris_driver_rating_absolute(p_member_id uuid)
returns jsonb
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_created_at timestamptz;
  v_division_key text;
  v_rounds integer:=0;
  v_points_count integer:=0;
  v_finish_count integer:=0;
  v_points numeric:=0;
  v_attributes numeric;
  v_attribute_keys integer:=0;
  v_career_starts integer:=0;
  v_possible_rounds integer:=0;
  v_experience numeric:=0;
  v_championship numeric:=0;
  v_performance numeric:=0;
  v_consistency numeric:=0;
  v_absolute numeric:=0;
begin
  if p_member_id is null then
    return jsonb_build_object('available',false,'reason','member_required');
  end if;

  select m.created_at,t.division_key
  into v_created_at,v_division_key
  from public.members m
  left join public.teams t on t.id=m.team_id
  where m.id=p_member_id and m.role='Driver';

  if not found then
    return jsonb_build_object('available',false,'reason','driver_not_found');
  end if;

  if v_division_key is null then
    select d.division_key into v_division_key
    from public.caleris_race_result_entries e
    join public.license_rounds r on r.id=e.round_id
    join public.license_season_divisions d on d.id=r.season_division_id
    join public.caleris_race_results rr on rr.round_id=e.round_id and rr.published_at is not null
    where e.member_id=p_member_id and r.race_lifecycle_status='completed'
    order by r.race_starts_at desc,r.round_number desc
    limit 1;
  end if;

  if v_division_key is null then
    return jsonb_build_object('available',false,'reason','division_unavailable');
  end if;

  with eligible_rounds as (
    select e.round_id,r.race_starts_at,r.round_number,e.finish_status,rs.points_total
    from public.caleris_race_result_entries e
    join public.caleris_race_results rr
      on rr.round_id=e.round_id and rr.published_at is not null
    join public.license_rounds r
      on r.id=e.round_id and r.race_lifecycle_status='completed'
    join public.license_season_divisions d
      on d.id=r.season_division_id and d.division_key=v_division_key
    left join public.license_round_standings rs
      on rs.round_id=e.round_id and rs.member_id=e.member_id
    where e.member_id=p_member_id
  ),
  recent as (
    select * from eligible_rounds
    order by race_starts_at desc,round_number desc,round_id desc
    limit 12
  )
  select count(*)::integer,
         count(points_total)::integer,
         count(*) filter(where lower(coalesce(finish_status,''))='finished')::integer,
         coalesce(avg(points_total),0)::numeric
  into v_rounds,v_points_count,v_finish_count,v_points
  from recent;

  if v_rounds<5 then
    return jsonb_build_object(
      'available',false,'reason','minimum_five_valid_race_rounds_not_met',
      'sample_count',v_rounds,'minimum_sample_count',5
    );
  end if;

  if v_points_count<>v_rounds then
    return jsonb_build_object(
      'available',false,'reason','official_round_points_incomplete',
      'sample_count',v_rounds,'points_sample_count',v_points_count
    );
  end if;

  select count(*)::integer,
         avg((kv.value#>>'{}')::numeric)
  into v_attribute_keys,v_attributes
  from public.caleris_driver_attributes a
  cross join lateral jsonb_each(a.attributes) kv(key,value)
  where a.member_id=p_member_id
    and kv.key=any(array[
      'race_pace','qualifying_pace','experience','aggression',
      'defensive_strength','overtake_skill','mistake_rate','tyre_management'
    ]::text[])
    and jsonb_typeof(kv.value)='number'
    and (kv.value#>>'{}')::numeric between 0 and 100;

  if v_attribute_keys<>8 or v_attributes is null then
    return jsonb_build_object(
      'available',false,'reason','driver_attribute_source_incomplete',
      'driver_attribute_key_count',v_attribute_keys,'expected_driver_attribute_key_count',8
    );
  end if;

  v_performance:=greatest(0,least(100,(v_points/25.0)*100.0));
  v_consistency:=greatest(0,least(100,100.0*v_finish_count/nullif(v_rounds,0)));

  select count(distinct e.round_id)::integer
  into v_career_starts
  from public.caleris_race_result_entries e
  join public.caleris_race_results rr
    on rr.round_id=e.round_id and rr.published_at is not null
  join public.license_rounds r
    on r.id=e.round_id and r.race_lifecycle_status='completed'
  where e.member_id=p_member_id;

  select count(*)::integer
  into v_possible_rounds
  from public.license_rounds r
  join public.license_season_divisions d on d.id=r.season_division_id
  where d.division_key=v_division_key
    and r.race_lifecycle_status='completed'
    and r.race_starts_at>=coalesce(v_created_at,'-infinity'::timestamptz);

  v_possible_rounds:=greatest(v_possible_rounds,v_career_starts);
  if v_possible_rounds>0 then
    v_experience:=greatest(0,least(100,
      100.0*ln(1.0+v_career_starts::numeric)/nullif(ln(1.0+v_possible_rounds::numeric),0)
    ));
  end if;

  with final_fields as (
    select fs.season_division_id,count(*)::integer field_size
    from public.license_final_standings fs
    join public.license_season_divisions d on d.id=fs.season_division_id
    where d.finalized_at is not null
    group by fs.season_division_id
  )
  select coalesce(avg(
    greatest(0,least(100,
      100.0*(ff.field_size-fs.final_position)::numeric/nullif(ff.field_size-1,0)
    ))
  ),0)
  into v_championship
  from public.license_final_standings fs
  join final_fields ff on ff.season_division_id=fs.season_division_id
  where fs.member_id=p_member_id
    and ff.field_size>1
    and fs.final_position between 1 and ff.field_size;

  v_absolute:=(
    v_attributes*0.30+
    v_performance*0.30+
    v_consistency*0.15+
    v_experience*0.15+
    v_championship*0.10
  );

  return jsonb_build_object(
    'available',true,
    'absolute_score',round(v_absolute,6),
    'sample_count',v_rounds,
    'division_key',v_division_key,
    'source_version','driver-rating-source-normalization-v2'
  );
end;
$function$;

create or replace function private.caleris_refresh_driver_rating(
  p_member_id uuid,
  p_source_ref uuid default null,
  p_source_type text default 'official_race_result'
)
returns jsonb
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_member public.members%rowtype;
  v_division_key text;
  v_absolute_data jsonb;
  v_absolute numeric;
  v_benchmark numeric;
  v_rating numeric;
  v_sample integer;
  v_peer_count integer:=0;
  v_less_count integer:=0;
  v_equal_count integer:=0;
  v_previous numeric;
begin
  select m.* into v_member from public.members m
  where m.id=p_member_id and m.role='Driver';
  if not found then return jsonb_build_object('available',false,'reason','driver_not_found'); end if;

  select t.division_key into v_division_key
  from public.teams t where t.id=v_member.team_id;
  if v_division_key is null then
    select d.division_key into v_division_key
    from public.caleris_race_result_entries e
    join public.license_rounds r on r.id=e.round_id
    join public.license_season_divisions d on d.id=r.season_division_id
    join public.caleris_race_results rr on rr.round_id=e.round_id and rr.published_at is not null
    where e.member_id=p_member_id
    order by r.race_starts_at desc,r.round_number desc limit 1;
  end if;
  if v_division_key is null then return jsonb_build_object('available',false,'reason','division_unavailable'); end if;

  v_absolute_data:=private.caleris_driver_rating_absolute(p_member_id);
  if coalesce((v_absolute_data->>'available')::boolean,false) is not true then
    return v_absolute_data;
  end if;
  v_absolute:=(v_absolute_data->>'absolute_score')::numeric;
  v_sample:=(v_absolute_data->>'sample_count')::integer;

  with cohort as (
    select m.id,
      private.caleris_driver_rating_absolute(m.id) as rating
    from public.members m
    join public.teams t on t.id=m.team_id
    where m.role='Driver' and t.division_key=v_division_key
  ),
  eligible as (
    select id,(rating->>'absolute_score')::numeric absolute_score
    from cohort
    where coalesce((rating->>'available')::boolean,false)
  )
  select count(*)::integer,
         count(*) filter(where absolute_score<v_absolute)::integer,
         count(*) filter(where absolute_score=v_absolute)::integer
  into v_peer_count,v_less_count,v_equal_count
  from eligible;

  if v_peer_count<2 then
    return jsonb_build_object('available',false,'reason','same_division_benchmark_unavailable',
      'absolute_score',round(v_absolute,4),'eligible_division_drivers',v_peer_count);
  end if;

  v_benchmark:=100.0*(
    v_less_count+(greatest(v_equal_count,1)-1)/2.0
  )/greatest(v_peer_count-1,1);
  v_rating:=greatest(0,least(100,(v_absolute*0.70)+(v_benchmark*0.30)));

  select r.overall_rating into v_previous
  from public.caleris_driver_ratings r where r.member_id=p_member_id;

  insert into public.caleris_driver_ratings(
    member_id,overall_rating,division_key,sample_count,calculated_at,algorithm_version,public_explanation
  ) values (
    p_member_id,round(v_rating,2),v_division_key,v_sample,now(),
    'driver-rating-source-normalization-v2',
    jsonb_build_object(
      'scale','0-100',
      'rolling_window_rounds',12,
      'minimum_valid_rounds',5,
      'division_adjustment','70% absolute score + 30% same-division percentile',
      'evaluation_source','official race results and standings',
      'algorithm_version','driver-rating-source-normalization-v2'
    )
  )
  on conflict(member_id) do update set
    overall_rating=excluded.overall_rating,
    division_key=excluded.division_key,
    sample_count=excluded.sample_count,
    calculated_at=excluded.calculated_at,
    algorithm_version=excluded.algorithm_version,
    public_explanation=excluded.public_explanation;

  if p_source_ref is not null and not exists(
    select 1 from public.caleris_driver_rating_history h
    where h.member_id=p_member_id
      and h.source_ref=p_source_ref
      and h.source_type=p_source_type
      and h.algorithm_version='driver-rating-source-normalization-v2'
  ) then
    insert into public.caleris_driver_rating_history(
      member_id,previous_rating,new_rating,division_key,sample_count,
      source_type,source_ref,algorithm_version
    ) values (
      p_member_id,v_previous,round(v_rating,2),v_division_key,v_sample,
      p_source_type,p_source_ref,'driver-rating-source-normalization-v2'
    );
  elsif p_source_ref is null then
    insert into public.caleris_driver_rating_history(
      member_id,previous_rating,new_rating,division_key,sample_count,
      source_type,source_ref,algorithm_version
    ) values (
      p_member_id,v_previous,round(v_rating,2),v_division_key,v_sample,
      coalesce(p_source_type,'recalculation'),null,'driver-rating-source-normalization-v2'
    );
  end if;

  return jsonb_build_object(
    'available',true,'overall_rating',round(v_rating,2),
    'sample_count',v_sample,'division_key',v_division_key,
    'algorithm_version','driver-rating-source-normalization-v2'
  );
end;
$function$;

create or replace function private.caleris_driver_rating_result_entry_trigger()
returns trigger
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_member_id uuid;
  v_round_id uuid;
begin
  if tg_op='DELETE' then
    v_member_id:=old.member_id;
    v_round_id:=old.round_id;
  else
    v_member_id:=new.member_id;
    v_round_id:=new.round_id;
  end if;

  if exists(
    select 1 from public.caleris_race_results rr
    join public.license_rounds r on r.id=rr.round_id
    where rr.round_id=v_round_id and rr.published_at is not null
      and r.race_lifecycle_status='completed'
  ) then
    perform private.caleris_refresh_driver_rating(v_member_id,v_round_id,'official_race_result');
  end if;

  if tg_op='UPDATE' and old.member_id is distinct from new.member_id then
    perform private.caleris_refresh_driver_rating(old.member_id,v_round_id,'official_result_correction');
  end if;
  if tg_op='DELETE' then return old; else return new; end if;
end;
$function$;

create or replace function private.caleris_driver_rating_published_result_trigger()
returns trigger
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_member_id uuid;
begin
  if new.published_at is null then return new; end if;
  if tg_op='UPDATE' and old.published_at is not null
     and old.published_at is not distinct from new.published_at then
    return new;
  end if;
  for v_member_id in
    select distinct e.member_id
    from public.caleris_race_result_entries e
    where e.round_id=new.round_id and e.member_id is not null
  loop
    perform private.caleris_refresh_driver_rating(v_member_id,new.round_id,'official_race_result');
  end loop;
  return new;
end;
$function$;

create or replace function private.caleris_driver_rating_standing_trigger()
returns trigger
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_member_id uuid;
  v_round_id uuid;
begin
  if tg_op='DELETE' then
    v_member_id:=old.member_id;
    v_round_id:=old.round_id;
  else
    v_member_id:=new.member_id;
    v_round_id:=new.round_id;
  end if;
  if exists(
    select 1 from public.caleris_race_results rr
    join public.license_rounds r on r.id=rr.round_id
    where rr.round_id=v_round_id and rr.published_at is not null
      and r.race_lifecycle_status='completed'
  ) then
    perform private.caleris_refresh_driver_rating(v_member_id,v_round_id,'official_standing_update');
  end if;
  return coalesce(new,old);
end;
$function$;

create or replace function private.caleris_driver_rating_final_standing_trigger()
returns trigger
language plpgsql
security definer
set search_path=''
as $function$
declare v_member_id uuid;
begin
  v_member_id:=case when tg_op='DELETE' then old.member_id else new.member_id end;
  perform private.caleris_refresh_driver_rating(v_member_id,null,'championship_standing_update');
  return coalesce(new,old);
end;
$function$;

create or replace function private.caleris_driver_rating_attribute_trigger()
returns trigger
language plpgsql
security definer
set search_path=''
as $function$
declare v_member_id uuid;
begin
  v_member_id:=case when tg_op='DELETE' then old.member_id else new.member_id end;
  perform private.caleris_refresh_driver_rating(v_member_id,null,'driver_attribute_update');
  return coalesce(new,old);
end;
$function$;

drop trigger if exists caleris_driver_rating_result_entry on public.caleris_race_result_entries;
create trigger caleris_driver_rating_result_entry
after insert or update or delete on public.caleris_race_result_entries
for each row execute function private.caleris_driver_rating_result_entry_trigger();

drop trigger if exists caleris_driver_rating_published_result on public.caleris_race_results;
create trigger caleris_driver_rating_published_result
after insert or update of published_at on public.caleris_race_results
for each row execute function private.caleris_driver_rating_published_result_trigger();

drop trigger if exists caleris_driver_rating_standing on public.license_round_standings;
create trigger caleris_driver_rating_standing
after insert or update of points_total or delete on public.license_round_standings
for each row execute function private.caleris_driver_rating_standing_trigger();

drop trigger if exists caleris_driver_rating_final_standing on public.license_final_standings;
create trigger caleris_driver_rating_final_standing
after insert or update or delete on public.license_final_standings
for each row execute function private.caleris_driver_rating_final_standing_trigger();

drop trigger if exists caleris_driver_rating_attributes on public.caleris_driver_attributes;
create trigger caleris_driver_rating_attributes
after insert or update or delete on public.caleris_driver_attributes
for each row execute function private.caleris_driver_rating_attribute_trigger();

create or replace function public.caleris_get_driver_rating_status()
returns jsonb
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_user uuid:=(select auth.uid());
  v_member uuid;
  v_role text;
  v_division text;
  v_rounds integer:=0;
  v_attribute_keys integer:=0;
  v_attributes_ready boolean:=false;
  v_peers integer:=0;
  v_rating numeric;
  v_available boolean:=false;
  v_reason text;
begin
  if v_user is null then raise exception 'Authentication required.'; end if;
  select m.id,m.role,t.division_key into v_member,v_role,v_division
  from public.profiles p
  join public.members m on m.id=p.member_id
  left join public.teams t on t.id=m.team_id
  where p.user_id=v_user;
  if v_member is null or v_role<>'Driver' then
    raise exception 'Driver Rating status is available to Driver accounts only.';
  end if;

  if v_division is null then
    select d.division_key into v_division
    from public.caleris_race_result_entries e
    join public.license_rounds r on r.id=e.round_id
    join public.license_season_divisions d on d.id=r.season_division_id
    join public.caleris_race_results rr on rr.round_id=e.round_id and rr.published_at is not null
    where e.member_id=v_member
    order by r.race_starts_at desc,r.round_number desc limit 1;
  end if;

  select count(distinct e.round_id)::integer into v_rounds
  from public.caleris_race_result_entries e
  join public.caleris_race_results rr on rr.round_id=e.round_id and rr.published_at is not null
  join public.license_rounds r on r.id=e.round_id and r.race_lifecycle_status='completed'
  join public.license_season_divisions d on d.id=r.season_division_id
  where e.member_id=v_member and (v_division is null or d.division_key=v_division);

  select count(*)::integer,
         coalesce(bool_and(jsonb_typeof(kv.value)='number'
           and (kv.value#>>'{}')::numeric between 0 and 100),false)
  into v_attribute_keys,v_attributes_ready
  from public.caleris_driver_attributes a
  cross join lateral jsonb_each(a.attributes) kv(key,value)
  where a.member_id=v_member
    and kv.key=any(array[
      'race_pace','qualifying_pace','experience','aggression',
      'defensive_strength','overtake_skill','mistake_rate','tyre_management'
    ]::text[]);

  v_attributes_ready:=v_attribute_keys=8 and v_attributes_ready;

  select count(distinct m.id)::integer into v_peers
  from public.members m
  join public.teams t on t.id=m.team_id
  where m.role='Driver' and t.division_key=v_division
    and private.caleris_driver_rating_absolute(m.id)->>'available'='true';

  select r.overall_rating into v_rating
  from public.caleris_driver_ratings r
  where r.member_id=v_member
    and r.algorithm_version='driver-rating-source-normalization-v2';
  v_available:=v_rating is not null;

  v_reason:=case
    when v_rounds<5 then 'minimum_five_valid_race_rounds_not_met'
    when not v_attributes_ready then 'driver_attribute_source_incomplete'
    when v_peers<2 then 'same_division_benchmark_unavailable'
    when not v_available then 'rating_calculation_pending'
    else null
  end;

  return jsonb_build_object(
    'eligible',v_rounds>=5,
    'verified_race_rounds',v_rounds,
    'minimum_race_rounds',5,
    'rolling_window_rounds',12,
    'driver_attribute_key_count',v_attribute_keys,
    'expected_driver_attribute_key_count',8,
    'driver_attribute_source_available',v_attributes_ready,
    'eligible_division_drivers',v_peers,
    'rating_formula_ready',v_rounds>=5 and v_attributes_ready and v_peers>=2,
    'available',v_available,
    'overall_rating',v_rating,
    'unavailable_reason',v_reason
  );
end;
$function$;

revoke all on function private.caleris_driver_rating_absolute(uuid) from public,anon,authenticated;
revoke all on function private.caleris_refresh_driver_rating(uuid,uuid,text) from public,anon,authenticated;
revoke all on function private.caleris_driver_rating_result_entry_trigger() from public,anon,authenticated;
revoke all on function private.caleris_driver_rating_published_result_trigger() from public,anon,authenticated;
revoke all on function private.caleris_driver_rating_standing_trigger() from public,anon,authenticated;
revoke all on function private.caleris_driver_rating_final_standing_trigger() from public,anon,authenticated;
revoke all on function private.caleris_driver_rating_attribute_trigger() from public,anon,authenticated;
revoke all on function public.caleris_get_driver_rating_status() from public,anon;
grant execute on function public.caleris_get_driver_rating_status() to authenticated;

commit;
