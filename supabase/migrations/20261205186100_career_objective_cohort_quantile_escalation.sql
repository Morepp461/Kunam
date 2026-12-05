-- CALERIS Career Objectives target resolver refinement.
-- When a driver/team already exceeds the nominal difficulty quantile, advance to the next
-- empirical cohort quantile. Discrete rank/count metrics use achievable integer thresholds.
begin;

update public.caleris_career_objective_catalog
set target_definition=coalesce(target_definition,'{}'::jsonb)||jsonb_build_object(
  'target_formula_version','career-objective-cohort-v1.1'
),updated_at=now()
where is_active;

create or replace function private.caleris_resolve_career_objective_target(
  p_member_id uuid,
  p_team_id uuid,
  p_metric_key text,
  p_difficulty text,
  p_season_id uuid,
  p_since timestamptz
)
returns jsonb
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_member public.members%rowtype;
  v_team_id uuid:=p_team_id;
  v_division_key text;
  v_metric jsonb;
  v_values numeric[]:='{}'::numeric[];
  v_candidate record;
  v_candidate_metric jsonb;
  v_cohort_count integer:=0;
  v_quantiles numeric[];
  v_quantile numeric;
  v_target numeric;
  v_candidate_target numeric;
  v_current numeric;
  v_direction text;
begin
  if p_member_id is null and p_team_id is null then
    return jsonb_build_object('available',false,'reason','member_or_team_required');
  end if;

  if p_member_id is not null then
    select m.* into v_member from public.members m where m.id=p_member_id;
    if not found then return jsonb_build_object('available',false,'reason','member_not_found'); end if;
    if v_member.role='Owner' and v_team_id is null then
      select t.team_id into v_team_id
      from public.caleris_team_owner_tenures t
      where t.owner_member_id=p_member_id and t.ended_at is null
      order by t.started_at desc limit 1;
    elsif v_member.role='Driver' and v_team_id is null then
      v_team_id:=v_member.team_id;
    end if;
  end if;

  select t.division_key into v_division_key
  from public.teams t where t.id=v_team_id;

  if v_division_key is null and p_member_id is not null then
    select d.division_key into v_division_key
    from public.caleris_race_result_entries e
    join public.license_rounds r on r.id=e.round_id
    join public.license_season_divisions d on d.id=r.season_division_id
    join public.caleris_race_results rr on rr.round_id=e.round_id and rr.published_at is not null
    where e.member_id=p_member_id
    order by r.race_starts_at desc,r.round_number desc limit 1;
  end if;

  if v_division_key is null then
    return jsonb_build_object('available',false,'reason','division_context_unavailable');
  end if;

  v_direction:=case when p_metric_key in ('driver_championship','team_championship') then 'lte' else 'gte' end;
  if v_direction='lte' then
    v_quantiles:=case p_difficulty
      when 'easy' then array[0.50,0.25,0.10,0.00]::numeric[]
      when 'normal' then array[0.25,0.10,0.00]::numeric[]
      when 'hard' then array[0.10,0.00]::numeric[]
      else null end;
  else
    v_quantiles:=case p_difficulty
      when 'easy' then array[0.50,0.75,0.90,1.00]::numeric[]
      when 'normal' then array[0.75,0.90,1.00]::numeric[]
      when 'hard' then array[0.90,1.00]::numeric[]
      else null end;
  end if;
  if v_quantiles is null then
    return jsonb_build_object('available',false,'reason','difficulty_invalid');
  end if;

  v_metric:=private.caleris_read_career_metric(
    p_member_id,v_team_id,p_metric_key,p_season_id,p_since
  );
  if coalesce((v_metric->>'available')::boolean,false) is not true
     or nullif(v_metric->>'current_value','') is null then
    return jsonb_build_object(
      'available',false,'metric_source_available',false,
      'reason',coalesce(v_metric->>'reason','metric_value_unavailable'),
      'metric',v_metric,'formula_version','career-objective-cohort-v1.1'
    );
  end if;
  v_current:=(v_metric->>'current_value')::numeric;

  if coalesce(v_member.role,'')='Owner' or (p_member_id is null and p_team_id is not null) then
    for v_candidate in
      select t.id as team_id
      from public.teams t
      where t.division_key=v_division_key
      order by t.id
    loop
      v_candidate_metric:=private.caleris_read_career_metric(
        null,v_candidate.team_id,p_metric_key,p_season_id,p_since
      );
      if coalesce((v_candidate_metric->>'available')::boolean,false)
         and nullif(v_candidate_metric->>'current_value','') is not null then
        v_values:=array_append(v_values,(v_candidate_metric->>'current_value')::numeric);
      end if;
    end loop;
  else
    for v_candidate in
      select m.id as member_id,m.team_id
      from public.members m
      join public.teams t on t.id=m.team_id
      where m.role='Driver' and t.division_key=v_division_key
      order by m.id
    loop
      v_candidate_metric:=private.caleris_read_career_metric(
        v_candidate.member_id,v_candidate.team_id,p_metric_key,p_season_id,p_since
      );
      if coalesce((v_candidate_metric->>'available')::boolean,false)
         and nullif(v_candidate_metric->>'current_value','') is not null then
        v_values:=array_append(v_values,(v_candidate_metric->>'current_value')::numeric);
      end if;
    end loop;
  end if;

  v_cohort_count:=coalesce(array_length(v_values,1),0);
  if v_cohort_count<4 then
    return jsonb_build_object(
      'available',false,'metric_source_available',true,
      'reason','insufficient_same_division_cohort',
      'cohort_count',v_cohort_count,'minimum_cohort_count',4,
      'current_value',v_current,'direction',v_direction,
      'formula_version','career-objective-cohort-v1.1'
    );
  end if;

  foreach v_quantile in array v_quantiles loop
    select percentile_cont(v_quantile) within group(order by x.value)
    into v_candidate_target
    from unnest(v_values) as x(value);

    if p_metric_key in ('driver_championship','team_championship') then
      v_candidate_target:=floor(v_candidate_target);
    elsif p_metric_key in ('driver_career_progression','team_recruitment','team_sponsorship','team_infrastructure') then
      v_candidate_target:=ceil(v_candidate_target);
    else
      v_candidate_target:=round(v_candidate_target,4);
    end if;

    if (v_direction='gte' and v_candidate_target>v_current)
       or (v_direction='lte' and v_candidate_target<v_current) then
      v_target:=v_candidate_target;
      exit;
    end if;
  end loop;

  if v_target is null then
    return jsonb_build_object(
      'available',false,'metric_source_available',true,
      'reason','difficulty_target_already_met_or_no_cohort_headroom',
      'current_value',v_current,'direction',v_direction,
      'difficulty',p_difficulty,'cohort_count',v_cohort_count,
      'formula_version','career-objective-cohort-v1.1'
    );
  end if;

  return jsonb_build_object(
    'available',true,'metric_source_available',true,
    'metric_key',p_metric_key,'current_value',v_current,
    'baseline_value',v_current,'target_value',v_target,
    'direction',v_direction,'difficulty',p_difficulty,
    'cohort_count',v_cohort_count,'cohort_quantile',v_quantile,
    'unit',v_metric->>'unit','source',v_metric->>'source',
    'metric_sample_size',v_metric->'sample_size',
    'source_version',coalesce(v_metric->>'source_version','career-metric-v1'),
    'formula_version','career-objective-cohort-v1.1',
    'milestone_count',3
  );
end;
$function$;

revoke all on function private.caleris_resolve_career_objective_target(uuid,uuid,text,text,uuid,timestamptz) from public,anon,authenticated;
commit;
