-- Append-only audit for every Personality evidence ledger insertion, correction, and removal.
begin;

create table if not exists private.caleris_driver_personality_evidence_audit_v1 (
  id uuid primary key default gen_random_uuid(),
  member_id uuid not null,
  trait_key text not null,
  source_type text not null,
  source_ref uuid not null,
  action text not null check (action in ('inserted','corrected','deactivated','deleted')),
  previous_evidence jsonb,
  new_evidence jsonb,
  evaluation_version text not null,
  created_at timestamptz not null default now()
);

create index if not exists caleris_personality_evidence_audit_member_created_idx
  on private.caleris_driver_personality_evidence_audit_v1(member_id,created_at desc);

revoke all on table private.caleris_driver_personality_evidence_audit_v1 from public,anon,authenticated;

create or replace function private.caleris_personality_evidence_ledger_audit_v1()
returns trigger
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_previous jsonb;
  v_next jsonb;
  v_action text;
  v_row jsonb;
begin
  if tg_op='INSERT' then
    v_row:=to_jsonb(new);
    v_action:='inserted';
    insert into private.caleris_driver_personality_evidence_audit_v1(
      member_id,trait_key,source_type,source_ref,action,
      previous_evidence,new_evidence,evaluation_version
    ) values (
      new.member_id,new.trait_key,new.source_type,new.source_ref,v_action,
      null,v_row,new.evaluation_version
    );
    return new;
  elsif tg_op='UPDATE' then
    v_previous:=to_jsonb(old);
    v_next:=to_jsonb(new);
    v_action:=case
      when old.is_active and not new.is_active then 'deactivated'
      else 'corrected'
    end;
    if v_previous is distinct from v_next then
      insert into private.caleris_driver_personality_evidence_audit_v1(
        member_id,trait_key,source_type,source_ref,action,
        previous_evidence,new_evidence,evaluation_version
      ) values (
        new.member_id,new.trait_key,new.source_type,new.source_ref,v_action,
        v_previous,v_next,new.evaluation_version
      );
    end if;
    return new;
  else
    v_row:=to_jsonb(old);
    insert into private.caleris_driver_personality_evidence_audit_v1(
      member_id,trait_key,source_type,source_ref,action,
      previous_evidence,new_evidence,evaluation_version
    ) values (
      old.member_id,old.trait_key,old.source_type,old.source_ref,'deleted',
      v_row,null,old.evaluation_version
    );
    return old;
  end if;
end;
$function$;

revoke all on function private.caleris_personality_evidence_ledger_audit_v1() from public,anon,authenticated;

drop trigger if exists trg_caleris_personality_evidence_audit_v1
  on private.caleris_driver_personality_evidence_ledger_v1;
create trigger trg_caleris_personality_evidence_audit_v1
after insert or update or delete
on private.caleris_driver_personality_evidence_ledger_v1
for each row execute function private.caleris_personality_evidence_ledger_audit_v1();

commit;
