create or replace function public.caleris_list_career_objective_catalog()
returns jsonb language plpgsql security definer set search_path='' as $function$
declare v_user uuid := (select auth.uid()); v_role text; v_result jsonb;
begin
  if v_user is null then raise exception 'Authentication required.'; end if;
  select m.role into v_role from public.profiles p join public.members m on m.id=p.member_id where p.user_id=v_user;
  if v_role not in ('Driver','Team Owner') then raise exception 'Role is not eligible for career objectives.'; end if;
  select coalesce(jsonb_agg(jsonb_build_object(
    'id',c.id,'objective_code',c.objective_code,'eligible_role',c.eligible_role,'category',c.category,
    'difficulty',c.difficulty,'title',c.title,'description',c.description,'source_metric',c.source_metric,
    'target_definition',c.target_definition,'reward_definition',c.reward_definition
  ) order by c.difficulty,c.category,c.title),'[]'::jsonb) into v_result
  from public.caleris_career_objective_catalog c where c.eligible_role=v_role and c.is_active;
  return v_result;
end; $function$;

create or replace function public.caleris_update_management_plan_progress(
  p_plan_id uuid,
  p_status text,
  p_progress_snapshot jsonb,
  p_evaluation_note text default null
) returns void language plpgsql security definer set search_path='' as $function$
declare v_user uuid := (select auth.uid()); v_member_id uuid; v_before jsonb;
begin
  if v_user is null then raise exception 'Authentication required.'; end if;
  select m.id into v_member_id from public.profiles p join public.members m on m.id=p.member_id where p.user_id=v_user;
  if p_status not in ('not_started','in_progress','on_track','at_risk','completed','failed') then raise exception 'Invalid plan status.'; end if;
  if jsonb_typeof(coalesce(p_progress_snapshot,'{}'::jsonb))<>'object' then raise exception 'Progress snapshot must be an object.'; end if;
  if length(coalesce(p_evaluation_note,''))>1000 then raise exception 'Evaluation note is too long.'; end if;
  select to_jsonb(p) into v_before from public.caleris_management_plans p
  where p.id=p_plan_id and p.owner_member_id=v_member_id and p.status not in ('cancelled','completed','failed') for update;
  if v_before is null then raise exception 'Editable plan not found.'; end if;
  update public.caleris_management_plans
  set status=p_status,progress_snapshot=coalesce(p_progress_snapshot,'{}'::jsonb),
      evaluation_note=nullif(trim(p_evaluation_note),''),updated_at=now(),
      completed_at=case when p_status='completed' then now() else null end
  where id=p_plan_id;
  insert into public.caleris_career_management_audit(actor_user_id,actor_member_id,entity_type,entity_id,action,before_state,after_state)
  values(v_user,v_member_id,'management_plan',p_plan_id,'progress_updated',v_before,
    jsonb_build_object('status',p_status,'progress_snapshot',p_progress_snapshot,'evaluation_note',p_evaluation_note));
end; $function$;

revoke all on function public.caleris_list_career_objective_catalog() from public,anon;
revoke all on function public.caleris_update_management_plan_progress(uuid,text,jsonb,text) from public,anon;
grant execute on function public.caleris_list_career_objective_catalog() to authenticated;
grant execute on function public.caleris_update_management_plan_progress(uuid,text,jsonb,text) to authenticated;
