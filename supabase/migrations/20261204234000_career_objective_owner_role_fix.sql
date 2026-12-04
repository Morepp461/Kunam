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
  values(v_member.id,case when v_member.role='Owner' then 'Team Owner' else v_member.role end,v_catalog.id,v_season_id,p_deadline) returning id into v_id;
  insert into public.caleris_career_management_audit(actor_user_id,actor_member_id,entity_type,entity_id,action,after_state)
  values(v_user,v_member.id,'career_objective',v_id,'selected',jsonb_build_object('catalog_id',v_catalog.id,'deadline',p_deadline));
  return v_id;
end; $function$;
