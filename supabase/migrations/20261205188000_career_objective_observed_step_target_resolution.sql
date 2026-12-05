-- CALERIS Career Objectives: source-backed, context-adaptive target resolution.
-- Difficulty is derived from observed same-division peer outcomes:
-- Easy = nearest better observed value; Normal = nearest attainable value at
-- the midpoint to the best observed value; Hard = best observed value.
-- No fixed cohort percentiles or fabricated target increments are used.
begin;

drop function if exists private.caleris_resolve_career_objective_target(uuid,uuid,text,text,uuid,timestamptz);

create or replace function private.caleris_resolve_career_objective_target_v2(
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
  v_role text;
  v_team_id uuid:=p_team_id;
  v_division_key text;
  v_metric jsonb;
  v_candidate record;
  v_candidate_metric jsonb;
  v_values numeric[]:='{}'::numeric[];
  v_current numeric;
  v_nearest numeric;
  v_best numeric;
  v_midpoint numeric;
  v_target numeric;
  v_direction text;
  v_cohort_count integer:=0;
begin
  if p_member_id is null and p_team_id is null then
    return jsonb_build_object('available',false,'metric_source_available',false,'reason','member_or_team_required');
  end if;

  if p_member_id is not null then
    select m.* into v_member from public.members m where m.id=p_member_id;
    if not found then
      return jsonb_build_object('available',false,'metric_source_available',false,'reason','member_not_found');
    end if;
    v_role:=v_member.role;
    if v_team_id is null and v_role='Owner' then
      select t.team_id into v_team_id
      from public.caleris_team_owner_tenures t
      where t.owner_member_id=p_member_id and t.ended_at is null
      order by t.started_at desc limit 1;
    elsif v_team_id is null and v_role='Driver' then
      v_team_id:=v_member.team_id;
    end if;
  else
    v_role:='Owner';
  end if;

  select t.division_key into v_division_key
  from public.teams t where t.id=v_team_id;

  if v_division_key is null and p_member_id is not null then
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
    return jsonb_build_object('available',false,'metric_source_available',false,'reason','division_context_unavailable');
  end if;

  v_direction:=case
    when p_metric_key in ('driver_championship','team_championship') then 'lte'
    else 'gte'
  end;

  if p_difficulty not in ('easy','normal','hard') then
    return jsonb_build_object('available',false,'metric_source_available',false,'reason','difficulty_invalid');
  end if;

  v_metric:=private.caleris_read_career_metric(
    p_member_id,v_team_id,p_metric_key,p_season_id,p_since
  );

  if coalesce((v_metric->>'available')::boolean,false) is not true
     or nullif(v_metric->>'current_value','') is null then
    return jsonb_build_object(
      'available',false,'metric_source_available',false,
      'reason',coalesce(v_metric->>'reason','metric_value_unavailable'),
      'metric',v_metric,'formula_version','career-objective-observed-step-v2'
    );
  end if;

  v_current:=(v_metric->>'current_value')::numeric;
  v_values:=array_append(v_values,v_current);

  if v_role='Owner' or (p_member_id is null and p_team_id is not null) then
    for v_candidate in
      select t.id as team_id
      from public.teams t
      where t.division_key=v_division_key and t.id is distinct from v_team_id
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
      left join public.teams t on t.id=m.team_id
      left join lateral (
        select d.division_key
        from public.caleris_race_result_entries e
        join public.license_rounds r on r.id=e.round_id
        join public.license_season_divisions d on d.id=r.season_division_id
        join public.caleris_race_results rr on rr.round_id=e.round_id and rr.published_at is not null
        where e.member_id=m.id and r.race_lifecycle_status='completed'
        order by r.race_starts_at desc,r.round_number desc
        limit 1
      ) historical_division on true
      where m.role='Driver'
        and m.id is distinct from p_member_id
        and coalesce(t.division_key,historical_division.division_key)=v_division_key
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

  select array_agg(distinct x.value order by x.value)
  into v_values
  from unnest(v_values) as x(value);

  v_cohort_count:=coalesce(cardinality(v_values),0);
  if v_cohort_count<2 then
    return jsonb_build_object(
      'available',false,'metric_source_available',true,
      'reason','same_division_peer_source_unavailable',
      'cohort_count',v_cohort_count,'current_value',v_current,
      'direction',v_direction,'formula_version','career-objective-observed-step-v2'
    );
  end if;

  if v_direction='gte' then
    select min(x.value),max(x.value)
    into v_nearest,v_best
    from unnest(v_values) as x(value)
    where x.value>v_current;
    if v_nearest is null then
      return jsonb_build_object(
        'available',false,'metric_source_available',true,
        'reason','objective_target_already_met',
        'current_value',v_current,'direction',v_direction,
        'cohort_count',v_cohort_count,'formula_version','career-objective-observed-step-v2'
      );
    end if;
    v_midpoint:=v_current+((v_best-v_current)/2.0);
    v_target:=case p_difficulty
      when 'easy' then v_nearest
      when 'normal' then (
        select min(x.value) from unnest(v_values) as x(value)
        where x.value>v_current and x.value>=v_midpoint
      )
      else v_best
    end;
  else
    select max(x.value),min(x.value)
    into v_nearest,v_best
    from unnest(v_values) as x(value)
    where x.value<v_current;
    if v_nearest is null then
      return jsonb_build_object(
        'available',false,'metric_source_available',true,
        'reason','objective_target_already_met',
        'current_value',v_current,'direction',v_direction,
        'cohort_count',v_cohort_count,'formula_version','career-objective-observed-step-v2'
      );
    end if;
    v_midpoint:=v_current-((v_current-v_best)/2.0);
    v_target:=case p_difficulty
      when 'easy' then v_nearest
      when 'normal' then (
        select max(x.value) from unnest(v_values) as x(value)
        where x.value<v_current and x.value<=v_midpoint
      )
      else v_best
    end;
  end if;

  if v_target is null then
    return jsonb_build_object(
      'available',false,'metric_source_available',true,
      'reason','difficulty_target_unavailable',
      'current_value',v_current,'direction',v_direction,
      'cohort_count',v_cohort_count,'formula_version','career-objective-observed-step-v2'
    );
  end if;

  return jsonb_build_object(
    'available',true,'metric_source_available',true,
    'metric_key',p_metric_key,'current_value',v_current,
    'baseline_value',v_current,'target_value',v_target,
    'direction',v_direction,'difficulty',p_difficulty,
    'cohort_count',v_cohort_count,'unit',v_metric->>'unit',
    'source',v_metric->>'source','sample_size',v_metric->'sample_size',
    'source_version',coalesce(v_metric->>'source_version','career-metric-v1'),
    'target_strategy','observed_same_division_progression',
    'formula_version','career-objective-observed-step-v2',
    'milestone_count',3
  );
end;
$function$;

create or replace function private.caleris_career_objective_deadline(
  p_member_id uuid,
  p_team_id uuid,
  p_difficulty text,
  p_season_id uuid
)
returns timestamptz
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_team_id uuid:=p_team_id;
  v_division_key text;
  v_role text;
  v_season_id uuid:=p_season_id;
  v_deadline timestamptz;
  v_round_target integer;
begin
  if v_season_id is null then
    select s.id into v_season_id from public.license_seasons s
    where s.status='active' order by s.starts_on desc limit 1;
  end if;
  if v_season_id is null then return null; end if;

  if v_team_id is null and p_member_id is not null then
    select m.team_id,m.role into v_team_id,v_division_key
    from public.members m where m.id=p_member_id;
    if v_team_id is null and v_role='Owner' then
      select t.team_id into v_team_id
      from public.caleris_team_owner_tenures t
      where t.owner_member_id=p_member_id and t.ended_at is null
      order by t.started_at desc limit 1;
    end if;
  end if;

  select t.division_key into v_division_key from public.teams t where t.id=v_team_id;
  if v_division_key is null and p_member_id is not null then
    select d.division_key into v_division_key
    from public.caleris_race_result_entries e
    join public.license_rounds r on r.id=e.round_id
    join public.license_season_divisions d on d.id=r.season_division_id
    join public.caleris_race_results rr on rr.round_id=e.round_id and rr.published_at is not null
    where e.member_id=p_member_id and r.race_lifecycle_status='completed'
    order by r.race_starts_at desc,r.round_number desc limit 1;
  end if;
  if v_division_key is null then return null; end if;

  if p_difficulty='hard' then
    select ((s.ends_on+1)::timestamp at time zone 'Asia/Jakarta')-interval '1 second'
    into v_deadline
    from public.license_seasons s where s.id=v_season_id;
    return v_deadline;
  end if;

  v_round_target:=case p_difficulty when 'easy' then 3 when 'normal' then 6 else null end;
  if v_round_target is null then return null; end if;

  select q.race_starts_at+make_interval(mins=>coalesce(q.race_duration_minutes,90))
  into v_deadline
  from (
    select r.race_starts_at,r.race_duration_minutes,
      row_number() over(order by r.race_starts_at,r.round_number,r.id) as round_rank
    from public.license_rounds r
    join public.license_season_divisions d on d.id=r.season_division_id
    where d.season_id=v_season_id and d.division_key=v_division_key
      and r.race_starts_at>=now()
      and r.race_lifecycle_status not in ('completed','cancelled','voided')
  ) q
  where q.round_rank=v_round_target;
  return v_deadline;
end;
$function$;

create or replace function public.caleris_list_career_objective_catalog()
returns jsonb
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_user uuid:=(select auth.uid());
  v_member public.members%rowtype;
  v_team_id uuid;
  v_season_id uuid;
  v_result jsonb;
begin
  if v_user is null then raise exception 'Authentication required.'; end if;
  select m.* into v_member
  from public.profiles p join public.members m on m.id=p.member_id
  where p.user_id=v_user;
  if not found or v_member.role not in ('Driver','Owner') then
    raise exception 'Only Driver and Team Owner can list Career Objectives.';
  end if;

  if v_member.role='Owner' then
    select t.team_id into v_team_id
    from public.caleris_team_owner_tenures t
    where t.owner_member_id=v_member.id and t.ended_at is null
    order by t.started_at desc limit 1;
  else
    v_team_id:=v_member.team_id;
  end if;
  select s.id into v_season_id from public.license_seasons s
  where s.status='active' order by s.starts_on desc limit 1;

  select coalesce(jsonb_agg(
    (to_jsonb(c)-'target_definition')||jsonb_build_object(
      'metric_source_available',coalesce((target.snapshot->>'metric_source_available')::boolean,false),
      'available',coalesce((target.snapshot->>'available')::boolean,false) and deadline.deadline_at is not null,
      'unavailable_reason',case
        when coalesce((target.snapshot->>'available')::boolean,false) is not true
          then target.snapshot->>'reason'
        when deadline.deadline_at is null then 'objective_deadline_unavailable'
        else null
      end,
      'target_preview',case when coalesce((target.snapshot->>'available')::boolean,false)
        then jsonb_build_object(
          'current_value',(target.snapshot->>'current_value')::numeric,
          'target_value',(target.snapshot->>'target_value')::numeric,
          'direction',target.snapshot->>'direction',
          'unit',target.snapshot->>'unit',
          'formula_version',target.snapshot->>'formula_version'
        ) else null end,
      'deadline_label',case
        when c.difficulty='easy' then '3 race rounds'
        when c.difficulty='normal' then '6 race rounds'
        else 'End of active season'
      end,
      'deadline_at',deadline.deadline_at
    ) order by c.category,case c.difficulty when 'easy' then 1 when 'normal' then 2 else 3 end
  ),'[]'::jsonb)
  into v_result
  from public.caleris_career_objective_catalog c
  cross join lateral (
    select private.caleris_resolve_career_objective_target_v2(
      v_member.id,v_team_id,c.source_metric,c.difficulty,v_season_id,now()
    ) as snapshot
  ) target
  cross join lateral (
    select private.caleris_career_objective_deadline(
      v_member.id,v_team_id,c.difficulty,v_season_id
    ) as deadline_at
  ) deadline
  where c.is_active
    and c.eligible_role=case when v_member.role='Owner' then 'Team Owner' else 'Driver' end;
  return v_result;
end;
$function$;
revoke all on function public.caleris_list_career_objective_catalog() from public,anon;
grant execute on function public.caleris_list_career_objective_catalog() to authenticated;

create or replace function public.caleris_select_career_objective(
  p_catalog_id uuid,
  p_deadline timestamptz
)
returns uuid
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_user uuid:=(select auth.uid());
  v_member public.members%rowtype;
  v_catalog public.caleris_career_objective_catalog%rowtype;
  v_team_id uuid;
  v_season_id uuid;
  v_deadline timestamptz;
  v_active_count integer;
  v_target jsonb;
  v_objective_id uuid;
  v_snapshot jsonb;
begin
  if v_user is null then raise exception 'Authentication required.'; end if;
  select m.* into v_member
  from public.profiles p join public.members m on m.id=p.member_id
  where p.user_id=v_user;
  if not found or v_member.role not in ('Driver','Owner') then
    raise exception 'Only Driver and Team Owner can select Career Objectives.';
  end if;

  select c.* into v_catalog from public.caleris_career_objective_catalog c
  where c.id=p_catalog_id and c.is_active;
  if not found then raise exception 'Career Objective catalog entry is unavailable.'; end if;
  if v_catalog.eligible_role<>(case when v_member.role='Owner' then 'Team Owner' else 'Driver' end) then
    raise exception 'Career Objective is not available for this role.';
  end if;

  if v_member.role='Owner' then
    select t.team_id into v_team_id
    from public.caleris_team_owner_tenures t
    where t.owner_member_id=v_member.id and t.ended_at is null
    order by t.started_at desc limit 1;
  else
    v_team_id:=v_member.team_id;
  end if;
  select s.id into v_season_id from public.license_seasons s
  where s.status='active' order by s.starts_on desc limit 1;

  select count(*)::integer into v_active_count
  from public.caleris_career_objectives o
  where o.owner_member_id=v_member.id and o.status='active';
  if v_active_count>=3 then raise exception 'Maximum three active Career Objectives allowed.'; end if;

  v_target:=private.caleris_resolve_career_objective_target_v2(
    v_member.id,v_team_id,v_catalog.source_metric,v_catalog.difficulty,v_season_id,now()
  );
  if coalesce((v_target->>'available')::boolean,false) is not true then
    raise exception 'Career Objective target unavailable: %',coalesce(v_target->>'reason','source_unavailable');
  end if;

  v_deadline:=private.caleris_career_objective_deadline(
    v_member.id,v_team_id,v_catalog.difficulty,v_season_id
  );
  if v_deadline is null then
    raise exception 'Career Objective deadline is unavailable because the official season calendar has no matching deadline.';
  end if;

  v_snapshot:=jsonb_build_object(
    'metric_key',v_catalog.source_metric,
    'baseline_value',(v_target->>'baseline_value')::numeric,
    'target_value',(v_target->>'target_value')::numeric,
    'direction',v_target->>'direction',
    'unit',v_target->>'unit',
    'progress_pct',0,
    'metric_source_available',true,
    'verified',true,
    'source_version',v_target->>'source_version',
    'formula_version',v_target->>'formula_version',
    'target_strategy',v_target->>'target_strategy',
    'cohort_count',(v_target->>'cohort_count')::integer,
    'selected_at',now(),
    'deadline_at',v_deadline
  );

  insert into public.caleris_career_objectives(
    owner_member_id,eligible_role,catalog_id,season_id,status,deadline,progress_snapshot
  ) values(
    v_member.id,
    case when v_member.role='Owner' then 'Team Owner' else 'Driver' end,
    v_catalog.id,v_season_id,'active',v_deadline,v_snapshot
  ) returning id into v_objective_id;

  insert into public.caleris_career_objective_milestones(
    objective_id,milestone_code,title,source_metric,target_definition,progress_snapshot
  ) values
    (v_objective_id,'progress_1','Progress 1/3',v_catalog.source_metric,
      jsonb_build_object('progress_pct',33.3333),
      jsonb_build_object('progress_pct',0,'verified',true)),
    (v_objective_id,'progress_2','Progress 2/3',v_catalog.source_metric,
      jsonb_build_object('progress_pct',66.6667),
      jsonb_build_object('progress_pct',0,'verified',true)),
    (v_objective_id,'target_reached','Target reached',v_catalog.source_metric,
      jsonb_build_object('progress_pct',100),
      jsonb_build_object('progress_pct',0,'verified',true));

  insert into public.caleris_career_management_audit(
    actor_user_id,actor_member_id,entity_type,entity_id,action,after_state
  ) values(
    v_user,v_member.id,'career_objective',v_objective_id,'objective_selected',
    jsonb_build_object(
      'catalog_id',v_catalog.id,'objective_code',v_catalog.objective_code,
      'difficulty',v_catalog.difficulty,'deadline',v_deadline,
      'target_snapshot',v_snapshot
    )
  );
  return v_objective_id;
end;
$function$;
revoke all on function public.caleris_select_career_objective(uuid,timestamptz) from public,anon;
grant execute on function public.caleris_select_career_objective(uuid,timestamptz) to authenticated;

create or replace function public.caleris_refresh_career_objectives()
returns jsonb
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_user uuid:=(select auth.uid());
  v_member public.members%rowtype;
  v_team_id uuid;
  v_objective public.caleris_career_objectives%rowtype;
  v_catalog public.caleris_career_objective_catalog%rowtype;
  v_metric jsonb;
  v_snapshot jsonb;
  v_baseline numeric;
  v_target numeric;
  v_current numeric;
  v_progress numeric;
  v_direction text;
  v_completed boolean;
  v_next_status text;
  v_updated integer:=0;
  v_evaluated integer:=0;
begin
  if v_user is null then raise exception 'Authentication required.'; end if;
  select m.* into v_member
  from public.profiles p join public.members m on m.id=p.member_id
  where p.user_id=v_user;
  if not found then raise exception 'Member profile not found.'; end if;

  if v_member.role='Owner' then
    select t.team_id into v_team_id
    from public.caleris_team_owner_tenures t
    where t.owner_member_id=v_member.id and t.ended_at is null
    order by t.started_at desc limit 1;
  else
    v_team_id:=v_member.team_id;
  end if;

  for v_objective in
    select o.* from public.caleris_career_objectives o
    where o.owner_member_id=v_member.id and o.status='active'
    order by o.selected_at,o.id for update
  loop
    v_evaluated:=v_evaluated+1;
    select c.* into v_catalog from public.caleris_career_objective_catalog c
    where c.id=v_objective.catalog_id;
    if not found then continue; end if;

    v_metric:=private.caleris_read_career_metric(
      v_member.id,v_team_id,v_catalog.source_metric,v_objective.season_id,v_objective.selected_at
    );
    v_snapshot:=coalesce(v_objective.progress_snapshot,'{}'::jsonb);
    v_baseline:=nullif(v_snapshot->>'baseline_value','')::numeric;
    v_target:=nullif(v_snapshot->>'target_value','')::numeric;
    v_direction:=coalesce(v_snapshot->>'direction','gte');
    v_completed:=false;
    v_progress:=coalesce(nullif(v_snapshot->>'progress_pct','')::numeric,0);

    if coalesce((v_metric->>'available')::boolean,false)
       and nullif(v_metric->>'current_value','') is not null
       and v_baseline is not null and v_target is not null then
      v_current:=(v_metric->>'current_value')::numeric;
      if v_direction='lte' then
        if v_baseline=v_target then
          v_progress:=case when v_current<=v_target then 100 else 0 end;
        else
          v_progress:=100.0*(v_baseline-v_current)/(v_baseline-v_target);
        end if;
        v_completed:=v_current<=v_target;
      else
        if v_baseline=v_target then
          v_progress:=case when v_current>=v_target then 100 else 0 end;
        else
          v_progress:=100.0*(v_current-v_baseline)/(v_target-v_baseline);
        end if;
        v_completed:=v_current>=v_target;
      end if;
      v_progress:=greatest(0,least(100,v_progress));
      v_snapshot:=v_snapshot||jsonb_build_object(
        'current_value',v_current,'progress_pct',round(v_progress,2),
        'metric_source_available',true,'metric_source_reason',null,
        'verified',true,'source_version',coalesce(v_metric->>'source_version','career-metric-v1'),
        'evaluated_at',now()
      );

      update public.caleris_career_objective_milestones m
      set completed_at=coalesce(m.completed_at,now()),
          progress_snapshot=m.progress_snapshot||jsonb_build_object(
            'progress_pct',round(v_progress,2),'current_value',v_current,'verified',true,'evaluated_at',now()
          )
      where m.objective_id=v_objective.id
        and v_progress>=coalesce((m.target_definition->>'progress_pct')::numeric,100);
    else
      v_snapshot:=v_snapshot||jsonb_build_object(
        'metric_source_available',false,
        'metric_source_reason',coalesce(v_metric->>'reason','metric_value_unavailable'),
        'verified',false,'evaluated_at',now()
      );
    end if;

    v_next_status:=case
      when v_completed then 'completed'
      when v_objective.deadline<now() then 'expired'
      else 'active'
    end;

    if v_next_status='completed' then
      v_snapshot:=v_snapshot||jsonb_build_object('progress_pct',100,'completed_at',now());
    end if;

    if v_next_status<>'active' then
      update public.caleris_career_objectives
      set status=v_next_status,completed_at=case when v_next_status='completed' then now() else null end,
          progress_snapshot=v_snapshot,updated_at=now()
      where id=v_objective.id;

      insert into public.caleris_career_management_audit(
        actor_user_id,actor_member_id,entity_type,entity_id,action,before_state,after_state
      ) values(
        v_user,v_member.id,'career_objective',v_objective.id,
        case when v_next_status='completed' then 'objective_completed' else 'objective_expired' end,
        to_jsonb(v_objective),
        jsonb_build_object('status',v_next_status,'progress_snapshot',v_snapshot)
      );

      if v_next_status='completed' and not exists(
        select 1 from public.caleris_career_history_events h
        where h.member_id=v_member.id and h.source_table='caleris_career_objectives'
          and h.source_id=v_objective.id and h.event_type='career_objective_completed'
      ) then
        insert into public.caleris_career_history_events(
          member_id,team_id,season_id,event_type,source_table,source_id,visibility,summary,details,occurred_at
        ) values(
          v_member.id,v_team_id,v_objective.season_id,'career_objective_completed',
          'caleris_career_objectives',v_objective.id,'private',
          'Career Objective completed: '||v_catalog.title,
          jsonb_build_object(
            'objective_code',v_catalog.objective_code,'title',v_catalog.title,
            'difficulty',v_catalog.difficulty,'progress_snapshot',v_snapshot
          ),now()
        );
      end if;
    else
      update public.caleris_career_objectives
      set progress_snapshot=v_snapshot,updated_at=now()
      where id=v_objective.id and progress_snapshot is distinct from v_snapshot;
    end if;

    v_updated:=v_updated+1;
  end loop;

  return jsonb_build_object(
    'evaluated_count',v_evaluated,'updated_count',v_updated,
    'available',true,'formula_version','career-objective-observed-step-v2'
  );
end;
$function$;
revoke all on function public.caleris_refresh_career_objectives() from public,anon;
grant execute on function public.caleris_refresh_career_objectives() to authenticated;

update public.caleris_career_objective_catalog c
set target_definition=jsonb_build_object(
  'metric_key',c.source_metric,
  'target_strategy','observed_same_division_progression',
  'configuration_status','ready',
  'formula_version','career-objective-observed-step-v2',
  'difficulty_model','easy_nearest_better_normal_midpoint_hard_best',
  'milestone_count',3
),
updated_at=now()
where c.is_active
  and not exists(
    select 1 from public.caleris_career_objectives o
    where o.catalog_id=c.id and o.status='active'
  );

revoke all on function private.caleris_resolve_career_objective_target_v2(uuid,uuid,text,text,uuid,timestamptz) from public,anon,authenticated;
revoke all on function private.caleris_career_objective_deadline(uuid,uuid,text,uuid) from public,anon,authenticated;

commit;