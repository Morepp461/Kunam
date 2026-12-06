-- Prevent repeated status reads from creating duplicate Personality snapshots/audit rows.
begin;

create or replace function private.caleris_personality_state_audit_trigger_v1()
returns trigger
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_sequence bigint;
begin
  select coalesce(max(a.audit_sequence),0) into v_sequence
  from private.caleris_driver_personality_evidence_audit_v1 a
  where a.member_id=case when tg_op='DELETE' then old.member_id else new.member_id end;

  if tg_op='INSERT' then
    insert into private.caleris_driver_personality_state_audit_v1(
      member_id,action,previous_state,new_state,evaluation_version,evidence_audit_sequence
    ) values (
      new.member_id,'initialized',null,to_jsonb(new),new.evaluation_version,v_sequence
    );
    return new;
  elsif tg_op='UPDATE' then
    -- updated_at alone is not a new state version.
    if (to_jsonb(old)-'updated_at') is distinct from (to_jsonb(new)-'updated_at') then
      insert into private.caleris_driver_personality_state_audit_v1(
        member_id,action,previous_state,new_state,evaluation_version,evidence_audit_sequence
      ) values (
        new.member_id,'updated',to_jsonb(old),to_jsonb(new),new.evaluation_version,v_sequence
      );
    end if;
    return new;
  else
    insert into private.caleris_driver_personality_state_audit_v1(
      member_id,action,previous_state,new_state,evaluation_version,evidence_audit_sequence
    ) values (
      old.member_id,'deleted',to_jsonb(old),null,old.evaluation_version,v_sequence
    );
    return old;
  end if;
end;
$function$;

create or replace function private.caleris_personality_dedupe_evaluation_snapshot_v1()
returns trigger
language plpgsql
security definer
set search_path=''
as $function$
begin
  if exists(
    select 1
    from private.caleris_driver_personality_evaluation_snapshots_v1 s
    where s.member_id=new.member_id
      and s.evaluation_version=new.evaluation_version
      and s.reason=new.reason
      and s.evaluation_payload=new.evaluation_payload
  ) then
    return null;
  end if;
  return new;
end;
$function$;

revoke all on function private.caleris_personality_dedupe_evaluation_snapshot_v1() from public,anon,authenticated;

drop trigger if exists trg_caleris_personality_snapshot_dedupe_v1
  on private.caleris_driver_personality_evaluation_snapshots_v1;
create trigger trg_caleris_personality_snapshot_dedupe_v1
before insert on private.caleris_driver_personality_evaluation_snapshots_v1
for each row execute function private.caleris_personality_dedupe_evaluation_snapshot_v1();

commit;
