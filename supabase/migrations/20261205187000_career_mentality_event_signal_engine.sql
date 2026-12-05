-- CALERIS Mentality: event-backed category signals with contextual, source-derived deltas.
-- Signals are normalized from official race/contract/rivalry records. The category update is a
-- running mean anchored by the approved neutral baseline of 50. Only weighted Overall Score is gameplay-facing.
begin;

create table if not exists private.caleris_driver_mentality_evidence (
  member_id uuid not null references public.members(id) on delete restrict,
  category_key text not null check (category_key in (
    'confidence','motivation','pressure_management','morale',
    'focus','frustration','team_satisfaction','career_satisfaction'
  )),
  source_type text not null,
  source_ref uuid not null,
  signal_score numeric not null check (signal_score between 0 and 100),
  context jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  primary key(member_id,category_key,source_type,source_ref)
);

create index if not exists caleris_mentality_evidence_member_category
on private.caleris_driver_mentality_evidence(member_id,category_key,created_at desc);

create or replace function private.caleris_apply_driver_mentality_signal(
  p_member_id uuid,
  p_source_type text,
  p_source_ref uuid,
  p_reason text,
  p_signals jsonb,
  p_context jsonb default '{}'::jsonb
)
returns jsonb
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_state public.caleris_driver_mentality_states%rowtype;
  v_old_scores jsonb;
  v_new_scores jsonb;
  v_old_overall numeric;
  v_new_overall numeric;
  v_item record;
  v_signal numeric;
  v_current numeric;
  v_prior_count integer;
  v_inserted integer;
  v_changed integer:=0;
begin
  if p_member_id is null or p_source_ref is null or p_signals is null then
    return jsonb_build_object('updated',false,'reason','required_source_missing');
  end if;
  if not exists(select 1 from public.members m where m.id=p_member_id and m.role='Driver') then
    return jsonb_build_object('updated',false,'reason','driver_not_found');
  end if;

  insert into public.caleris_driver_mentality_states(
    member_id,category_scores,overall_score,evaluated_at,evaluation_version
  ) values (
    p_member_id,
    jsonb_build_object(
      'confidence',50,'motivation',50,'pressure_management',50,'morale',50,
      'focus',50,'frustration',50,'team_satisfaction',50,'career_satisfaction',50
    ),
    50,now(),'mentality-baseline-v1'
  ) on conflict(member_id) do nothing;

  select * into v_state
  from public.caleris_driver_mentality_states
  where member_id=p_member_id
  for update;
  v_old_scores:=v_state.category_scores;
  v_new_scores:=v_old_scores;
  v_old_overall:=v_state.overall_score;

  for v_item in
    select key,value from jsonb_each(p_signals)
    where jsonb_typeof(value)='number'
  loop
    if v_item.key not in (
      'confidence','motivation','pressure_management','morale',
      'focus','frustration','team_satisfaction','career_satisfaction'
    ) then
      continue;
    end if;

    v_signal:=greatest(0,least(100,(v_item.value#>>'{}')::numeric));
    insert into private.caleris_driver_mentality_evidence(
      member_id,category_key,source_type,source_ref,signal_score,context
    ) values (
      p_member_id,v_item.key,p_source_type,p_source_ref,v_signal,coalesce(p_context,'{}'::jsonb)
    ) on conflict(member_id,category_key,source_type,source_ref) do nothing;
    get diagnostics v_inserted=row_count;
    if v_inserted=0 then continue; end if;

    select count(*)::integer-1 into v_prior_count
    from private.caleris_driver_mentality_evidence
    where member_id=p_member_id and category_key=v_item.key;
    v_prior_count:=greatest(0,coalesce(v_prior_count,0));
    v_current:=coalesce((v_new_scores->>v_item.key)::numeric,50);

    -- One neutral baseline observation plus every verified event signal.
    v_current:=((v_current*(v_prior_count+1))+v_signal)/(v_prior_count+2);
    v_new_scores:=jsonb_set(v_new_scores,array[v_item.key],to_jsonb(round(v_current,4)),true);
    v_changed:=v_changed+1;
  end loop;

  if v_changed=0 then
    return jsonb_build_object('updated',false,'reason','source_already_evaluated');
  end if;

  v_new_overall:=round(
    (v_new_scores->>'confidence')::numeric*0.15+
    (v_new_scores->>'motivation')::numeric*0.12+
    (v_new_scores->>'pressure_management')::numeric*0.15+
    (v_new_scores->>'morale')::numeric*0.12+
    (v_new_scores->>'focus')::numeric*0.15+
    (v_new_scores->>'frustration')::numeric*0.10+
    (v_new_scores->>'team_satisfaction')::numeric*0.10+
    (v_new_scores->>'career_satisfaction')::numeric*0.11,2
  );

  update public.caleris_driver_mentality_states
  set category_scores=v_new_scores,
      overall_score=v_new_overall,
      evaluated_at=now(),
      evaluation_version='mentality-event-signal-v1',
      updated_at=now()
  where member_id=p_member_id;

  insert into public.caleris_driver_mentality_history(
    member_id,previous_overall,new_overall,category_snapshot,
    source_type,source_ref,reason,evaluation_version
  ) values (
    p_member_id,v_old_overall,v_new_overall,v_new_scores,
    p_source_type,p_source_ref,left(coalesce(p_reason,'Verified career activity updated Mentality.'),500),
    'mentality-event-signal-v1'
  );

  return jsonb_build_object(
    'updated',true,'categories_updated',v_changed,
    'previous_overall',v_old_overall,'new_overall',v_new_overall,
    'evaluation_version','mentality-event-signal-v1'
  );
end;
$function$;

create or replace function private.caleris_apply_driver_mentality_history_event(p_event_id uuid)
returns jsonb
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_event public.caleris_career_history_events%rowtype;
  v_entry public.caleris_race_result_entries%rowtype;
  v_points numeric;
  v_team_points numeric;
  v_max_team_points numeric;
  v_max_penalty numeric;
  v_field_size integer;
  v_team_id uuid;
  v_position integer;
  v_grid integer;
  v_penalty integer;
  v_finish text;
  v_signals jsonb:='{}'::jsonb;
  v_context jsonb:='{}'::jsonb;
  v_previous_salary numeric;
  v_salary numeric;
  v_status text;
  v_move_score numeric;
begin
  select * into v_event from public.caleris_career_history_events where id=p_event_id;
  if not found or v_event.member_id is null then
    return jsonb_build_object('updated',false,'reason','career_event_not_found');
  end if;

  if v_event.event_type='race_result_published' then
    begin
      select e.* into v_entry
      from public.caleris_race_result_entries e
      join public.caleris_race_results rr on rr.round_id=e.round_id and rr.published_at is not null
      join public.license_rounds r on r.id=e.round_id and r.race_lifecycle_status='completed'
      where e.member_id=v_event.member_id
        and e.round_id=(v_event.details->>'round_id')::uuid
      order by e.recorded_at desc limit 1;
    exception when invalid_text_representation then
      return jsonb_build_object('updated',false,'reason','invalid_round_reference');
    end;
    if not found then return jsonb_build_object('updated',false,'reason','official_result_unavailable'); end if;

    select count(*)::integer into v_field_size
    from public.caleris_race_result_entries e where e.round_id=v_entry.round_id;

    select coalesce(rs.points_total,0),rs.team_id_snapshot
    into v_points,v_team_id
    from public.license_round_standings rs
    where rs.round_id=v_entry.round_id and rs.member_id=v_event.member_id;

    select coalesce(sum(rs.points_total),0)
    into v_team_points
    from public.license_round_standings rs
    where rs.round_id=v_entry.round_id and rs.team_id_snapshot=coalesce(v_team_id,v_entry.team_id);

    select coalesce(max(team_points),0)
    into v_max_team_points
    from (
      select sum(rs.points_total) team_points
      from public.license_round_standings rs
      where rs.round_id=v_entry.round_id
      group by rs.team_id_snapshot
    ) team_scores;

    select coalesce(max(e.penalty_ms),0)::numeric into v_max_penalty
    from public.caleris_race_result_entries e where e.round_id=v_entry.round_id;

    v_position:=v_entry.finishing_position;
    v_grid:=v_entry.grid_position;
    v_penalty:=coalesce(v_entry.penalty_ms,0);
    v_finish:=lower(coalesce(v_entry.finish_status,''));

    v_signals:=jsonb_build_object(
      'confidence',case
        when v_finish='dnf' then 0
        when v_finish='finished' and v_position between 1 and v_field_size and v_field_size>1
          then 100.0*(v_field_size-v_position)/(v_field_size-1)
        else null end,
      'motivation',case when v_points is not null then greatest(0,least(100,v_points/25.0*100.0)) else null end,
      'pressure_management',case
        when v_grid between 1 and v_field_size and v_position between 1 and v_field_size and v_field_size>1
          then greatest(0,least(100,50.0+50.0*(v_grid-v_position)/(v_field_size-1)))
        else null end,
      'morale',case when v_team_points is not null then greatest(0,least(100,v_team_points/50.0*100.0)) else null end,
      'focus',case when v_finish='finished' then 100 when v_finish='dnf' then 0 else null end,
      'frustration',case when v_max_penalty>0 then greatest(0,least(100,100.0*(1.0-v_penalty/v_max_penalty)))
                         when v_entry.penalty_ms is not null then 100 else null end,
      'team_satisfaction',case when v_max_team_points>0 then greatest(0,least(100,100.0*v_team_points/v_max_team_points)) else null end
    );
    v_context:=jsonb_build_object(
      'round_id',v_entry.round_id,'round_number',v_event.details->'round_number',
      'finish_status',v_finish,'finishing_position',v_position,'grid_position',v_grid,
      'field_size',v_field_size,'points_total',v_points,'team_points_total',v_team_points,
      'division_team_max_points',v_max_team_points,'penalty_ms',v_penalty,
      'round_max_penalty_ms',v_max_penalty
    );

  elsif v_event.event_type='contract_snapshot' then
    v_status:=lower(coalesce(v_event.details->>'status',''));
    v_salary:=nullif(v_event.details->>'annual_salary','')::numeric;
    if v_status='active' then
      v_signals:=jsonb_build_object('team_satisfaction',100);
    elsif v_status in ('expired','terminated','cancelled','inactive') then
      v_signals:=jsonb_build_object('team_satisfaction',0);
    end if;

    if v_salary is not null then
      select nullif(e.details->>'annual_salary','')::numeric
      into v_previous_salary
      from public.caleris_career_history_events e
      where e.member_id=v_event.member_id
        and e.event_type='contract_snapshot'
        and e.id<>v_event.id
        and e.occurred_at<v_event.occurred_at
        and nullif(e.details->>'annual_salary','') is not null
      order by e.occurred_at desc limit 1;
      if v_previous_salary is not null and v_previous_salary>0 then
        v_signals:=v_signals||jsonb_build_object(
          'career_satisfaction',greatest(0,least(100,100.0*v_salary/v_previous_salary))
        );
      end if;
    end if;
    v_context:=jsonb_build_object('contract_status',v_status,'annual_salary',v_salary,
      'previous_annual_salary',v_previous_salary);

  elsif v_event.event_type='driver_move_snapshot' then
    v_status:=lower(coalesce(v_event.details->>'status',''));
    if v_status in ('accepted','approved','completed','executed') then
      v_signals:=jsonb_build_object('career_satisfaction',100);
    elsif v_status in ('rejected','declined','cancelled','denied') then
      v_signals:=jsonb_build_object('career_satisfaction',0);
    end if;
    v_context:=jsonb_build_object('move_status',v_status,'move_type',v_event.details->>'move_type');

  elsif v_event.event_type='rivalry_formed' then
    v_move_score:=nullif(v_event.details->>'score','')::numeric;
    if v_move_score is not null then
      v_signals:=jsonb_build_object('motivation',greatest(0,least(100,v_move_score)));
      v_context:=jsonb_build_object(
        'rivalry_type',v_event.details->>'rivalry_type',
        'rivalry_intensity',v_event.details->>'intensity',
        'rivalry_score',v_move_score
      );
    end if;
  end if;

  if v_signals='{}'::jsonb then
    return jsonb_build_object('updated',false,'reason','event_has_no_applicable_mentality_signal');
  end if;

  return private.caleris_apply_driver_mentality_signal(
    v_event.member_id,v_event.event_type,v_event.id,
    v_event.summary||' · Context-adjusted from verified CALERIS source data.',
    v_signals,v_context
  );
end;
$function$;

create or replace function private.caleris_driver_mentality_history_event_trigger()
returns trigger
language plpgsql
security definer
set search_path=''
as $function$
begin
  perform private.caleris_apply_driver_mentality_history_event(new.id);
  return new;
end;
$function$;

create or replace function private.caleris_driver_mentality_final_standing_trigger()
returns trigger
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_field_size integer;
  v_signal numeric;
begin
  if not exists(
    select 1 from public.license_season_divisions d
    where d.id=new.season_division_id and d.finalized_at is not null
  ) then return new; end if;
  select count(*)::integer into v_field_size
  from public.license_final_standings fs
  where fs.season_division_id=new.season_division_id;
  if v_field_size<2 or new.final_position is null then return new; end if;
  v_signal:=greatest(0,least(100,
    100.0*(v_field_size-new.final_position)/(v_field_size-1)
  ));
  perform private.caleris_apply_driver_mentality_signal(
    new.member_id,'championship_final_standing',new.id,
    'Official final championship standing updated Career Satisfaction.',
    jsonb_build_object('career_satisfaction',v_signal),
    jsonb_build_object('season_division_id',new.season_division_id,
      'final_position',new.final_position,'field_size',v_field_size)
  );
  return new;
end;
$function$;

create or replace function private.caleris_driver_mentality_division_finalize_trigger()
returns trigger
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_final record;
  v_field_size integer;
  v_signal numeric;
begin
  if new.finalized_at is null
     or (tg_op='UPDATE' and old.finalized_at is not distinct from new.finalized_at) then
    return new;
  end if;

  select count(*)::integer into v_field_size
  from public.license_final_standings fs
  where fs.season_division_id=new.id;
  if v_field_size<2 then return new; end if;

  for v_final in
    select fs.id,fs.member_id,fs.final_position
    from public.license_final_standings fs
    where fs.season_division_id=new.id and fs.final_position is not null
    order by fs.final_position,fs.member_id
  loop
    v_signal:=greatest(0,least(100,
      100.0*(v_field_size-v_final.final_position)/(v_field_size-1)
    ));
    perform private.caleris_apply_driver_mentality_signal(
      v_final.member_id,'championship_final_standing',v_final.id,
      'Official season finalization updated Career Satisfaction.',
      jsonb_build_object('career_satisfaction',v_signal),
      jsonb_build_object('season_division_id',new.id,
        'final_position',v_final.final_position,'field_size',v_field_size)
    );
  end loop;
  return new;
end;
$function$;

create or replace function private.caleris_backfill_driver_mentality_events()
returns jsonb
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_event record;
  v_processed integer:=0;
  v_updated integer:=0;
  v_final record;
begin
  for v_event in
    select e.id
    from public.caleris_career_history_events e
    where e.event_type in (
      'race_result_published','contract_snapshot','driver_move_snapshot','rivalry_formed'
    )
    order by e.occurred_at,e.id
  loop
    if coalesce((private.caleris_apply_driver_mentality_history_event(v_event.id)->>'updated')::boolean,false) then
      v_updated:=v_updated+1;
    end if;
    v_processed:=v_processed+1;
  end loop;

  for v_final in
    select fs.id,fs.member_id,fs.season_division_id,fs.final_position
    from public.license_final_standings fs
    join public.license_season_divisions d on d.id=fs.season_division_id
    where d.finalized_at is not null and fs.final_position is not null
    order by d.finalized_at,fs.member_id
  loop
    perform private.caleris_apply_driver_mentality_signal(
      v_final.member_id,'championship_final_standing',v_final.id,
      'Official final championship standing updated Career Satisfaction.',
      jsonb_build_object(
        'career_satisfaction',
        (select greatest(0,least(100,100.0*(count(*)-v_final.final_position)/(count(*)-1)))
         from public.license_final_standings fs2
         where fs2.season_division_id=v_final.season_division_id
         having count(*)>1)
      ),
      jsonb_build_object('season_division_id',v_final.season_division_id,
        'final_position',v_final.final_position)
    );
  end loop;

  return jsonb_build_object('events_processed',v_processed,'event_updates',v_updated);
end;
$function$;

drop trigger if exists caleris_driver_mentality_history_event on public.caleris_career_history_events;
create trigger caleris_driver_mentality_history_event
after insert on public.caleris_career_history_events
for each row execute function private.caleris_driver_mentality_history_event_trigger();

drop trigger if exists caleris_driver_mentality_division_finalize on public.license_season_divisions;
create trigger caleris_driver_mentality_division_finalize
after update of finalized_at on public.license_season_divisions
for each row execute function private.caleris_driver_mentality_division_finalize_trigger();

drop trigger if exists caleris_driver_mentality_final_standing on public.license_final_standings;
create trigger caleris_driver_mentality_final_standing
after insert on public.license_final_standings
for each row execute function private.caleris_driver_mentality_final_standing_trigger();

revoke all on function private.caleris_apply_driver_mentality_signal(uuid,text,uuid,text,jsonb,jsonb) from public,anon,authenticated;
revoke all on function private.caleris_apply_driver_mentality_history_event(uuid) from public,anon,authenticated;
revoke all on function private.caleris_driver_mentality_history_event_trigger() from public,anon,authenticated;
revoke all on function private.caleris_driver_mentality_final_standing_trigger() from public,anon,authenticated;
revoke all on function private.caleris_driver_mentality_division_finalize_trigger() from public,anon,authenticated;
revoke all on function private.caleris_backfill_driver_mentality_events() from public,anon,authenticated;

commit;
