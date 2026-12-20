-- Ensure the simulation records immediate AI HQ maintenance as a completed activity.
do $migration$
declare
 v_definition text;
 v_old text := $old$if v_action_result->>'status'='started' then v_status:='started';else v_status:='skipped';v_reason:=coalesce(v_action_result->>'reason','hq_project_not_started');end if;$old$;
 v_new text := $new$if v_action_result->>'status'='started' then v_status:='started';elsif v_action_result->>'status'='maintained' then v_status:='completed';else v_status:='skipped';v_reason:=coalesce(v_action_result->>'reason','hq_project_not_started');end if;$new$;
begin
 select pg_get_functiondef('public.admin_run_ai_population_simulation(uuid)'::regprocedure) into v_definition;
 if position(v_new in v_definition)>0 then return; end if;
 if position(v_old in v_definition)=0 then raise exception 'Stage 6 HQ maintenance status migration guard failed: insertion point not found.'; end if;
 v_definition:=replace(v_definition,v_old,v_new);
 if position(v_new in v_definition)=0 then raise exception 'Stage 6 HQ maintenance status migration guard failed: status branch not updated.'; end if;
 execute v_definition;
end;
$migration$;
