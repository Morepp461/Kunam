-- Make Personality snapshot restoration include the exact evidence-ledger state at the selected snapshot.
begin;

create or replace function private.caleris_restore_driver_personality_state_v1(
  p_member_id uuid,
  p_snapshot_id uuid,
  p_reason text
)
returns jsonb
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_snapshot jsonb;
  v_snapshot_at timestamptz;
  v_old_state private.caleris_driver_personality_state_v1%rowtype;
  v_had_state boolean:=false;
  v_current jsonb;
  v_baseline jsonb;
  v_opening jsonb;
  v_delta jsonb;
  v_season_id uuid;
  v_version text;
  v_ready boolean;
  v_confidence numeric(5,2);
  v_evidence_count integer;
  v_source_group_count integer;
  v_trait_coverage integer;
  v_active_traits text[];
  v_archetype_result jsonb;
  v_archetype text;
  v_key text;
  v_old_score numeric;
  v_new_score numeric;
begin
  if nullif(btrim(p_reason),'') is null then
    raise exception 'A restore reason is required.';
  end if;

  select a.new_state,a.created_at
  into v_snapshot,v_snapshot_at
  from private.caleris_driver_personality_state_audit_v1 a
  where a.id=p_snapshot_id
    and a.member_id=p_member_id
    and a.action='updated'
    and a.new_state is not null
    and a.evaluation_version='personality-v1.0.0';

  if v_snapshot is null then
    raise exception 'Restorable Personality state snapshot not found for this Driver and formula version.';
  end if;

  select * into v_old_state
  from private.caleris_driver_personality_state_v1
  where member_id=p_member_id;
  v_had_state:=found;

  v_current:=v_snapshot->'current_traits';
  v_baseline:=v_snapshot->'baseline_traits';
  v_opening:=v_snapshot->'season_opening_traits';
  v_delta:=v_snapshot->'season_delta';
  v_season_id:=nullif(v_snapshot->>'current_season_id','')::uuid;
  v_version:=coalesce(v_snapshot->>'evaluation_version','personality-v1.0.0');
  v_ready:=coalesce((v_snapshot->>'is_ready')::boolean,false);
  v_confidence:=coalesce((v_snapshot->>'confidence_score')::numeric,0);
  v_evidence_count:=coalesce((v_snapshot->>'evidence_count')::integer,0);
  v_source_group_count:=coalesce((v_snapshot->>'source_group_count')::integer,0);
  v_trait_coverage:=coalesce((v_snapshot->>'trait_coverage')::integer,0);

  if v_current is null or v_baseline is null or v_opening is null or v_delta is null then
    raise exception 'Selected snapshot does not contain a complete Personality state.';
  end if;

  -- Rebuild the ledger exactly as it existed at the selected state snapshot.
  delete from private.caleris_driver_personality_evidence_ledger_v1
  where member_id=p_member_id and evaluation_version=v_version;

  with latest_evidence as (
    select distinct on (a.trait_key,a.source_type,a.source_ref)
      a.action,a.new_evidence
    from private.caleris_driver_personality_evidence_audit_v1 a
    where a.member_id=p_member_id
      and a.evaluation_version=v_version
      and a.created_at<=v_snapshot_at
    order by a.trait_key,a.source_type,a.source_ref,a.created_at desc,a.id desc
  )
  insert into private.caleris_driver_personality_evidence_ledger_v1(
    member_id,trait_key,source_type,source_ref,source_table,source_group,
    evidence_score,evidence_weight,occurred_at,season_id,is_initial,
    evolution_delta,is_active,evaluation_version,created_at,updated_at
  )
  select
    (e.new_evidence->>'member_id')::uuid,
    e.new_evidence->>'trait_key',
    e.new_evidence->>'source_type',
    (e.new_evidence->>'source_ref')::uuid,
    e.new_evidence->>'source_table',
    e.new_evidence->>'source_group',
    (e.new_evidence->>'evidence_score')::numeric,
    (e.new_evidence->>'evidence_weight')::numeric,
    (e.new_evidence->>'occurred_at')::timestamptz,
    nullif(e.new_evidence->>'season_id','')::uuid,
    (e.new_evidence->>'is_initial')::boolean,
    coalesce((e.new_evidence->>'evolution_delta')::numeric,0),
    coalesce((e.new_evidence->>'is_active')::boolean,true),
    e.new_evidence->>'evaluation_version',
    coalesce((e.new_evidence->>'created_at')::timestamptz,now()),
    coalesce((e.new_evidence->>'updated_at')::timestamptz,now())
  from latest_evidence e
  where e.action<>'deleted' and e.new_evidence is not null;

  insert into private.caleris_driver_personality_state_v1(
    member_id,initialized_at,baseline_traits,current_traits,season_opening_traits,
    season_delta,current_season_id,confidence_score,evidence_count,source_group_count,
    trait_coverage,is_ready,evaluation_version,updated_at
  ) values (
    p_member_id,(v_snapshot->>'initialized_at')::timestamptz,
    v_baseline,v_current,v_opening,v_delta,v_season_id,v_confidence,
    v_evidence_count,v_source_group_count,v_trait_coverage,v_ready,v_version,now()
  )
  on conflict(member_id) do update set
    initialized_at=excluded.initialized_at,
    baseline_traits=excluded.baseline_traits,
    current_traits=excluded.current_traits,
    season_opening_traits=excluded.season_opening_traits,
    season_delta=excluded.season_delta,
    current_season_id=excluded.current_season_id,
    confidence_score=excluded.confidence_score,
    evidence_count=excluded.evidence_count,
    source_group_count=excluded.source_group_count,
    trait_coverage=excluded.trait_coverage,
    is_ready=excluded.is_ready,
    evaluation_version=excluded.evaluation_version,
    updated_at=now();

  v_active_traits:=private.caleris_personality_active_traits_v1(v_current);
  v_archetype_result:=private.caleris_personality_archetype_v1(v_current);
  v_archetype:=coalesce(v_archetype_result->>'archetype','Undetermined');

  if v_ready then
    insert into public.caleris_driver_personality_profiles(
      member_id,archetype,traits,last_evaluated_at,updated_at,
      active_traits,evaluation_version,confidence_score,evaluated_season_id
    ) values (
      p_member_id,v_archetype,v_current,now(),now(),v_active_traits,
      v_version,v_confidence,v_season_id
    )
    on conflict(member_id) do update set
      archetype=excluded.archetype,traits=excluded.traits,
      last_evaluated_at=excluded.last_evaluated_at,updated_at=excluded.updated_at,
      active_traits=excluded.active_traits,evaluation_version=excluded.evaluation_version,
      confidence_score=excluded.confidence_score,evaluated_season_id=excluded.evaluated_season_id;
  else
    delete from public.caleris_driver_personality_profiles where member_id=p_member_id;
  end if;

  for v_key in select key from jsonb_each(v_current) order by key loop
    v_old_score:=case when not v_had_state then null else (v_old_state.current_traits->>v_key)::numeric end;
    v_new_score:=(v_current->>v_key)::numeric;
    if v_old_score is distinct from v_new_score then
      insert into public.caleris_driver_personality_events(
        member_id,trait_key,previous_value,new_value,source_type,source_ref,reason,metadata
      ) values (
        p_member_id,v_key,
        case when v_old_score is null then null else to_jsonb(v_old_score) end,
        to_jsonb(v_new_score),'personality_snapshot_restore',p_snapshot_id,
        left(btrim(p_reason),500),
        jsonb_build_object(
          'evaluation_version',v_version,'restored_snapshot_id',p_snapshot_id,
          'season_id',v_season_id,'active_traits',v_active_traits,'archetype',v_archetype,
          'confidence_score',v_confidence,'evidence_ledger_restored_at',now()
        )
      );
    end if;
  end loop;

  insert into private.caleris_driver_personality_evaluation_snapshots_v1(
    member_id,evaluation_version,reason,evaluation_payload
  ) values (
    p_member_id,v_version,'admin_snapshot_restore',
    v_snapshot||jsonb_build_object('restore_reason',btrim(p_reason),'restored_snapshot_id',p_snapshot_id)
  );

  return jsonb_build_object(
    'restored',true,'available',v_ready,'archetype',case when v_ready then v_archetype else null end,
    'active_traits',case when v_ready then to_jsonb(v_active_traits) else '[]'::jsonb end,
    'evaluation_version',v_version
  );
end;
$function$;

revoke all on function private.caleris_restore_driver_personality_state_v1(uuid,uuid,text) from public,anon,authenticated;
grant execute on function private.caleris_restore_driver_personality_state_v1(uuid,uuid,text) to service_role;

commit;
