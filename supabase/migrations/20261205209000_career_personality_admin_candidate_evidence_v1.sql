-- Expose pre-publication evidence readiness and candidate calculations to Admin only.
begin;

create or replace function public.admin_get_personality_audit(p_member_id uuid)
returns jsonb
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_user uuid:=(select auth.uid());
  v_result jsonb;
begin
  if v_user is null or not exists(
    select 1 from public.site_admins a where a.user_id=v_user
  ) then
    raise exception 'Akses administrator diperlukan.';
  end if;
  if not exists(select 1 from public.members m where m.id=p_member_id and m.role='Driver') then
    raise exception 'Driver tidak ditemukan.';
  end if;

  select jsonb_build_object(
    'profile',(select to_jsonb(p) from public.caleris_driver_personality_profiles p where p.member_id=p_member_id),
    'state',(select to_jsonb(s) from private.caleris_driver_personality_state_v1 s where s.member_id=p_member_id),
    'readiness',private.caleris_evaluate_driver_personality_v1(p_member_id),
    'candidate_evidence',coalesce((
      select jsonb_agg(to_jsonb(e) order by e.occurred_at desc)
      from (
        select * from private.caleris_driver_personality_evidence_v1(p_member_id)
        order by occurred_at desc
        limit 300
      ) e
    ),'[]'::jsonb),
    'evidence',coalesce((select jsonb_agg(to_jsonb(e) order by e.occurred_at desc)
      from private.caleris_driver_personality_evidence_ledger_v1 e where e.member_id=p_member_id),'[]'::jsonb),
    'evidence_audit',coalesce((select jsonb_agg(to_jsonb(a) order by a.created_at desc)
      from (select * from private.caleris_driver_personality_evidence_audit_v1
        where member_id=p_member_id order by created_at desc limit 200) a),'[]'::jsonb),
    'state_history',coalesce((select jsonb_agg(to_jsonb(a) order by a.created_at desc)
      from (select * from private.caleris_driver_personality_state_audit_v1
        where member_id=p_member_id order by created_at desc limit 100) a),'[]'::jsonb),
    'evaluations',coalesce((select jsonb_agg(to_jsonb(e) order by e.created_at desc)
      from (select * from private.caleris_driver_personality_evaluation_snapshots_v1
        where member_id=p_member_id order by created_at desc limit 100) e),'[]'::jsonb),
    'evidence_rules',(select coalesce(jsonb_agg(to_jsonb(r) order by r.rule_key),'[]'::jsonb)
      from private.caleris_driver_personality_evidence_rules_v1 r),
    'archetype_weights',(select coalesce(jsonb_agg(to_jsonb(w) order by w.archetype_order,w.trait_key),'[]'::jsonb)
      from private.caleris_driver_personality_archetype_weights_v1 w)
  ) into v_result;
  return v_result;
end;
$function$;

revoke all on function public.admin_get_personality_audit(uuid) from public,anon;
grant execute on function public.admin_get_personality_audit(uuid) to authenticated;

commit;
