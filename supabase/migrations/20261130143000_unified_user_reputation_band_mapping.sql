begin;
create or replace view public.caleris_user_reputation with (security_invoker=true) as
select
 m.id as member_id,
 m.role as member_role,
 greatest(coalesce(dr.score,0),coalesce(orx.score*100,0))::integer as score,
 case
  when coalesce(dr.score,0)>=coalesce(orx.score*100,0) then
   case lower(coalesce(dr.band,''))
    when 'elite' then 'Elite' when 'top' then 'World'
    when 'competitive' then 'National' when 'established' then 'Local' else 'Junior'
   end
  else
   case lower(coalesce(orx.band,''))
    when 'elite' then 'Elite' when 'respected' then 'World'
    when 'established' then 'Local' else 'Junior'
   end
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
commit;
