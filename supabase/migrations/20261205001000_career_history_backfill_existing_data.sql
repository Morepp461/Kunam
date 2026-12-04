-- Backfill historical events from existing CALERIS records. No synthetic data is created.
insert into public.caleris_career_history_events(
  member_id,team_id,season_id,event_type,source_table,source_id,visibility,summary,details,occurred_at
)
select c.member_id,c.team_id,c.season_id,'contract_snapshot','economy_driver_contracts',c.id,'team',
  'Existing driver contract snapshot',
  jsonb_build_object('annual_salary',c.annual_salary,'status',c.status,'created_at',c.created_at,'updated_at',c.updated_at),
  c.updated_at
from public.economy_driver_contracts c
where not exists(select 1 from public.caleris_career_history_events h where h.member_id=c.member_id and h.source_table='economy_driver_contracts' and h.source_id=c.id);

insert into public.caleris_team_history_events(team_id,season_id,actor_member_id,event_type,source_table,source_id,summary,details,occurred_at)
select c.team_id,c.season_id,p.member_id,'contract_snapshot','economy_driver_contracts',c.id,
  'Existing driver contract snapshot',
  jsonb_build_object('driver_member_id',c.member_id,'annual_salary',c.annual_salary,'status',c.status),
  c.updated_at
from public.economy_driver_contracts c
left join public.profiles p on p.user_id=c.updated_by
where not exists(select 1 from public.caleris_team_history_events h where h.team_id=c.team_id and h.source_table='economy_driver_contracts' and h.source_id=c.id);

insert into public.caleris_career_history_events(member_id,team_id,season_id,event_type,source_table,source_id,visibility,summary,details,occurred_at)
select m.driver_member_id,m.buyer_team_id,m.loan_season_id,'driver_move_snapshot','caleris_driver_move_negotiations',m.id,'team',
  'Existing driver move negotiation snapshot',
  jsonb_build_object('move_type',m.move_type,'status',m.status,'buyer_team_id',m.buyer_team_id,'seller_team_id',m.seller_team_id,'agreed_amount',m.agreed_amount),
  m.updated_at
from public.caleris_driver_move_negotiations m
where not exists(select 1 from public.caleris_career_history_events h where h.member_id=m.driver_member_id and h.source_table='caleris_driver_move_negotiations' and h.source_id=m.id);

insert into public.caleris_team_history_events(team_id,season_id,actor_member_id,event_type,source_table,source_id,summary,details,occurred_at)
select teams.team_id,m.loan_season_id,p.member_id,'driver_move_snapshot','caleris_driver_move_negotiations',m.id,
  'Existing driver move negotiation snapshot',
  jsonb_build_object('driver_member_id',m.driver_member_id,'move_type',m.move_type,'status',m.status),
  m.updated_at
from public.caleris_driver_move_negotiations m
cross join lateral (values(m.buyer_team_id),(m.seller_team_id)) as teams(team_id)
left join public.profiles p on p.user_id=m.initiated_by
where not exists(select 1 from public.caleris_team_history_events h where h.team_id=teams.team_id and h.source_table='caleris_driver_move_negotiations' and h.source_id=m.id);

insert into public.caleris_career_history_events(member_id,team_id,season_id,event_type,source_table,source_id,visibility,summary,details,occurred_at)
select r.member_id,r.team_id,r.renewal_season_id,'renewal_offer_snapshot','caleris_driver_renewal_offers',r.id,'team',
  'Existing contract renewal offer snapshot',
  jsonb_build_object('proposed_salary',r.proposed_salary,'duration_seasons',r.duration_seasons,'status',r.status),
  r.updated_at
from public.caleris_driver_renewal_offers r
where not exists(select 1 from public.caleris_career_history_events h where h.member_id=r.member_id and h.source_table='caleris_driver_renewal_offers' and h.source_id=r.id);

insert into public.caleris_career_history_events(member_id,team_id,season_id,event_type,source_table,source_id,visibility,summary,details,occurred_at)
select p.driver_member_id,p.destination_team_id,p.season_id,'precontract_snapshot','caleris_driver_precontract_negotiations',p.id,'team',
  'Existing driver pre-contract snapshot',
  jsonb_build_object('origin_team_id',p.origin_team_id,'destination_team_id',p.destination_team_id,'annual_salary',p.annual_salary,'duration_seasons',p.duration_seasons,'status',p.status),
  p.updated_at
from public.caleris_driver_precontract_negotiations p
where not exists(select 1 from public.caleris_career_history_events h where h.member_id=p.driver_member_id and h.source_table='caleris_driver_precontract_negotiations' and h.source_id=p.id);

insert into public.caleris_team_livery_revisions(team_id,revision_number,livery_data,updated_by,source_updated_at)
select l.team_id,1,l.livery_data,l.updated_by,l.updated_at
from public.caleris_team_liveries l
where not exists(select 1 from public.caleris_team_livery_revisions r where r.team_id=l.team_id);

insert into public.caleris_team_history_events(team_id,actor_member_id,event_type,source_table,source_id,summary,details,occurred_at)
select l.team_id,p.member_id,'livery_snapshot','caleris_team_liveries',l.team_id,'Existing team livery snapshot',
  jsonb_build_object('revision_number',1),l.updated_at
from public.caleris_team_liveries l
left join public.profiles p on p.user_id=l.updated_by
where not exists(select 1 from public.caleris_team_history_events h where h.team_id=l.team_id and h.source_table='caleris_team_liveries' and h.source_id=l.team_id);

insert into public.caleris_career_history_events(
  member_id,team_id,season_id,event_type,source_table,source_id,visibility,summary,details,occurred_at
)
select e.member_id,e.team_id,sd.season_id,'race_result_published','caleris_race_results',r.id,'public',
  coalesce(lr.title,'Round '||lr.round_number::text)||' · Official result published',
  jsonb_build_object('round_id',r.round_id,'round_number',lr.round_number,'division',sd.division_name,
    'finishing_position',e.finishing_position,'finish_status',e.finish_status,'grid_position',e.grid_position,
    'fastest_lap_ms',e.fastest_lap_ms,'driver_name_snapshot',e.driver_name_snapshot,'team_name_snapshot',e.team_name_snapshot),
  r.published_at
from public.caleris_race_results r
join public.license_rounds lr on lr.id=r.round_id
join public.license_season_divisions sd on sd.id=lr.season_division_id
join public.caleris_race_result_entries e on e.round_id=r.round_id
where r.published_at is not null and e.member_id is not null
on conflict do nothing;

insert into public.caleris_team_history_events(
  team_id,season_id,event_type,source_table,source_id,visibility,summary,details,occurred_at
)
select e.team_id,sd.season_id,'race_result_published','caleris_race_results',r.id,'public',
  coalesce(lr.title,'Round '||lr.round_number::text)||' · Official team result published',
  jsonb_build_object('round_id',r.round_id,'round_number',lr.round_number,'division',sd.division_name,
    'team_name_snapshot',max(e.team_name_snapshot),'driver_entries',count(*),
    'entries',jsonb_agg(jsonb_build_object('member_id',e.member_id,'driver',e.driver_name_snapshot,'position',e.finishing_position,'status',e.finish_status) order by e.finishing_position nulls last)),
  r.published_at
from public.caleris_race_results r
join public.license_rounds lr on lr.id=r.round_id
join public.license_season_divisions sd on sd.id=lr.season_division_id
join public.caleris_race_result_entries e on e.round_id=r.round_id
where r.published_at is not null and e.team_id is not null
group by e.team_id,sd.season_id,r.id,r.round_id,lr.title,lr.round_number,sd.division_name,r.published_at
on conflict do nothing;
