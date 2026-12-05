-- Approved weighted Mentality aggregation and +1 point/day natural recovery.
begin;

alter table public.caleris_driver_mentality_states
  add column if not exists last_recovery_at timestamptz not null default now();

update public.caleris_driver_mentality_states
set last_recovery_at=coalesce(evaluated_at,updated_at,now())
where last_recovery_at is null;

create or replace function private.caleris_apply_driver_mentality_natural_recovery()
returns integer
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_state public.caleris_driver_mentality_states%rowtype;
  v_days integer;
  v_old jsonb;
  v_new jsonb;
  v_old_overall numeric;
  v_new_overall numeric;
  v_updated integer:=0;
begin
  for v_state in
    select *
    from public.caleris_driver_mentality_states
    where last_recovery_at<=now()-interval '1 day'
    order by member_id
    for update skip locked
  loop
    v_days:=floor(extract(epoch from (now()-v_state.last_recovery_at))/86400)::integer;
    if v_days<=0 then continue; end if;

    v_old:=v_state.category_scores;
    v_new:=jsonb_build_object(
      'confidence',case when coalesce((v_old->>'confidence')::numeric,50)<50 then least(50,coalesce((v_old->>'confidence')::numeric,50)+v_days) else greatest(50,coalesce((v_old->>'confidence')::numeric,50)-v_days) end,
      'motivation',case when coalesce((v_old->>'motivation')::numeric,50)<50 then least(50,coalesce((v_old->>'motivation')::numeric,50)+v_days) else greatest(50,coalesce((v_old->>'motivation')::numeric,50)-v_days) end,
      'pressure_management',case when coalesce((v_old->>'pressure_management')::numeric,50)<50 then least(50,coalesce((v_old->>'pressure_management')::numeric,50)+v_days) else greatest(50,coalesce((v_old->>'pressure_management')::numeric,50)-v_days) end,
      'morale',case when coalesce((v_old->>'morale')::numeric,50)<50 then least(50,coalesce((v_old->>'morale')::numeric,50)+v_days) else greatest(50,coalesce((v_old->>'morale')::numeric,50)-v_days) end,
      'focus',case when coalesce((v_old->>'focus')::numeric,50)<50 then least(50,coalesce((v_old->>'focus')::numeric,50)+v_days) else greatest(50,coalesce((v_old->>'focus')::numeric,50)-v_days) end,
      'frustration',case when coalesce((v_old->>'frustration')::numeric,50)<50 then least(50,coalesce((v_old->>'frustration')::numeric,50)+v_days) else greatest(50,coalesce((v_old->>'frustration')::numeric,50)-v_days) end,
      'team_satisfaction',case when coalesce((v_old->>'team_satisfaction')::numeric,50)<50 then least(50,coalesce((v_old->>'team_satisfaction')::numeric,50)+v_days) else greatest(50,coalesce((v_old->>'team_satisfaction')::numeric,50)-v_days) end,
      'career_satisfaction',case when coalesce((v_old->>'career_satisfaction')::numeric,50)<50 then least(50,coalesce((v_old->>'career_satisfaction')::numeric,50)+v_days) else greatest(50,coalesce((v_old->>'career_satisfaction')::numeric,50)-v_days) end
    );

    v_new_overall:=round(
      (v_new->>'confidence')::numeric*0.15
      +(v_new->>'motivation')::numeric*0.12
      +(v_new->>'pressure_management')::numeric*0.15
      +(v_new->>'morale')::numeric*0.12
      +(v_new->>'focus')::numeric*0.15
      +(v_new->>'frustration')::numeric*0.10
      +(v_new->>'team_satisfaction')::numeric*0.10
      +(v_new->>'career_satisfaction')::numeric*0.11,2
    );

    if v_new is distinct from v_old then
      update public.caleris_driver_mentality_states
      set category_scores=v_new,
          overall_score=v_new_overall,
          evaluated_at=now(),
          last_recovery_at=v_state.last_recovery_at+(v_days*interval '1 day'),
          evaluation_version='mentality-weighted-recovery-v1',
          updated_at=now()
      where member_id=v_state.member_id;

      insert into public.caleris_driver_mentality_history(
        member_id,previous_overall,new_overall,category_snapshot,
        source_type,source_ref,reason,evaluation_version
      ) values(
        v_state.member_id,v_state.overall_score,v_new_overall,v_new,
        'natural_recovery',null,
        'Natural recovery moved each Mentality category by up to 1 point per elapsed day toward neutral 50 ('||v_days||' full days).',
        'mentality-weighted-recovery-v1'
      );
      v_updated:=v_updated+1;
    else
      update public.caleris_driver_mentality_states
      set last_recovery_at=v_state.last_recovery_at+(v_days*interval '1 day'),
          updated_at=now()
      where member_id=v_state.member_id;
    end if;
  end loop;
  return v_updated;
end;
$function$;

revoke all on function private.caleris_apply_driver_mentality_natural_recovery() from public,anon,authenticated;

do $schedule$
declare
  v_job record;
begin
  for v_job in select jobid from cron.job where jobname='caleris-driver-mentality-natural-recovery'
  loop
    perform cron.unschedule(v_job.jobid);
  end loop;
  perform cron.schedule(
    'caleris-driver-mentality-natural-recovery',
    '*/15 * * * *',
    'select private.caleris_apply_driver_mentality_natural_recovery();'
  );
end;
$schedule$;

commit;
