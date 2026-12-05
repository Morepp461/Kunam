-- Replace deprecated auth.role() helper with the signed JWT role claim.
create or replace function public.caleris_get_driver_mentality_modifier(p_member_id uuid)
returns jsonb
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_actor_member uuid;
  v_state public.caleris_driver_mentality_states%rowtype;
  v_jwt_role text:=coalesce(current_setting('request.jwt.claim.role',true),'');
begin
  if p_member_id is null then raise exception 'Driver member id is required.'; end if;
  if auth.uid() is null then
    if v_jwt_role<>'service_role' then raise exception 'Service role required.'; end if;
  else
    v_actor_member:=public.caleris_current_member_id();
    if v_actor_member is distinct from p_member_id then
      raise exception 'Only the driver can read their own Mentality modifier.';
    end if;
  end if;

  select * into v_state from public.caleris_driver_mentality_states s where s.member_id=p_member_id;
  if not found then return jsonb_build_object('available',false,'reason','mentality_state_unavailable'); end if;
  return jsonb_build_object(
    'available',true,'overall_score',v_state.overall_score,
    'modifier_pct',private.caleris_driver_mentality_modifier(p_member_id),
    'evaluation_version',v_state.evaluation_version
  );
end;
$function$;
revoke all on function public.caleris_get_driver_mentality_modifier(uuid) from public,anon;
grant execute on function public.caleris_get_driver_mentality_modifier(uuid) to authenticated,service_role;