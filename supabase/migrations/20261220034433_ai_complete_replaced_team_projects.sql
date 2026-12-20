-- Resolve already-paid AI projects even if an AI Team was replaced/bankrupted while work was in flight.
create or replace function private.ai_complete_due_team_projects()
returns integer language plpgsql security definer set search_path=''
as $function$
declare
 v_job public.caleris_team_development_jobs%rowtype;
 v_project public.caleris_team_hq_projects%rowtype;
 v_count integer:=0; v_now timestamptz:=clock_timestamp(); v_error text;
begin
 for v_job in
  select j.* from public.caleris_team_development_jobs j
  join public.caleris_ai_teams ai on ai.team_id=j.team_id
  where j.status='running' and j.completes_at<=v_now order by j.completes_at,j.id for update of j skip locked
 loop
  begin
   update public.caleris_team_development_parts set current_value=v_job.new_value,updated_at=v_now,updated_by=null
    where team_id=v_job.team_id and part_key=v_job.part_key and current_value=v_job.previous_value;
   if not found then raise exception 'AI Development part value changed outside its job'; end if;
   insert into public.caleris_team_development_part_history(team_id,part_key,previous_value,new_value,tdp_spent,created_by,cash_eur_spent,payment_method,note)
   values(v_job.team_id,v_job.part_key,v_job.previous_value,v_job.new_value,v_job.token_spent,null,
    v_job.cash_eur_spent,v_job.payment_method,'Completed AI Team Development job '||v_job.id::text);
   update public.caleris_team_development_jobs set status='completed',completed_at=v_now where id=v_job.id and status='running';
   if not found then raise exception 'AI Development job state changed during completion'; end if;
   v_count:=v_count+1;
  exception when others then
   get stacked diagnostics v_error=message_text;
   raise warning 'AI Team Development job % remains pending after isolated completion failure: %',v_job.id,v_error;
  end;
 end loop;
 for v_project in
  select p.* from public.caleris_team_hq_projects p
  join public.caleris_ai_teams ai on ai.team_id=p.team_id
  where p.status='in_progress' and p.completes_at<=v_now order by p.completes_at,p.id for update of p skip locked
 loop
  begin
   update public.caleris_team_hq_facilities f
    set level=v_project.target_level,asset_value=f.asset_value+v_project.cost,
     maintenance_restore_level=case when f.condition=0 and f.maintenance_restore_level=v_project.target_level-1
      and f.level=v_project.target_level-2 then v_project.target_level else f.maintenance_restore_level end,updated_at=v_now
    where f.team_id=v_project.team_id and f.facility_key=v_project.facility_key
     and (f.level=v_project.target_level-1 or (f.condition=0 and f.maintenance_restore_level=v_project.target_level-1 and f.level=v_project.target_level-2));
   if not found then raise exception 'AI HQ facility level or maintenance state changed outside its project'; end if;
   update public.caleris_team_hq_projects set status='completed',completed_at=v_now
    where id=v_project.id and status='in_progress';
   if not found then raise exception 'AI HQ project state changed during completion'; end if;
   v_count:=v_count+1;
  exception when others then
   get stacked diagnostics v_error=message_text;
   raise warning 'AI Team HQ project % remains pending after isolated completion failure: %',v_project.id,v_error;
  end;
 end loop;
 return v_count;
end;
$function$;

revoke all on function private.ai_complete_due_team_projects() from public,anon,authenticated;
grant execute on function private.ai_complete_due_team_projects() to service_role;
