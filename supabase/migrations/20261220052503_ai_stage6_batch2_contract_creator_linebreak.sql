begin;

-- Keep the canonical contract call outside the SQL comment after the budget-order patch.
do $migration$
declare
  v_definition text;
  v_old text := '-- Reuse the canonical contract creator; it validates the open offer and its latest sponsor revision.  v_contract_id:=private.create_sponsorship_contract_from_offer(v_offer.id);';
  v_new text := '-- Reuse the canonical contract creator; it validates the open offer and its latest sponsor revision.'||chr(10)||
    '  v_contract_id:=private.create_sponsorship_contract_from_offer(v_offer.id);';
begin
  select pg_get_functiondef(
    'private.ai_execute_team_commercial_activity(uuid,uuid,bigint,numeric)'::regprocedure
  ) into v_definition;

  if position(v_new in v_definition)>0 then
    return;
  end if;
  if position(v_old in v_definition)=0 then
    raise exception 'Stage 6 Batch 2 contract creator call insertion point not found.';
  end if;

  v_definition:=replace(v_definition,v_old,v_new);
  if position(v_new in v_definition)=0 then
    raise exception 'Stage 6 Batch 2 contract creator call line break verification failed.';
  end if;
  execute v_definition;
end;
$migration$;

commit;
