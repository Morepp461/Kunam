create or replace function public.caleris_create_management_plan(
  p_horizon text,p_title text,p_description text,p_priority text,p_deadline timestamptz,p_milestones jsonb default '[]'::jsonb
) returns uuid language plpgsql security definer set search_path='' as $function$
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
  if not found or v_member.role not in ('Driver','Team Owner') then raise exception 'Only Driver and Team Owner can create plans.'; end if;
  if v_member.role='Team Owner' and not exists(select 1 from public.caleris_team_owner_tenures t where t.owner_member_id=v_member.id and t.ended_at is null) then raise exception 'Active Team Owner tenure required.'; end if;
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
  values(v_member.id,v_member.role,p_horizon,trim(p_title),coalesce(p_description,''),p_priority,p_deadline,v_season_id) returning id into v_plan_id;
  for v_item in select value from jsonb_array_elements(coalesce(p_milestones,'[]'::jsonb)) loop
    if length(trim(coalesce(v_item->>'title','')))=0 then raise exception 'Every milestone needs a title.'; end if;
    insert into public.caleris_management_plan_milestones(plan_id,title,deadline)
    values(v_plan_id,trim(v_item->>'title'),nullif(v_item->>'deadline','')::timestamptz);
  end loop;
  insert into public.caleris_career_management_audit(actor_user_id,actor_member_id,entity_type,entity_id,action,after_state)
  values(v_user,v_member.id,'management_plan',v_plan_id,'created',jsonb_build_object('horizon',p_horizon,'title',p_title,'priority',p_priority,'deadline',p_deadline));
  return v_plan_id;
end; $function$;

create or replace function public.caleris_select_career_objective(p_catalog_id uuid,p_deadline timestamptz)
returns uuid language plpgsql security definer set search_path='' as $function$
declare
  v_user uuid := (select auth.uid());
  v_member public.members%rowtype;
  v_catalog public.caleris_career_objective_catalog%rowtype;
  v_id uuid;
  v_season_id uuid;
begin
  if v_user is null then raise exception 'Authentication required.'; end if;
  select m.* into v_member from public.profiles p join public.members m on m.id=p.member_id where p.user_id=v_user;
  if not found or v_member.role not in ('Driver','Team Owner') then raise exception 'Only Driver and Team Owner can select objectives.'; end if;
  if v_member.role='Team Owner' and not exists(select 1 from public.caleris_team_owner_tenures t where t.owner_member_id=v_member.id and t.ended_at is null) then raise exception 'Active Team Owner tenure required.'; end if;
  select * into v_catalog from public.caleris_career_objective_catalog c where c.id=p_catalog_id and c.is_active and c.eligible_role=v_member.role;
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
