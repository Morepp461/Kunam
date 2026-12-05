-- CALERIS Career Objectives: context-adaptive targets and server-verified lifecycle.
begin;

create or replace function private.caleris_build_career_objective_target(p_metric jsonb,p_difficulty text)
returns jsonb language plpgsql immutable security definer set search_path=''
as $function$
declare
  v_unit text:=p_metric->>'unit';
  v_current numeric:=nullif(p_metric->>'current_value','')::numeric;
  v_step numeric:=case p_difficulty when 'easy' then 1 when 'normal' then 2 when 'hard' then 3 end;
  v_factor numeric:=case p_difficulty when 'easy' then 0.05 when 'normal' then 0.10 when 'hard' then 0.15 end;
  v_target numeric;
  v_direction text:='higher';
  v_cap numeric;
begin
  if coalesce((p_metric->>'available')::boolean,false) is not true or v_current is null then
    return jsonb_build_object('available',false,'reason',coalesce(p_metric->>'reason','metric_source_unavailable'));
  end if;
  if v_step is null then return jsonb_build_object('available',false,'reason','unsupported_difficulty'); end if;
  case v_unit
    when 'division_position','division_team_position' then
      v_direction:='lower'; v_target:=greatest(1,v_current-v_step);
    when 'finish_rate_percent','team_points_share_percent' then
      v_target:=least(100,v_current+(100-v_current)*v_factor);
    when 'license_tier_rank' then v_target:=least(4,v_current+v_step);
    when 'hq_facility_levels' then
      v_cap:=nullif(p_metric#>>'{support,max_total_level}','')::numeric;
      if v_cap is null then return jsonb_build_object('available',false,'reason','infrastructure_capacity_unavailable'); end if;
      v_target:=least(v_cap,v_current+v_step);
    when 'points_per_round','team_points_per_round','eur_net_cashflow' then
      v_target:=v_current+greatest(1,abs(v_current)*v_factor);
    when 'attribute_points_gained','driver_roster_count','active_sponsorship_contracts','verified_career_events' then
      v_target:=v_current+v_step;
    else return jsonb_build_object('available',false,'reason','objective_metric_unit_not_configured');
  end case;
  if (v_direction='higher' and v_target<=v_current) or (v_direction='lower' and v_target>=v_current) then
    return jsonb_build_object('available',false,'reason','objective_target_at_metric_limit');
  end if;
  return jsonb_build_object(
    'available',true,'baseline_value',round(v_current,4),'target_value',round(v_target,4),
    'direction',v_direction,'unit',v_unit,'metric_key',p_metric->>'metric_key',
    'baseline_sample_size',coalesce((p_metric->>'sample_size')::integer,0),
    'baseline_support',coalesce(p_metric->'support','{}'::jsonb),
    'target_version','career-objective-target-v2'
  );
end;
$function$;
revoke all on function private.caleris_build_career_objective_target(jsonb,text) from public,anon,authenticated;

update public.caleris_career_objective_catalog
set target_definition=target_definition||jsonb_build_object(
  'configuration_status','ready','target_strategy','adaptive_context_delta',
  'source_version','career-objective-target-v2','context_adaptive',true,'server_verified',true
),updated_at=now()
where is_active;

create or replace function public.caleris_list_career_objective_catalog()
returns jsonb language plpgsql security definer set search_path=''
as $function$
declare
  v_user uuid:=(select auth.uid()); v_member public.members%rowtype;
  v_team_id uuid; v_season_id uuid; v_result jsonb;
begin
  if v_user is null then raise exception 'Authentication required.'; end if;
  select m.* into v_member from public.profiles p join public.members m on m.id=p.member_id where p.user_id=v_user;
  if not found or v_member.role not in ('Driver','Owner') then raise exception 'Only Driver and Team Owner can list Career Objectives.'; end if;
  if v_member.role='Owner' then
    select t.team_id into v_team_id from public.caleris_team_owner_tenures t
    where t.owner_member_id=v_member.id and t.ended_at is null order by t.started_at desc limit 1;
  else v_team_id:=v_member.team_id; end if;
  select s.id into v_season_id from public.license_seasons s where s.status='active' order by s.starts_on desc limit 1;
  select coalesce(jsonb_agg(to_jsonb(c)||jsonb_build_object(
    'metric_source_available',coalesce((m.snapshot->>'available')::boolean,false),
    'target_preview',t.preview,
    'available',coalesce((m.snapshot->>'available')::boolean,false) and coalesce((t.preview->>'available')::boolean,false),
    'unavailable_reason',case when not coalesce((m.snapshot->>'available')::boolean,false) then m.snapshot->>'reason' else t.preview->>'reason' end,
    'deadline_label',case when c.difficulty='easy' then '3 race rounds' when c.difficulty='normal' then '6 race rounds' else 'End of active season' end
  ) order by c.category,case c.difficulty when 'easy' then 1 when 'normal' then 2 else 3 end),'[]'::jsonb)
  into v_result
  from public.caleris_career_objective_catalog c
  cross join lateral (select private.caleris_read_career_metric(v_member.id,v_team_id,c.source_metric,v_season_id,now()) snapshot) m
  cross join lateral (select private.caleris_build_career_objective_target(m.snapshot,c.difficulty) preview) t
  where c.is_active and c.eligible_role=case when v_member.role='Owner' then 'Team Owner' else 'Driver' end;
  return v_result;
end;
$function$;
revoke all on function public.caleris_list_career_objective_catalog() from public,anon;
grant execute on function public.caleris_list_career_objective_catalog() to authenticated;

create or replace function public.caleris_select_career_objective(p_catalog_id uuid,p_deadline timestamptz default null)
returns uuid language plpgsql security definer set search_path=''
as $function$
declare
  v_user uuid:=(select auth.uid()); v_member public.members%rowtype; v_catalog public.caleris_career_objective_catalog%rowtype;
  v_team_id uuid; v_season_id uuid; v_season_end date; v_division_key text; v_division_id uuid;
  v_metric jsonb; v_target jsonb; v_deadline timestamptz; v_rounds integer; v_active integer; v_id uuid;
begin
  if v_user is null then raise exception 'Authentication required.'; end if;
  select m.* into v_member from public.profiles p join public.members m on m.id=p.member_id where p.user_id=v_user;
  if not found or v_member.role not in ('Driver','Owner') then raise exception 'Only Driver and Team Owner can select Career Objectives.'; end if;
  select c.* into v_catalog from public.caleris_career_objective_catalog c where c.id=p_catalog_id and c.is_active;
  if not found then raise exception 'Career Objective catalog entry is unavailable.'; end if;
  if v_catalog.eligible_role<>(case when v_member.role='Owner' then 'Team Owner' else 'Driver' end) then raise exception 'Career Objective is not available for this role.'; end if;
  if v_member.role='Owner' then
    select t.team_id into v_team_id from public.caleris_team_owner_tenures t where t.owner_member_id=v_member.id and t.ended_at is null order by t.started_at desc limit 1;
  else v_team_id:=v_member.team_id; end if;
  select s.id,s.ends_on into v_season_id,v_season_end from public.license_seasons s where s.status='active' order by s.starts_on desc limit 1;
  if v_season_id is null then raise exception 'No active season is available.'; end if;
  select t.division_key into v_division_key from public.teams t where t.id=v_team_id;
  if v_division_key is null then raise exception 'An active team division is required for this objective.'; end if;
  select d.id into v_division_id from public.license_season_divisions d where d.season_id=v_season_id and d.division_key=v_division_key;
  if v_division_id is null then raise exception 'The active team division is not scheduled in this season.'; end if;
  v_metric:=private.caleris_read_career_metric(v_member.id,v_team_id,v_catalog.source_metric,v_season_id,now());
  v_target:=private.caleris_build_career_objective_target(v_metric,v_catalog.difficulty);
  if coalesce((v_target->>'available')::boolean,false) is not true then raise exception 'Career Objective is unavailable: %',coalesce(v_target->>'reason','target_not_available'); end if;
  if v_catalog.difficulty in ('easy','normal') then
    v_rounds:=case v_catalog.difficulty when 'easy' then 3 else 6 end;
    select x.race_starts_at into v_deadline from (
      select r.race_starts_at,row_number() over(order by r.round_number,r.race_starts_at) rn
      from public.license_rounds r where r.season_division_id=v_division_id and r.race_lifecycle_status<>'completed' and r.race_starts_at is not null
    ) x where x.rn=v_rounds;
    if v_deadline is null then raise exception 'The active calendar does not contain enough upcoming race rounds for this objective.'; end if;
  else v_deadline:=v_season_end::timestamptz+interval '1 day'-interval '1 second'; end if;
  select count(*)::integer into v_active from public.caleris_career_objectives o where o.owner_member_id=v_member.id and o.status='active';
  if v_active>=3 then raise exception 'Maximum three active Career Objectives allowed.'; end if;
  insert into public.caleris_career_objectives(owner_member_id,eligible_role,catalog_id,season_id,status,deadline,progress_snapshot)
  values(v_member.id,v_catalog.eligible_role,v_catalog.id,v_season_id,'active',v_deadline,jsonb_build_object(
    'metric_key',v_catalog.source_metric,'baseline_value',v_target->'baseline_value','target_value',v_target->'target_value',
    'direction',v_target->'direction','unit',v_target->'unit','baseline_sample_size',v_target->'baseline_sample_size',
    'baseline_support',v_target->'baseline_support','current_value',v_target->'baseline_value',
    'progress_pct',0,'verified',false,'metric_source_available',true,'target_version','career-objective-target-v2','selected_at',now()
  )) returning id into v_id;
  insert into public.caleris_career_objective_milestones(objective_id,milestone_code,title,source_metric,target_definition) values
    (v_id,'milestone_1','Progress 1',v_catalog.source_metric,jsonb_build_object('progress_threshold',33.33)),
    (v_id,'milestone_2','Progress 2',v_catalog.source_metric,jsonb_build_object('progress_threshold',66.67)),
    (v_id,'milestone_3','Target achieved',v_catalog.source_metric,jsonb_build_object('progress_threshold',100));
  insert into public.caleris_career_management_audit(actor_user_id,actor_member_id,entity_type,entity_id,action,after_state)
  values(v_user,v_member.id,'career_objective',v_id,'objective_selected',jsonb_build_object('catalog_id',v_catalog.id,'deadline',v_deadline,'target_snapshot',v_target));
  return v_id;
end;
$function$;
revoke all on function public.caleris_select_career_objective(uuid,timestamptz) from public,anon;
grant execute on function public.caleris_select_career_objective(uuid,timestamptz) to authenticated;

create or replace function public.caleris_refresh_career_objectives()
returns jsonb language plpgsql security definer set search_path=''
as $function$
declare
  v_user uuid:=(select auth.uid()); v_member_id uuid; v_role text; v_team_id uuid;
  v_obj public.caleris_career_objectives%rowtype; v_cat public.caleris_career_objective_catalog%rowtype;
  v_metric jsonb; v_snap jsonb; v_current numeric; v_base numeric; v_target numeric; v_progress numeric;
  v_direction text; v_done boolean; v_evaluated integer:=0; v_updated integer:=0;
begin
  if v_user is null then raise exception 'Authentication required.'; end if;
  select m.id,m.role,m.team_id into v_member_id,v_role,v_team_id from public.profiles p join public.members m on m.id=p.member_id where p.user_id=v_user;
  if v_member_id is null then raise exception 'Member profile not found.'; end if;
  if v_role='Owner' then select t.team_id into v_team_id from public.caleris_team_owner_tenures t where t.owner_member_id=v_member_id and t.ended_at is null order by t.started_at desc limit 1; end if;
  for v_obj in select o.* from public.caleris_career_objectives o where o.owner_member_id=v_member_id and o.status='active' order by o.selected_at,o.id for update loop
    v_evaluated:=v_evaluated+1;
    select c.* into v_cat from public.caleris_career_objective_catalog c where c.id=v_obj.catalog_id;
    v_metric:=private.caleris_read_career_metric(v_member_id,v_team_id,v_cat.source_metric,v_obj.season_id,v_obj.selected_at);
    v_snap:=coalesce(v_obj.progress_snapshot,'{}'::jsonb);
    v_done:=false;
    if coalesce((v_metric->>'available')::boolean,false) then
      v_current:=nullif(v_metric->>'current_value','')::numeric; v_base:=nullif(v_snap->>'baseline_value','')::numeric;
      v_target:=nullif(v_snap->>'target_value','')::numeric; v_direction:=v_snap->>'direction';
      if v_current is not null and v_base is not null and v_target is not null then
        if v_direction='lower' then
          v_progress:=case when v_base=v_target then 0 else 100*(v_base-v_current)/(v_base-v_target) end; v_done:=v_current<=v_target;
        else
          v_progress:=case when v_target=v_base then 0 else 100*(v_current-v_base)/(v_target-v_base) end; v_done:=v_current>=v_target;
        end if;
        v_progress:=greatest(0,least(100,coalesce(v_progress,0)));
        v_snap:=v_snap||jsonb_build_object('current_value',v_current,'progress_pct',round(v_progress,2),
          'metric_source_available',true,'metric_sample_size',v_metric->'sample_size','metric_support',v_metric->'support',
          'verified',true,'source_version','career-metric-v1','last_verified_at',now());
        update public.caleris_career_objective_milestones
        set completed_at=coalesce(completed_at,now()),progress_snapshot=jsonb_build_object('progress_pct',round(v_progress,2),'verified',true,'verified_at',now())
        where objective_id=v_obj.id and (target_definition->>'progress_threshold')::numeric<=v_progress and completed_at is null;
        if v_done then
          update public.caleris_career_objectives set status='completed',completed_at=coalesce(completed_at,now()),
            progress_snapshot=v_snap||jsonb_build_object('progress_pct',100,'verified',true),updated_at=now() where id=v_obj.id;
          insert into public.caleris_career_history_events(member_id,team_id,season_id,event_type,source_table,source_id,visibility,summary,details,occurred_at)
          values(v_member_id,v_team_id,v_obj.season_id,'objective_completed','caleris_career_objectives',v_obj.id,'private',
            'Career Objective completed: '||v_cat.title,jsonb_build_object('objective_id',v_obj.id,'catalog_code',v_cat.objective_code,'verified',true,'target_version','career-objective-target-v2'),now());
          insert into public.caleris_career_management_audit(actor_user_id,actor_member_id,entity_type,entity_id,action,before_state,after_state)
          values(v_user,v_member_id,'career_objective',v_obj.id,'objective_completed',to_jsonb(v_obj),jsonb_build_object('status','completed','progress_snapshot',v_snap));
          v_updated:=v_updated+1;
        elsif v_obj.progress_snapshot is distinct from v_snap then
          update public.caleris_career_objectives set progress_snapshot=v_snap,updated_at=now() where id=v_obj.id;
          v_updated:=v_updated+1;
        end if;
      end if;
    else
      v_snap:=v_snap||jsonb_build_object('metric_source_available',false,'metric_source_reason',v_metric->>'reason','verified',false,'last_checked_at',now());
      update public.caleris_career_objectives set progress_snapshot=v_snap,updated_at=now() where id=v_obj.id;
      v_updated:=v_updated+1;
    end if;
    if not v_done and v_obj.deadline<now() then
      update public.caleris_career_objectives set status='expired',updated_at=now(),progress_snapshot=v_snap||jsonb_build_object('expired_at',now()) where id=v_obj.id;
      insert into public.caleris_career_management_audit(actor_user_id,actor_member_id,entity_type,entity_id,action,before_state,after_state)
      values(v_user,v_member_id,'career_objective',v_obj.id,'objective_expired',to_jsonb(v_obj),jsonb_build_object('status','expired'));
      v_updated:=v_updated+1;
    end if;
  end loop;
  return jsonb_build_object('evaluated_count',v_evaluated,'updated_count',v_updated);
end;
$function$;
revoke all on function public.caleris_refresh_career_objectives() from public,anon;
grant execute on function public.caleris_refresh_career_objectives() to authenticated;

commit;
