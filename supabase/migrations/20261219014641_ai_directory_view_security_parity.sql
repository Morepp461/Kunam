-- Restore the established directory security barriers and valuation disclosure rules.
-- AI flags and fixture filtering are additive to the pre-existing read-model contract.
begin;
create or replace view public.caleris_team_directory
with (security_barrier=true) as
select
 t.id,t.name,t.division_key,t.takeover_listed,
 case when t.takeover_listed then (
  select v.total_valuation from public.caleris_team_valuations v
  where v.team_id=t.id order by v.assessed_at desc,v.id desc limit 1
 ) else null::numeric end as latest_valuation,
 coalesce(tp.main_color,'#7A263A') as main_color,
 coalesce(tp.secondary_color,'#C6A33A') as secondary_color,
 (ai.team_id is not null) as is_ai,
 ai.population_state
from public.teams t
left join public.caleris_team_profiles tp on tp.team_id=t.id
left join public.caleris_ai_teams ai on ai.team_id=t.id
where not exists(select 1 from public.caleris_ai_fixture_archives fa where fa.team_id=t.id)
 and coalesce(ai.population_state,'active')='active';

create or replace view public.caleris_driver_market_directory
with (security_barrier=true) as
select
 m.id,m.character_name,m.role,m.team_id,m.license,
 coalesce(ai.nationality,p.nationality) as nationality,
 coalesce(a.attributes,'{}'::jsonb) as attributes,
 c.ends_on as contract_ends_on,
 case
  when m.team_id is null then 'Free Agent'
  when n.move_type='loan' and n.status=any(array['offered','negotiating','seller_accepted','pending_fia','approved_waiting_window','approved','loan_active']) then 'Loan List'
  when n.move_type='transfer' and n.status=any(array['offered','negotiating','seller_accepted','pending_fia','approved_waiting_window','approved']) then 'Transfer List'
  else 'Under Contract'
 end as market_status,
 coalesce(ai.public_member_id,p.public_member_id) as public_member_id,
 (ai.member_id is not null) as is_ai,
 ai.avatar_url,
 ai.hometown,
 continuity.status as continuity_status
from public.members m
left join public.profiles p on p.member_id=m.id
left join public.caleris_ai_drivers ai on ai.member_id=m.id
left join public.caleris_driver_attributes a on a.member_id=m.id
left join lateral(
 select ct.ends_on from public.contracts ct
 where ct.member_id=m.id and ct.status='active'
 order by ct.ends_on desc nulls last,ct.created_at desc limit 1
) c on true
left join lateral(
 select n.move_type,n.status from public.caleris_driver_move_negotiations n
 where n.driver_member_id=m.id
  and n.status=any(array['offered','negotiating','seller_accepted','pending_fia','approved_waiting_window','approved','loan_active'])
 order by n.created_at desc limit 1
) n on true
left join lateral(
 select a.status from public.caleris_ai_driver_continuity_assignments a
 where a.driver_member_id=m.id and a.status in ('active','bench')
 order by a.created_at desc limit 1
) continuity on true
where (m.role='Driver' or (m.role='Public' and m.team_id is null) or (m.role is null and m.team_id is null))
 and not exists(select 1 from public.caleris_ai_fixture_archives fa where fa.team_id=m.team_id);
commit;
