begin;

-- Ensure each Team activity starts with an isolated risk decision context.
do $migration$
declare
  v_definition text;
  v_old text:='v_status:=''started'';v_reason:=null;v_action_result:=null;v_contract_id:=null;';
  v_new text:='v_status:=''started'';v_reason:=null;v_action_result:=null;v_contract_id:=null;v_risk_policy:=null;v_risk_result:=null;v_risk_exposure:=0;';
begin
  select pg_get_functiondef('public.admin_run_ai_population_simulation(uuid)'::regprocedure)
    into v_definition;
  if position(v_new in v_definition)>0 then return; end if;
  if position(v_old in v_definition)=0 then
    raise exception 'Stage 6 Batch 3 per-activity risk state insertion point not found.';
  end if;
  v_definition:=replace(v_definition,v_old,v_new);
  execute v_definition;
end;
$migration$;

commit;
