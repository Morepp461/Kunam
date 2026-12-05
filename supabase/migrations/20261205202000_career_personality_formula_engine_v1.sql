-- CALERIS Personality formula engine v1.0.0.
-- Additive, private, source-backed evaluation. No fabricated traits or profile rows are created.
begin;

create table if not exists private.caleris_driver_personality_evidence_rules_v1 (
  rule_key text primary key,
  trait_key text not null check (trait_key in (
    'leadership','teamwork','ambition','competitiveness',
    'discipline','professionalism','communication','social_interaction'
  )),
  source_type text not null,
  source_table text not null,
  source_group text not null,
  source_trust numeric(4,3) not null check (source_trust between 0 and 1),
  relevance_weight numeric(4,3) not null check (relevance_weight between 0 and 1),
  rule_version text not null default 'personality-v1.0.0',
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

insert into private.caleris_driver_personality_evidence_rules_v1
  (rule_key,trait_key,source_type,source_table,source_group,source_trust,relevance_weight)
values
  ('race_performance','competitiveness','race_result_published','caleris_race_results','official_competition',1.000,1.000),
  ('race_attendance','discipline','race_result_published','caleris_race_results','official_competition',1.000,1.000),
  ('official_fine','discipline','official_fine','caleris_fines','official_penalty',1.000,1.000),
  ('driver_milestone','ambition','milestone_completed','caleris_milestone_progress','career_progression',0.800,1.000),
  ('career_objective','ambition','career_objective_completed','caleris_career_objectives','career_progression',0.800,1.000),
  ('completed_driver_move','professionalism','driver_move_completed','caleris_driver_move_negotiations','professional_lifecycle',0.850,1.000),
  ('community_poll_vote','social_interaction','community_poll_vote','caleris_community_votes','community_participation',0.800,1.000)
on conflict(rule_key) do update set
  trait_key=excluded.trait_key,
  source_type=excluded.source_type,
  source_table=excluded.source_table,
  source_group=excluded.source_group,
  source_trust=excluded.source_trust,
  relevance_weight=excluded.relevance_weight,
  rule_version='personality-v1.0.0',
  is_active=true;

create table if not exists private.caleris_driver_personality_archetype_weights_v1 (
  archetype_key text not null,
  trait_key text not null check (trait_key in (
    'leadership','teamwork','ambition','competitiveness',
    'discipline','professionalism','communication','social_interaction'
  )),
  weight numeric(5,3) not null check (weight > 0),
  archetype_order smallint not null check (archetype_order between 1 and 8),
  primary key(archetype_key,trait_key)
);

insert into private.caleris_driver_personality_archetype_weights_v1
  (archetype_key,trait_key,weight,archetype_order)
values
  ('The Leader','leadership',1.400,1),('The Leader','teamwork',1.200,1),('The Leader','ambition',0.900,1),('The Leader','competitiveness',0.900,1),('The Leader','discipline',1.100,1),('The Leader','professionalism',1.200,1),('The Leader','communication',1.400,1),('The Leader','social_interaction',1.100,1),
  ('The Prodigy','leadership',0.700,2),('The Prodigy','teamwork',0.700,2),('The Prodigy','ambition',1.500,2),('The Prodigy','competitiveness',1.500,2),('The Prodigy','discipline',0.900,2),('The Prodigy','professionalism',0.900,2),('The Prodigy','communication',0.800,2),('The Prodigy','social_interaction',0.700,2),
  ('The Perfectionist','leadership',0.900,3),('The Perfectionist','teamwork',1.000,3),('The Perfectionist','ambition',1.100,3),('The Perfectionist','competitiveness',0.900,3),('The Perfectionist','discipline',1.500,3),('The Perfectionist','professionalism',1.500,3),('The Perfectionist','communication',1.000,3),('The Perfectionist','social_interaction',0.700,3),
  ('The Challenger','leadership',0.700,4),('The Challenger','teamwork',0.700,4),('The Challenger','ambition',1.200,4),('The Challenger','competitiveness',1.500,4),('The Challenger','discipline',0.700,4),('The Challenger','professionalism',0.900,4),('The Challenger','communication',0.700,4),('The Challenger','social_interaction',0.700,4),
  ('The Diplomat','leadership',1.000,5),('The Diplomat','teamwork',1.300,5),('The Diplomat','ambition',0.800,5),('The Diplomat','competitiveness',0.700,5),('The Diplomat','discipline',1.000,5),('The Diplomat','professionalism',1.300,5),('The Diplomat','communication',1.500,5),('The Diplomat','social_interaction',1.500,5),
  ('The Maverick','leadership',0.700,6),('The Maverick','teamwork',0.700,6),('The Maverick','ambition',1.500,6),('The Maverick','competitiveness',1.300,6),('The Maverick','discipline',0.600,6),('The Maverick','professionalism',0.700,6),('The Maverick','communication',0.800,6),('The Maverick','social_interaction',1.000,6),
  ('The Strategist','leadership',1.300,7),('The Strategist','teamwork',1.000,7),('The Strategist','ambition',1.200,7),('The Strategist','competitiveness',1.100,7),('The Strategist','discipline',1.500,7),('The Strategist','professionalism',1.300,7),('The Strategist','communication',1.200,7),('The Strategist','social_interaction',0.800,7),
  ('The Resilient','leadership',1.000,8),('The Resilient','teamwork',1.000,8),('The Resilient','ambition',1.100,8),('The Resilient','competitiveness',1.200,8),('The Resilient','discipline',1.200,8),('The Resilient','professionalism',1.200,8),('The Resilient','communication',0.800,8),('The Resilient','social_interaction',0.900,8)
on conflict(archetype_key,trait_key) do update set
  weight=excluded.weight,
  archetype_order=excluded.archetype_order;

revoke all on table private.caleris_driver_personality_evidence_rules_v1 from public,anon,authenticated;
revoke all on table private.caleris_driver_personality_archetype_weights_v1 from public,anon,authenticated;

create or replace function private.caleris_driver_personality_evidence_v1(p_member_id uuid)
returns table(
  trait_key text,
  source_type text,
  source_ref uuid,
  source_table text,
  source_group text,
  evidence_score numeric,
  source_trust numeric,
  relevance_weight numeric,
  occurred_at timestamptz,
  season_id uuid,
  recency_weight numeric
)
language sql
stable
security definer
set search_path=''
as $function$
with season_order as (
  select s.id,
    row_number() over(order by (s.status='active') desc,s.starts_on desc,s.id) as season_rank
  from public.license_seasons s
),
raw_evidence as (
  -- Official race performance: compare finishing position with the published round field.
  select 'race_performance'::text as rule_key,
    'race_result_published'::text as source_type,
    r.id as source_ref,
    'caleris_race_results'::text as source_table,
    r.published_at as occurred_at,
    d.season_id,
    case
      when e.finishing_position::numeric/nullif(field.field_size,0)<=0.10 then 70
      when e.finishing_position::numeric/nullif(field.field_size,0)<=0.25 then 60
      when e.finishing_position::numeric/nullif(field.field_size,0)<=0.75 then 50
      when e.finishing_position::numeric/nullif(field.field_size,0)<=0.90 then 40
      else 30
    end::numeric as evidence_score
  from public.caleris_race_result_entries e
  join public.caleris_race_results r on r.round_id=e.round_id and r.published_at is not null
  join public.license_rounds lr on lr.id=e.round_id and lr.race_lifecycle_status='completed'
  join public.license_season_divisions d on d.id=lr.season_division_id
  cross join lateral (
    select count(*)::integer as field_size
    from public.caleris_race_result_entries fe
    where fe.round_id=e.round_id and fe.finishing_position is not null
  ) field
  where e.member_id=p_member_id
    and e.finishing_position is not null
    and field.field_size>0

  union all

  -- A classified finish is direct evidence of completing the scheduled race obligation.
  select 'race_attendance','race_result_published',r.id,'caleris_race_results',
    r.published_at,d.season_id,60::numeric
  from public.caleris_race_result_entries e
  join public.caleris_race_results r on r.round_id=e.round_id and r.published_at is not null
  join public.license_rounds lr on lr.id=e.round_id and lr.race_lifecycle_status='completed'
  join public.license_season_divisions d on d.id=lr.season_division_id
  where e.member_id=p_member_id and lower(coalesce(e.finish_status,''))='finished'

  union all

  -- Officially issued member fines are negative discipline evidence.
  select 'official_fine','official_fine',f.id,'caleris_fines',
    f.issued_at,s.id,30::numeric
  from public.caleris_fines f
  left join lateral (
    select ls.id
    from public.license_seasons ls
    where f.issued_at::date between ls.starts_on and ls.ends_on
    order by ls.starts_on desc
    limit 1
  ) s on true
  where f.target_kind='member' and f.target_member_id=p_member_id

  union all

  -- Driver milestone completion is server-maintained, not self-reported Plan progress.
  select 'driver_milestone','milestone_completed',mp.id,'caleris_milestone_progress',
    mp.completed_at,s.id,60::numeric
  from public.caleris_milestone_progress mp
  join public.caleris_milestone_definitions md on md.id=mp.milestone_id and md.scope='driver'
  left join lateral (
    select ls.id
    from public.license_seasons ls
    where mp.completed_at::date between ls.starts_on and ls.ends_on
    order by ls.starts_on desc
    limit 1
  ) s on true
  where mp.member_id=p_member_id and mp.completed_at is not null

  union all

  -- Only completed objectives count; selected, cancelled, or self-reported Plans do not.
  select 'career_objective','career_objective_completed',o.id,'caleris_career_objectives',
    o.completed_at,o.season_id,
    case when lower(c.difficulty)='hard' then 70 else 60 end::numeric
  from public.caleris_career_objectives o
  join public.caleris_career_objective_catalog c on c.id=o.catalog_id
  where o.owner_member_id=p_member_id
    and o.eligible_role='Driver'
    and o.status='completed'
    and o.completed_at is not null

  union all

  -- Only executed transfers or returned loans count as completed professional lifecycle evidence.
  select 'completed_driver_move','driver_move_completed',m.id,'caleris_driver_move_negotiations',
    coalesce(m.loan_returned_at,m.updated_at,m.created_at),
    coalesce(m.loan_season_id,s.id),70::numeric
  from public.caleris_driver_move_negotiations m
  left join lateral (
    select ls.id
    from public.license_seasons ls
    where coalesce(m.loan_returned_at,m.updated_at,m.created_at)::date between ls.starts_on and ls.ends_on
    order by ls.starts_on desc
    limit 1
  ) s on true
  where m.driver_member_id=p_member_id
    and m.status in ('executed','loan_returned')

  union all

  -- A vote in a non-cancelled, closed/finalized/published community poll is verified participation.
  select 'community_poll_vote','community_poll_vote',v.id,'caleris_community_votes',
    v.created_at,p.season_id,60::numeric
  from public.caleris_community_votes v
  join public.caleris_community_polls p on p.id=v.poll_id
  where v.voter_member_id=p_member_id
    and p.cancelled_at is null
    and p.status in ('closed','finalized','published')
    and v.created_at>=p.starts_at
    and v.created_at<=p.ends_at
),
weighted_evidence as (
  select r.trait_key,r.source_type,r.source_ref,r.source_table,
    cfg.source_group,r.evidence_score,cfg.source_trust,cfg.relevance_weight,
    r.occurred_at,r.season_id,
    case
      when so.season_rank=1 then 1.000::numeric
      when so.season_rank=2 then 0.750::numeric
      when so.season_rank is null then 0.250::numeric
      else greatest(0.250::numeric,0.750::numeric*power(0.850::numeric,so.season_rank-2))
    end as recency_weight
  from raw_evidence r
  join private.caleris_driver_personality_evidence_rules_v1 cfg
    on cfg.rule_key=r.rule_key and cfg.is_active and cfg.rule_version='personality-v1.0.0'
  left join season_order so on so.id=r.season_id
)
select trait_key,source_type,source_ref,source_table,source_group,evidence_score,
  source_trust,relevance_weight,occurred_at,season_id,recency_weight
from weighted_evidence;
$function$;

create or replace function private.caleris_evaluate_driver_personality_v1(p_member_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path=''
as $function$
declare
  v_result jsonb;
begin
  if p_member_id is null or not exists (
    select 1 from public.members m where m.id=p_member_id and m.role='Driver'
  ) then
    return jsonb_build_object('available',false,'eligible',false,'unavailable_reason','driver_not_found');
  end if;

  with evidence as (
    select e.*,(e.source_trust*e.relevance_weight*e.recency_weight)::numeric as evidence_weight
    from private.caleris_driver_personality_evidence_v1(p_member_id) e
  ),
  trait_catalog as (
    select * from (values
      ('leadership',1),('teamwork',2),('ambition',3),('competitiveness',4),
      ('discipline',5),('professionalism',6),('communication',7),('social_interaction',8)
    ) as t(trait_key,trait_order)
  ),
  trait_aggregates as (
    select e.trait_key,
      count(distinct (e.source_type,e.source_ref))::integer as evidence_count,
      sum(e.evidence_score*e.evidence_weight)/nullif(sum(e.evidence_weight),0) as weighted_mean,
      least(1::numeric,sum(e.evidence_weight)/6::numeric) as evidence_confidence
    from evidence e
    group by e.trait_key
  ),
  trait_scores as (
    select t.trait_key,t.trait_order,
      coalesce(round(50+(a.weighted_mean-50)*a.evidence_confidence),50)::numeric as score,
      coalesce(a.evidence_count,0)::integer as evidence_count
    from trait_catalog t
    left join trait_aggregates a on a.trait_key=t.trait_key
  ),
  evidence_summary as (
    select
      count(distinct (e.source_type,e.source_ref))::integer as evidence_count,
      count(distinct e.source_group)::integer as source_group_count,
      coalesce(sum(x.max_weight),0)::numeric as recency_weighted_evidence
    from evidence e
    join (
      select source_type,source_ref,max(evidence_weight) as max_weight
      from evidence group by source_type,source_ref
    ) x on x.source_type=e.source_type and x.source_ref=e.source_ref
  ),
  coverage as (
    select count(*) filter(where evidence_count>=3)::integer as trait_coverage
    from trait_scores
  ),
  confidence as (
    select
      0.40*(c.trait_coverage::numeric/8)
      +0.35*least(1::numeric,s.evidence_count::numeric/20)
      +0.25*least(1::numeric,s.recency_weighted_evidence/10) as confidence_score
    from coverage c cross join evidence_summary s
  ),
  verified_history as (
    select count(distinct (h.source_table,h.source_id))::integer as activity_count
    from public.caleris_career_history_events h
    where h.member_id=p_member_id
      and h.source_table is not null and h.source_id is not null
      and (
        (h.event_type='race_result_published' and h.source_table='caleris_race_results'
          and exists (
            select 1 from public.caleris_race_results r
            join public.license_rounds lr on lr.id=r.round_id
            where r.id=h.source_id and r.published_at is not null
              and lr.race_lifecycle_status='completed'
          ))
        or
        (h.event_type='contract_snapshot' and h.source_table='economy_driver_contracts'
          and exists (
            select 1 from public.economy_driver_contracts c
            where c.id=h.source_id and c.member_id=p_member_id
          ))
        or
        (h.event_type='driver_move_snapshot' and h.source_table='caleris_driver_move_negotiations'
          and exists (
            select 1 from public.caleris_driver_move_negotiations m
            where m.id=h.source_id and m.driver_member_id=p_member_id
          ))
      )
  ),
  verified_rounds as (
    select count(distinct e.round_id)::integer as round_count
    from public.caleris_race_result_entries e
    join public.caleris_race_results r on r.round_id=e.round_id and r.published_at is not null
    join public.license_rounds lr on lr.id=e.round_id and lr.race_lifecycle_status='completed'
    where e.member_id=p_member_id
  ),
  readiness as (
    select
      (vr.round_count>=5 or vh.activity_count>=10) as eligible,
      vr.round_count,
      vh.activity_count,
      c.trait_coverage,
      es.evidence_count,
      es.source_group_count,
      cf.confidence_score,
      (
        (vr.round_count>=5 or vh.activity_count>=10)
        and c.trait_coverage>=5
        and es.source_group_count>=2
        and cf.confidence_score>=0.55
      ) as available
    from verified_rounds vr
    cross join verified_history vh
    cross join coverage c
    cross join evidence_summary es
    cross join confidence cf
  ),
  archetype_scores as (
    select w.archetype_key,w.archetype_order,
      sum(ts.score*w.weight)/sum(w.weight) as archetype_score
    from private.caleris_driver_personality_archetype_weights_v1 w
    join trait_scores ts on ts.trait_key=w.trait_key
    group by w.archetype_key,w.archetype_order
  ),
  archetype_ranked as (
    select a.*,
      row_number() over(order by a.archetype_score desc,a.archetype_order asc) as rn,
      lead(a.archetype_score) over(order by a.archetype_score desc,a.archetype_order asc) as second_score
    from archetype_scores a
  ),
  active_traits as (
    select array_agg(trait_key order by score desc,trait_order asc) as trait_keys
    from (select trait_key,score,trait_order from trait_scores order by score desc,trait_order asc limit 5) x
  ),
  score_json as (
    select jsonb_object_agg(trait_key,score order by trait_order) as scores from trait_scores
  ),
  archetype_json as (
    select jsonb_object_agg(archetype_key,round(archetype_score,2) order by archetype_order) as scores
    from archetype_scores
  )
  select jsonb_build_object(
    'formula_version','personality-v1.0.0',
    'eligible',r.eligible,
    'verified_race_rounds',r.round_count,
    'verified_career_activities',r.activity_count,
    'trait_coverage',r.trait_coverage,
    'evidence_count',r.evidence_count,
    'source_group_count',r.source_group_count,
    'confidence_score',round(r.confidence_score*100,2),
    'available',r.available,
    'unavailable_reason',case
      when not r.eligible then 'minimum_data_not_met'
      when r.trait_coverage<5 then 'insufficient_trait_coverage'
      when r.source_group_count<2 then 'insufficient_source_diversity'
      when r.confidence_score<0.55 then 'low_evidence_confidence'
      else null
    end,
    'traits',sj.scores,
    'active_traits',at.trait_keys,
    'archetype',case
      when not r.available then null
      when (ar.second_score is null or ar.archetype_score-ar.second_score<2.5) then 'Undetermined'
      else ar.archetype_key
    end,
    'archetype_margin',case when ar.second_score is null then null else round(ar.archetype_score-ar.second_score,2) end,
    'archetype_scores',aj.scores,
    'evaluated_season_id',(select id from public.license_seasons where status='active' order by starts_on desc limit 1)
  )
  into v_result
  from readiness r
  cross join score_json sj
  cross join active_traits at
  cross join archetype_json aj
  left join archetype_ranked ar on ar.rn=1;

  return coalesce(v_result,jsonb_build_object('available',false,'eligible',false,'unavailable_reason','evaluation_unavailable'));
end;
$function$;

revoke all on function private.caleris_driver_personality_evidence_v1(uuid) from public,anon,authenticated;
revoke all on function private.caleris_evaluate_driver_personality_v1(uuid) from public,anon,authenticated;
grant execute on function private.caleris_driver_personality_evidence_v1(uuid) to service_role;
grant execute on function private.caleris_evaluate_driver_personality_v1(uuid) to service_role;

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
begin
  if v_user is null then raise exception 'Authentication required.'; end if;

  select m.id,m.role into v_member_id,v_role
  from public.profiles p
  join public.members m on m.id=p.member_id
  where p.user_id=v_user;

  if v_member_id is null or v_role<>'Driver' then
    raise exception 'Personality status is available to Driver accounts only.';
  end if;

  v_evaluation:=private.caleris_evaluate_driver_personality_v1(v_member_id);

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
    'available',coalesce((v_evaluation->>'available')::boolean,false),
    'unavailable_reason',coalesce(v_evaluation->>'unavailable_reason','evaluation_unavailable'),
    'formula_version','personality-v1.0.0'
  );
end;
$function$;

revoke all on function public.caleris_get_personality_status() from public,anon;
grant execute on function public.caleris_get_personality_status() to authenticated;

commit;
