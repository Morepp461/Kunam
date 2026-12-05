-- CALERIS Personality persistence, seasonal evolution, and source correction lifecycle v1.0.0.
-- Additive only. Public profiles are written only after the complete evidence-readiness gate passes.
begin;

alter table public.caleris_driver_personality_profiles
  add column if not exists active_traits text[],
  add column if not exists evaluation_version text,
  add column if not exists confidence_score numeric(5,2),
  add column if not exists evaluated_season_id uuid;

do $constraints$
begin
  if not exists (
    select 1 from pg_constraint
    where conrelid='public.caleris_driver_personality_profiles'::regclass
      and conname='caleris_personality_active_traits_v1_check'
  ) then
    alter table public.caleris_driver_personality_profiles
      add constraint caleris_personality_active_traits_v1_check
      check (active_traits is null or cardinality(active_traits)=5);
  end if;
end;
$constraints$;

create table if not exists private.caleris_driver_personality_state_v1 (
  member_id uuid primary key,
  initialized_at timestamptz not null,
  baseline_traits jsonb not null,
  current_traits jsonb not null,
  season_opening_traits jsonb not null,
  season_delta jsonb not null,
  current_season_id uuid,
  confidence_score numeric(5,2) not null default 0,
  evidence_count integer not null default 0,
  source_group_count integer not null default 0,
  trait_coverage integer not null default 0,
  is_ready boolean not null default false,
  evaluation_version text not null default 'personality-v1.0.0',
  updated_at timestamptz not null default now()
);

create table if not exists private.caleris_driver_personality_evidence_ledger_v1 (
  member_id uuid not null,
  trait_key text not null check (trait_key in (
    'leadership','teamwork','ambition','competitiveness',
    'discipline','professionalism','communication','social_interaction'
  )),
  source_type text not null,
  source_ref uuid not null,
  source_table text not null,
  source_group text not null,
  evidence_score numeric(5,2) not null check (evidence_score between 0 and 100),
  evidence_weight numeric(10,6) not null check (evidence_weight>=0),
  occurred_at timestamptz not null,
  season_id uuid,
  is_initial boolean not null,
  evolution_delta numeric(5,2) not null default 0,
  is_active boolean not null default true,
  evaluation_version text not null default 'personality-v1.0.0',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key(member_id,trait_key,source_type,source_ref,evaluation_version)
);

create index if not exists caleris_personality_evidence_ledger_member_active_idx
  on private.caleris_driver_personality_evidence_ledger_v1(member_id,is_active,trait_key);

create table if not exists private.caleris_driver_personality_evaluation_snapshots_v1 (
  id uuid primary key default gen_random_uuid(),
  member_id uuid not null,
  evaluation_version text not null,
  reason text not null,
  evaluation_payload jsonb not null,
  created_at timestamptz not null default now()
);

create index if not exists caleris_personality_evaluation_snapshots_member_idx
  on private.caleris_driver_personality_evaluation_snapshots_v1(member_id,created_at desc);

revoke all on table private.caleris_driver_personality_state_v1 from public,anon,authenticated;
revoke all on table private.caleris_driver_personality_evidence_ledger_v1 from public,anon,authenticated;
revoke all on table private.caleris_driver_personality_evaluation_snapshots_v1 from public,anon,authenticated;

create or replace function private.caleris_personality_archetype_v1(p_traits jsonb)
returns jsonb
language sql
stable
security definer
set search_path=''
as $function$
with trait_scores as (
  select key as trait_key,(value#>>'{}')::numeric as score
  from jsonb_each(p_traits)
),
scores as (
  select w.archetype_key,w.archetype_order,
    sum(ts.score*w.weight)/sum(w.weight) as score
  from private.caleris_driver_personality_archetype_weights_v1 w
  join trait_scores ts on ts.trait_key=w.trait_key
  group by w.archetype_key,w.archetype_order
),
ranked as (
  select s.*,
    row_number() over(order by s.score desc,s.archetype_order asc) rn,
    lead(s.score) over(order by s.score desc,s.archetype_order asc) second_score
  from scores s
)
select jsonb_build_object(
  'archetype',case when second_score is null or score-second_score<2.5 then 'Undetermined' else archetype_key end,
  'margin',case when second_score is null then null else round(score-second_score,2) end,
  'scores',(select jsonb_object_agg(archetype_key,round(score,2) order by archetype_order) from scores)
)
from ranked where rn=1;
$function$;

create or replace function private.caleris_personality_active_traits_v1(p_traits jsonb)
returns text[]
language sql
immutable
set search_path=''
as $function$
select array_agg(key order by score desc,trait_order asc)
from (
  select e.key,
    (e.value#>>'{}')::numeric as score,
    array_position(array[
      'leadership','teamwork','ambition','competitiveness',
      'discipline','professionalism','communication','social_interaction'
    ]::text[],e.key) as trait_order
  from jsonb_each(p_traits) e
  order by (e.value#>>'{}')::numeric desc,
    array_position(array[
      'leadership','teamwork','ambition','competitiveness',
      'discipline','professionalism','communication','social_interaction'
    ]::text[],e.key)
  limit 5
) ranked;
$function$;

create or replace function private.caleris_refresh_driver_personality_v1(
  p_member_id uuid,
  p_reason text default 'verified_source_update'
)
returns jsonb
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_eval jsonb;
  v_state private.caleris_driver_personality_state_v1%rowtype;
  v_had_state boolean:=false;
  v_ready boolean:=false;
  v_current_season_id uuid;
  v_baseline jsonb;
  v_opening jsonb;
  v_delta jsonb;
  v_current jsonb;
  v_active_traits text[];
  v_archetype_result jsonb;
  v_archetype text;
  v_confidence numeric(5,2);
  v_evidence_count integer;
  v_source_group_count integer;
  v_trait_coverage integer;
  v_old_traits jsonb;
  v_old_profile jsonb;
  v_key text;
  v_old_score numeric;
  v_new_score numeric;
  v_evolution_delta numeric;
  v_payload jsonb;
begin
  if p_member_id is null or not exists (
    select 1 from public.members m where m.id=p_member_id and m.role='Driver'
  ) then
    return jsonb_build_object('available',false,'reason','driver_not_found');
  end if;

  v_eval:=private.caleris_evaluate_driver_personality_v1(p_member_id);
  v_ready:=coalesce((v_eval->>'available')::boolean,false);
  v_current_season_id:=nullif(v_eval->>'evaluated_season_id','')::uuid;
  v_confidence:=coalesce((v_eval->>'confidence_score')::numeric,0);
  v_evidence_count:=coalesce((v_eval->>'evidence_count')::integer,0);
  v_source_group_count:=coalesce((v_eval->>'source_group_count')::integer,0);
  v_trait_coverage:=coalesce((v_eval->>'trait_coverage')::integer,0);

  select * into v_state
  from private.caleris_driver_personality_state_v1
  where member_id=p_member_id;
  v_had_state:=found;

  if not v_had_state then
    if not v_ready then
      return jsonb_build_object(
        'available',false,'reason',v_eval->>'unavailable_reason',
        'trait_coverage',v_trait_coverage,'evidence_count',v_evidence_count
      );
    end if;

    v_baseline:=v_eval->'traits';
    v_current:=v_baseline;
    v_opening:=v_baseline;
    v_delta:=jsonb_build_object(
      'leadership',0,'teamwork',0,'ambition',0,'competitiveness',0,
      'discipline',0,'professionalism',0,'communication',0,'social_interaction',0
    );
    v_active_traits:=private.caleris_personality_active_traits_v1(v_current);
    v_archetype_result:=private.caleris_personality_archetype_v1(v_current);
    v_archetype:=coalesce(v_archetype_result->>'archetype','Undetermined');

    insert into private.caleris_driver_personality_state_v1(
      member_id,initialized_at,baseline_traits,current_traits,season_opening_traits,
      season_delta,current_season_id,confidence_score,evidence_count,
      source_group_count,trait_coverage,is_ready,evaluation_version,updated_at
    ) values (
      p_member_id,now(),v_baseline,v_current,v_opening,v_delta,v_current_season_id,
      v_confidence,v_evidence_count,v_source_group_count,v_trait_coverage,true,
      'personality-v1.0.0',now()
    );

    insert into private.caleris_driver_personality_evidence_ledger_v1(
      member_id,trait_key,source_type,source_ref,source_table,source_group,
      evidence_score,evidence_weight,occurred_at,season_id,is_initial,
      evolution_delta,is_active,evaluation_version
    )
    select p_member_id,e.trait_key,e.source_type,e.source_ref,e.source_table,e.source_group,
      e.evidence_score,(e.source_trust*e.relevance_weight*e.recency_weight),
      e.occurred_at,e.season_id,true,0,true,'personality-v1.0.0'
    from private.caleris_driver_personality_evidence_v1(p_member_id) e
    on conflict do nothing;

    v_old_traits:=null;
  else
    v_old_traits:=v_state.current_traits;
    v_old_profile:=jsonb_build_object(
      'archetype',(select p.archetype from public.caleris_driver_personality_profiles p where p.member_id=p_member_id),
      'traits',v_state.current_traits
    );

    if v_state.current_season_id is distinct from v_current_season_id then
      v_opening:=v_state.current_traits;
      v_delta:=jsonb_build_object(
        'leadership',0,'teamwork',0,'ambition',0,'competitiveness',0,
        'discipline',0,'professionalism',0,'communication',0,'social_interaction',0
      );
    else
      v_opening:=v_state.season_opening_traits;
      v_delta:=v_state.season_delta;
    end if;

    -- Newly observed evidence is baseline only when it predates initialization or belongs to another season.
    insert into private.caleris_driver_personality_evidence_ledger_v1(
      member_id,trait_key,source_type,source_ref,source_table,source_group,
      evidence_score,evidence_weight,occurred_at,season_id,is_initial,
      evolution_delta,is_active,evaluation_version
    )
    select p_member_id,e.trait_key,e.source_type,e.source_ref,e.source_table,e.source_group,
      e.evidence_score,(e.source_trust*e.relevance_weight*e.recency_weight),
      e.occurred_at,e.season_id,
      (e.occurred_at<v_state.initialized_at or e.season_id is distinct from v_current_season_id),
      case
        when e.occurred_at>=v_state.initialized_at and e.season_id is not distinct from v_current_season_id then
          case when e.evidence_score>=70 then 0.50
               when e.evidence_score>=60 then 0.25
               when e.evidence_score<=30 then -0.50
               when e.evidence_score<=40 then -0.25
               else 0 end
        else 0
      end,
      true,'personality-v1.0.0'
    from private.caleris_driver_personality_evidence_v1(p_member_id) e
    on conflict(member_id,trait_key,source_type,source_ref,evaluation_version) do nothing;

    -- Corrected source facts update the corresponding ledger entry; the original audit snapshots remain.
    update private.caleris_driver_personality_evidence_ledger_v1 l
    set evidence_score=e.evidence_score,
        evidence_weight=case when l.is_initial then l.evidence_weight
          else e.source_trust*e.relevance_weight*e.recency_weight end,
        occurred_at=e.occurred_at,
        season_id=e.season_id,
        evolution_delta=case
          when l.is_initial then 0
          when e.evidence_score>=70 then 0.50
          when e.evidence_score>=60 then 0.25
          when e.evidence_score<=30 then -0.50
          when e.evidence_score<=40 then -0.25
          else 0 end,
        is_active=true,
        updated_at=now()
    from private.caleris_driver_personality_evidence_v1(p_member_id) e
    where l.member_id=p_member_id
      and l.evaluation_version='personality-v1.0.0'
      and l.trait_key=e.trait_key
      and l.source_type=e.source_type
      and l.source_ref=e.source_ref
      and (
        l.evidence_score is distinct from e.evidence_score
        or l.is_active is false
        or (not l.is_initial and l.evidence_weight is distinct from e.source_trust*e.relevance_weight*e.recency_weight)
      );

    update private.caleris_driver_personality_evidence_ledger_v1 l
    set is_active=false,evolution_delta=0,updated_at=now()
    where l.member_id=p_member_id
      and l.evaluation_version='personality-v1.0.0'
      and l.is_active
      and not exists (
        select 1 from private.caleris_driver_personality_evidence_v1(p_member_id) e
        where e.trait_key=l.trait_key and e.source_type=l.source_type and e.source_ref=l.source_ref
      );

    -- Rebuild only the historical baseline from evidence classified as initial.
    with trait_catalog as (
      select * from (values
        ('leadership'),('teamwork'),('ambition'),('competitiveness'),
        ('discipline'),('professionalism'),('communication'),('social_interaction')
      ) t(trait_key)
    ),
    aggregate_scores as (
      select l.trait_key,
        sum(l.evidence_score*l.evidence_weight)/nullif(sum(l.evidence_weight),0) weighted_mean,
        least(1::numeric,sum(l.evidence_weight)/6::numeric) evidence_confidence
      from private.caleris_driver_personality_evidence_ledger_v1 l
      where l.member_id=p_member_id and l.evaluation_version='personality-v1.0.0'
        and l.is_active and l.is_initial
      group by l.trait_key
    )
    select jsonb_object_agg(t.trait_key,
      coalesce(round(50+(a.weighted_mean-50)*a.evidence_confidence),50)
      order by t.trait_key)
    into v_baseline
    from trait_catalog t left join aggregate_scores a on a.trait_key=t.trait_key;

    -- If source corrections changed the baseline, carry that correction into the season opening snapshot.
    with trait_catalog as (
      select * from (values
        ('leadership'),('teamwork'),('ambition'),('competitiveness'),
        ('discipline'),('professionalism'),('communication'),('social_interaction')
      ) t(trait_key)
    )
    select jsonb_object_agg(t.trait_key,
      greatest(0,least(100,
        coalesce((v_opening->>t.trait_key)::numeric,50)
        +coalesce((v_baseline->>t.trait_key)::numeric,50)
        -coalesce((v_state.baseline_traits->>t.trait_key)::numeric,50)
      )) order by t.trait_key)
    into v_opening
    from trait_catalog t;

    -- Recompute cumulative seasonal movement and enforce the locked +/-2 cap per trait.
    with trait_catalog as (
      select * from (values
        ('leadership'),('teamwork'),('ambition'),('competitiveness'),
        ('discipline'),('professionalism'),('communication'),('social_interaction')
      ) t(trait_key)
    ),
    deltas as (
      select l.trait_key,
        greatest(-2::numeric,least(2::numeric,coalesce(sum(l.evolution_delta),0))) as delta
      from private.caleris_driver_personality_evidence_ledger_v1 l
      where l.member_id=p_member_id and l.evaluation_version='personality-v1.0.0'
        and l.is_active and not l.is_initial
        and l.season_id is not distinct from v_current_season_id
      group by l.trait_key
    )
    select jsonb_object_agg(t.trait_key,coalesce(d.delta,0) order by t.trait_key)
    into v_delta
    from trait_catalog t left join deltas d on d.trait_key=t.trait_key;

    with trait_catalog as (
      select * from (values
        ('leadership'),('teamwork'),('ambition'),('competitiveness'),
        ('discipline'),('professionalism'),('communication'),('social_interaction')
      ) t(trait_key)
    )
    select jsonb_object_agg(t.trait_key,
      greatest(0,least(100,
        coalesce((v_opening->>t.trait_key)::numeric,50)
        +coalesce((v_delta->>t.trait_key)::numeric,0)
      )) order by t.trait_key)
    into v_current
    from trait_catalog t;
  end if;

  v_active_traits:=private.caleris_personality_active_traits_v1(v_current);
  v_archetype_result:=private.caleris_personality_archetype_v1(v_current);
  v_archetype:=coalesce(v_archetype_result->>'archetype','Undetermined');

  update private.caleris_driver_personality_state_v1
  set baseline_traits=v_baseline,
      current_traits=v_current,
      season_opening_traits=v_opening,
      season_delta=v_delta,
      current_season_id=v_current_season_id,
      confidence_score=v_confidence,
      evidence_count=v_evidence_count,
      source_group_count=v_source_group_count,
      trait_coverage=v_trait_coverage,
      is_ready=v_ready,
      evaluation_version='personality-v1.0.0',
      updated_at=now()
  where member_id=p_member_id;

  if v_ready then
    insert into public.caleris_driver_personality_profiles(
      member_id,archetype,traits,last_evaluated_at,updated_at,
      active_traits,evaluation_version,confidence_score,evaluated_season_id
    ) values (
      p_member_id,v_archetype,v_current,now(),now(),
      v_active_traits,'personality-v1.0.0',v_confidence,v_current_season_id
    )
    on conflict(member_id) do update set
      archetype=excluded.archetype,
      traits=excluded.traits,
      last_evaluated_at=excluded.last_evaluated_at,
      updated_at=excluded.updated_at,
      active_traits=excluded.active_traits,
      evaluation_version=excluded.evaluation_version,
      confidence_score=excluded.confidence_score,
      evaluated_season_id=excluded.evaluated_season_id;
  else
    delete from public.caleris_driver_personality_profiles where member_id=p_member_id;
  end if;

  if v_old_traits is distinct from v_current then
    for v_key in select key from jsonb_each(v_current) order by key loop
      v_old_score:=case when v_old_traits is null then null else (v_old_traits->>v_key)::numeric end;
      v_new_score:=(v_current->>v_key)::numeric;
      if v_old_score is distinct from v_new_score then
        insert into public.caleris_driver_personality_events(
          member_id,trait_key,previous_value,new_value,source_type,source_ref,reason,metadata
        ) values (
          p_member_id,v_key,
          case when v_old_score is null then null else to_jsonb(v_old_score) end,
          to_jsonb(v_new_score),
          'personality_evaluation',null,
          coalesce(nullif(btrim(p_reason),''),'verified_source_update'),
          jsonb_build_object(
            'evaluation_version','personality-v1.0.0',
            'season_id',v_current_season_id,
            'confidence_score',v_confidence,
            'trait_coverage',v_trait_coverage,
            'active_traits',v_active_traits,
            'archetype',v_archetype,
            'season_delta',v_delta
          )
        );
      end if;
    end loop;
  end if;

  v_payload:=v_eval||jsonb_build_object(
    'current_traits',v_current,
    'active_traits',v_active_traits,
    'archetype',v_archetype,
    'season_delta',v_delta,
    'reason',coalesce(p_reason,'verified_source_update')
  );

  insert into private.caleris_driver_personality_evaluation_snapshots_v1(
    member_id,evaluation_version,reason,evaluation_payload
  ) values (
    p_member_id,'personality-v1.0.0',coalesce(nullif(btrim(p_reason),''),'verified_source_update'),v_payload
  );

  return jsonb_build_object(
    'available',v_ready,
    'trait_coverage',v_trait_coverage,
    'evidence_count',v_evidence_count,
    'source_group_count',v_source_group_count,
    'archetype',case when v_ready then v_archetype else null end
  );
end;
$function$;

create or replace function private.caleris_personality_refresh_member_trigger_v1()
returns trigger
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_member_id uuid;
  v_old_member_id uuid;
  v_is_relevant boolean:=true;
begin
  if tg_op<>'INSERT' then
    case tg_table_name
      when 'caleris_race_result_entries' then v_old_member_id:=old.member_id;
      when 'caleris_milestone_progress' then v_old_member_id:=old.member_id;
      when 'caleris_career_objectives' then v_old_member_id:=old.owner_member_id;
      when 'caleris_driver_move_negotiations' then v_old_member_id:=old.driver_member_id;
      when 'caleris_community_votes' then v_old_member_id:=old.voter_member_id;
      when 'caleris_fines' then v_old_member_id:=old.target_member_id;
    end case;
  end if;

  if tg_op<>'DELETE' then
    case tg_table_name
      when 'caleris_race_result_entries' then v_member_id:=new.member_id;
      when 'caleris_milestone_progress' then v_member_id:=new.member_id;
      when 'caleris_career_objectives' then v_member_id:=new.owner_member_id;
      when 'caleris_driver_move_negotiations' then v_member_id:=new.driver_member_id;
      when 'caleris_community_votes' then v_member_id:=new.voter_member_id;
      when 'caleris_fines' then v_member_id:=new.target_member_id;
    end case;
  end if;

  if tg_table_name='caleris_milestone_progress' and tg_op<>'DELETE' and new.completed_at is null then
    v_is_relevant:=false;
  elsif tg_table_name='caleris_career_objectives' and tg_op<>'DELETE'
    and not (new.status='completed' and new.completed_at is not null) then
    v_is_relevant:=false;
  elsif tg_table_name='caleris_driver_move_negotiations' and tg_op<>'DELETE'
    and new.status not in ('executed','loan_returned') then
    v_is_relevant:=false;
  elsif tg_table_name='caleris_race_result_entries' and tg_op<>'DELETE'
    and not exists (
      select 1 from public.caleris_race_results r
      where r.round_id=new.round_id and r.published_at is not null
    ) then
    v_is_relevant:=false;
  end if;

  if v_old_member_id is not null then
    perform private.caleris_refresh_driver_personality_v1(v_old_member_id,'source_correction_or_removal');
  end if;
  if v_is_relevant and v_member_id is not null
     and v_member_id is distinct from v_old_member_id then
    perform private.caleris_refresh_driver_personality_v1(v_member_id,'verified_source_update');
  elsif v_is_relevant and v_member_id is not null and tg_op='INSERT' then
    perform private.caleris_refresh_driver_personality_v1(v_member_id,'verified_source_update');
  end if;

  if tg_op='DELETE' then return old; else return new; end if;
end;
$function$;

create or replace function private.caleris_personality_refresh_round_trigger_v1()
returns trigger
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_member_id uuid;
begin
  if new.published_at is not null then
    for v_member_id in
      select distinct e.member_id
      from public.caleris_race_result_entries e
      where e.round_id=new.round_id and e.member_id is not null
    loop
      perform private.caleris_refresh_driver_personality_v1(v_member_id,'official_race_result_published');
    end loop;
  elsif tg_op='UPDATE' and old.published_at is not null then
    for v_member_id in
      select distinct e.member_id
      from public.caleris_race_result_entries e
      where e.round_id=old.round_id and e.member_id is not null
    loop
      perform private.caleris_refresh_driver_personality_v1(v_member_id,'official_race_result_unpublished');
    end loop;
  end if;
  return new;
end;
$function$;

revoke all on function private.caleris_personality_archetype_v1(jsonb) from public,anon,authenticated;
revoke all on function private.caleris_personality_active_traits_v1(jsonb) from public,anon,authenticated;
revoke all on function private.caleris_refresh_driver_personality_v1(uuid,text) from public,anon,authenticated;
revoke all on function private.caleris_personality_refresh_member_trigger_v1() from public,anon,authenticated;
revoke all on function private.caleris_personality_refresh_round_trigger_v1() from public,anon,authenticated;
grant execute on function private.caleris_refresh_driver_personality_v1(uuid,text) to service_role;

drop trigger if exists trg_caleris_personality_milestone_refresh_v1 on public.caleris_milestone_progress;
create trigger trg_caleris_personality_milestone_refresh_v1
after insert or update of completed_at or delete on public.caleris_milestone_progress
for each row execute function private.caleris_personality_refresh_member_trigger_v1();

drop trigger if exists trg_caleris_personality_objective_refresh_v1 on public.caleris_career_objectives;
create trigger trg_caleris_personality_objective_refresh_v1
after insert or update of status,completed_at or delete on public.caleris_career_objectives
for each row execute function private.caleris_personality_refresh_member_trigger_v1();

drop trigger if exists trg_caleris_personality_move_refresh_v1 on public.caleris_driver_move_negotiations;
create trigger trg_caleris_personality_move_refresh_v1
after insert or update of status or delete on public.caleris_driver_move_negotiations
for each row execute function private.caleris_personality_refresh_member_trigger_v1();

drop trigger if exists trg_caleris_personality_vote_refresh_v1 on public.caleris_community_votes;
create trigger trg_caleris_personality_vote_refresh_v1
after insert or update or delete on public.caleris_community_votes
for each row execute function private.caleris_personality_refresh_member_trigger_v1();

drop trigger if exists trg_caleris_personality_fine_refresh_v1 on public.caleris_fines;
create trigger trg_caleris_personality_fine_refresh_v1
after insert or delete on public.caleris_fines
for each row execute function private.caleris_personality_refresh_member_trigger_v1();

drop trigger if exists trg_caleris_personality_result_entry_refresh_v1 on public.caleris_race_result_entries;
create trigger trg_caleris_personality_result_entry_refresh_v1
after update or delete on public.caleris_race_result_entries
for each row execute function private.caleris_personality_refresh_member_trigger_v1();

drop trigger if exists trg_caleris_personality_result_publish_refresh_v1 on public.caleris_race_results;
create trigger trg_caleris_personality_result_publish_refresh_v1
after insert or update of published_at on public.caleris_race_results
for each row execute function private.caleris_personality_refresh_round_trigger_v1();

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
  v_evaluation jsonb;
  v_profile_exists boolean:=false;
begin
  if v_user is null then raise exception 'Authentication required.'; end if;

  select m.id,m.role into v_member_id,v_role
  from public.profiles p
  join public.members m on m.id=p.member_id
  where p.user_id=v_user;

  if v_member_id is null or v_role<>'Driver' then
    raise exception 'Personality status is available to Driver accounts only.';
  end if;

  perform private.caleris_refresh_driver_personality_v1(v_member_id,'driver_status_view');
  v_evaluation:=private.caleris_evaluate_driver_personality_v1(v_member_id);

  select exists(
    select 1 from public.caleris_driver_personality_profiles p
    where p.member_id=v_member_id and p.evaluation_version='personality-v1.0.0'
  ) into v_profile_exists;

  return jsonb_build_object(
    'eligible',coalesce((v_evaluation->>'eligible')::boolean,false),
    'verified_race_rounds',coalesce((v_evaluation->>'verified_race_rounds')::integer,0),
    'verified_career_activities',coalesce((v_evaluation->>'verified_career_activities')::integer,0),
    'minimum_race_rounds',5,
    'minimum_verified_activities',10,
    'trait_coverage',coalesce((v_evaluation->>'trait_coverage')::integer,0),
    'required_trait_coverage',5,
    'evidence_count',coalesce((v_evaluation->>'evidence_count')::integer,0),
    'source_group_count',coalesce((v_evaluation->>'source_group_count')::integer,0),
    'available',v_profile_exists,
    'unavailable_reason',case when v_profile_exists then null
      else coalesce(v_evaluation->>'unavailable_reason','profile_not_ready') end,
    'formula_version','personality-v1.0.0'
  );
end;
$function$;

revoke all on function public.caleris_get_personality_status() from public,anon;
grant execute on function public.caleris_get_personality_status() to authenticated;

commit;
