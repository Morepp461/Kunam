-- Complete asynchronous scouting reports on server time without an Owner browser session.
-- Audit completion centrally so both cron and Owner-triggered refreshes use the same history.
begin;

create or replace function private.caleris_audit_scouting_report_completion()
returns trigger
language plpgsql
security definer
set search_path=''
as $function$
begin
  if new.status='completed' and old.status is distinct from new.status then
    insert into public.caleris_career_management_audit(
      actor_user_id,actor_member_id,entity_type,entity_id,action,after_state
    ) values(
      null,new.owner_member_id,'driver_scouting_report',new.id,'scouting_report_completed',
      jsonb_build_object(
        'team_id',new.team_id,
        'target_member_id',new.target_member_id,
        'report_depth',new.report_depth,
        'completed_at',new.completed_at,
        'confidence_level',new.confidence_level
      )
    );
  end if;
  return new;
end;
$function$;

create or replace function private.process_due_driver_scouting_reports()
returns jsonb
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_started integer:=0;
  v_completed integer:=0;
  v_report record;
begin
  update public.caleris_driver_scouting_reports
  set status='in_progress',updated_at=now()
  where status='pending' and starts_at<=now();
  get diagnostics v_started=row_count;

  for v_report in
    select id
    from public.caleris_driver_scouting_reports
    where status='in_progress' and completes_at<=now()
    order by completes_at,id
    for update skip locked
  loop
    perform private.build_driver_scouting_report(v_report.id);
    v_completed:=v_completed+1;
  end loop;

  return jsonb_build_object('started_count',v_started,'completed_count',v_completed);
end;
$function$;

drop trigger if exists caleris_scouting_report_completion_audit on public.caleris_driver_scouting_reports;
create trigger caleris_scouting_report_completion_audit
after update of status on public.caleris_driver_scouting_reports
for each row
when (new.status='completed' and old.status is distinct from new.status)
execute function private.caleris_audit_scouting_report_completion();

revoke all on function private.caleris_audit_scouting_report_completion() from public,anon,authenticated;
revoke all on function private.process_due_driver_scouting_reports() from public,anon,authenticated;

do $schedule$
declare
  v_job record;
begin
  for v_job in select jobid from cron.job where jobname='caleris-driver-scouting-report-worker'
  loop
    perform cron.unschedule(v_job.jobid);
  end loop;
  perform cron.schedule(
    'caleris-driver-scouting-report-worker',
    '*/5 * * * *',
    'select private.process_due_driver_scouting_reports();'
  );
end;
$schedule$;

commit;
