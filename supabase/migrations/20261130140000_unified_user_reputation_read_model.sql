begin;

-- Canonical role-independent User Reputation read model.
-- Legacy Driver/Owner records remain private implementation sources until their
-- scoring writers are migrated; Team Reputation remains a separate entity.
create or replace view public.caleris_user_reputation
with (security_invoker=true)
as
select
  m.id as member_id,
  m.role as current_role,
  greatest(coalesce(dr.score,0),coalesce(orx.score*100,0))::integer as score,
  case
    when greatest(coalesce(dr.score,0),coalesce(orx.score*100,0))>=7000 then 'Elite'
    when greatest(coalesce(dr.score,0),coalesce(orx.score*100,0))>=4500 then 'World'
    when greatest(coalesce(dr.score,0),coalesce(orx.score*100,0))>=2500 then 'National'
    when greatest(coalesce(dr.score,0),coalesce(orx.score*100,0))>=1000 then 'Local'
    else 'Junior'
  end as band,
  jsonb_build_object(
    'driver_activity',coalesce(dr.metrics,'{}'::jsonb),
    'team_owner_activity',coalesce(orx.metrics,'{}'::jsonb),
    'driver_score',coalesce(dr.score,0),
    'team_owner_score',coalesce(orx.score*100,0)
  ) as metrics,
  greatest(coalesce(dr.calculated_at,'epoch'::timestamptz),coalesce(orx.calculated_at,'epoch'::timestamptz)) as calculated_at
from public.members m
left join public.caleris_driver_reputation dr on dr.member_id=m.id
left join public.caleris_owner_reputation orx on orx.member_id=m.id;

comment on view public.caleris_user_reputation is
'Canonical User Reputation read model. Driver and Team Owner remain activity roles; the maximum normalized role score preserves reputation across role changes. Team Reputation is separate.';
grant select on public.caleris_user_reputation to authenticated;

create or replace view public.caleris_user_reputation_history
with (security_invoker=true)
as
select
  id,member_id,'user'::text as entity_kind,previous_score,new_score,metrics,source_event,created_at
from public.caleris_reputation_history
where entity_kind='driver'
union all
select
  id,member_id,'user'::text as entity_kind,
  (previous_score*100)::integer as previous_score,
  (new_score*100)::integer as new_score,
  metrics,source_event,created_at
from public.caleris_owner_reputation_history;

grant select on public.caleris_user_reputation_history to authenticated;

commit;
