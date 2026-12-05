-- CALERIS Career Management: authoritative metric sources and metric-backed Plan lifecycle.
begin;

create or replace function private.caleris_read_career_metric(
  p_member_id uuid,
  p_team_id uuid,
  p_metric_key text,
  p_season_id uuid,
  p_since timestamptz
)
returns jsonb
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_member_role text;
  v_member_team_id uuid;
  v_license text;
  v_team_id uuid:=p_team_id;
  v_season_id uuid:=p_season_id;
  v_division_id uuid;
  v_division_key text;
  v_current numeric;
  v_sample integer:=0;
  v_support jsonb:='{}'::jsonb;
  v_wallet_id uuid;
  v_balance numeric;
  v_max_value numeric;
  v_tier text;
  v_rank integer;
  v_points numeric;
  v_field_count integer;
  v_finishes integer;
  v_roster integer;
  v_active_contracts integer;
begin
  if p_metric_key is null or btrim(p_metric_key)='' then
    return jsonb_build_object('available',false,'reason','metric_key_missing');
  end if;

  if p_member_id is not null then
    select m.role,m.team_id,m.license
    into v_member_role,v_member_team_id,v_license
    from public.members m where m.id=p_member_id;
  end if;

  if v_team_id is null then
    if v_member_role='Owner' then
      select t.team_id into v_team_id
      from public.caleris_team_owner_tenures t
      where t.owner_member_id=p_member_id and t.ended_at is null
      order by t.started_at desc limit 1;
    else
      v_team_id:=v_member_team_id;
    end if;
  end if;

  if v_season_id is null then
    select s.id into v_season_id
    from public.license_seasons s
    where s.status='active'
    order by s.starts_on desc limit 1;
  end if;

  if v_team_id is not null then
    select t.division_key into v_division_key
    from public.teams t where t.id=v_team_id;
  end if;

  if v_season_id is not null and v_division_key is not null then
    select d.id into v_division_id
    from public.license_season_divisions d
    where d.season_id=v_season_id and d.division_key=v_division_key
    limit 1;
  end if;

  if v_division_id is null and p_member_id is not null and v_season_id is not null then
    select r.season_division_id into v_division_id
    from public.license_round_standings rs
    join public.license_rounds r on r.id=rs.round_id
    join public.license_season_divisions d on d.id=r.season_division_id
    where rs.member_id=p_member_id and d.season_id=v_season_id
      and r.race_lifecycle_status='completed'
    order by r.race_starts_at desc,r.round_number desc
    limit 1;
    if v_division_id is not null then
      select d.division_key into v_division_key
      from public.license_season_divisions d where d.id=v_division_id;
    end if;
  end if;

  case p_metric_key
    when 'driver_race_performance' then
      if p_member_id is null or v_division_id is null then
        return jsonb_build_object('available',false,'reason','official_driver_standings_unavailable');
      end if;
      select avg(rs.points_total)::numeric,count(*)::integer
      into v_current,v_sample
      from public.license_round_standings rs
      join public.license_rounds r on r.id=rs.round_id
      where rs.member_id=p_member_id and r.season_division_id=v_division_id
        and r.race_lifecycle_status='completed';
      if v_sample=0 then return jsonb_build_object('available',false,'reason','no_completed_driver_rounds'); end if;
      v_support:=jsonb_build_object('division_id',v_division_id,'division_key',v_division_key);
      return jsonb_build_object('available',true,'metric_key',p_metric_key,'current_value',v_current,
        'sample_size',v_sample,'unit','points_per_round','source','license_round_standings',
        'support',v_support,'source_version','career-metric-v1');

    when 'driver_championship' then
      if p_member_id is null or v_division_id is null then
        return jsonb_build_object('available',false,'reason','official_driver_standings_unavailable');
      end if;
      with totals as (
        select rs.member_id,sum(rs.points_total)::numeric as points
        from public.license_round_standings rs
        join public.license_rounds r on r.id=rs.round_id
        where r.season_division_id=v_division_id and r.race_lifecycle_status='completed'
        group by rs.member_id
      ), ranked as (
        select member_id,points,rank() over(order by points desc) as position,
          count(*) over() as field_count from totals
      )
      select position::numeric,points,field_count::integer
      into v_current,v_points,v_field_count
      from ranked where member_id=p_member_id;
      if not found then return jsonb_build_object('available',false,'reason','driver_standings_not_found'); end if;
      return jsonb_build_object('available',true,'metric_key',p_metric_key,'current_value',v_current,
        'sample_size',v_field_count,'unit','division_position','source','license_round_standings',
        'support',jsonb_build_object('points',v_points,'field_count',v_field_count,'division_id',v_division_id),
        'source_version','career-metric-v1');

    when 'driver_consistency' then
      if p_member_id is null or v_division_id is null then
        return jsonb_build_object('available',false,'reason','official_race_results_unavailable');
      end if;
      with recent_rounds as (
        select r.id,row_number() over(order by r.race_starts_at desc,r.round_number desc) rn
        from public.license_rounds r
        where r.season_division_id=v_division_id and r.race_lifecycle_status='completed'
      ), recent as (
        select id from recent_rounds where rn<=6
      )
      select count(*)::integer,
        count(*) filter(where e.finish_status='finished')::integer
      into v_sample,v_finishes
      from public.caleris_race_result_entries e
      join recent r on r.id=e.round_id
      where e.member_id=p_member_id;
      if v_sample=0 then return jsonb_build_object('available',false,'reason','no_recent_official_race_results'); end if;
      v_current:=100.0*v_finishes/v_sample;
      return jsonb_build_object('available',true,'metric_key',p_metric_key,'current_value',v_current,
        'sample_size',v_sample,'unit','finish_rate_percent','source','caleris_race_result_entries',
        'support',jsonb_build_object('finished_rounds',v_finishes,'window_rounds',6,'division_id',v_division_id),
        'source_version','career-metric-v1');

    when 'driver_development' then
      if p_member_id is null or not exists(
        select 1 from public.caleris_driver_development_attributes a where a.member_id=p_member_id
      ) then return jsonb_build_object('available',false,'reason','driver_development_source_unavailable'); end if;
      with per_attribute as (
        select h.attribute_key,
          (array_agg(h.new_value order by h.created_at desc,h.id desc))[1] as last_value,
          (array_agg(h.previous_value order by h.created_at asc,h.id asc))[1] as first_value
        from public.caleris_driver_development_history h
        where h.member_id=p_member_id and h.created_at>=coalesce(p_since,'-infinity'::timestamptz)
        group by h.attribute_key
      )
      select coalesce(sum(greatest(0,last_value-first_value)),0)::numeric,count(*)::integer
      into v_current,v_sample
      from per_attribute;
      return jsonb_build_object('available',true,'metric_key',p_metric_key,'current_value',v_current,
        'sample_size',v_sample,'unit','attribute_points_gained','source','caleris_driver_development_history',
        'support',jsonb_build_object('tracked_attributes',(select count(*) from public.caleris_driver_development_attributes a where a.member_id=p_member_id)),
        'source_version','career-metric-v1');

    when 'driver_career_progression' then
      if p_member_id is null then return jsonb_build_object('available',false,'reason','member_required'); end if;
      select map.license_tier into v_tier
      from public.caleris_development_license_tier_mapping map
      where map.is_active and lower(map.license_label)=lower(coalesce(v_license,''))
      order by map.updated_at desc limit 1;
      v_rank:=case lower(v_tier) when 'bronze' then 1 when 'silver' then 2 when 'gold' then 3 when 'super' then 4 else null end;
      if v_rank is null then return jsonb_build_object('available',false,'reason','license_tier_unknown'); end if;
      return jsonb_build_object('available',true,'metric_key',p_metric_key,'current_value',v_rank,
        'sample_size',1,'unit','license_tier_rank','source','members.license',
        'support',jsonb_build_object('license_tier',v_tier,'license_label',v_license),
        'source_version','career-metric-v1');

    when 'driver_team_contribution' then
      if p_member_id is null or v_team_id is null or v_division_id is null then
        return jsonb_build_object('available',false,'reason','driver_team_or_division_unavailable');
      end if;
      select
        sum(rs.points_total) filter(where rs.member_id=p_member_id)::numeric,
        sum(rs.points_total)::numeric,
        count(distinct rs.round_id)::integer
      into v_points,v_balance,v_sample
      from public.license_round_standings rs
      join public.license_rounds r on r.id=rs.round_id
      where rs.team_id_snapshot=v_team_id and r.season_division_id=v_division_id
        and r.race_lifecycle_status='completed';
      if v_sample=0 or coalesce(v_balance,0)<=0 then
        return jsonb_build_object('available',false,'reason','official_team_snapshots_unavailable');
      end if;
      v_current:=100.0*coalesce(v_points,0)/v_balance;
      return jsonb_build_object('available',true,'metric_key',p_metric_key,'current_value',v_current,
        'sample_size',v_sample,'unit','team_points_share_percent','source','license_round_standings.team_id_snapshot',
        'support',jsonb_build_object('team_id',v_team_id,'team_points',v_balance,'driver_points',v_points),
        'source_version','career-metric-v1');

    when 'team_performance' then
      if v_team_id is null or v_division_id is null then
        return jsonb_build_object('available',false,'reason','team_or_division_unavailable');
      end if;
      select avg(team_points)::numeric,count(*)::integer
      into v_current,v_sample
      from (
        select rs.round_id,sum(rs.points_total)::numeric team_points
        from public.license_round_standings rs
        join public.license_rounds r on r.id=rs.round_id
        where rs.team_id_snapshot=v_team_id and r.season_division_id=v_division_id
          and r.race_lifecycle_status='completed'
        group by rs.round_id
      ) points_by_round;
      if v_sample=0 then return jsonb_build_object('available',false,'reason','official_team_snapshots_unavailable'); end if;
      return jsonb_build_object('available',true,'metric_key',p_metric_key,'current_value',v_current,
        'sample_size',v_sample,'unit','team_points_per_round','source','license_round_standings.team_id_snapshot',
        'support',jsonb_build_object('team_id',v_team_id,'division_id',v_division_id),
        'source_version','career-metric-v1');

    when 'team_championship' then
      if v_team_id is null or v_division_id is null then
        return jsonb_build_object('available',false,'reason','team_or_division_unavailable');
      end if;
      with totals as (
        select rs.team_id_snapshot as team_id,sum(rs.points_total)::numeric points
        from public.license_round_standings rs
        join public.license_rounds r on r.id=rs.round_id
        where rs.team_id_snapshot is not null and r.season_division_id=v_division_id
          and r.race_lifecycle_status='completed'
        group by rs.team_id_snapshot
      ), ranked as (
        select team_id,points,rank() over(order by points desc) as position,
          count(*) over() as field_count from totals
      )
      select position::numeric,points,field_count::integer
      into v_current,v_points,v_field_count
      from ranked where team_id=v_team_id;
      if not found then return jsonb_build_object('available',false,'reason','official_team_snapshots_unavailable'); end if;
      return jsonb_build_object('available',true,'metric_key',p_metric_key,'current_value',v_current,
        'sample_size',v_field_count,'unit','division_team_position','source','license_round_standings.team_id_snapshot',
        'support',jsonb_build_object('points',v_points,'field_count',v_field_count,'division_id',v_division_id),
        'source_version','career-metric-v1');

    when 'team_recruitment' then
      if v_team_id is null then return jsonb_build_object('available',false,'reason','active_owner_team_unavailable'); end if;
      select count(*)::integer into v_roster
      from public.members m where m.team_id=v_team_id and m.role='Driver';
      select count(*)::integer into v_active_contracts
      from public.economy_driver_contracts c
      where c.team_id=v_team_id and c.status='active';
      return jsonb_build_object('available',true,'metric_key',p_metric_key,'current_value',v_roster,
        'sample_size',v_roster,'unit','driver_roster_count','source','members.team_id',
        'support',jsonb_build_object('team_id',v_team_id,'roster_limit',2,'active_contracts',v_active_contracts),
        'source_version','career-metric-v1');

    when 'team_financial_management' then
      if v_team_id is null then return jsonb_build_object('available',false,'reason','active_owner_team_unavailable'); end if;
      select w.id,w.balance into v_wallet_id,v_balance
      from public.economy_wallet_accounts w
      where w.account_kind='team' and w.team_id=v_team_id and w.is_active
      order by w.updated_at desc limit 1;
      if v_wallet_id is null then return jsonb_build_object('available',false,'reason','team_wallet_unavailable'); end if;
      select coalesce(sum(case when e.entry_side='inflow' then e.amount else -e.amount end),0)::numeric,
        count(*)::integer
      into v_current,v_sample
      from public.economy_entries e
      where e.account_id=v_wallet_id and e.created_at>=coalesce(p_since,'-infinity'::timestamptz);
      return jsonb_build_object('available',true,'metric_key',p_metric_key,'current_value',v_current,
        'sample_size',v_sample,'unit','eur_net_cashflow','source','economy_entries',
        'support',jsonb_build_object('team_id',v_team_id,'wallet_balance_eur',v_balance),
        'source_version','career-metric-v1');

    when 'team_sponsorship' then
      if v_team_id is null then return jsonb_build_object('available',false,'reason','active_owner_team_unavailable'); end if;
      select count(*)::integer into v_current
      from public.caleris_sponsorship_contracts c
      where c.target_team_id=v_team_id and c.status='active'
        and (v_season_id is null or c.season_id=v_season_id);
      return jsonb_build_object('available',true,'metric_key',p_metric_key,'current_value',v_current,
        'sample_size',v_current,'unit','active_sponsorship_contracts','source','caleris_sponsorship_contracts',
        'support',jsonb_build_object('team_id',v_team_id,'season_id',v_season_id),
        'source_version','career-metric-v1');

    when 'team_infrastructure' then
      if v_team_id is null then return jsonb_build_object('available',false,'reason','active_owner_team_unavailable'); end if;
      select coalesce(sum(f.level),0)::numeric into v_current
      from public.caleris_team_hq_facilities f
      join public.caleris_team_hq_facility_configs c on c.facility_key=f.facility_key and c.is_enabled
      where f.team_id=v_team_id;
      select coalesce(sum(case when lower(v_division_key)='premio' then c.max_level_premio else c.max_level_zwei end),0)::numeric
      into v_max_value
      from public.caleris_team_hq_facility_configs c where c.is_enabled;
      return jsonb_build_object('available',true,'metric_key',p_metric_key,'current_value',v_current,
        'sample_size',(select count(*) from public.caleris_team_hq_facilities f where f.team_id=v_team_id),
        'unit','hq_facility_levels','source','caleris_team_hq_facilities',
        'support',jsonb_build_object('team_id',v_team_id,'max_total_level',v_max_value,'division_key',v_division_key),
        'source_version','career-metric-v1');

    when 'driver_verified_career_activities' then
      if p_member_id is null then return jsonb_build_object('available',false,'reason','member_required'); end if;
      select count(*)::integer into v_sample
      from public.caleris_career_history_events h
      where h.member_id=p_member_id and h.occurred_at>=coalesce(p_since,'-infinity'::timestamptz)
        and h.source_table is not null;
      v_current:=v_sample;
      return jsonb_build_object('available',true,'metric_key',p_metric_key,'current_value',v_current,
        'sample_size',v_sample,'unit','verified_career_events','source','caleris_career_history_events',
        'support',jsonb_build_object('member_id',p_member_id,'since',p_since),
        'source_version','career-metric-v1');

    else
      return jsonb_build_object('available',false,'reason','metric_source_not_implemented','metric_key',p_metric_key);
  end case;
end;
$function$;

revoke all on function private.caleris_read_career_metric(uuid,uuid,text,uuid,timestamptz) from public,anon,authenticated;

create table if not exists public.caleris_management_plan_templates (
  id uuid primary key default gen_random_uuid(),
  template_code text not null unique,
  owner_role text not null check (owner_role in ('Driver','Team Owner')),
  title text not null,
  description text not null default '',
  source_metric text not null,
  metric_direction text not null check (metric_direction in ('gte','lte')),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
alter table public.caleris_management_plan_templates enable row level security;
revoke all on public.caleris_management_plan_templates from anon,authenticated;

insert into public.caleris_management_plan_templates(template_code,owner_role,title,description,source_metric,metric_direction)
values
 ('driver_race_performance','Driver','Improve Race Performance','Improve the official average points earned per completed race round.','driver_race_performance','gte'),
 ('driver_consistency','Driver','Improve Consistency','Improve the official finish rate across the latest six completed rounds.','driver_consistency','gte'),
 ('driver_championship','Driver','Championship Contention','Improve the current official position in the division standings.','driver_championship','lte'),
 ('driver_attribute_development','Driver','Attribute Development','Increase verified Driver Development attribute values.','driver_development','gte'),
 ('driver_career_advancement','Driver','Career Advancement','Progress to a higher verified license tier.','driver_career_progression','gte'),
 ('driver_professional_development','Driver','Professional Development','Complete verified career activities recorded in the Historical Database.','driver_verified_career_activities','gte'),
 ('owner_team_performance','Team Owner','Improve Team Performance','Improve official team points per completed race round.','team_performance','gte'),
 ('owner_championship','Team Owner','Championship Contention','Improve the team position in official division standings.','team_championship','lte'),
 ('owner_financial_stability','Team Owner','Financial Stability','Improve net cashflow recorded in the official team wallet ledger.','team_financial_management','gte'),
 ('owner_recruitment','Team Owner','Recruitment Strategy','Build the active Driver roster using the existing Contract Engine.','team_recruitment','gte'),
 ('owner_sponsorship','Team Owner','Sponsorship Growth','Increase the number of active sponsorship contracts for the team.','team_sponsorship','gte'),
 ('owner_infrastructure','Team Owner','Infrastructure Development','Increase the combined level of enabled HQ facilities.','team_infrastructure','gte')
on conflict(template_code) do update
set owner_role=excluded.owner_role,title=excluded.title,description=excluded.description,
    source_metric=excluded.source_metric,metric_direction=excluded.metric_direction,
    is_active=true,updated_at=now();

create or replace function public.caleris_list_management_plan_templates()
returns jsonb
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_user uuid:=(select auth.uid());
  v_member public.members%rowtype;
  v_team_id uuid;
  v_season_id uuid;
  v_result jsonb;
  v_metric jsonb;
  v_template record;
  v_items jsonb:='[]'::jsonb;
begin
  if v_user is null then raise exception 'Authentication required.'; end if;
  select m.* into v_member
  from public.profiles p join public.members m on m.id=p.member_id
  where p.user_id=v_user;
  if not found or v_member.role not in ('Driver','Owner') then
    raise exception 'Only Driver and Team Owner can list Plan templates.';
  end if;
  if v_member.role='Owner' then
    select t.team_id into v_team_id from public.caleris_team_owner_tenures t
    where t.owner_member_id=v_member.id and t.ended_at is null
    order by t.started_at desc limit 1;
  else
    v_team_id:=v_member.team_id;
  end if;
  select s.id into v_season_id from public.license_seasons s
  where s.status='active' order by s.starts_on desc limit 1;

  for v_template in
    select * from public.caleris_management_plan_templates
    where is_active and owner_role=case when v_member.role='Owner' then 'Team Owner' else 'Driver' end
    order by title
  loop
    v_metric:=private.caleris_read_career_metric(v_member.id,v_team_id,v_template.source_metric,v_season_id,now());
    v_items:=v_items||jsonb_build_array(jsonb_build_object(
      'template_code',v_template.template_code,'owner_role',v_template.owner_role,
      'title',v_template.title,'description',v_template.description,
      'source_metric',v_template.source_metric,'metric_direction',v_template.metric_direction,
      'source_available',coalesce((v_metric->>'available')::boolean,false),
      'unavailable_reason',v_metric->>'reason','metric_snapshot',v_metric
    ));
  end loop;
  return v_items;
end;
$function$;

revoke all on function public.caleris_list_management_plan_templates() from public,anon;
grant execute on function public.caleris_list_management_plan_templates() to authenticated;

create or replace function public.caleris_create_management_plan_v2(
  p_horizon text,
  p_title text,
  p_description text,
  p_priority text,
  p_deadline timestamptz,
  p_milestones jsonb default '[]'::jsonb,
  p_template_code text default null,
  p_metric_key text default null,
  p_target_value numeric default null,
  p_direction text default null
)
returns uuid
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_user uuid:=(select auth.uid());
  v_member public.members%rowtype;
  v_team_id uuid;
  v_season_id uuid;
  v_template public.caleris_management_plan_templates%rowtype;
  v_metric_key text:=p_metric_key;
  v_direction text:=p_direction;
  v_metric jsonb;
  v_plan_id uuid;
  v_baseline numeric;
  v_source text:='self_reported';
  v_snapshot jsonb;
  v_milestone record;
  v_item record;
  v_total integer;
  v_index integer:=0;
begin
  if v_user is null then raise exception 'Authentication required.'; end if;
  select m.* into v_member from public.profiles p
  join public.members m on m.id=p.member_id where p.user_id=v_user;
  if not found or v_member.role not in ('Driver','Owner') then raise exception 'Only Driver and Team Owner can create plans.'; end if;

  if v_member.role='Owner' then
    select t.team_id into v_team_id from public.caleris_team_owner_tenures t
    where t.owner_member_id=v_member.id and t.ended_at is null
    order by t.started_at desc limit 1;
  else
    v_team_id:=v_member.team_id;
  end if;
  select s.id into v_season_id from public.license_seasons s
  where s.status='active' order by s.starts_on desc limit 1;

  if p_template_code is not null then
    select * into v_template from public.caleris_management_plan_templates t
    where t.template_code=p_template_code and t.is_active
      and t.owner_role=case when v_member.role='Owner' then 'Team Owner' else 'Driver' end;
    if not found then raise exception 'Plan template is unavailable for this role.'; end if;
    v_metric_key:=coalesce(v_metric_key,v_template.source_metric);
    v_direction:=coalesce(v_direction,v_template.metric_direction);
  end if;

  if v_metric_key is not null and coalesce(v_direction,'') not in ('gte','lte') then
    raise exception 'Metric direction must be gte or lte.';
  end if;

  if jsonb_typeof(coalesce(p_milestones,'[]'::jsonb))<>'array'
    or jsonb_array_length(coalesce(p_milestones,'[]'::jsonb))>30 then
    raise exception 'Milestones must be an array with at most 30 entries.';
  end if;

  v_plan_id:=public.caleris_create_management_plan(
    p_horizon,p_title,p_description,p_priority,p_deadline,'[]'::jsonb
  );

  v_total:=jsonb_array_length(coalesce(p_milestones,'[]'::jsonb));
  for v_item in
    select value,ordinality::integer as ordinal
    from jsonb_array_elements(coalesce(p_milestones,'[]'::jsonb)) with ordinality
  loop
    if length(trim(coalesce(v_item.value->>'title','')))=0 then
      raise exception 'Every milestone needs a title.';
    end if;
    insert into public.caleris_management_plan_milestones(plan_id,title,deadline,progress_snapshot)
    values(
      v_plan_id,trim(v_item.value->>'title'),nullif(v_item.value->>'deadline','')::timestamptz,
      jsonb_build_object('sort_order',v_item.ordinal,'source','self_reported','verified',false)
    );
  end loop;

  if v_metric_key is not null and p_target_value is not null then
    v_metric:=private.caleris_read_career_metric(v_member.id,v_team_id,v_metric_key,v_season_id,now());
    if coalesce((v_metric->>'available')::boolean,false) then
      v_baseline:=(v_metric->>'current_value')::numeric;
      if v_direction='gte' and p_target_value<=v_baseline then
        raise exception 'Target must exceed the current metric baseline.';
      elsif v_direction='lte' and p_target_value>=v_baseline then
        raise exception 'Target must improve on the current metric baseline.';
      end if;
      if v_metric_key='team_recruitment' and p_target_value>2 then
        raise exception 'Team roster target cannot exceed the two-driver Contract Engine limit.';
      end if;
      v_source:='authoritative_metric';
    end if;
  end if;

  v_snapshot:=jsonb_build_object(
    'source',v_source,'self_reported',v_source='self_reported',
    'verified',v_source='authoritative_metric','metric_key',case when v_source='authoritative_metric' then v_metric_key end,
    'requested_metric_key',v_metric_key,'metric_unavailable_reason',case when v_source='self_reported' then v_metric->>'reason' end,
    'baseline_value',case when v_source='authoritative_metric' then v_baseline end,
    'current_value',case when v_source='authoritative_metric' then v_baseline end,
    'target_value',case when v_source='authoritative_metric' then p_target_value end,
    'direction',case when v_source='authoritative_metric' then v_direction end,
    'progress_pct',0,'source_version','career-metric-v1','updated_at',now()
  );
  update public.caleris_management_plans
  set progress_snapshot=v_snapshot,updated_at=now()
  where id=v_plan_id and owner_member_id=v_member.id;

  if v_source='authoritative_metric' then
    select count(*) into v_total from public.caleris_management_plan_milestones m where m.plan_id=v_plan_id;
    for v_milestone in
      select m.id from public.caleris_management_plan_milestones m
      where m.plan_id=v_plan_id
      order by coalesce(nullif(m.progress_snapshot->>'sort_order','')::integer,999),m.created_at,m.id
    loop
      v_index:=v_index+1;
      update public.caleris_management_plan_milestones
      set progress_snapshot=jsonb_build_object(
        'source','authoritative_metric','verified',true,
        'sort_order',v_index,
        'progress_threshold_pct',round(100.0*v_index/nullif(v_total,0),2),
        'source_version','career-metric-v1'
      )
      where id=v_milestone.id;
    end loop;
  end if;

  insert into public.caleris_career_management_audit(
    actor_user_id,actor_member_id,entity_type,entity_id,action,after_state
  ) values(
    v_user,v_member.id,'management_plan',v_plan_id,'metric_source_configured',
    jsonb_build_object('source',v_source,'metric_key',v_metric_key,'target_value',p_target_value,'direction',v_direction,'metric_snapshot',v_metric)
  );
  return v_plan_id;
end;
$function$;

revoke all on function public.caleris_create_management_plan_v2(text,text,text,text,timestamptz,jsonb,text,text,numeric,text) from public,anon;
grant execute on function public.caleris_create_management_plan_v2(text,text,text,text,timestamptz,jsonb,text,text,numeric,text) to authenticated;

create or replace function public.caleris_refresh_management_plan_lifecycle()
returns jsonb
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_user uuid:=(select auth.uid());
  v_member_id uuid;
  v_plan public.caleris_management_plans%rowtype;
  v_metric jsonb;
  v_snapshot jsonb;
  v_progress numeric;
  v_expected numeric;
  v_current numeric;
  v_baseline numeric;
  v_target numeric;
  v_direction text;
  v_verified boolean;
  v_next_status text;
  v_previous jsonb;
  v_changed integer:=0;
  v_evaluated integer:=0;
  v_milestone record;
  v_milestone_total integer;
  v_milestone_index integer;
  v_threshold numeric;
  v_meaningful_change boolean;
begin
  if v_user is null then raise exception 'Authentication required.'; end if;
  select m.id into v_member_id from public.profiles p
  join public.members m on m.id=p.member_id where p.user_id=v_user;
  if v_member_id is null then raise exception 'Member profile not found.'; end if;

  for v_plan in
    select p.* from public.caleris_management_plans p
    where p.owner_member_id=v_member_id and p.status not in ('completed','failed','cancelled')
    order by p.created_at,p.id for update
  loop
    v_evaluated:=v_evaluated+1;
    v_previous:=to_jsonb(v_plan);
    v_snapshot:=coalesce(v_plan.progress_snapshot,'{}'::jsonb);
    v_progress:=least(100,greatest(0,coalesce(nullif(v_snapshot->>'progress_pct','')::numeric,0)));
    v_verified:=false;

    if nullif(v_snapshot->>'metric_key','') is not null
      and nullif(v_snapshot->>'target_value','') is not null then
      v_metric:=private.caleris_read_career_metric(
        v_member_id,null,v_snapshot->>'metric_key',v_plan.season_id,v_plan.created_at
      );
      if coalesce((v_metric->>'available')::boolean,false) then
        v_current:=(v_metric->>'current_value')::numeric;
        v_baseline:=(v_snapshot->>'baseline_value')::numeric;
        v_target:=(v_snapshot->>'target_value')::numeric;
        v_direction:=v_snapshot->>'direction';
        if v_direction='gte' and v_target>v_baseline then
          v_progress:=least(100,greatest(0,100*(v_current-v_baseline)/(v_target-v_baseline)));
        elsif v_direction='lte' and v_target<v_baseline then
          v_progress:=least(100,greatest(0,100*(v_baseline-v_current)/(v_baseline-v_target)));
        else
          v_progress:=0;
        end if;
        v_verified:=true;
        v_snapshot:=v_snapshot||jsonb_build_object(
          'source','authoritative_metric','self_reported',false,'verified',true,
          'current_value',v_current,'progress_pct',round(v_progress,2),
          'metric_sample_size',v_metric->'sample_size','metric_support',v_metric->'support'
        );

        select count(*) into v_milestone_total
        from public.caleris_management_plan_milestones m where m.plan_id=v_plan.id;
        v_milestone_index:=0;
        for v_milestone in
          select m.id,m.progress_snapshot
          from public.caleris_management_plan_milestones m
          where m.plan_id=v_plan.id
          order by coalesce(nullif(m.progress_snapshot->>'sort_order','')::integer,999),m.created_at,m.id
          for update
        loop
          v_milestone_index:=v_milestone_index+1;
          v_threshold:=coalesce(
            nullif(v_milestone.progress_snapshot->>'progress_threshold_pct','')::numeric,
            round(100.0*v_milestone_index/nullif(v_milestone_total,0),2)
          );
          update public.caleris_management_plan_milestones
          set status=case when v_progress>=v_threshold then 'completed' else 'not_started' end,
              completed_at=case when v_progress>=v_threshold then coalesce(completed_at,now()) else null end,
              progress_snapshot=coalesce(progress_snapshot,'{}'::jsonb)||jsonb_build_object(
                'source','authoritative_metric','verified',true,'progress_pct',round(v_progress,2),
                'progress_threshold_pct',v_threshold
              )
          where id=v_milestone.id;
        end loop;
      else
        v_snapshot:=v_snapshot||jsonb_build_object(
          'source','unavailable','verified',false,'metric_unavailable_reason',v_metric->>'reason'
        );
      end if;
    else
      v_snapshot:=v_snapshot||jsonb_build_object(
        'source','self_reported','self_reported',true,'verified',false
      );
    end if;

    v_expected:=case when v_plan.deadline<=v_plan.created_at then 100
      else least(100,greatest(0,100*extract(epoch from (now()-v_plan.created_at))
        /nullif(extract(epoch from (v_plan.deadline-v_plan.created_at)),0))) end;

    v_next_status:=case
      when v_verified and v_progress>=100 then 'completed'
      when v_plan.deadline+interval '7 days'<now() and v_progress<100 then 'failed'
      when v_expected-v_progress>=20 then 'at_risk'
      when v_progress=0 then 'not_started'
      when v_progress>=v_expected then 'on_track'
      else 'in_progress'
    end;

    v_snapshot:=v_snapshot||jsonb_build_object(
      'progress_pct',round(v_progress,2),'expected_progress_pct',round(v_expected,2)
    );

    v_meaningful_change:=
      v_plan.status is distinct from v_next_status
      or v_plan.progress_snapshot->>'progress_pct' is distinct from v_snapshot->>'progress_pct'
      or v_plan.progress_snapshot->>'current_value' is distinct from v_snapshot->>'current_value'
      or v_plan.progress_snapshot->>'verified' is distinct from v_snapshot->>'verified'
      or v_plan.progress_snapshot->>'metric_unavailable_reason' is distinct from v_snapshot->>'metric_unavailable_reason';

    update public.caleris_management_plans
    set status=v_next_status,progress_snapshot=v_snapshot,
        completed_at=case when v_next_status='completed' then coalesce(completed_at,now()) else null end,
        updated_at=now()
    where id=v_plan.id
      and (status is distinct from v_next_status or progress_snapshot is distinct from v_snapshot);

    if found then
      v_changed:=v_changed+1;
      if v_meaningful_change then
        insert into public.caleris_career_management_audit(
          actor_user_id,actor_member_id,entity_type,entity_id,action,before_state,after_state
        ) values(
          v_user,v_member_id,'management_plan',v_plan.id,'lifecycle_metric_evaluated',
          jsonb_build_object('status',v_plan.status,'progress_snapshot',v_plan.progress_snapshot),
          jsonb_build_object('status',v_next_status,'progress_snapshot',v_snapshot)
        );
      end if;
    end if;
  end loop;
  return jsonb_build_object('evaluated_count',v_evaluated,'updated_count',v_changed);
end;
$function$;

revoke all on function public.caleris_refresh_management_plan_lifecycle() from public,anon;
grant execute on function public.caleris_refresh_management_plan_lifecycle() to authenticated;

create or replace function public.caleris_update_management_plan_progress(
  p_plan_id uuid,p_status text,p_progress_snapshot jsonb,p_evaluation_note text default null
)
returns void
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_user uuid:=(select auth.uid());
  v_member_id uuid;
  v_plan public.caleris_management_plans%rowtype;
  v_before jsonb;
  v_progress numeric;
  v_expected numeric;
  v_status text;
  v_snapshot jsonb;
begin
  if v_user is null then raise exception 'Authentication required.'; end if;
  select m.id into v_member_id from public.profiles p join public.members m on m.id=p.member_id where p.user_id=v_user;
  if v_member_id is null then raise exception 'Member profile not found.'; end if;
  if p_status is null or p_status not in ('not_started','in_progress','on_track','at_risk') then
    raise exception 'Plan completion and failure are system-verified states.';
  end if;
  if jsonb_typeof(coalesce(p_progress_snapshot,'{}'::jsonb))<>'object' then
    raise exception 'Progress snapshot must be an object.';
  end if;
  if p_progress_snapshot ? 'metric_key' or p_progress_snapshot ? 'target_value' or p_progress_snapshot ? 'direction' then
    raise exception 'Metric configuration must be set through the verified Plan creation workflow.';
  end if;
  if coalesce(p_progress_snapshot->>'progress_pct','') !~ '^[0-9]+([.][0-9]{1,3})?$' then
    raise exception 'Progress must be a number from 0 to 100.';
  end if;
  v_progress:=(p_progress_snapshot->>'progress_pct')::numeric;
  if v_progress<0 or v_progress>100 then raise exception 'Progress must be between 0 and 100.'; end if;
  if length(coalesce(p_evaluation_note,''))>1000 then raise exception 'Evaluation note is too long.'; end if;
  select p.* into v_plan from public.caleris_management_plans p
  where p.id=p_plan_id and p.owner_member_id=v_member_id
    and p.status not in ('completed','failed','cancelled') for update;
  if not found then raise exception 'Editable plan not found.'; end if;
  if nullif(v_plan.progress_snapshot->>'metric_key','') is not null then
    raise exception 'Metric-backed Plan progress is server-verified and cannot be manually overwritten.';
  end if;
  v_expected:=case when v_plan.deadline<=v_plan.created_at then 100
    else least(100,greatest(0,100*extract(epoch from (now()-v_plan.created_at))
      /nullif(extract(epoch from (v_plan.deadline-v_plan.created_at)),0))) end;
  if now()>v_plan.deadline+interval '7 days' and v_progress<100 then v_status:='failed';
  elsif v_progress=0 then v_status:='not_started';
  elsif v_expected-v_progress>=20 then v_status:='at_risk';
  elsif p_status='in_progress' then v_status:='in_progress';
  else v_status:='on_track'; end if;
  v_before:=to_jsonb(v_plan);
  v_snapshot:=coalesce(p_progress_snapshot,'{}'::jsonb)||jsonb_build_object(
    'progress_pct',v_progress,'expected_progress_pct',round(v_expected,2),
    'source','self_reported','self_reported',true,'verified',false,'updated_at',now()
  );
  update public.caleris_management_plans
  set status=v_status,progress_snapshot=v_snapshot,
      evaluation_note=nullif(trim(coalesce(p_evaluation_note,'')),''),
      updated_at=now(),completed_at=null
  where id=p_plan_id;
  insert into public.caleris_career_management_audit(
    actor_user_id,actor_member_id,entity_type,entity_id,action,before_state,after_state
  ) values(v_user,v_member_id,'management_plan',p_plan_id,'self_reported_progress_updated',
    v_before,jsonb_build_object('status',v_status,'progress_snapshot',v_snapshot,'evaluation_note',p_evaluation_note));
end;
$function$;

create or replace function public.caleris_update_management_plan_milestone(
  p_milestone_id uuid,p_completed boolean,p_note text default null
)
returns void
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_user uuid:=(select auth.uid());
  v_member_id uuid;
  v_plan public.caleris_management_plans%rowtype;
  v_milestone public.caleris_management_plan_milestones%rowtype;
  v_before jsonb;
  v_after jsonb;
begin
  if v_user is null then raise exception 'Authentication required.'; end if;
  if p_completed is null then raise exception 'Milestone completion state is required.'; end if;
  if length(coalesce(p_note,''))>1000 then raise exception 'Milestone note is too long.'; end if;
  select m.id into v_member_id from public.profiles p join public.members m on m.id=p.member_id where p.user_id=v_user;
  if v_member_id is null then raise exception 'Member profile not found.'; end if;
  select p.* into v_plan
  from public.caleris_management_plans p
  join public.caleris_management_plan_milestones m on m.plan_id=p.id
  where m.id=p_milestone_id and p.owner_member_id=v_member_id
    and p.status not in ('completed','failed','cancelled') for update of p;
  if not found then raise exception 'Active plan milestone not found.'; end if;
  if nullif(v_plan.progress_snapshot->>'metric_key','') is not null then
    raise exception 'Metric-backed Plan milestones are automatically verified and cannot be manually changed.';
  end if;
  select m.* into v_milestone from public.caleris_management_plan_milestones m
  where m.id=p_milestone_id and m.plan_id=v_plan.id for update;
  if not found then raise exception 'Plan milestone not found.'; end if;
  v_before:=to_jsonb(v_milestone);
  update public.caleris_management_plan_milestones
  set status=case when p_completed then 'completed' else 'not_started' end,
      completed_at=case when p_completed then now() else null end,
      progress_snapshot=coalesce(progress_snapshot,'{}'::jsonb)||jsonb_build_object(
        'source','self_reported','self_reported',true,'verified',false,
        'manual_note',nullif(trim(coalesce(p_note,'')),''),'updated_at',now()
      )
  where id=p_milestone_id;
  select to_jsonb(m) into v_after from public.caleris_management_plan_milestones m where m.id=p_milestone_id;
  insert into public.caleris_career_management_audit(
    actor_user_id,actor_member_id,entity_type,entity_id,action,before_state,after_state
  ) values(v_user,v_member_id,'management_plan_milestone',p_milestone_id,
    case when p_completed then 'self_reported_completion' else 'self_reported_reopened' end,v_before,v_after);
end;
$function$;

revoke all on function public.caleris_update_management_plan_progress(uuid,text,jsonb,text) from public,anon;
grant execute on function public.caleris_update_management_plan_progress(uuid,text,jsonb,text) to authenticated;
revoke all on function public.caleris_update_management_plan_milestone(uuid,boolean,text) from public,anon;
grant execute on function public.caleris_update_management_plan_milestone(uuid,boolean,text) to authenticated;

commit;
