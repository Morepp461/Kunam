begin;
alter view public.caleris_user_reputation rename column "current_role" to member_role;
create or replace view public.caleris_user_reputation with (security_invoker=true) as
select m.id as member_id,m.role as member_role,
 greatest(coalesce(dr.score,0),coalesce(orx.score*100,0))::integer as score,
 case when greatest(coalesce(dr.score,0),coalesce(orx.score*100,0))>=7000 then 'Elite'
 when greatest(coalesce(dr.score,0),coalesce(orx.score*100,0))>=4500 then 'World'
 when greatest(coalesce(dr.score,0),coalesce(orx.score*100,0))>=2500 then 'National'
 when greatest(coalesce(dr.score,0),coalesce(orx.score*100,0))>=1000 then 'Local' else 'Junior' end as band,
 jsonb_build_object('driver_activity',coalesce(dr.metrics,'{}'::jsonb),'team_owner_activity',coalesce(orx.metrics,'{}'::jsonb),
 'driver_score',coalesce(dr.score,0),'team_owner_score',coalesce(orx.score*100,0)) as metrics,
 greatest(coalesce(dr.calculated_at,'epoch'::timestamptz),coalesce(orx.calculated_at,'epoch'::timestamptz)) as calculated_at
from public.members m left join public.caleris_driver_reputation dr on dr.member_id=m.id
left join public.caleris_owner_reputation orx on orx.member_id=m.id;
commit;
