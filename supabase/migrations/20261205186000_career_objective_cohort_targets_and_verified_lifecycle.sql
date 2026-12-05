-- CALERIS Career Objectives: source-backed, context-adaptive cohort targets and verified lifecycle.
-- Difficulty is derived from the current same-division cohort distribution:
-- Easy = median, Normal = upper/lower quartile, Hard = upper/lower decile.
-- Targets are computed per member at selection time; no static target increment is invented.
begin;

update public.caleris_career_objective_catalog
set target_definition=coalesce(target_definition,'{}'::jsonb)||jsonb_build_object(
  'configuration_status','ready',
  'target_strategy','cohort_percentile',
  'target_formula_version','career-objective-cohort-v1',
  'target_direction',case when source_metric in ('driver_championship','team_championship') then 'lte' else 'gte' end,
  'difficulty_quantile',case
    when source_metric in ('driver_championship','team_championship') and difficulty='easy' then 0.50
    when source_metric in ('driver_championship','team_championship') and difficulty='normal' then 0.25
    when source_metric in ('driver_championship','team_championship') and difficulty='hard' then 0.10
    when difficulty='easy' then 0.50
    when difficulty='normal' then 0.75
    else 0.90
  end,
  'milestone_count',3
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
  v_quantile numeric;
  v_target numeric;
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
  v_quantile:=case
    when p_difficulty='easy' then 0.50
    when p_difficulty='normal' and v_direction='lte' then 0.25
    when p_difficulty='hard' and v_direction='lte' then 0.10
    when p_difficulty='normal' then 0.75
    when p_difficulty='hard' then 0.90
    else null
  end;
  if v_quantile is null then
    return jsonb_build_object('available',false,'reason','difficulty_invalid');
  end if;

  v_metric:=private.caleris_read_career_metric(
    p_member_id,v_team_id,p_metric_key,p_season_id,p_since
  );
  if coalesce((v_metric->>'available')::boolean,false) is not true
     or nullif(v_metric->>'current_value','') is null then
    return jsonb_build_object(
      'available',false,
      'metric_source_available',false,
      'reason',coalesce(v_metric->>'reason','metric_value_unavailable'),
      'metric',v_metric,
      'formula_version','career-objective-cohort-v1'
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
      'formula_version','career-objective-cohort-v1'
    );
  end if;

  select percentile_cont(v_quantile) within group(order by x.value)
  into v_target
  from unnest(v_values) as x(value);

  v_target:=round(v_target,4);
  if (v_direction='gte' and v_target<=v_current)
     or (v_direction='lte' and v_target>=v_current) then
    return jsonb_build_object(
      'available',false,'metric_source_available',true,
      'reason','difficulty_target_already_met_or_no_cohort_headroom',
      'current_value',v_current,'target_value',v_target,
      'direction',v_direction,'difficulty',p_difficulty,
      'cohort_count',v_cohort_count,'cohort_quantile',v_quantile,
      'formula_version','career-objective-cohort-v1'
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
    'formula_version','career-objective-cohort-v1',
    'milestone_count',3
  );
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
  v_since timestamptz;
  v_catalog public.caleris_career_objective_catalog%rowtype;
  v_target jsonb;
  v_result jsonb:='[]'::jsonb;
  v_metric jsonb;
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

  select s.id,s.starts_on::timestamptz into v_season_id,v_since
  from public.license_seasons s
  where s.status='active'
  order by s.starts_on desc limit 1;

  for v_catalog in
    select c.* from public.caleris_career_objective_catalog c
    where c.is_active
      and c.eligible_role=case when v_member.role='Owner' then 'Team Owner' else 'Driver' end
    order by c.category,case c.difficulty when 'easy' then 1 when 'normal' then 2 else 3 end
  loop
    v_target:=private.caleris_resolve_career_objective_target(
      v_member.id,v_team_id,v_catalog.source_metric,v_catalog.difficulty,v_season_id,v_since
    );
    v_metric:=private.caleris_read_career_metric(
      v_member.id,v_team_id,v_catalog.source_metric,v_season_id,v_since
    );
    v_result:=v_result||jsonb_build_array(
      to_jsonb(v_catalog)||jsonb_build_object(
        'metric_source_available',coalesce((v_metric->>'available')::boolean,false),
        'available',coalesce((v_target->>'available')::boolean,false),
        'unavailable_reason',case
          when coalesce((v_target->>'available')::boolean,false) then null
          else coalesce(v_target->>'reason',v_metric->>'reason','target_strategy_unavailable')
        end,
        'target_preview',case when coalesce((v_target->>'available')::boolean,false)
          then v_target else null end,
        'deadline_label',case
          when v_catalog.difficulty='easy' then '3 race rounds'
          when v_catalog.difficulty='normal' then '6 race rounds'
          else 'End of active season'
        end
      )
    );
  end loop;
  return v_result;
end;
$function$;

create or replace function public.caleris_select_career_objective(
  p_catalog_id uuid,
  p_deadline timestamptz default null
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
  v_season_start timestamptz;
  v_season_end timestamptz;
  v_division_id uuid;
  v_division_key text;
  v_target jsonb;
  v_deadline timestamptz;
  v_deadline_rounds integer;
  v_active_count integer;
  v_objective_id uuid;
  v_milestone_index integer;
  v_milestone_target numeric;
  v_baseline numeric;
  v_target_value numeric;
  v_direction text;
begin
  if v_user is null then raise exception 'Authentication required.'; end if;
  select m.* into v_member
  from public.profiles p join public.members m on m.id=p.member_id
  where p.user_id=v_user;
  if not found or v_member.role not in ('Driver','Owner') then
    raise exception 'Only Driver and Team Owner can select Career Objectives.';
  end if;

  select c.* into v_catalog
  from public.caleris_career_objective_catalog c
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

  select s.id,s.starts_on::timestamptz,(s.ends_on::timestamptz+interval '1 day'-interval '1 second')
  into v_season_id,v_season_start,v_season_end
  from public.license_seasons s
  where s.status='active'
  order by s.starts_on desc limit 1;
  if v_season_id is null then raise exception 'No active season is available for Career Objectives.'; end if;

  select t.division_key into v_division_key from public.teams t where t.id=v_team_id;
  if v_division_key is null then
    select d.division_key into v_division_key
    from public.caleris_race_result_entries e
    join public.license_rounds r on r.id=e.round_id
    join public.license_season_divisions d on d.id=r.season_division_id
    join public.caleris_race_results rr on rr.round_id=e.round_id and rr.published_at is not null
    where e.member_id=v_member.id
    order by r.race_starts_at desc,r.round_number desc limit 1;
  end if;
  select d.id into v_division_id
  from public.license_season_divisions d
  where d.season_id=v_season_id and d.division_key=v_division_key
  limit 1;

  v_target:=private.caleris_resolve_career_objective_target(
    v_member.id,v_team_id,v_catalog.source_metric,v_catalog.difficulty,v_season_id,v_season_start
  );
  if coalesce((v_target->>'available')::boolean,false) is not true then
    raise exception 'Career Objective is unavailable: %',coalesce(v_target->>'reason','target_source_unavailable');
  end if;

  select count(*)::integer into v_active_count
  from public.caleris_career_objectives o
  where o.owner_member_id=v_member.id and o.status='active';
  if v_active_count>=3 then raise exception 'Maximum three active Career Objectives allowed.'; end if;

  if v_catalog.difficulty='hard' then
    v_deadline:=v_season_end;
  else
    v_deadline_rounds:=case when v_catalog.difficulty='easy' then 3 else 6 end;
    select x.race_starts_at into v_deadline
    from (
      select r.race_starts_at,
             row_number() over(order by r.race_starts_at,r.round_number) rn
      from public.license_rounds r
      where r.season_division_id=v_division_id
        and r.race_starts_at>=now()
        and r.race_lifecycle_status is distinct from 'completed'
    ) x
    where x.rn=v_deadline_rounds;
  end if;
  if v_deadline is null or v_deadline<=now() then
    raise exception 'The active season calendar does not contain the required objective deadline rounds.';
  end if;

  v_baseline:=(v_target->>'baseline_value')::numeric;
  v_target_value:=(v_target->>'target_value')::numeric;
  v_direction:=v_target->>'direction';

  insert into public.caleris_career_objectives(
    owner_member_id,eligible_role,catalog_id,season_id,status,deadline,progress_snapshot,selected_at
  ) values (
    v_member.id,case when v_member.role='Owner' then 'Team Owner' else 'Driver' end,
    v_catalog.id,v_season_id,'active',v_deadline,
    jsonb_build_object(
      'metric_key',v_catalog.source_metric,
      'baseline_value',v_baseline,
      'current_value',v_baseline,
      'target_value',v_target_value,
      'direction',v_direction,
      'progress_pct',0,
      'verified',false,
      'source_version',v_target->>'source_version',
      'formula_version',v_target->>'formula_version',
      'cohort_count',v_target->'cohort_count',
      'cohort_quantile',v_target->'cohort_quantile',
      'unit',v_target->'unit',
      'source',v_target->'source'
    ),
    now()
  ) returning id into v_objective_id;

  for v_milestone_index in 1..3 loop
    if v_direction='gte' then
      v_milestone_target:=v_baseline+((v_target_value-v_baseline)*(v_milestone_index/3.0));
    else
      v_milestone_target:=v_baseline-((v_baseline-v_target_value)*(v_milestone_index/3.0));
    end if;
    insert into public.caleris_career_objective_milestones(
      objective_id,milestone_code,title,source_metric,target_definition,progress_snapshot
    ) values (
      v_objective_id,
      'checkpoint_'||v_milestone_index,
      'Checkpoint '||v_milestone_index||'/3',
      v_catalog.source_metric,
      jsonb_build_object(
        'target_value',round(v_milestone_target,4),
        'direction',v_direction,
        'progress_pct',round(100.0*v_milestone_index/3.0,2),
        'formula_version','career-objective-cohort-v1'
      ),
      jsonb_build_object(
        'current_value',v_baseline,
        'progress_pct',0,
        'verified',false
      )
    );
  end loop;

  insert into public.caleris_career_management_audit(
    actor_user_id,actor_member_id,entity_type,entity_id,action,after_state
  ) values (
    v_user,v_member.id,'career_objective',v_objective_id,'selected',
    jsonb_build_object(
      'catalog_id',v_catalog.id,'difficulty',v_catalog.difficulty,
      'deadline',v_deadline,'target',v_target,
      'milestone_count',3
    )
  );
  return v_objective_id;
end;
$function$;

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
  v_season_start timestamptz;
  v_metric jsonb;
  v_snapshot jsonb;
  v_baseline numeric;
  v_target numeric;
  v_current numeric;
  v_progress numeric;
  v_direction text;
  v_target_reached boolean;
  v_milestone public.caleris_career_objective_milestones%rowtype;
  v_milestone_target numeric;
  v_milestone_reached boolean;
  v_evaluated integer:=0;
  v_updated integer:=0;
  v_completed integer:=0;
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
    select c.* into v_catalog
    from public.caleris_career_objective_catalog c where c.id=v_objective.catalog_id;

    select s.starts_on::timestamptz into v_season_start
    from public.license_seasons s where s.id=v_objective.season_id;

    v_metric:=private.caleris_read_career_metric(
      v_member.id,v_team_id,v_catalog.source_metric,v_objective.season_id,v_season_start
    );

    if coalesce((v_metric->>'available')::boolean,false) is not true
       or nullif(v_metric->>'current_value','') is null then
      v_snapshot:=coalesce(v_objective.progress_snapshot,'{}'::jsonb)||jsonb_build_object(
        'metric_source_available',false,
        'metric_source_reason',coalesce(v_metric->>'reason','metric_value_unavailable'),
        'verified',false,
        'last_evaluated_at',now()
      );
      if v_snapshot is distinct from v_objective.progress_snapshot then
        update public.caleris_career_objectives
        set progress_snapshot=v_snapshot,updated_at=now()
        where id=v_objective.id;
        v_updated:=v_updated+1;
      end if;
      continue;
    end if;

    v_baseline:=(v_objective.progress_snapshot->>'baseline_value')::numeric;
    v_target:=(v_objective.progress_snapshot->>'target_value')::numeric;
    v_direction:=v_objective.progress_snapshot->>'direction';
    v_current:=(v_metric->>'current_value')::numeric;

    if v_target is null or v_baseline is null or v_direction not in ('gte','lte') then
      raise exception 'Career Objective % has an invalid target snapshot.',v_objective.id;
    end if;

    if v_direction='gte' then
      v_progress:=case when v_target=v_baseline then 100
        else 100.0*(v_current-v_baseline)/(v_target-v_baseline) end;
      v_target_reached:=v_current>=v_target;
    else
      v_progress:=case when v_target=v_baseline then 100
        else 100.0*(v_baseline-v_current)/(v_baseline-v_target) end;
      v_target_reached:=v_current<=v_target;
    end if;
    v_progress:=greatest(0,least(100,v_progress));

    for v_milestone in
      select * from public.caleris_career_objective_milestones
      where objective_id=v_objective.id
      order by milestone_code for update
    loop
      v_milestone_target:=(v_milestone.target_definition->>'target_value')::numeric;
      v_milestone_reached:=case when v_direction='gte'
        then v_current>=v_milestone_target else v_current<=v_milestone_target end;
      update public.caleris_career_objective_milestones
      set completed_at=case when v_milestone_reached then coalesce(completed_at,now()) else null end,
          progress_snapshot=jsonb_build_object(
            'current_value',v_current,
            'target_value',v_milestone_target,
            'progress_pct',case when v_milestone_reached then 100 else v_progress end,
            'verified',v_milestone_reached,
            'source_version',coalesce(v_metric->>'source_version','career-metric-v1'),
            'last_evaluated_at',now()
          )
      where id=v_milestone.id;
    end loop;

    v_snapshot:=coalesce(v_objective.progress_snapshot,'{}'::jsonb)||jsonb_build_object(
      'current_value',v_current,
      'progress_pct',round(v_progress,2),
      'metric_source_available',true,
      'metric_source',v_metric->>'source',
      'metric_sample_size',v_metric->'sample_size',
      'verified',v_target_reached,
      'last_evaluated_at',now()
    );

    if v_target_reached then
      update public.caleris_career_objectives
      set status='completed',completed_at=coalesce(completed_at,now()),
          progress_snapshot=v_snapshot||jsonb_build_object('progress_pct',100,'verified',true),
          updated_at=now()
      where id=v_objective.id;
      insert into public.caleris_career_management_audit(
        actor_member_id,entity_type,entity_id,action,before_state,after_state
      ) values (
        v_member.id,'career_objective',v_objective.id,'verified_completed',
        to_jsonb(v_objective),
        jsonb_build_object('status','completed','current_value',v_current,'target_value',v_target,
          'progress_pct',100,'source',v_metric->>'source','source_version',v_metric->>'source_version')
      );
      v_completed:=v_completed+1;
      v_updated:=v_updated+1;
    elsif v_objective.deadline<now() then
      update public.caleris_career_objectives
      set status='expired',progress_snapshot=v_snapshot,updated_at=now()
      where id=v_objective.id;
      insert into public.caleris_career_management_audit(
        actor_member_id,entity_type,entity_id,action,before_state,after_state
      ) values (
        v_member.id,'career_objective',v_objective.id,'objective_expired',
        to_jsonb(v_objective),
        jsonb_build_object('status','expired','current_value',v_current,'target_value',v_target,
          'progress_pct',round(v_progress,2),'source',v_metric->>'source')
      );
      v_updated:=v_updated+1;
    elsif v_snapshot is distinct from v_objective.progress_snapshot then
      update public.caleris_career_objectives
      set progress_snapshot=v_snapshot,updated_at=now()
      where id=v_objective.id;
      v_updated:=v_updated+1;
    end if;
  end loop;

  return jsonb_build_object(
    'evaluated_count',v_evaluated,
    'updated_count',v_updated,
    'completed_count',v_completed
  );
end;
$function$;

revoke all on function private.caleris_resolve_career_objective_target(uuid,uuid,text,text,uuid,timestamptz) from public,anon,authenticated;
revoke all on function public.caleris_list_career_objective_catalog() from public,anon;
grant execute on function public.caleris_list_career_objective_catalog() to authenticated;
revoke all on function public.caleris_select_career_objective(uuid,timestamptz) from public,anon;
grant execute on function public.caleris_select_career_objective(uuid,timestamptz) to authenticated;
revoke all on function public.caleris_refresh_career_objectives() from public,anon;
grant execute on function public.caleris_refresh_career_objectives() to authenticated;

commit;
