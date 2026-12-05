-- CALERIS Personality scoring v1: source-backed traits, weighted archetypes and conservative Mentality effects.
-- Existing Personality tables are extended additively; unsupported traits retain the approved neutral baseline.
begin;

alter table public.caleris_driver_personality_profiles
  add column if not exists active_traits text[] not null default '{}'::text[],
  add column if not exists evaluation_version text;

do $constraint$
begin
  if not exists (
    select 1 from pg_constraint
    where conname='caleris_personality_active_traits_check'
      and conrelid='public.caleris_driver_personality_profiles'::regclass
  ) then
    alter table public.caleris_driver_personality_profiles
      add constraint caleris_personality_active_traits_check
      check (
        cardinality(active_traits) in (0,5)
        and active_traits <@ array[
          'leadership','teamwork','ambition','competitiveness',
          'discipline','professionalism','communication','social_interaction'
        ]::text[]
      );
  end if;
end;
$constraint$;

create table if not exists private.caleris_driver_personality_state (
  member_id uuid primary key references public.members(id) on delete cascade,
  season_id uuid references public.license_seasons(id) on delete set null,
  season_start_traits jsonb not null default '{}'::jsonb
    check (jsonb_typeof(season_start_traits)='object'),
  source_counts jsonb not null default '{}'::jsonb
    check (jsonb_typeof(source_counts)='object'),
  evaluation_version text not null default 'personality-source-traits-v1',
  last_source_ref uuid,
  updated_at timestamptz not null default now()
);

alter table private.caleris_driver_personality_state enable row level security;
alter table public.caleris_driver_personality_profiles enable row level security;
alter table public.caleris_driver_personality_events enable row level security;
revoke all on table public.caleris_driver_personality_profiles from public,anon,authenticated;
revoke all on table public.caleris_driver_personality_events from public,anon,authenticated;
revoke all on table private.caleris_driver_personality_state from public,anon,authenticated;
create index if not exists caleris_driver_personality_events_member_created_idx
  on public.caleris_driver_personality_events(member_id,created_at desc);

create or replace function private.caleris_refresh_driver_personality(
  p_member_id uuid,
  p_source_ref uuid default null
)
returns boolean
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_role text;
  v_rounds integer:=0;
  v_activities integer:=0;
  v_season_id uuid;
  v_source_ref uuid:=p_source_ref;
  v_profile public.caleris_driver_personality_profiles%rowtype;
  v_state private.caleris_driver_personality_state%rowtype;
  v_profile_exists boolean:=false;
  v_state_exists boolean:=false;
  v_comp_full numeric:=50;
  v_comp_recent numeric:=50;
  v_comp_count integer:=0;
  v_discipline_full numeric:=50;
  v_discipline_recent numeric:=50;
  v_discipline_count integer:=0;
  v_teamwork_full numeric:=50;
  v_teamwork_recent numeric:=50;
  v_teamwork_count integer:=0;
  v_ambition_full numeric:=50;
  v_ambition_recent numeric:=50;
  v_ambition_count integer:=0;
  v_professionalism_full numeric:=50;
  v_professionalism_recent numeric:=50;
  v_professionalism_count integer:=0;
  v_traits jsonb;
  v_base_traits jsonb;
  v_final_traits jsonb;
  v_evidence_counts jsonb;
  v_active_traits text[];
  v_archetype text;
  v_old_archetype text;
  v_old_active_traits text[];
  v_season_start_traits jsonb;
  v_trait_key text;
  v_old_value jsonb;
  v_new_value jsonb;
  v_target numeric;
  v_base numeric;
  v_final numeric;
  v_metadata jsonb;
begin
  if p_member_id is null then return false; end if;

  select m.role into v_role from public.members m where m.id=p_member_id;
  if v_role is distinct from 'Driver' then return false; end if;

  select count(distinct e.round_id)::integer into v_rounds
  from public.caleris_race_result_entries e
  join public.license_rounds r on r.id=e.round_id
  join public.caleris_race_results rr on rr.round_id=e.round_id and rr.published_at is not null
  where e.member_id=p_member_id and r.race_lifecycle_status='completed';

  select count(*)::integer into v_activities
  from public.caleris_career_history_events h
  where h.member_id=p_member_id and h.source_table is not null;

  if v_rounds<5 and v_activities<10 then return false; end if;

  select s.id into v_season_id
  from public.license_seasons s
  where s.status='active'
  order by s.starts_on desc
  limit 1;

  if v_source_ref is null then
    select h.id into v_source_ref
    from public.caleris_career_history_events h
    where h.member_id=p_member_id
    order by h.occurred_at desc,h.id desc
    limit 1;
  end if;
  if v_source_ref is null then
    select e.id into v_source_ref
    from public.caleris_race_result_entries e
    join public.caleris_race_results rr on rr.round_id=e.round_id and rr.published_at is not null
    where e.member_id=p_member_id
    order by e.recorded_at desc,e.id desc
    limit 1;
  end if;

  select * into v_profile
  from public.caleris_driver_personality_profiles p
  where p.member_id=p_member_id;
  v_profile_exists:=found;
  if v_profile_exists then
    v_old_archetype:=v_profile.archetype;
    v_old_active_traits:=v_profile.active_traits;
  end if;

  insert into private.caleris_driver_personality_state(
    member_id,season_id,season_start_traits,source_counts,evaluation_version
  )
  values(
    p_member_id,v_season_id,
    case when v_profile_exists then v_profile.traits else '{}'::jsonb end,
    '{}'::jsonb,'personality-source-traits-v1'
  )
  on conflict(member_id) do nothing;

  select * into v_state
  from private.caleris_driver_personality_state s
  where s.member_id=p_member_id
  for update;
  v_state_exists:=found;

  with race_rows as (
    select e.round_id,r.race_starts_at,
      greatest(0,least(100,
        100.0*(field.field_size-e.finishing_position)::numeric/nullif(field.field_size-1,0)
      )) as score
    from public.caleris_race_result_entries e
    join public.license_rounds r on r.id=e.round_id
    join public.caleris_race_results rr on rr.round_id=e.round_id and rr.published_at is not null
    cross join lateral (
      select count(*)::integer as field_size
      from public.caleris_race_result_entries fe
      where fe.round_id=e.round_id
    ) field
    where e.member_id=p_member_id
      and r.race_lifecycle_status='completed'
      and field.field_size>1
      and e.finishing_position between 1 and field.field_size
  ), ranked as (
    select score,row_number() over(order by race_starts_at desc,round_id desc) as recency_rank
    from race_rows
  )
  select coalesce(avg(score),50),
    coalesce(avg(score) filter(where recency_rank<=5),50),
    count(*)::integer
  into v_comp_full,v_comp_recent,v_comp_count
  from ranked;

  with race_rows as (
    select e.round_id,r.race_starts_at,
      case when lower(e.finish_status)='finished' and coalesce(e.penalty_ms,0)=0 then 100 else 0 end::numeric as score
    from public.caleris_race_result_entries e
    join public.license_rounds r on r.id=e.round_id
    join public.caleris_race_results rr on rr.round_id=e.round_id and rr.published_at is not null
    where e.member_id=p_member_id and r.race_lifecycle_status='completed'
  ), ranked as (
    select score,row_number() over(order by race_starts_at desc,round_id desc) as recency_rank
    from race_rows
  )
  select coalesce(avg(score),50),
    coalesce(avg(score) filter(where recency_rank<=5),50),
    count(*)::integer
  into v_discipline_full,v_discipline_recent,v_discipline_count
  from ranked;

  with all_team_rows as (
    select s.member_id,s.round_id,r.race_starts_at,s.points_total,s.team_id_snapshot,
      sum(s.points_total) over(partition by s.round_id,s.team_id_snapshot) as team_points,
      count(*) over(partition by s.round_id,s.team_id_snapshot) as team_members
    from public.license_round_standings s
    join public.license_rounds r on r.id=s.round_id
    join public.caleris_race_results rr on rr.round_id=s.round_id and rr.published_at is not null
    where r.race_lifecycle_status='completed' and s.team_id_snapshot is not null
  ), own_rows as (
    select round_id,race_starts_at,
      case when team_points>0
        then least(100,greatest(0,100.0*points_total*team_members/nullif(team_points,0)))
        else 50 end::numeric as score
    from all_team_rows
    where member_id=p_member_id
  ), ranked as (
    select score,row_number() over(order by race_starts_at desc,round_id desc) as recency_rank
    from own_rows
  )
  select coalesce(avg(score),50),
    coalesce(avg(score) filter(where recency_rank<=5),50),
    count(*)::integer
  into v_teamwork_full,v_teamwork_recent,v_teamwork_count
  from ranked;

  with ambition_events as (
    select coalesce(o.completed_at,o.updated_at) as occurred_at,
      case when o.status='completed' then 1.0 else 0.0 end as success
    from public.caleris_career_objectives o
    where o.owner_member_id=p_member_id and o.status in ('completed','failed')
    union all
    select h.occurred_at,
      case when lower(coalesce(h.details->>'status','')) in ('accepted','completed','approved') then 1.0 else 0.0 end
    from public.caleris_career_history_events h
    where h.member_id=p_member_id and h.event_type='driver_move_snapshot'
      and lower(coalesce(h.details->>'status','')) in ('accepted','completed','approved','declined','rejected','cancelled')
  ), ranked as (
    select success,row_number() over(order by occurred_at desc) as recency_rank
    from ambition_events
  )
  select coalesce(avg(success)*100,50),
    coalesce(avg(success) filter(where recency_rank<=5)*100,50),
    count(*)::integer
  into v_ambition_full,v_ambition_recent,v_ambition_count
  from ranked;

  with professionalism_events as (
    select h.occurred_at,
      case
        when lower(coalesce(h.details->>'status','')) in ('active','completed','signed','renewed') then 1.0
        when lower(coalesce(h.details->>'status','')) in ('terminated','breached','released') then 0.0
        else null
      end as success
    from public.caleris_career_history_events h
    where h.member_id=p_member_id and h.event_type='contract_snapshot'
  ), ranked as (
    select success,row_number() over(order by occurred_at desc) as recency_rank
    from professionalism_events
    where success is not null
  )
  select coalesce(avg(success)*100,50),
    coalesce(avg(success) filter(where recency_rank<=5)*100,50),
    count(*)::integer
  into v_professionalism_full,v_professionalism_recent,v_professionalism_count
  from ranked;

  v_traits:=jsonb_build_object(
    'leadership',50,
    'teamwork',round((v_teamwork_full+v_teamwork_recent)/2,2),
    'ambition',round((v_ambition_full+v_ambition_recent)/2,2),
    'competitiveness',round((v_comp_full+v_comp_recent)/2,2),
    'discipline',round((v_discipline_full+v_discipline_recent)/2,2),
    'professionalism',round((v_professionalism_full+v_professionalism_recent)/2,2),
    'communication',50,
    'social_interaction',50
  );

  v_evidence_counts:=jsonb_build_object(
    'leadership',0,
    'teamwork',v_teamwork_count,
    'ambition',v_ambition_count,
    'competitiveness',v_comp_count,
    'discipline',v_discipline_count,
    'professionalism',v_professionalism_count,
    'communication',0,
    'social_interaction',0
  );

  select array_agg(selected.trait_key order by selected.evidence_count desc,selected.sort_order)
  into v_active_traits
  from (
    select trait_key,evidence_count,sort_order
    from (values
      ('leadership',0,1),
      ('teamwork',v_teamwork_count,2),
      ('ambition',v_ambition_count,3),
      ('competitiveness',v_comp_count,4),
      ('discipline',v_discipline_count,5),
      ('professionalism',v_professionalism_count,6),
      ('communication',0,7),
      ('social_interaction',0,8)
    ) as trait_sources(trait_key,evidence_count,sort_order)
    order by evidence_count desc,sort_order
    limit 5
  ) selected;

  if v_profile_exists then
    if v_state.season_id is distinct from v_season_id then
      v_base_traits:=v_profile.traits;
    else
      v_base_traits:=coalesce(nullif(v_state.season_start_traits,'{}'::jsonb),v_profile.traits);
    end if;

    v_final_traits:=v_traits;
    foreach v_trait_key in array array[
      'leadership','teamwork','ambition','competitiveness',
      'discipline','professionalism','communication','social_interaction'
    ] loop
      v_target:=coalesce((v_traits->>v_trait_key)::numeric,50);
      v_base:=coalesce((v_base_traits->>v_trait_key)::numeric,v_target);
      v_final:=greatest(0,least(100,greatest(v_base-2,least(v_base+2,v_target))));
      v_final_traits:=jsonb_set(v_final_traits,array[v_trait_key],to_jsonb(round(v_final,2)),true);
    end loop;
    v_traits:=v_final_traits;
  end if;

  with archetypes as (
    select 'The Leader'::text as archetype,jsonb_build_object(
      'leadership',0.22,'teamwork',0.16,'ambition',0.08,'competitiveness',0.08,
      'discipline',0.10,'professionalism',0.12,'communication',0.14,'social_interaction',0.10
    ) as weights
    union all select 'The Prodigy',jsonb_build_object(
      'leadership',0.06,'teamwork',0.08,'ambition',0.20,'competitiveness',0.18,
      'discipline',0.14,'professionalism',0.14,'communication',0.10,'social_interaction',0.10
    )
    union all select 'The Perfectionist',jsonb_build_object(
      'leadership',0.06,'teamwork',0.08,'ambition',0.10,'competitiveness',0.12,
      'discipline',0.22,'professionalism',0.20,'communication',0.12,'social_interaction',0.10
    )
    union all select 'The Challenger',jsonb_build_object(
      'leadership',0.08,'teamwork',0.06,'ambition',0.18,'competitiveness',0.22,
      'discipline',0.12,'professionalism',0.10,'communication',0.10,'social_interaction',0.14
    )
    union all select 'The Diplomat',jsonb_build_object(
      'leadership',0.10,'teamwork',0.16,'ambition',0.06,'competitiveness',0.06,
      'discipline',0.08,'professionalism',0.16,'communication',0.20,'social_interaction',0.18
    )
    union all select 'The Maverick',jsonb_build_object(
      'leadership',0.10,'teamwork',0.06,'ambition',0.18,'competitiveness',0.18,
      'discipline',0.06,'professionalism',0.08,'communication',0.12,'social_interaction',0.22
    )
    union all select 'The Strategist',jsonb_build_object(
      'leadership',0.14,'teamwork',0.08,'ambition',0.14,'competitiveness',0.12,
      'discipline',0.18,'professionalism',0.16,'communication',0.10,'social_interaction',0.08
    )
    union all select 'The Resilient',jsonb_build_object(
      'leadership',0.10,'teamwork',0.14,'ambition',0.08,'competitiveness',0.12,
      'discipline',0.18,'professionalism',0.14,'communication',0.10,'social_interaction',0.14
    )
  ), scored as (
    select a.archetype,(
      select sum(coalesce((v_traits->>trait.key)::numeric,50)*trait.value::numeric)
      from jsonb_each_text(a.weights) trait
    ) as score
    from archetypes a
  )
  select s.archetype into v_archetype
  from scored s
  order by s.score desc,s.archetype
  limit 1;

  if not v_profile_exists then
    v_season_start_traits:=v_traits;
  elsif v_state.season_id is distinct from v_season_id then
    v_season_start_traits:=v_profile.traits;
  else
    v_season_start_traits:=coalesce(nullif(v_state.season_start_traits,'{}'::jsonb),v_profile.traits);
  end if;

  v_metadata:=jsonb_build_object(
    'evaluation_version','personality-source-traits-v1',
    'season_id',v_season_id,
    'source_counts',v_evidence_counts,
    'verified_race_rounds',v_rounds,
    'verified_career_activities',v_activities
  );

  insert into public.caleris_driver_personality_profiles(
    member_id,archetype,traits,active_traits,evaluation_version,last_evaluated_at,updated_at
  )
  values(
    p_member_id,v_archetype,v_traits,v_active_traits,'personality-source-traits-v1',now(),now()
  )
  on conflict(member_id) do update set
    archetype=excluded.archetype,
    traits=excluded.traits,
    active_traits=excluded.active_traits,
    evaluation_version=excluded.evaluation_version,
    last_evaluated_at=excluded.last_evaluated_at,
    updated_at=excluded.updated_at;

  foreach v_trait_key in array array[
    'leadership','teamwork','ambition','competitiveness',
    'discipline','professionalism','communication','social_interaction'
  ] loop
    v_old_value:=case when v_profile_exists then v_profile.traits->v_trait_key else null end;
    v_new_value:=v_traits->v_trait_key;
    if not v_profile_exists or v_old_value is distinct from v_new_value then
      insert into public.caleris_driver_personality_events(
        member_id,trait_key,previous_value,new_value,source_type,source_ref,reason,metadata
      )
      select p_member_id,v_trait_key,v_old_value,v_new_value,
        'personality_evaluation',v_source_ref,
        'Source-backed Personality evaluation; unsupported trait sources retain neutral 50.',
        v_metadata
      where not exists (
        select 1 from public.caleris_driver_personality_events e
        where e.member_id=p_member_id and e.trait_key=v_trait_key
          and e.source_type='personality_evaluation'
          and e.source_ref is not distinct from v_source_ref
          and e.metadata->>'evaluation_version'='personality-source-traits-v1'
      );
    end if;
  end loop;

  if not v_profile_exists or v_old_archetype is distinct from v_archetype then
    insert into public.caleris_driver_personality_events(
      member_id,trait_key,previous_value,new_value,source_type,source_ref,reason,metadata
    )
    select p_member_id,null,to_jsonb(v_old_archetype),to_jsonb(v_archetype),
      'personality_archetype_evaluation',v_source_ref,
      'Archetype selected from the weighted combination of all eight Personality traits.',
      v_metadata
    where not exists (
      select 1 from public.caleris_driver_personality_events e
      where e.member_id=p_member_id and e.trait_key is null
        and e.source_type='personality_archetype_evaluation'
        and e.source_ref is not distinct from v_source_ref
        and e.metadata->>'evaluation_version'='personality-source-traits-v1'
    );
  end if;

  if v_profile_exists and v_old_active_traits is distinct from v_active_traits then
    insert into public.caleris_driver_personality_events(
      member_id,trait_key,previous_value,new_value,source_type,source_ref,reason,metadata
    )
    select p_member_id,null,to_jsonb(v_old_active_traits),to_jsonb(v_active_traits),
      'personality_active_traits_evaluation',v_source_ref,
      'The five active traits were selected by verified source coverage; neutral traits remain available as baseline.',
      v_metadata
    where not exists (
      select 1 from public.caleris_driver_personality_events e
      where e.member_id=p_member_id and e.trait_key is null
        and e.source_type='personality_active_traits_evaluation'
        and e.source_ref is not distinct from v_source_ref
        and e.metadata->>'evaluation_version'='personality-source-traits-v1'
    );
  end if;

  insert into private.caleris_driver_personality_state(
    member_id,season_id,season_start_traits,source_counts,evaluation_version,last_source_ref,updated_at
  )
  values(
    p_member_id,v_season_id,v_season_start_traits,v_evidence_counts,
    'personality-source-traits-v1',v_source_ref,now()
  )
  on conflict(member_id) do update set
    season_id=excluded.season_id,
    season_start_traits=excluded.season_start_traits,
    source_counts=excluded.source_counts,
    evaluation_version=excluded.evaluation_version,
    last_source_ref=excluded.last_source_ref,
    updated_at=excluded.updated_at;

  return true;
end;
$function$;

revoke all on function private.caleris_refresh_driver_personality(uuid,uuid) from public,anon,authenticated;

create or replace function private.caleris_refresh_driver_personality_from_history()
returns trigger
language plpgsql
security definer
set search_path=''
as $function$
begin
  if new.member_id is not null then
    perform private.caleris_refresh_driver_personality(new.member_id,new.id);
  end if;
  return new;
end;
$function$;
revoke all on function private.caleris_refresh_driver_personality_from_history() from public,anon,authenticated;

drop trigger if exists trg_caleris_00_driver_personality_history_event on public.caleris_career_history_events;
create trigger trg_caleris_00_driver_personality_history_event
after insert on public.caleris_career_history_events
for each row execute function private.caleris_refresh_driver_personality_from_history();

create or replace function private.caleris_apply_personality_mentality_effect()
returns trigger
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_previous jsonb;
  v_traits jsonb;
  v_active_traits text[];
  v_adjusted jsonb;
  v_item record;
  v_old numeric;
  v_new numeric;
  v_delta numeric;
  v_trait_score numeric;
  v_factor numeric;
  v_effective_delta numeric;
  v_next numeric;
  v_overall numeric;
  v_applied boolean:=false;
begin
  if new.evaluation_version<>'mentality-event-context-v1'
    or new.source_type<>'career_history_event' then
    return new;
  end if;

  select p.traits,p.active_traits into v_traits,v_active_traits
  from public.caleris_driver_personality_profiles p
  where p.member_id=new.member_id;
  if not found then return new; end if;

  select h.category_snapshot into v_previous
  from public.caleris_driver_mentality_history h
  where h.member_id=new.member_id
  order by h.created_at desc,h.id desc
  limit 1;
  if not found then return new; end if;

  v_adjusted:=coalesce(new.category_snapshot,'{}'::jsonb);

  for v_item in
    select * from (values
      ('confidence','competitiveness',1),
      ('motivation','ambition',1),
      ('pressure_management','discipline',1),
      ('morale','teamwork',1),
      ('focus','discipline',1),
      ('frustration','discipline',-1),
      ('team_satisfaction','teamwork',1),
      ('career_satisfaction','professionalism',1)
    ) as mappings(category_key,trait_key,beneficial_sign)
  loop
    if not (v_item.trait_key=any(coalesce(v_active_traits,'{}'::text[]))) then
      continue;
    end if;

    v_old:=coalesce((v_previous->>v_item.category_key)::numeric,50);
    v_new:=coalesce((v_adjusted->>v_item.category_key)::numeric,v_old);
    v_delta:=v_new-v_old;
    if v_delta=0 then continue; end if;

    v_trait_score:=coalesce((v_traits->>v_item.trait_key)::numeric,50);
    v_factor:=1+((v_trait_score-50)/100.0)*0.05*sign(v_delta)*v_item.beneficial_sign;
    v_factor:=greatest(0.95,least(1.05,v_factor));
    v_effective_delta:=sign(v_delta)*least(1.0,abs(v_delta)*v_factor);
    v_next:=greatest(0,least(100,v_old+v_effective_delta));
    if v_next is distinct from v_new then
      v_adjusted:=jsonb_set(v_adjusted,array[v_item.category_key],to_jsonb(round(v_next,3)),true);
      v_applied:=true;
    end if;
  end loop;

  if not v_applied then return new; end if;

  v_overall:=round(
    (v_adjusted->>'confidence')::numeric*0.15+
    (v_adjusted->>'motivation')::numeric*0.12+
    (v_adjusted->>'pressure_management')::numeric*0.15+
    (v_adjusted->>'morale')::numeric*0.12+
    (v_adjusted->>'focus')::numeric*0.15+
    (v_adjusted->>'frustration')::numeric*0.10+
    (v_adjusted->>'team_satisfaction')::numeric*0.10+
    (v_adjusted->>'career_satisfaction')::numeric*0.11,2
  );

  update public.caleris_driver_mentality_states
  set category_scores=v_adjusted,overall_score=v_overall,updated_at=now()
  where member_id=new.member_id;

  new.category_snapshot:=v_adjusted;
  new.new_overall:=v_overall;
  new.reason:=left(coalesce(new.reason,'Verified event')||' Personality influence applied (personality-mentality-effect-v1).',2000);
  return new;
end;
$function$;
revoke all on function private.caleris_apply_personality_mentality_effect() from public,anon,authenticated;

drop trigger if exists trg_caleris_driver_personality_mentality_effect on public.caleris_driver_mentality_history;
create trigger trg_caleris_driver_personality_mentality_effect
before insert on public.caleris_driver_mentality_history
for each row
when (new.evaluation_version='mentality-event-context-v1' and new.source_type='career_history_event')
execute function private.caleris_apply_personality_mentality_effect();

create or replace function public.caleris_get_personality_status()
returns jsonb
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_user uuid:=(select auth.uid());
  v_member_id uuid;
  v_role text;
  v_rounds integer:=0;
  v_activities integer:=0;
  v_profile public.caleris_driver_personality_profiles%rowtype;
  v_available boolean:=false;
begin
  if v_user is null then raise exception 'Authentication required.'; end if;

  select m.id,m.role into v_member_id,v_role
  from public.profiles p
  join public.members m on m.id=p.member_id
  where p.user_id=v_user;

  if v_member_id is null or v_role<>'Driver' then
    raise exception 'Personality status is available to Driver accounts only.';
  end if;

  select count(distinct e.round_id)::integer into v_rounds
  from public.caleris_race_result_entries e
  join public.license_rounds r on r.id=e.round_id
  join public.caleris_race_results rr on rr.round_id=e.round_id and rr.published_at is not null
  where e.member_id=v_member_id and r.race_lifecycle_status='completed';

  select count(*)::integer into v_activities
  from public.caleris_career_history_events h
  where h.member_id=v_member_id and h.source_table is not null;

  select * into v_profile
  from public.caleris_driver_personality_profiles p
  where p.member_id=v_member_id;

  v_available:=found and cardinality(v_profile.active_traits)=5;

  return jsonb_build_object(
    'available',v_available,
    'eligible',v_rounds>=5 or v_activities>=10,
    'archetype',case when v_available then v_profile.archetype else null end,
    'traits',case when v_available then v_profile.traits else '{}'::jsonb end,
    'active_traits',case when v_available then to_jsonb(v_profile.active_traits) else '[]'::jsonb end,
    'evaluation_version',case when v_available then v_profile.evaluation_version else null end,
    'verified_race_rounds',v_rounds,
    'verified_career_activities',v_activities,
    'minimum_race_rounds',5,
    'minimum_verified_activities',10,
    'unavailable_reason',case
      when v_rounds<5 and v_activities<10 then 'minimum_data_not_met'
      when not v_available then 'personality_evaluation_pending'
      else null
    end
  );
end;
$function$;
revoke all on function public.caleris_get_personality_status() from public,anon;
grant execute on function public.caleris_get_personality_status() to authenticated;

do $backfill$
declare
  v_member record;
begin
  for v_member in
    select m.id
    from public.members m
    where m.role='Driver'
  loop
    perform private.caleris_refresh_driver_personality(v_member.id,null);
  end loop;
end;
$backfill$;

commit;
