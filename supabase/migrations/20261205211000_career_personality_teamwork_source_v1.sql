-- Map verified Driver Team Contribution objectives to the locked Teamwork trait.
begin;

insert into private.caleris_driver_personality_evidence_rules_v1(
  rule_key,trait_key,source_type,source_table,source_group,
  source_trust,relevance_weight,rule_version,is_active
) values (
  'team_contribution_objective','teamwork','career_objective_team_contribution',
  'caleris_career_objectives','official_team_performance',
  0.800,1.000,'personality-v1.0.0',true
)
on conflict(rule_key) do update set
  trait_key=excluded.trait_key,
  source_type=excluded.source_type,
  source_table=excluded.source_table,
  source_group=excluded.source_group,
  source_trust=excluded.source_trust,
  relevance_weight=excluded.relevance_weight,
  rule_version=excluded.rule_version,
  is_active=excluded.is_active;

CREATE OR REPLACE FUNCTION private.caleris_driver_personality_evidence_v1(p_member_id uuid)
 RETURNS TABLE(trait_key text, source_type text, source_ref uuid, source_table text, source_group text, evidence_score numeric, source_trust numeric, relevance_weight numeric, occurred_at timestamp with time zone, season_id uuid, recency_weight numeric)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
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

  -- A verified Team Contribution objective is individual teamwork evidence backed by official team snapshots.
  select 'team_contribution_objective','career_objective_team_contribution',o.id,'caleris_career_objectives',
    o.completed_at,o.season_id,
    case when lower(c.difficulty)='hard' then 70 else 60 end::numeric
  from public.caleris_career_objectives o
  join public.caleris_career_objective_catalog c on c.id=o.catalog_id
  where o.owner_member_id=p_member_id
    and o.eligible_role='Driver'
    and o.status='completed'
    and o.completed_at is not null
    and c.category='Team Contribution'
    and c.source_metric='driver_team_contribution'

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
  select cfg.trait_key,r.source_type,r.source_ref,r.source_table,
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

commit;
