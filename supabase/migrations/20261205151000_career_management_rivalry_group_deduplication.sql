-- CALERIS Career Management: compact multi-party rivalry groups and clean up only the first-pass generated triangles.
begin;

-- Correct the first multi-party grouping pass: it emitted every triangle rather than
-- one rivalry per connected competitive group. Remove only rows explicitly marked by that pass.
with incorrect_groups as (
  select id from public.caleris_rivalries
  where rivalry_type='multi_party'
    and source_version='rivalry-v1'
    and statistics->>'source'='three_pairwise_rivalries'
)
delete from public.caleris_career_history_events h
using incorrect_groups g
where h.source_table='caleris_rivalries' and h.source_id=g.id
  and h.event_type in ('rivalry_formed','rivalry_official');

with incorrect_groups as (
  select id from public.caleris_rivalries
  where rivalry_type='multi_party'
    and source_version='rivalry-v1'
    and statistics->>'source'='three_pairwise_rivalries'
)
delete from public.caleris_team_history_events h
using incorrect_groups g
where h.source_table='caleris_rivalries' and h.source_id=g.id
  and h.event_type in ('rivalry_formed','rivalry_official');

with incorrect_groups as (
  select id from public.caleris_rivalries
  where rivalry_type='multi_party'
    and source_version='rivalry-v1'
    and statistics->>'source'='three_pairwise_rivalries'
)
delete from public.caleris_rivalry_participants p
using incorrect_groups g
where p.rivalry_id=g.id;

delete from public.caleris_rivalries
where rivalry_type='multi_party'
  and source_version='rivalry-v1'
  and statistics->>'source'='three_pairwise_rivalries';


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

  -- Multi-party Rivalry uses connected components of Competitive-or-stronger
  -- pairwise rivalries. This avoids creating one group for every possible triangle.
  with recursive edges as (
    select c.rivalry_type as participant_type,c.left_id,c.right_id,
      c.left_name,c.right_name,c.division_key,c.score,c.encounters,c.started_at
    from pg_temp.caleris_rivalry_candidates c
    where c.rivalry_type in ('driver','team') and c.score>=50
  ),
  directed_edges as (
    select participant_type,division_key,left_id as source_id,right_id as target_id from edges
    union all
    select participant_type,division_key,right_id,left_id from edges
  ),
  nodes as (
    select participant_type,division_key,left_id as node_id from edges
    union
    select participant_type,division_key,right_id as node_id from edges
  ),
  reach(participant_type,division_key,start_id,node_id) as (
    select participant_type,division_key,node_id,node_id from nodes
    union
    select r.participant_type,r.division_key,r.start_id,e.target_id
    from reach r
    join directed_edges e
      on e.participant_type=r.participant_type
      and e.division_key=r.division_key
      and e.source_id=r.node_id
  ),
  component_map as (
    select participant_type,division_key,node_id,min(start_id::text)::uuid as component_id
    from reach
    group by participant_type,division_key,node_id
  ),
  entity_names as (
    select participant_type,division_key,node_id,max(display_name) as display_name
    from (
      select participant_type,division_key,left_id as node_id,left_name as display_name from edges
      union all
      select participant_type,division_key,right_id as node_id,right_name as display_name from edges
    ) names
    group by participant_type,division_key,node_id
  ),
  grouped_nodes as (
    select cm.participant_type,cm.division_key,cm.component_id,
      count(*)::integer as member_count,
      string_agg(cm.node_id::text,':' order by cm.node_id) as pair_key,
      array_agg(cm.node_id order by cm.node_id) as ids,
      jsonb_agg(jsonb_build_object(
        'type',cm.participant_type,'id',cm.node_id,'name',en.display_name
      ) order by cm.node_id) as participants
    from component_map cm
    join entity_names en
      on en.participant_type=cm.participant_type
      and en.division_key=cm.division_key
      and en.node_id=cm.node_id
    group by cm.participant_type,cm.division_key,cm.component_id
    having count(*)>=3
  ),
  component_edges as (
    select e.participant_type,e.division_key,cm.component_id,
      e.score,e.encounters,e.started_at
    from edges e
    join component_map cm
      on cm.participant_type=e.participant_type
      and cm.division_key=e.division_key
      and cm.node_id=e.left_id
    join component_map cm2
      on cm2.participant_type=e.participant_type
      and cm2.division_key=e.division_key
      and cm2.node_id=e.right_id
      and cm2.component_id=cm.component_id
  ),
  group_scores as (
    select participant_type,division_key,component_id,
      round(avg(score),2) as overall_score,
      min(encounters) as encounters,
      min(started_at) as started_at
    from component_edges
    group by participant_type,division_key,component_id
  )
  insert into pg_temp.caleris_rivalry_candidates(
    rivalry_type,pair_key,left_id,right_id,left_name,right_name,division_key,
    score,intensity,candidate_status,encounters,started_at,statistics,participants
  )
  select 'multi_party',gn.pair_key,gn.ids[1],gn.ids[2],
    gn.participants->0->>'name',gn.participants->1->>'name',
    gn.division_key,gs.overall_score,
    case when gs.overall_score>=80 then 'legendary'
      when gs.overall_score>=65 then 'intense'
      when gs.overall_score>=50 then 'competitive'
      when gs.overall_score>=35 then 'emerging'
      else 'minor' end,
    case when gs.overall_score>=50 then 'active' else 'emerging' end,
    gs.encounters,gs.started_at,
    jsonb_build_object(
      'pair_key',gn.pair_key,'score',gs.overall_score,'encounters',gs.encounters,
      'rolling_window_rounds',6,'division_key',gn.division_key,
      'source','competitive_rivalry_component'
    ),
    gn.participants
  from grouped_nodes gn
  join group_scores gs
    on gs.participant_type=gn.participant_type
    and gs.division_key=gn.division_key
    and gs.component_id=gn.component_id;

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
