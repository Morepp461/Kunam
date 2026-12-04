CREATE OR REPLACE FUNCTION public.caleris_create_management_plan(p_horizon text, p_title text, p_description text, p_priority text, p_deadline timestamp with time zone, p_milestones jsonb DEFAULT '[]'::jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_user uuid := (select auth.uid());
  v_member public.members%rowtype;
  v_plan_id uuid;
  v_season_id uuid;
  v_season_end date;
  v_item jsonb;
begin
  if v_user is null then raise exception 'Authentication required.'; end if;
  select m.* into v_member from public.profiles p join public.members m on m.id=p.member_id where p.user_id=v_user;
  if not found or v_member.role not in ('Driver','Owner') then raise exception 'Only Driver and Team Owner can create plans.'; end if;
  if v_member.role='Owner' and not exists(select 1 from public.caleris_team_owner_tenures t where t.owner_member_id=v_member.id and t.ended_at is null) then raise exception 'Active Team Owner tenure required.'; end if;
  if p_horizon not in ('short_term','long_term') or p_priority not in ('critical','high','medium','low') then raise exception 'Invalid plan options.'; end if;
  if p_deadline is null or p_deadline<=now() then raise exception 'Deadline must be in the future.'; end if;
  if length(trim(coalesce(p_title,''))) not between 1 and 120 or length(coalesce(p_description,''))>2000 then raise exception 'Invalid plan title or description.'; end if;
  if jsonb_typeof(coalesce(p_milestones,'[]'::jsonb))<>'array' or jsonb_array_length(coalesce(p_milestones,'[]'::jsonb))>30 then raise exception 'Milestones must be an array with at most 30 entries.'; end if;
  perform pg_advisory_xact_lock(hashtextextended(v_member.id::text,0));
  select id,ends_on into v_season_id,v_season_end from public.license_seasons where status='active' order by starts_on desc limit 1;
  if p_horizon='short_term' and (v_season_id is null or p_deadline::date>v_season_end) then
    raise exception 'Short-Term plan deadline must fall within the active season.';
  end if;
  if p_horizon='long_term' and v_season_id is not null and p_deadline::date<=v_season_end then
    raise exception 'Long-Term plan deadline must extend beyond the active season.';
  end if;
  if (select count(*) from public.caleris_management_plans p where p.owner_member_id=v_member.id and p.status not in ('completed','failed','cancelled'))>=3 then
    raise exception 'Maximum 3 active plans per user.';
  end if;
  insert into public.caleris_management_plans(owner_member_id,owner_role,horizon,title,description,priority,deadline,season_id)
  values(v_member.id,case when v_member.role='Owner' then 'Team Owner' else v_member.role end,p_horizon,trim(p_title),coalesce(p_description,''),p_priority,p_deadline,v_season_id) returning id into v_plan_id;
  for v_item in select value from jsonb_array_elements(coalesce(p_milestones,'[]'::jsonb)) loop
    if length(trim(coalesce(v_item->>'title','')))=0 then raise exception 'Every milestone needs a title.'; end if;
    insert into public.caleris_management_plan_milestones(plan_id,title,deadline)
    values(v_plan_id,trim(v_item->>'title'),nullif(v_item->>'deadline','')::timestamptz);
  end loop;
  insert into public.caleris_career_management_audit(actor_user_id,actor_member_id,entity_type,entity_id,action,after_state)
  values(v_user,v_member.id,'management_plan',v_plan_id,'created',jsonb_build_object('horizon',p_horizon,'title',p_title,'priority',p_priority,'deadline',p_deadline));
  return v_plan_id;
end; $function$
;

CREATE OR REPLACE FUNCTION public.caleris_get_career_management_dashboard()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_user uuid := (select auth.uid());
  v_member public.members%rowtype;
  v_team_id uuid;
  v_result jsonb;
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
  elsif v_member.role='Driver' then
    v_team_id:=v_member.team_id;
  end if;

  select jsonb_build_object(
    'identity',jsonb_build_object('member_id',v_member.id,'role',v_member.role,'team_id',v_team_id,'character_name',v_member.character_name),
    'mentality',(select to_jsonb(x) from public.caleris_driver_mentality_states x where x.member_id=v_member.id),
    'personality',(select to_jsonb(x) from public.caleris_driver_personality_profiles x where x.member_id=v_member.id),
    'rating',(select to_jsonb(x) from public.caleris_driver_ratings x where x.member_id=v_member.id),
    'objectives',coalesce((select jsonb_agg(to_jsonb(o) order by o.deadline) from public.caleris_career_objectives o where o.owner_member_id=v_member.id),'[]'::jsonb),
    'plans',coalesce((select jsonb_agg(to_jsonb(p) order by p.deadline) from public.caleris_management_plans p where p.owner_member_id=v_member.id),'[]'::jsonb),
    'scouting',case when v_member.role='Owner' and v_team_id is not null then
      coalesce((select jsonb_agg(to_jsonb(s) order by s.requested_at desc) from public.caleris_driver_scouting_reports s where s.team_id=v_team_id),'[]'::jsonb)
      else '[]'::jsonb end,
    'rivalries',coalesce((select jsonb_agg(to_jsonb(r)) from public.caleris_rivalries r where exists(select 1 from public.caleris_rivalry_participants p where p.rivalry_id=r.id and (p.member_id=v_member.id or p.team_id=v_team_id))),'[]'::jsonb),
    'rivalry_participants',coalesce((select jsonb_agg(to_jsonb(p)) from public.caleris_rivalry_participants p join public.caleris_rivalries r on r.id=p.rivalry_id where exists(select 1 from public.caleris_rivalry_participants mine where mine.rivalry_id=r.id and (mine.member_id=v_member.id or mine.team_id=v_team_id))),'[]'::jsonb),
    'career_history',coalesce((select jsonb_agg(to_jsonb(h) order by h.occurred_at desc) from (
      select * from public.caleris_career_history_events h
      where h.member_id=v_member.id and h.visibility in ('private','team','public')
      order by h.occurred_at desc limit 100
    ) h),'[]'::jsonb),
    'active_objective_count',(select count(*) from public.caleris_career_objectives o where o.owner_member_id=v_member.id and o.status='active'),
    'active_plan_count',(select count(*) from public.caleris_management_plans p where p.owner_member_id=v_member.id and p.status not in ('completed','failed','cancelled')),
    'active_scouting_count',case when v_member.role='Owner' and v_team_id is not null then
      (select count(*) from public.caleris_driver_scouting_reports s where s.team_id=v_team_id and s.status in ('pending','in_progress')) else 0 end
  ) into v_result;
  return v_result;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.caleris_list_career_objective_catalog()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_user uuid := (select auth.uid()); v_role text; v_result jsonb;
begin
  if v_user is null then raise exception 'Authentication required.'; end if;
  select case when m.role='Owner' then 'Team Owner' else m.role end into v_role from public.profiles p join public.members m on m.id=p.member_id where p.user_id=v_user;
  if v_role not in ('Driver','Team Owner') then raise exception 'Role is not eligible for career objectives.'; end if;
  select coalesce(jsonb_agg(jsonb_build_object(
    'id',c.id,'objective_code',c.objective_code,'eligible_role',c.eligible_role,'category',c.category,
    'difficulty',c.difficulty,'title',c.title,'description',c.description,'source_metric',c.source_metric,
    'target_definition',c.target_definition,'reward_definition',c.reward_definition
  ) order by c.difficulty,c.category,c.title),'[]'::jsonb) into v_result
  from public.caleris_career_objective_catalog c where c.eligible_role=v_role and c.is_active;
  return v_result;
end; $function$
;

CREATE OR REPLACE FUNCTION public.caleris_select_career_objective(p_catalog_id uuid, p_deadline timestamp with time zone)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_user uuid := (select auth.uid());
  v_member public.members%rowtype;
  v_catalog public.caleris_career_objective_catalog%rowtype;
  v_id uuid;
  v_season_id uuid;
begin
  if v_user is null then raise exception 'Authentication required.'; end if;
  select m.* into v_member from public.profiles p join public.members m on m.id=p.member_id where p.user_id=v_user;
  if not found or v_member.role not in ('Driver','Owner') then raise exception 'Only Driver and Team Owner can select objectives.'; end if;
  if v_member.role='Owner' and not exists(select 1 from public.caleris_team_owner_tenures t where t.owner_member_id=v_member.id and t.ended_at is null) then raise exception 'Active Team Owner tenure required.'; end if;
  select * into v_catalog from public.caleris_career_objective_catalog c where c.id=p_catalog_id and c.is_active and c.eligible_role=case when v_member.role='Owner' then 'Team Owner' else v_member.role end;
  if not found then raise exception 'Objective is unavailable for this role.'; end if;
  if p_deadline is null or p_deadline<=now() then raise exception 'Deadline must be in the future.'; end if;
  perform pg_advisory_xact_lock(hashtextextended(v_member.id::text,0));
  if (select count(*) from public.caleris_career_objectives o where o.owner_member_id=v_member.id and o.status='active')>=3 then raise exception 'Maximum 3 active objectives per user.'; end if;
  select id into v_season_id from public.license_seasons where status='active' order by starts_on desc limit 1;
  insert into public.caleris_career_objectives(owner_member_id,eligible_role,catalog_id,season_id,deadline)
  values(v_member.id,v_member.role,v_catalog.id,v_season_id,p_deadline) returning id into v_id;
  insert into public.caleris_career_management_audit(actor_user_id,actor_member_id,entity_type,entity_id,action,after_state)
  values(v_user,v_member.id,'career_objective',v_id,'selected',jsonb_build_object('catalog_id',v_catalog.id,'deadline',p_deadline));
  return v_id;
end; $function$;
