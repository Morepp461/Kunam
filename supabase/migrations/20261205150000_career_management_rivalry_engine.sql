-- CALERIS Career Management: source-backed Driver, Team and multi-party Rivalry lifecycle.
begin;

create unique index if not exists caleris_rivalry_pair_key_unique_idx
  on public.caleris_rivalries(season_id,rivalry_type,(statistics->>'pair_key'))
  where statistics ? 'pair_key';

create unique index if not exists caleris_rivalry_participant_unique_idx
  on public.caleris_rivalry_participants(rivalry_id,participant_type,(coalesce(member_id,team_id)));

create index if not exists caleris_rivalry_participants_member_lookup_idx
  on public.caleris_rivalry_participants(member_id,rivalry_id)
  where member_id is not null;
create index if not exists caleris_rivalry_participants_team_lookup_idx
  on public.caleris_rivalry_participants(team_id,rivalry_id)
  where team_id is not null;
create index if not exists caleris_rivalries_season_status_idx
  on public.caleris_rivalries(season_id,status,rivalry_type);

create or replace function private.finalize_caleris_rivalries_for_season(p_season_id uuid)
returns integer
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_rivalry record;
  v_participant record;
  v_before jsonb;
  v_after jsonb;
  v_updated integer:=0;
begin
  if p_season_id is null then raise exception 'Season is required.'; end if;

  for v_rivalry in
    select r.*
    from public.caleris_rivalries r
    where r.season_id=p_season_id
      and r.status in ('emerging','active','dormant')
    order by r.created_at,r.id
    for update
  loop
    v_before:=to_jsonb(v_rivalry);
    update public.caleris_rivalries
    set status='official',evaluated_at=now(),updated_at=now(),
        statistics=statistics||jsonb_build_object('season_finalized',true,'evaluated_at',now())
    where id=v_rivalry.id
    returning * into v_rivalry;
    v_after:=to_jsonb(v_rivalry);

    insert into public.caleris_career_management_audit(
      actor_user_id,actor_member_id,entity_type,entity_id,action,before_state,after_state
    ) values(
      null,null,'rivalry',v_rivalry.id,'season_end_official_evaluation',v_before,v_after
    );

    for v_participant in
      select p.* from public.caleris_rivalry_participants p
      where p.rivalry_id=v_rivalry.id
    loop
      if v_participant.participant_type='driver' then
        insert into public.caleris_career_history_events(
          member_id,team_id,season_id,event_type,source_table,source_id,
          visibility,summary,details,occurred_at
        )
        select v_participant.member_id,m.team_id,p_season_id,'rivalry_official',
          'caleris_rivalries',v_rivalry.id,'public',
          'Rivalry officially evaluated: '||initcap(v_rivalry.intensity),
          jsonb_build_object(
            'rivalry_id',v_rivalry.id,'rivalry_type',v_rivalry.rivalry_type,
            'intensity',v_rivalry.intensity,'status','official',
            'score',v_rivalry.statistics->'score'
          ),now()
        from public.members m
        where m.id=v_participant.member_id
          and not exists(
            select 1 from public.caleris_career_history_events h
            where h.member_id=v_participant.member_id
              and h.source_table='caleris_rivalries'
              and h.source_id=v_rivalry.id
              and h.event_type='rivalry_official'
          );
      else
        insert into public.caleris_team_history_events(
          team_id,season_id,event_type,source_table,source_id,
          visibility,summary,details,occurred_at
        )
        select v_participant.team_id,p_season_id,'rivalry_official',
          'caleris_rivalries',v_rivalry.id,'public',
          'Rivalry officially evaluated: '||initcap(v_rivalry.intensity),
          jsonb_build_object(
            'rivalry_id',v_rivalry.id,'rivalry_type',v_rivalry.rivalry_type,
            'intensity',v_rivalry.intensity,'status','official',
            'score',v_rivalry.statistics->'score'
          ),now()
        where not exists(
          select 1 from public.caleris_team_history_events h
          where h.team_id=v_participant.team_id
            and h.source_table='caleris_rivalries'
            and h.source_id=v_rivalry.id
            and h.event_type='rivalry_official'
        );
      end if;
    end loop;
    v_updated:=v_updated+1;
  end loop;
  return v_updated;
end;
$function$;

create or replace function private.refresh_caleris_rivalries_for_season(p_season_id uuid)
returns jsonb
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_season_status text;
  v_candidate record;
  v_existing public.caleris_rivalries%rowtype;
  v_rivalry_id uuid;
  v_participant jsonb;
  v_before jsonb;
  v_after jsonb;
  v_other_names text;
  v_new_status text;
  v_created integer:=0;
  v_updated integer:=0;
  v_dormant integer:=0;
  v_multi_created integer:=0;
begin
  select s.status into v_season_status
  from public.license_seasons s where s.id=p_season_id;
  if not found then raise exception 'Season not found.'; end if;

  drop table if exists pg_temp.caleris_rivalry_candidates;
  create temp table caleris_rivalry_candidates(
    rivalry_type text not null,
    pair_key text not null,
    left_id uuid not null,
    right_id uuid not null,
    left_name text not null,
    right_name text not null,
    division_key text not null,
    score numeric(6,2) not null,
    intensity text not null,
    candidate_status text not null,
    encounters integer not null,
    started_at timestamptz not null,
    statistics jsonb not null,
    participants jsonb not null,
    primary key(rivalry_type,pair_key)
  ) on commit drop;

  -- Driver Rivalry: official head-to-head, division standings, championship contention,
  -- encounter frequency and consistency within the latest six completed rounds.
  with all_rounds as (
    select r.id,r.season_division_id,r.round_number,r.race_starts_at,
      row_number() over(
        partition by r.season_division_id
        order by r.race_starts_at desc,r.round_number desc,r.id
      ) as round_rank
    from public.license_rounds r
    join public.license_season_divisions d on d.id=r.season_division_id
    where d.season_id=p_season_id and r.race_lifecycle_status='completed'
  ),
  recent_rounds as (
    select * from all_rounds where round_rank<=6
  ),
  recent_results as (
    select e.member_id,e.round_id,e.finish_status,e.finishing_position,
      coalesce(rs.points_total,0) as points_total,
      r.season_division_id,r.race_starts_at,
      coalesce(e.driver_name_snapshot,m.character_name,'Driver') as display_name
    from public.caleris_race_result_entries e
    join recent_rounds r on r.id=e.round_id
    left join public.license_round_standings rs
      on rs.round_id=e.round_id and rs.member_id=e.member_id
    left join public.members m on m.id=e.member_id
  ),
  pair_stats as (
    select a.season_division_id,a.member_id as left_id,b.member_id as right_id,
      max(a.display_name) as left_name,max(b.display_name) as right_name,
      count(*)::integer as encounters,
      count(*) filter(where
        a.finish_status='finished' and (
          b.finish_status<>'finished'
          or a.finishing_position<b.finishing_position
        )
      )::integer as wins_a,
      count(*) filter(where
        b.finish_status='finished' and (
          a.finish_status<>'finished'
          or b.finishing_position<a.finishing_position
        )
      )::integer as wins_b,
      avg(a.finishing_position) filter(where a.finish_status='finished') as avg_a,
      avg(b.finishing_position) filter(where b.finish_status='finished') as avg_b,
      stddev_samp(a.finishing_position) filter(where a.finish_status='finished') as sd_a,
      stddev_samp(b.finishing_position) filter(where b.finish_status='finished') as sd_b,
      min(a.race_starts_at) as started_at
    from recent_results a
    join recent_results b
      on b.round_id=a.round_id
      and b.season_division_id=a.season_division_id
      and a.member_id<b.member_id
    group by a.season_division_id,a.member_id,b.member_id
    having count(*)>=3
  ),
  season_points as (
    select r.season_division_id,rs.member_id,sum(rs.points_total) as points
    from public.license_round_standings rs
    join public.license_rounds r on r.id=rs.round_id
    join public.license_season_divisions d on d.id=r.season_division_id
    where d.season_id=p_season_id and r.race_lifecycle_status='completed'
    group by r.season_division_id,rs.member_id
  ),
  standings as (
    select sp.*,
      rank() over(partition by sp.season_division_id order by sp.points desc) as standing_position,
      count(*) over(partition by sp.season_division_id) as field_count,
      max(sp.points) over(partition by sp.season_division_id) as leader_points
    from season_points sp
  ),
  scored as (
    select p.*,
      case when sa.member_id is null or sb.member_id is null then 0
        else 100*(1-abs(sa.standing_position-sb.standing_position)::numeric/greatest(1,sa.field_count-1)) end as standings_score,
      case when sa.member_id is null or sb.member_id is null then 0
        else 100*(1-least(1,abs(sa.points-sb.points)::numeric/greatest(sa.leader_points,sb.leader_points,1))) end as championship_score,
      100*(1-abs(p.wins_a-p.wins_b)::numeric/greatest(1,p.encounters)) as h2h_score,
      least(100,100*p.encounters::numeric/6) as frequency_score,
      case when p.sd_a is null or p.sd_b is null then 0
        else 100*(1-least(1,abs(p.sd_a-p.sd_b)/greatest(p.sd_a,p.sd_b,1))) end as consistency_score
    from pair_stats p
    left join standings sa on sa.season_division_id=p.season_division_id and sa.member_id=p.left_id
    left join standings sb on sb.season_division_id=p.season_division_id and sb.member_id=p.right_id
  ),
  weighted as (
    select s.*,
      round(
        0.35*s.h2h_score
        +0.20*s.standings_score
        +0.20*s.championship_score
        +0.15*s.frequency_score
        +0.10*s.consistency_score,2
      ) as overall_score
    from scored s
  )
  insert into pg_temp.caleris_rivalry_candidates(
    rivalry_type,pair_key,left_id,right_id,left_name,right_name,division_key,score,intensity,candidate_status,
    encounters,started_at,statistics,participants
  )
  select 'driver',
    w.left_id::text||':'||w.right_id::text,w.left_id,w.right_id,w.left_name,w.right_name,
    d.division_key,w.overall_score,
    case when w.overall_score>=80 then 'legendary'
      when w.overall_score>=65 then 'intense'
      when w.overall_score>=50 then 'competitive'
      when w.overall_score>=35 then 'emerging'
      else 'minor' end,
    case when w.overall_score>=50 then 'active' else 'emerging' end,
    w.encounters,w.started_at,
    jsonb_build_object(
      'pair_key',w.left_id::text||':'||w.right_id::text,
      'score',w.overall_score,'encounters',w.encounters,
      'rolling_window_rounds',6,'division_key',d.division_key,
      'source','official_race_results'
    ),
    jsonb_build_array(
      jsonb_build_object('type','driver','id',w.left_id,'name',w.left_name),
      jsonb_build_object('type','driver','id',w.right_id,'name',w.right_name)
    )
  from weighted w
  join public.license_season_divisions d on d.id=w.season_division_id
  where w.overall_score>=20;

  -- Team Rivalry: weights 30/20/20/15/15 as selected for this implementation.
  with all_rounds as (
    select r.id,r.season_division_id,r.round_number,r.race_starts_at,
      row_number() over(
        partition by r.season_division_id
        order by r.race_starts_at desc,r.round_number desc,r.id
      ) as round_rank
    from public.license_rounds r
    join public.license_season_divisions d on d.id=r.season_division_id
    where d.season_id=p_season_id and r.race_lifecycle_status='completed'
  ),
  recent_rounds as (
    select * from all_rounds where round_rank<=6
  ),
  team_round_points as (
    select r.season_division_id,r.id as round_id,r.race_starts_at,
      rs.team_id_snapshot as team_id,
      coalesce(max(rs.team_name_snapshot),max(t.name),'Team') as team_name,
      sum(rs.points_total) as points_total
    from public.license_round_standings rs
    join recent_rounds r on r.id=rs.round_id
    left join public.teams t on t.id=rs.team_id_snapshot
    where rs.team_id_snapshot is not null
      and not exists(
        select 1 from public.caleris_team_inactivity_states i
        where i.team_id=rs.team_id_snapshot and i.status in ('awaiting_compensation','frozen')
      )
    group by r.season_division_id,r.id,r.race_starts_at,rs.team_id_snapshot
  ),
  pair_stats as (
    select a.season_division_id,a.team_id as left_id,b.team_id as right_id,
      max(a.team_name) as left_name,max(b.team_name) as right_name,
      count(*)::integer as encounters,
      count(*) filter(where a.points_total>b.points_total)::integer as wins_a,
      count(*) filter(where b.points_total>a.points_total)::integer as wins_b,
      stddev_samp(a.points_total) as sd_a,
      stddev_samp(b.points_total) as sd_b,
      min(a.race_starts_at) as started_at
    from team_round_points a
    join team_round_points b
      on b.round_id=a.round_id
      and b.season_division_id=a.season_division_id
      and a.team_id<b.team_id
    group by a.season_division_id,a.team_id,b.team_id
    having count(*)>=3
  ),
  team_season_points as (
    select r.season_division_id,rs.team_id_snapshot as team_id,sum(rs.points_total) as points
    from public.license_round_standings rs
    join public.license_rounds r on r.id=rs.round_id
    join public.license_season_divisions d on d.id=r.season_division_id
    where d.season_id=p_season_id
      and r.race_lifecycle_status='completed'
      and rs.team_id_snapshot is not null
      and not exists(
        select 1 from public.caleris_team_inactivity_states i
        where i.team_id=rs.team_id_snapshot and i.status in ('awaiting_compensation','frozen')
      )
    group by r.season_division_id,rs.team_id_snapshot
  ),
  standings as (
    select sp.*,
      rank() over(partition by sp.season_division_id order by sp.points desc) as standing_position,
      count(*) over(partition by sp.season_division_id) as field_count,
      max(sp.points) over(partition by sp.season_division_id) as leader_points
    from team_season_points sp
  ),
  scored as (
    select p.*,
      case when sa.team_id is null or sb.team_id is null then 0
        else 100*(1-abs(sa.standing_position-sb.standing_position)::numeric/greatest(1,sa.field_count-1)) end as standings_score,
      case when sa.team_id is null or sb.team_id is null then 0
        else 100*(1-least(1,abs(sa.points-sb.points)::numeric/greatest(sa.leader_points,sb.leader_points,1))) end as championship_score,
      100*(1-abs(p.wins_a-p.wins_b)::numeric/greatest(1,p.encounters)) as results_score,
      least(100,100*p.encounters::numeric/6) as frequency_score,
      case when p.sd_a is null or p.sd_b is null then 0
        else 100*(1-least(1,abs(p.sd_a-p.sd_b)/greatest(p.sd_a,p.sd_b,1))) end as consistency_score
    from pair_stats p
    left join standings sa on sa.season_division_id=p.season_division_id and sa.team_id=p.left_id
    left join standings sb on sb.season_division_id=p.season_division_id and sb.team_id=p.right_id
  ),
  weighted as (
    select s.*,
      round(
        0.30*s.results_score
        +0.20*s.standings_score
        +0.20*s.championship_score
        +0.15*s.frequency_score
        +0.15*s.consistency_score,2
      ) as overall_score
    from scored s
  )
  insert into pg_temp.caleris_rivalry_candidates(
    rivalry_type,pair_key,left_id,right_id,left_name,right_name,division_key,score,intensity,candidate_status,
    encounters,started_at,statistics,participants
  )
  select 'team',
    w.left_id::text||':'||w.right_id::text,w.left_id,w.right_id,w.left_name,w.right_name,
    d.division_key,w.overall_score,
    case when w.overall_score>=80 then 'legendary'
      when w.overall_score>=65 then 'intense'
      when w.overall_score>=50 then 'competitive'
      when w.overall_score>=35 then 'emerging'
      else 'minor' end,
    case when w.overall_score>=50 then 'active' else 'emerging' end,
    w.encounters,w.started_at,
    jsonb_build_object(
      'pair_key',w.left_id::text||':'||w.right_id::text,
      'score',w.overall_score,'encounters',w.encounters,
      'rolling_window_rounds',6,'division_key',d.division_key,
      'source','official_team_round_points'
    ),
    jsonb_build_array(
      jsonb_build_object('type','team','id',w.left_id,'name',w.left_name),
      jsonb_build_object('type','team','id',w.right_id,'name',w.right_name)
    )
  from weighted w
  join public.license_season_divisions d on d.id=w.season_division_id
  where w.overall_score>=20;

  -- Three-way rivalry groups are formed only when every pair in the triangle
  -- already qualifies as an Emerging-or-stronger rivalry.
  with edges as (
    select * from pg_temp.caleris_rivalry_candidates
    where rivalry_type in ('driver','team') and score>=35
  ),
  triangles as (
    select a.rivalry_type as participant_type,
      a.left_id as id1,a.right_id as id2,b.right_id as id3,
      a.left_name as name1,a.right_name as name2,b.right_name as name3,
      a.division_key,
      round((a.score+b.score+c.score)/3,2) as overall_score,
      least(a.encounters,b.encounters,c.encounters) as encounters,
      least(a.started_at,b.started_at,c.started_at) as started_at
    from edges a
    join edges b
      on b.rivalry_type=a.rivalry_type
      and b.left_id=a.left_id and b.right_id>a.right_id
      and b.division_key=a.division_key
    join edges c
      on c.rivalry_type=a.rivalry_type
      and c.left_id=a.right_id and c.right_id=b.right_id
      and c.division_key=a.division_key
  )
  insert into pg_temp.caleris_rivalry_candidates(
    rivalry_type,pair_key,left_id,right_id,left_name,right_name,division_key,score,intensity,candidate_status,
    encounters,started_at,statistics,participants
  )
  select 'multi_party',
    t.id1::text||':'||t.id2::text||':'||t.id3::text,t.id1,t.id2,t.name1,t.name2,
    t.division_key,t.overall_score,
    case when t.overall_score>=80 then 'legendary'
      when t.overall_score>=65 then 'intense'
      when t.overall_score>=50 then 'competitive'
      when t.overall_score>=35 then 'emerging'
      else 'minor' end,
    case when t.overall_score>=50 then 'active' else 'emerging' end,
    t.encounters,t.started_at,
    jsonb_build_object(
      'pair_key',t.id1::text||':'||t.id2::text||':'||t.id3::text,
      'score',t.overall_score,'encounters',t.encounters,
      'rolling_window_rounds',6,'division_key',t.division_key,
      'source','three_pairwise_rivalries'
    ),
    jsonb_build_array(
      jsonb_build_object('type',t.participant_type,'id',t.id1,'name',t.name1),
      jsonb_build_object('type',t.participant_type,'id',t.id2,'name',t.name2),
      jsonb_build_object('type',t.participant_type,'id',t.id3,'name',t.name3)
    )
  from triangles t;

  for v_candidate in
    select * from pg_temp.caleris_rivalry_candidates
    order by rivalry_type,pair_key
  loop
    v_new_status:=v_candidate.candidate_status;
    select * into v_existing
    from public.caleris_rivalries r
    where r.season_id=p_season_id
      and r.rivalry_type=v_candidate.rivalry_type
      and r.statistics->>'pair_key'=v_candidate.pair_key
    for update;

    if found then
      if v_existing.status in ('ended','official') then
        continue;
      end if;
      v_before:=to_jsonb(v_existing);
      update public.caleris_rivalries
      set intensity=v_candidate.intensity,
          status=v_new_status,
          statistics=v_candidate.statistics,
          started_at=least(started_at,v_candidate.started_at),
          evaluated_at=case when v_new_status='official' then now() else evaluated_at end,
          updated_at=now()
      where id=v_existing.id
      returning * into v_existing;
      v_rivalry_id:=v_existing.id;
      v_after:=to_jsonb(v_existing);
      if v_before is distinct from v_after then
        insert into public.caleris_career_management_audit(
          actor_user_id,actor_member_id,entity_type,entity_id,action,before_state,after_state
        ) values(null,null,'rivalry',v_rivalry_id,'rivalry_refreshed',v_before,v_after);
        v_updated:=v_updated+1;
      end if;
    else
      insert into public.caleris_rivalries(
        rivalry_type,season_id,status,intensity,started_at,statistics,source_version
      ) values(
        v_candidate.rivalry_type,p_season_id,v_new_status,v_candidate.intensity,
        v_candidate.started_at,v_candidate.statistics,'rivalry-v1'
      ) returning id into v_rivalry_id;
      v_created:=v_created+1;
      if v_candidate.rivalry_type='multi_party' then v_multi_created:=v_multi_created+1; end if;
      v_after:=jsonb_build_object(
        'rivalry_type',v_candidate.rivalry_type,'status',v_new_status,
        'intensity',v_candidate.intensity,'statistics',v_candidate.statistics
      );
      insert into public.caleris_career_management_audit(
        actor_user_id,actor_member_id,entity_type,entity_id,action,after_state
      ) values(null,null,'rivalry',v_rivalry_id,'rivalry_created',v_after);

      for v_participant in
        select value from jsonb_array_elements(v_candidate.participants)
      loop
        v_other_names:=(
          select string_agg(p.value->>'name',' · ' order by p.ordinality)
          from jsonb_array_elements(v_candidate.participants) with ordinality p(value,ordinality)
          where p.value->>'id'<>v_participant->>'id'
        );
        if v_participant->>'type'='driver' then
          insert into public.caleris_career_history_events(
            member_id,team_id,season_id,event_type,source_table,source_id,
            visibility,summary,details,occurred_at
          )
          select m.id,m.team_id,p_season_id,'rivalry_formed','caleris_rivalries',
            v_rivalry_id,'public','Rivalry formed with '||coalesce(v_other_names,'another competitor'),
            jsonb_build_object(
              'rivalry_id',v_rivalry_id,'rivalry_type',v_candidate.rivalry_type,
              'intensity',v_candidate.intensity,'score',v_candidate.score
            ),v_candidate.started_at
          from public.members m
          where m.id=(v_participant->>'id')::uuid
            and not exists(
              select 1 from public.caleris_career_history_events h
              where h.member_id=m.id and h.source_table='caleris_rivalries'
                and h.source_id=v_rivalry_id and h.event_type='rivalry_formed'
            );
        else
          insert into public.caleris_team_history_events(
            team_id,season_id,event_type,source_table,source_id,
            visibility,summary,details,occurred_at
          )
          select t.id,p_season_id,'rivalry_formed','caleris_rivalries',
            v_rivalry_id,'public','Rivalry formed with '||coalesce(v_other_names,'another competitor'),
            jsonb_build_object(
              'rivalry_id',v_rivalry_id,'rivalry_type',v_candidate.rivalry_type,
              'intensity',v_candidate.intensity,'score',v_candidate.score
            ),v_candidate.started_at
          from public.teams t
          where t.id=(v_participant->>'id')::uuid
            and not exists(
              select 1 from public.caleris_team_history_events h
              where h.team_id=t.id and h.source_table='caleris_rivalries'
                and h.source_id=v_rivalry_id and h.event_type='rivalry_formed'
            );
        end if;
      end loop;
    end if;

    insert into public.caleris_rivalry_participants(
      rivalry_id,participant_type,member_id,team_id,display_name_snapshot
    )
    select v_rivalry_id,
      p.value->>'type',
      case when p.value->>'type'='driver' then (p.value->>'id')::uuid end,
      case when p.value->>'type'='team' then (p.value->>'id')::uuid end,
      coalesce(nullif(p.value->>'name',''),'Competitor')
    from jsonb_array_elements(v_candidate.participants) p(value)
    where not exists(
      select 1 from public.caleris_rivalry_participants existing
      where existing.rivalry_id=v_rivalry_id
        and existing.participant_type=p.value->>'type'
        and coalesce(existing.member_id,existing.team_id)=(p.value->>'id')::uuid
    );
  end loop;

  if v_season_status<>'completed' then
    for v_existing in
      select r.* from public.caleris_rivalries r
      where r.season_id=p_season_id
        and r.status in ('emerging','active')
        and r.rivalry_type in ('driver','team','multi_party')
        and not exists(
          select 1 from pg_temp.caleris_rivalry_candidates c
          where c.rivalry_type=r.rivalry_type
            and c.pair_key=r.statistics->>'pair_key'
        )
      for update
    loop
      v_before:=to_jsonb(v_existing);
      update public.caleris_rivalries
      set status='dormant',updated_at=now(),
          statistics=statistics||jsonb_build_object('last_evaluated_at',now())
      where id=v_existing.id
      returning * into v_existing;
      insert into public.caleris_career_management_audit(
        actor_user_id,actor_member_id,entity_type,entity_id,action,before_state,after_state
      ) values(null,null,'rivalry',v_existing.id,'rivalry_became_dormant',v_before,to_jsonb(v_existing));
      v_dormant:=v_dormant+1;
    end loop;
  else
    perform private.finalize_caleris_rivalries_for_season(p_season_id);
  end if;

  return jsonb_build_object(
    'season_id',p_season_id,'created',v_created,'updated',v_updated,
    'dormant',v_dormant,'multi_party_created',v_multi_created
  );
end;
$function$;

create or replace function private.caleris_rivalry_round_completed_trigger()
returns trigger
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_season_id uuid;
begin
  if new.race_lifecycle_status<>'completed'
    or old.race_lifecycle_status is not distinct from new.race_lifecycle_status then
    return new;
  end if;
  select d.season_id into v_season_id
  from public.license_season_divisions d
  where d.id=new.season_division_id;
  if v_season_id is not null then
    perform private.refresh_caleris_rivalries_for_season(v_season_id);
  end if;
  return new;
end;
$function$;

create or replace function private.caleris_rivalry_season_finalization_trigger()
returns trigger
language plpgsql
security definer
set search_path=''
as $function$
begin
  if new.status='completed' and old.status is distinct from new.status then
    perform private.finalize_caleris_rivalries_for_season(new.id);
  end if;
  return new;
end;
$function$;

create or replace function private.caleris_rivalry_team_inactive_trigger()
returns trigger
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_rivalry record;
  v_participant record;
  v_before jsonb;
  v_after jsonb;
begin
  if new.status not in ('awaiting_compensation','frozen') then return new; end if;
  if tg_op='UPDATE' and old.status is not distinct from new.status then return new; end if;

  for v_rivalry in
    select r.*
    from public.caleris_rivalries r
    join public.caleris_rivalry_participants p on p.rivalry_id=r.id
    where p.participant_type='team' and p.team_id=new.team_id
      and r.rivalry_type in ('team','multi_party')
      and r.status<>'ended'
    for update of r
  loop
    v_before:=to_jsonb(v_rivalry);
    update public.caleris_rivalries
    set status='ended',ended_at=now(),updated_at=now(),
        statistics=statistics||jsonb_build_object(
          'ended_reason','team_inactive',
          'inactive_team_id',new.team_id,
          'ended_at',now()
        )
    where id=v_rivalry.id
    returning * into v_rivalry;
    v_after:=to_jsonb(v_rivalry);

    insert into public.caleris_career_management_audit(
      actor_user_id,actor_member_id,entity_type,entity_id,action,before_state,after_state
    ) values(null,null,'rivalry',v_rivalry.id,'team_rivalry_ended_inactive_team',v_before,v_after);

    for v_participant in
      select p.team_id
      from public.caleris_rivalry_participants p
      where p.rivalry_id=v_rivalry.id and p.participant_type='team'
    loop
      insert into public.caleris_team_history_events(
        team_id,season_id,event_type,source_table,source_id,
        visibility,summary,details,occurred_at
      )
      select v_participant.team_id,v_rivalry.season_id,'rivalry_ended',
        'caleris_rivalries',v_rivalry.id,'public',
        'Rivalry ended because a participating team became inactive',
        jsonb_build_object(
          'rivalry_id',v_rivalry.id,'rivalry_type',v_rivalry.rivalry_type,
          'ended_reason','team_inactive','inactive_team_id',new.team_id
        ),now()
      where not exists(
        select 1 from public.caleris_team_history_events h
        where h.team_id=v_participant.team_id
          and h.source_table='caleris_rivalries'
          and h.source_id=v_rivalry.id
          and h.event_type='rivalry_ended'
      );
    end loop;
  end loop;
  return new;
end;
$function$;

drop trigger if exists caleris_rivalry_round_completed on public.license_rounds;
create trigger caleris_rivalry_round_completed
after update of race_lifecycle_status on public.license_rounds
for each row
when (new.race_lifecycle_status='completed' and old.race_lifecycle_status is distinct from new.race_lifecycle_status)
execute function private.caleris_rivalry_round_completed_trigger();

drop trigger if exists caleris_rivalry_season_finalized on public.license_seasons;
create trigger caleris_rivalry_season_finalized
after update of status on public.license_seasons
for each row
when (new.status='completed' and old.status is distinct from new.status)
execute function private.caleris_rivalry_season_finalization_trigger();

drop trigger if exists caleris_rivalry_team_inactive on public.caleris_team_inactivity_states;
create trigger caleris_rivalry_team_inactive
after insert or update of status on public.caleris_team_inactivity_states
for each row
execute function private.caleris_rivalry_team_inactive_trigger();

revoke all on function private.finalize_caleris_rivalries_for_season(uuid) from public,anon,authenticated;
revoke all on function private.refresh_caleris_rivalries_for_season(uuid) from public,anon,authenticated;
revoke all on function private.caleris_rivalry_round_completed_trigger() from public,anon,authenticated;
revoke all on function private.caleris_rivalry_season_finalization_trigger() from public,anon,authenticated;
revoke all on function private.caleris_rivalry_team_inactive_trigger() from public,anon,authenticated;

-- Backfill only from official, completed source results. No synthetic rivalry records are created.
do $function$
declare
  v_season record;
begin
  for v_season in
    select distinct s.id
    from public.license_seasons s
    join public.license_season_divisions d on d.season_id=s.id
    join public.license_rounds r on r.season_division_id=d.id
    where r.race_lifecycle_status='completed'
      and s.status in ('active','completed')
  loop
    perform private.refresh_caleris_rivalries_for_season(v_season.id);
  end loop;
end;
$function$;

commit;
