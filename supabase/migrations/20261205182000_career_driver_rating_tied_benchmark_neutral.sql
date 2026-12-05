-- Neutral division benchmark when eligible peers are tied at the same absolute rating.
begin;
create or replace function private.caleris_refresh_driver_rating(p_member_id uuid)
returns boolean language plpgsql security definer set search_path=''
as $function$
declare
  v_data jsonb; v_division text; v_benchmark numeric:=50; v_count integer:=0;
  v_min numeric; v_max numeric; v_rating numeric; v_previous numeric; v_samples integer;
begin
  v_data:=private.caleris_driver_rating_absolute(p_member_id);
  if coalesce((v_data->>'ready')::boolean,false) is not true then return false; end if;
  v_division:=v_data->>'division_key'; v_samples:=(v_data->>'sample_count')::integer;
  with eligible as (
    select m.id,(private.caleris_driver_rating_absolute(m.id)->>'absolute_score')::numeric absolute_score
    from public.members m join public.teams t on t.id=m.team_id
    where m.role='Driver' and t.division_key=v_division
  )
  select min(absolute_score),max(absolute_score),count(*)::integer
  into v_min,v_max,v_count from eligible where absolute_score is not null;
  if v_count<=1 or v_min is null or v_max is null or v_min=v_max then
    v_benchmark:=50;
  else
    with eligible as (
      select m.id,(private.caleris_driver_rating_absolute(m.id)->>'absolute_score')::numeric absolute_score
      from public.members m join public.teams t on t.id=m.team_id
      where m.role='Driver' and t.division_key=v_division
    ), ranked as (
      select id,percent_rank() over(order by absolute_score)*100 benchmark_score
      from eligible where absolute_score is not null
    )
    select coalesce(max(benchmark_score) filter(where id=p_member_id),50)
    into v_benchmark from ranked;
  end if;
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

do $block$
declare v_member uuid;
begin
  for v_member in select member_id from public.caleris_driver_ratings loop
    perform private.caleris_refresh_driver_rating(v_member);
  end loop;
end;
$block$;
commit;