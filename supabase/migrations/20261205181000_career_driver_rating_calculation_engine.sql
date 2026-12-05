-- CALERIS Driver Rating: source-normalized five-component rating with division benchmark.
begin;

create or replace function private.caleris_driver_rating_absolute(p_member_id uuid)
returns jsonb language plpgsql security definer set search_path=''
as $function$
declare
  v_division_key text; v_rounds integer:=0; v_lifetime integer:=0;
  v_attributes numeric; v_performance numeric; v_consistency numeric; v_experience numeric; v_championship numeric;
  v_absolute numeric;
begin
  select t.division_key into v_division_key
  from public.members m left join public.teams t on t.id=m.team_id
  where m.id=p_member_id and m.role='Driver';
  if v_division_key is null then return jsonb_build_object('ready',false,'reason','driver_division_unavailable'); end if;

  with recent as (
    select r.id,r.session_type,r.race_starts_at
    from public.caleris_race_result_entries e
    join public.caleris_race_results rr on rr.round_id=e.round_id and rr.published_at is not null
    join public.license_rounds r on r.id=e.round_id and r.race_lifecycle_status='completed'
    join public.license_season_divisions d on d.id=r.season_division_id and d.division_key=v_division_key
    where e.member_id=p_member_id
    group by r.id,r.session_type,r.race_starts_at
    order by r.race_starts_at desc nulls last limit 12
  )
  select count(*)::integer into v_rounds from recent;
  if v_rounds<5 then return jsonb_build_object('ready',false,'reason','minimum_five_valid_race_rounds_not_met','sample_count',v_rounds); end if;

  select avg(case when x.key='mistake_rate' then 100-(x.value#>>'{}')::numeric else (x.value#>>'{}')::numeric end)
  into v_attributes
  from public.caleris_driver_attributes a
  cross join lateral jsonb_each(a.attributes) x(key,value)
  where a.member_id=p_member_id
    and x.key in ('race_pace','qualifying_pace','experience','aggression','defensive_strength','overtake_skill','mistake_rate','tyre_management')
    and jsonb_typeof(x.value)='number'
    and (x.value#>>'{}')::numeric between 0 and 100
  having count(*)=8;

  with recent as (
    select r.id,r.session_type,r.race_starts_at
    from public.caleris_race_result_entries e
    join public.caleris_race_results rr on rr.round_id=e.round_id and rr.published_at is not null
    join public.license_rounds r on r.id=e.round_id and r.race_lifecycle_status='completed'
    join public.license_season_divisions d on d.id=r.season_division_id and d.division_key=v_division_key
    where e.member_id=p_member_id
    group by r.id,r.session_type,r.race_starts_at
    order by r.race_starts_at desc nulls last limit 12
  )
  select avg(least(100,100*coalesce(rs.points_total,0)/greatest(1,coalesce(maximum.max_points,1))))::numeric
  into v_performance
  from recent r
  left join public.license_round_standings rs on rs.round_id=r.id and rs.member_id=p_member_id
  left join lateral (
    select max(points+pole_bonus) max_points
    from public.caleris_race_points_rules p
    where p.is_active and p.session_type=coalesce(nullif(lower(r.session_type),''),'race')
  ) maximum on true;

  with recent as (
    select r.id,r.race_starts_at
    from public.caleris_race_result_entries e
    join public.caleris_race_results rr on rr.round_id=e.round_id and rr.published_at is not null
    join public.license_rounds r on r.id=e.round_id and r.race_lifecycle_status='completed'
    join public.license_season_divisions d on d.id=r.season_division_id and d.division_key=v_division_key
    where e.member_id=p_member_id
    group by r.id,r.race_starts_at
    order by r.race_starts_at desc nulls last limit 12
  )
  select 100.0*count(*) filter(where e.finish_status='finished')/greatest(1,count(*))::numeric
  into v_consistency
  from recent r join public.caleris_race_result_entries e on e.round_id=r.id and e.member_id=p_member_id;

  select count(distinct e.round_id)::integer into v_lifetime
  from public.caleris_race_result_entries e
  join public.caleris_race_results rr on rr.round_id=e.round_id and rr.published_at is not null
  join public.license_rounds r on r.id=e.round_id and r.race_lifecycle_status='completed'
  where e.member_id=p_member_id;
  v_experience:=least(100,100.0*v_lifetime/25.0);

  with recent as (
    select r.id,r.race_starts_at
    from public.caleris_race_result_entries e
    join public.caleris_race_results rr on rr.round_id=e.round_id and rr.published_at is not null
    join public.license_rounds r on r.id=e.round_id and r.race_lifecycle_status='completed'
    join public.license_season_divisions d on d.id=r.season_division_id and d.division_key=v_division_key
    where e.member_id=p_member_id
    group by r.id,r.race_starts_at
    order by r.race_starts_at desc nulls last limit 12
  ), finishes as (
    select e.round_id,e.finishing_position,
      (select count(*) from public.caleris_race_result_entries all_entries where all_entries.round_id=e.round_id and all_entries.finishing_position is not null) as field_size
    from recent r join public.caleris_race_result_entries e on e.round_id=r.id and e.member_id=p_member_id
    where e.finishing_position is not null
  )
  select avg(case when field_size<=1 then 50 else 100.0*(field_size-finishing_position)/(field_size-1) end)::numeric
  into v_championship from finishes;

  if v_attributes is null or v_performance is null or v_consistency is null
     or v_experience is null or v_championship is null then
    return jsonb_build_object('ready',false,'reason','rating_component_source_incomplete','sample_count',v_rounds);
  end if;

  v_absolute:=round(0.30*v_attributes+0.30*v_performance+0.15*v_consistency+0.15*v_experience+0.10*v_championship,3);
  return jsonb_build_object('ready',true,'sample_count',v_rounds,'division_key',v_division_key,'absolute_score',v_absolute);
end;
$function$;
revoke all on function private.caleris_driver_rating_absolute(uuid) from public,anon,authenticated;

create or replace function private.caleris_refresh_driver_rating(p_member_id uuid)
returns boolean language plpgsql security definer set search_path=''
as $function$
declare
  v_data jsonb; v_division text; v_benchmark numeric:=50; v_count integer:=0;
  v_rating numeric; v_previous numeric; v_samples integer;
begin
  v_data:=private.caleris_driver_rating_absolute(p_member_id);
  if coalesce((v_data->>'ready')::boolean,false) is not true then return false; end if;
  v_division:=v_data->>'division_key'; v_samples:=(v_data->>'sample_count')::integer;
  with eligible as (
    select m.id,(private.caleris_driver_rating_absolute(m.id)->>'absolute_score')::numeric absolute_score
    from public.members m join public.teams t on t.id=m.team_id
    where m.role='Driver' and t.division_key=v_division
  ), ranked as (
    select id,percent_rank() over(order by absolute_score)*100 benchmark_score,count(*) over() eligible_count
    from eligible where absolute_score is not null
  )
  select coalesce(max(benchmark_score) filter(where id=p_member_id),50),coalesce(max(eligible_count),0)
  into v_benchmark,v_count from ranked;
  if v_count<=1 then v_benchmark:=50; end if;
  v_rating:=round(0.70*(v_data->>'absolute_score')::numeric+0.30*v_benchmark,3);
  select overall_rating into v_previous from public.caleris_driver_ratings where member_id=p_member_id for update;

  insert into public.caleris_driver_ratings(member_id,overall_rating,division_key,sample_count,calculated_at,algorithm_version,public_explanation)
  values(p_member_id,v_rating,v_division,v_samples,now(),'driver-rating-v1',
    jsonb_build_object('window_rounds',12,'minimum_valid_rounds',5,'division_benchmark_applied',true))
  on conflict(member_id) do update set overall_rating=excluded.overall_rating,division_key=excluded.division_key,
    sample_count=excluded.sample_count,calculated_at=excluded.calculated_at,algorithm_version=excluded.algorithm_version,
    public_explanation=excluded.public_explanation;

  if v_previous is distinct from v_rating then
    insert into public.caleris_driver_rating_history(member_id,previous_rating,new_rating,division_key,sample_count,source_type,algorithm_version)
    values(p_member_id,v_previous,v_rating,v_division,v_samples,'official_result','driver-rating-v1');
    insert into public.caleris_career_management_audit(actor_user_id,actor_member_id,entity_type,entity_id,action,before_state,after_state)
    values(null,p_member_id,'driver_rating',p_member_id,'driver_rating_recalculated',
      case when v_previous is null then null else jsonb_build_object('overall_rating',v_previous) end,
      jsonb_build_object('overall_rating',v_rating,'sample_count',v_samples,'algorithm_version','driver-rating-v1'));
  end if;
  return true;
end;
$function$;
revoke all on function private.caleris_refresh_driver_rating(uuid) from public,anon,authenticated;

create or replace function private.caleris_refresh_driver_ratings_for_round()
returns trigger language plpgsql security definer set search_path=''
as $function$
declare v_round uuid; v_member uuid;
begin
  if tg_op='DELETE' then v_round:=old.round_id; else v_round:=new.round_id; end if;
  if not exists(select 1 from public.caleris_race_results rr join public.license_rounds r on r.id=rr.round_id
    where rr.round_id=v_round and rr.published_at is not null and r.race_lifecycle_status='completed') then
    if tg_op='DELETE' then return old; else return new; end if;
  end if;
  for v_member in select distinct e.member_id from public.caleris_race_result_entries e where e.round_id=v_round and e.member_id is not null loop
    perform private.caleris_refresh_driver_rating(v_member);
  end loop;
  if tg_op='DELETE' then return old; else return new; end if;
end;
$function$;
revoke all on function private.caleris_refresh_driver_ratings_for_round() from public,anon,authenticated;
drop trigger if exists caleris_refresh_driver_ratings_after_publish on public.caleris_race_results;
create trigger caleris_refresh_driver_ratings_after_publish
after insert or update of published_at on public.caleris_race_results
for each row execute function private.caleris_refresh_driver_ratings_for_round();

create or replace function public.caleris_get_driver_rating_status()
returns jsonb language plpgsql security definer set search_path=''
as $function$
declare
  v_user uuid:=(select auth.uid()); v_member uuid; v_role text; v_rounds integer:=0;
  v_keys integer:=0; v_ready boolean:=false; v_rating public.caleris_driver_ratings%rowtype;
begin
  if v_user is null then raise exception 'Authentication required.'; end if;
  select m.id,m.role into v_member,v_role from public.profiles p join public.members m on m.id=p.member_id where p.user_id=v_user;
  if v_member is null or v_role<>'Driver' then raise exception 'Driver Rating status is available to Driver accounts only.'; end if;
  select count(distinct e.round_id)::integer into v_rounds
  from public.caleris_race_result_entries e
  join public.caleris_race_results rr on rr.round_id=e.round_id and rr.published_at is not null
  join public.license_rounds r on r.id=e.round_id and r.race_lifecycle_status='completed'
  where e.member_id=v_member;
  select coalesce(max((select count(*) from jsonb_object_keys(a.attributes))),0),
    coalesce(bool_and((select count(*) from jsonb_object_keys(a.attributes))=8
      and a.attributes ?& array['race_pace','qualifying_pace','experience','aggression','defensive_strength','overtake_skill','mistake_rate','tyre_management']
      and (select count(*) from jsonb_each(a.attributes) kv where jsonb_typeof(kv.value)='number' and (kv.value#>>'{}')::numeric between 0 and 100)=8),false)
  into v_keys,v_ready from public.caleris_driver_attributes a where a.member_id=v_member;
  select * into v_rating from public.caleris_driver_ratings where member_id=v_member;
  return jsonb_build_object('eligible',v_rounds>=5,'verified_race_rounds',v_rounds,'minimum_race_rounds',5,
    'driver_attribute_key_count',v_keys,'expected_driver_attribute_key_count',8,'driver_attribute_source_available',v_ready,
    'rating_formula_ready',true,'available',v_rating.member_id is not null and v_rounds>=5,
    'overall_rating',v_rating.overall_rating,'sample_count',v_rating.sample_count,'calculated_at',v_rating.calculated_at,
    'unavailable_reason',case when v_rounds<5 then 'minimum_five_valid_race_rounds_not_met'
      when not v_ready then 'driver_attribute_source_incomplete'
      when v_rating.member_id is null then 'rating_recalculation_pending_official_result' else null end);
end;
$function$;
revoke all on function public.caleris_get_driver_rating_status() from public,anon;
grant execute on function public.caleris_get_driver_rating_status() to authenticated;

do $block$
declare v_member uuid;
begin
  for v_member in
    select e.member_id from public.caleris_race_result_entries e
    join public.caleris_race_results rr on rr.round_id=e.round_id and rr.published_at is not null
    join public.license_rounds r on r.id=e.round_id and r.race_lifecycle_status='completed'
    group by e.member_id having count(distinct e.round_id)>=5
  loop perform private.caleris_refresh_driver_rating(v_member); end loop;
end;
$block$;

commit;
