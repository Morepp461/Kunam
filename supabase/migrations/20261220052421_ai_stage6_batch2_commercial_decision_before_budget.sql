begin;

-- An AI Team can reject an offer without sponsor funds being configured.
-- The budget guard applies only after the deterministic decision chooses acceptance.
do $migration$
declare
  v_definition text;
  v_budget_guard text := $guard$
  if v_sponsor.available_budget is null or v_sponsor.available_budget<v_revision.amount then
    return jsonb_build_object('status','skipped','reason','sponsor_budget_insufficient');
  end if;
$guard$;
  v_marker text := $marker$
  end if;

  -- Reuse the canonical contract creator; it validates the open offer and its latest sponsor revision.
$marker$;
  v_replacement text;
begin
  select pg_get_functiondef(
    'private.ai_execute_team_commercial_activity(uuid,uuid,bigint,numeric)'::regprocedure
  ) into v_definition;

  if position(v_budget_guard in v_definition)=0 then
    raise exception 'Stage 6 Batch 2 budget guard insertion point not found.';
  end if;
  if position(v_marker in v_definition)=0 then
    raise exception 'Stage 6 Batch 2 deterministic decision insertion point not found.';
  end if;

  v_definition:=replace(v_definition,v_budget_guard,'');
  v_replacement:='  end if;'||chr(10)||chr(10)||v_budget_guard||chr(10)||
    '  -- Reuse the canonical contract creator; it validates the open offer and its latest sponsor revision.';
  v_definition:=replace(v_definition,v_marker,v_replacement);

  if position('if v_roll>=v_focus_score then' in v_definition)=0
     or position('if v_sponsor.available_budget is null' in v_definition)=0
     or position('if v_roll>=v_focus_score then' in v_definition)>
        position('if v_sponsor.available_budget is null' in v_definition) then
    raise exception 'Stage 6 Batch 2 decision/budget ordering verification failed.';
  end if;

  execute v_definition;
end;
$migration$;

comment on function private.ai_execute_team_commercial_activity(uuid,uuid,bigint,numeric) is
'Stage 6 Batch 2 AI Team sponsorship decisions. Reject decisions are recorded even when sponsor budget is unconfigured; acceptance remains budget-guarded and uses canonical contract/payout records.';

commit;
