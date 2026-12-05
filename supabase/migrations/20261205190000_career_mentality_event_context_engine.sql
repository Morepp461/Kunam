-- CALERIS Mentality event/context engine v1.
-- Uses only verified official career-history events and source-backed context.
-- Event changes are conservative +/-1 category points; neutral signals do not mutate state.
begin;

create table if not exists private.caleris_driver_mentality_event_rules (
  event_type text not null,
  category_key text not null,
  context_key text not null,
  positive_delta numeric not null default 1,
  negative_delta numeric not null default -1,
  rule_version text not null default 'mentality-event-context-v1',
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  primary key(event_type,category_key,rule_version),
  constraint caleris_driver_mentality_event_rules_category_check
    check(category_key in ('confidence','motivation','pressure_management','morale','focus','frustration','team_satisfaction','career_satisfaction')),
  constraint caleris_driver_mentality_event_rules_delta_check
    check(abs(positive_delta)<=1 and abs(negative_delta)<=1)
);

insert into private.caleris_driver_mentality_event_rules(event_type,category_key,context_key)
values
 ('race_result_published','confidence','performance_vs_recent'),
 ('race_result_published','motivation','points_vs_recent'),
 ('race_result_published','pressure_management','grid_delta'),
 ('race_result_published','morale','performance_vs_recent'),
 ('race_result_published','focus','clean_finish'),
 ('race_result_published','frustration','clean_finish_inverse'),
 ('race_result_published','team_satisfaction','team_points_vs_recent'),
 ('race_result_published','career_satisfaction','performance_vs_recent'),
 ('contract_snapshot','confidence','contract_status'),
 ('contract_snapshot','motivation','contract_status'),
 ('contract_snapshot','morale','contract_status'),
 ('contract_snapshot','team_satisfaction','contract_status'),
 ('contract_snapshot','career_satisfaction','contract_status'),
 ('driver_move_snapshot','motivation','move_status'),
 ('driver_move_snapshot','career_satisfaction','move_status')
on conflict(event_type,category_key,rule_version) do update set
 context_key=excluded.context_key,positive_delta=excluded.positive_delta,
 negative_delta=excluded.negative_delta,is_active=true;

revoke all on table private.caleris_driver_mentality_event_rules from public,anon,authenticated;

create unique index if not exists caleris_driver_mentality_history_event_idempotency_idx
on public.caleris_driver_mentality_history(member_id,source_type,source_ref,evaluation_version)
where source_ref is not null;

create or replace function private.caleris_apply_driver_mentality_signal(
  p_member_id uuid,
  p_source_type text,
  p_source_ref uuid,
  p_reason text,
  p_deltas jsonb,
  p_context jsonb default '{}'::jsonb
)
returns boolean
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_state public.caleris_driver_mentality_states%rowtype;
  v_old jsonb;
  v_new jsonb;
  v_key text;
  v_delta numeric;
  v_previous numeric;
  v_next numeric;
  v_old_overall numeric;
  v_new_overall numeric;
  v_version constant text:='mentality-event-context-v1';
begin
  if p_member_id is null or p_deltas is null or jsonb_typeof(p_deltas)<>'object' then return false; end if;
  select * into v_state from public.caleris_driver_mentality_states
  where member_id=p_member_id for update;
  if not found then return false; end if;

  if p_source_ref is not null and exists(
    select 1 from public.caleris_driver_mentality_history h
    where h.member_id=p_member_id and h.source_type=p_source_type
      and h.source_ref=p_source_ref and h.evaluation_version=v_version
  ) then return false; end if;

  v_old:=coalesce(v_state.category_scores,'{}'::jsonb);
  v_new:=v_old;
  for v_key in select jsonb_object_keys(p_deltas) loop
    if v_key not in ('confidence','motivation','pressure_management','morale','focus','frustration','team_satisfaction','career_satisfaction') then
      continue;
    end if;
    v_delta:=coalesce(nullif(p_deltas->>v_key,'')::numeric,0);
    if v_delta=0 then continue; end if;
    v_previous:=coalesce(nullif(v_new->>v_key,'')::numeric,50);
    v_next:=greatest(0,least(100,v_previous+v_delta));
    if v_next<>v_previous then
      v_new:=jsonb_set(v_new,array[v_key],to_jsonb(v_next),true);
    end if;
  end loop;

  if v_new is not distinct from v_old then return false; end if;

  v_old_overall:=coalesce(v_state.overall_score,50);
  v_new_overall:=round(
    (v_new->>'confidence')::numeric*0.15+
    (v_new->>'motivation')::numeric*0.12+
    (v_new->>'pressure_management')::numeric*0.15+
    (v_new->>'morale')::numeric*0.12+
    (v_new->>'focus')::numeric*0.15+
    (v_new->>'frustration')::numeric*0.10+
    (v_new->>'team_satisfaction')::numeric*0.10+
    (v_new->>'career_satisfaction')::numeric*0.11,2
  );

  update public.caleris_driver_mentality_states
  set category_scores=v_new,overall_score=v_new_overall,evaluated_at=now(),
      evaluation_version=v_version,updated_at=now()
  where member_id=p_member_id;

  insert into public.caleris_driver_mentality_history(
    member_id,previous_overall,new_overall,category_snapshot,
    source_type,source_ref,reason,evaluation_version
  ) values(
    p_member_id,v_old_overall,v_new_overall,v_new,p_source_type,p_source_ref,
    left(coalesce(p_reason,'Verified event signal')||case when p_context='{}'::jsonb then '' else ' Context: '||p_context::text end,2000),
    v_version
  );
  return true;
end;
$function$;

create or replace function private.caleris_apply_driver_mentality_history_event(p_event_id uuid)
returns boolean
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_event public.caleris_career_history_events%rowtype;
  v_entry public.caleris_race_result_entries%rowtype;
  v_round public.license_rounds%rowtype;
  v_division_key text;
  v_field_size integer:=0;
  v_current_performance numeric;
  v_recent_performance numeric;
  v_points_current numeric:=0;
  v_recent_points numeric;
  v_team_id uuid;
  v_team_points numeric:=0;
  v_recent_team_points numeric;
  v_clean boolean:=false;
  v_signal numeric:=0;
  v_delta numeric;
  v_status text;
  v_rule record;
  v_deltas jsonb:='{}'::jsonb;
  v_context jsonb:='{}'::jsonb;
begin
  select * into v_event from public.caleris_career_history_events where id=p_event_id;
  if not found or v_event.member_id is null then return false; end if;

  if v_event.event_type='race_result_published' then
    if nullif(v_event.details->>'round_id','') is null then return false; end if;
    select e.* into v_entry
    from public.caleris_race_result_entries e
    where e.round_id=(v_event.details->>'round_id')::uuid and e.member_id=v_event.member_id
    order by e.recorded_at desc nulls last,e.id limit 1;
    if not found then return false; end if;
    select r.* into v_round from public.license_rounds r where r.id=v_entry.round_id;
    if not found or v_round.race_lifecycle_status<>'completed' then return false; end if;
    select d.division_key into v_division_key
    from public.license_season_divisions d where d.id=v_round.season_division_id;
    select count(*)::integer into v_field_size
    from public.caleris_race_result_entries e where e.round_id=v_entry.round_id;
    if v_entry.finishing_position is not null and v_field_size>1 then
      v_current_performance:=greatest(0,least(100,
        100.0*(v_field_size-v_entry.finishing_position)/(v_field_size-1)
      ));
    end if;

    select avg(recent.performance_score),avg(recent.points_total)
    into v_recent_performance,v_recent_points
    from (
      select
        case when field.field_size>1 and e.finishing_position is not null
          then greatest(0,least(100,100.0*(field.field_size-e.finishing_position)/(field.field_size-1)))
          else null end as performance_score,
        coalesce(rs.points_total,0)::numeric as points_total
      from public.caleris_race_result_entries e
      join public.license_rounds r on r.id=e.round_id
      join public.license_season_divisions d on d.id=r.season_division_id
      left join public.license_round_standings rs on rs.round_id=e.round_id and rs.member_id=e.member_id
      cross join lateral (
        select count(*)::integer field_size
        from public.caleris_race_result_entries fe where fe.round_id=e.round_id
      ) field
      where e.member_id=v_event.member_id and d.division_key=v_division_key
        and r.race_lifecycle_status='completed' and r.race_starts_at<v_round.race_starts_at
      order by r.race_starts_at desc,r.round_number desc
      limit 5
    ) recent;

    v_points_current:=coalesce((
      select rs.points_total from public.license_round_standings rs
      where rs.round_id=v_entry.round_id and rs.member_id=v_event.member_id
    ),0);
    v_team_id:=coalesce(v_entry.team_id,(
      select rs.team_id_snapshot from public.license_round_standings rs
      where rs.round_id=v_entry.round_id and rs.member_id=v_event.member_id
    ));
    if v_team_id is not null then
      select coalesce(sum(rs.points_total),0)::numeric into v_team_points
      from public.license_round_standings rs
      left join public.caleris_race_result_entries re
        on re.round_id=rs.round_id and re.member_id=rs.member_id
      where rs.round_id=v_entry.round_id and coalesce(rs.team_id_snapshot,re.team_id)=v_team_id;

      select avg(team_points) into v_recent_team_points
      from (
        select r.id,r.race_starts_at,
          coalesce(sum(rs.points_total),0)::numeric as team_points
        from public.license_rounds r
        join public.license_season_divisions d on d.id=r.season_division_id
        left join public.license_round_standings rs on rs.round_id=r.id
        left join public.caleris_race_result_entries re on re.round_id=rs.round_id and re.member_id=rs.member_id
        where d.division_key=v_division_key and r.race_lifecycle_status='completed'
          and r.race_starts_at<v_round.race_starts_at
          and coalesce(rs.team_id_snapshot,re.team_id)=v_team_id
        group by r.id,r.race_starts_at
        order by r.race_starts_at desc
        limit 5
      ) recent_team;
    end if;

    v_clean:=lower(coalesce(v_entry.finish_status,''))='finished' and coalesce(v_entry.penalty_ms,0)=0;
    v_context:=jsonb_build_object(
      'round_id',v_entry.round_id,'round_number',v_round.round_number,
      'finishing_position',v_entry.finishing_position,'grid_position',v_entry.grid_position,
      'field_size',v_field_size,'current_performance',v_current_performance,
      'recent_performance',v_recent_performance,'points_current',v_points_current,
      'recent_points',v_recent_points,'team_points_current',v_team_points,
      'recent_team_points',v_recent_team_points,'clean_finish',v_clean
    );
  elsif v_event.event_type='contract_snapshot' then
    v_status:=lower(coalesce(v_event.details->>'status',''));
    v_context:=jsonb_build_object('contract_status',v_status,'source_table',v_event.source_table);
  elsif v_event.event_type='driver_move_snapshot' then
    v_status:=lower(coalesce(v_event.details->>'status',''));
    v_context:=jsonb_build_object('move_status',v_status,'move_type',v_event.details->>'move_type');
  else
    return false;
  end if;

  for v_rule in
    select * from private.caleris_driver_mentality_event_rules
    where event_type=v_event.event_type and is_active
      and rule_version='mentality-event-context-v1'
    order by category_key
  loop
    v_signal:=0;
    case v_rule.context_key
      when 'performance_vs_recent' then
        if v_current_performance is not null then
          v_signal:=sign(v_current_performance-coalesce(v_recent_performance,50));
        end if;
      when 'points_vs_recent' then
        v_signal:=sign(v_points_current-coalesce(v_recent_points,0));
      when 'grid_delta' then
        if v_entry.grid_position is not null and v_entry.finishing_position is not null then
          v_signal:=sign(v_entry.grid_position-v_entry.finishing_position);
        end if;
      when 'clean_finish' then v_signal:=case when v_clean then 1 else -1 end;
      when 'clean_finish_inverse' then v_signal:=case when v_clean then -1 else 1 end;
      when 'team_points_vs_recent' then
        if v_team_id is not null then
          v_signal:=sign(v_team_points-coalesce(v_recent_team_points,0));
        end if;
      when 'contract_status' then
        v_signal:=case
          when v_status in ('active','completed','signed','renewed') then 1
          when v_status in ('expired','terminated','breached','released') then -1
          else 0 end;
      when 'move_status' then
        v_signal:=case
          when v_status in ('accepted','completed','approved') then 1
          when v_status in ('declined','rejected','cancelled') then -1
          else 0 end;
      else v_signal:=0;
    end case;

    v_delta:=case when v_signal>0 then v_rule.positive_delta
      when v_signal<0 then v_rule.negative_delta else 0 end;
    if v_delta<>0 then
      v_deltas:=jsonb_set(v_deltas,array[v_rule.category_key],to_jsonb(v_delta),true);
    end if;
  end loop;

  if v_deltas='{}'::jsonb then return false; end if;
  return private.caleris_apply_driver_mentality_signal(
    v_event.member_id,'career_history_event',v_event.id,
    'Verified career event: '||v_event.event_type,v_deltas,v_context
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

drop trigger if exists trg_caleris_driver_mentality_history_event on public.caleris_career_history_events;
create trigger trg_caleris_driver_mentality_history_event
after insert on public.caleris_career_history_events
for each row execute function private.caleris_driver_mentality_history_event_trigger();

create or replace function public.caleris_get_driver_mentality_modifier(p_member_id uuid)
returns jsonb
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_actor_member uuid;
  v_state public.caleris_driver_mentality_states%rowtype;
begin
  if p_member_id is null then raise exception 'Driver member id is required.'; end if;
  if auth.uid() is null then
    if coalesce(auth.role(),'')<>'service_role' then raise exception 'Service role required.'; end if;
  else
    v_actor_member:=public.caleris_current_member_id();
    if v_actor_member is distinct from p_member_id then
      raise exception 'Only the driver can read their own Mentality modifier.';
    end if;
  end if;

  select * into v_state from public.caleris_driver_mentality_states s where s.member_id=p_member_id;
  if not found then return jsonb_build_object('available',false,'reason','mentality_state_unavailable'); end if;
  return jsonb_build_object(
    'available',true,'overall_score',v_state.overall_score,
    'modifier_pct',private.caleris_driver_mentality_modifier(p_member_id),
    'evaluation_version',v_state.evaluation_version
  );
end;
$function$;
revoke all on function public.caleris_get_driver_mentality_modifier(uuid) from public,anon;
grant execute on function public.caleris_get_driver_mentality_modifier(uuid) to authenticated,service_role;

do $backfill$
declare v_event record;
begin
  for v_event in
    select e.id from public.caleris_career_history_events e
    where e.event_type in ('race_result_published','contract_snapshot','driver_move_snapshot')
    order by e.occurred_at,e.id
  loop
    perform private.caleris_apply_driver_mentality_history_event(v_event.id);
  end loop;
end;
$backfill$;

commit;