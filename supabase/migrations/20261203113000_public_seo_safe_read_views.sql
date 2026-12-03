-- Replace direct anonymous table grants with narrow public read views.
-- Views are security-barrier protected and expose only fields intended for public pages.

revoke select (id, title, body, category, division_key, published_at, created_at)
  on public.caleris_announcements from anon;
revoke select (id, contract_id, event_type, headline, body, visibility, created_at)
  on public.caleris_sponsorship_story_events from anon;
revoke select (id, round_id, winner_member_id, pole_member_id, published_at)
  on public.caleris_race_results from anon;
revoke select (round_id, member_id, team_id, team_name_snapshot, finishing_position, driver_name_snapshot, fastest_lap_ms)
  on public.caleris_race_result_entries from anon;
revoke select (id, title, description, awarded_at, target_kind)
  on public.caleris_achievements from anon;
revoke select (id, season_division_id, member_id, final_points, final_position, updated_at, driver_name_snapshot, team_id_snapshot, team_name_snapshot)
  on public.license_final_standings from anon;
revoke select (id, season_division_id, team_id, final_points, final_position, updated_at, team_name_snapshot)
  on public.license_team_final_standings from anon;
revoke select (id, title, circuit_name, round_number)
  on public.license_rounds from anon;
revoke select (id, character_name, team_id)
  on public.members from anon;
revoke select (id, target_team_id)
  on public.caleris_sponsorship_contracts from anon;
revoke select (team_id, logo_url, history, founded_year)
  on public.caleris_team_profiles from anon;
revoke select (id, tax_scope, label, minimum_base, rate_percent, is_active, sort_order, tax_type)
  on public.caleris_tax_rules from anon;
revoke select (division_key, recipient_type, final_position, prize_amount, is_active)
  on public.caleris_prizepool_rules from anon;
revoke select (division_key, division_name, created_at, status)
  on public.license_season_divisions from anon;

drop policy if exists "Public visitors read published announcements" on public.caleris_announcements;
drop policy if exists "Public visitors read public sponsorship stories" on public.caleris_sponsorship_story_events;
drop policy if exists "Public visitors read published race results" on public.caleris_race_results;
drop policy if exists "Public visitors read published race classifications" on public.caleris_race_result_entries;
drop policy if exists "Public visitors read awarded achievements" on public.caleris_achievements;
drop policy if exists "Public visitors read season champions" on public.license_final_standings;
drop policy if exists "Public visitors read team champions" on public.license_team_final_standings;
drop policy if exists "Public visitors read published race rounds" on public.license_rounds;
drop policy if exists "Public visitors read published race participants" on public.members;
drop policy if exists "Public visitors read contracts referenced by public stories" on public.caleris_sponsorship_contracts;
drop policy if exists "Public visitors read public team profile fields" on public.caleris_team_profiles;
drop policy if exists "Public visitors read active wealth tax rules" on public.caleris_tax_rules;
drop policy if exists "Public visitors read active prizepool rules" on public.caleris_prizepool_rules;
drop policy if exists "Public visitors read non-draft season divisions" on public.license_season_divisions;

create or replace view public.caleris_public_announcements with (security_barrier = true) as
select id, title, body, category, division_key, published_at, created_at
from public.caleris_announcements where is_published is true;

create or replace view public.caleris_public_sponsorship_stories with (security_barrier = true) as
select id, contract_id, event_type, headline, body, visibility, created_at
from public.caleris_sponsorship_story_events where visibility = 'public';

create or replace view public.caleris_public_race_results with (security_barrier = true) as
select id, round_id, winner_member_id, pole_member_id, published_at
from public.caleris_race_results where published_at is not null;

create or replace view public.caleris_public_race_result_entries with (security_barrier = true) as
select e.round_id, e.member_id, e.team_id, e.team_name_snapshot,
       e.finishing_position, e.driver_name_snapshot, e.fastest_lap_ms
from public.caleris_race_result_entries e
where exists (
  select 1 from public.caleris_race_results r
  where r.round_id = e.round_id and r.published_at is not null
);

create or replace view public.caleris_public_achievements with (security_barrier = true) as
select id, title, description, awarded_at, target_kind
from public.caleris_achievements where awarded_at is not null;

create or replace view public.caleris_public_final_standings with (security_barrier = true) as
select id, season_division_id, member_id, final_points, final_position, updated_at,
       driver_name_snapshot, team_id_snapshot, team_name_snapshot
from public.license_final_standings where final_position = 1;

create or replace view public.caleris_public_team_final_standings with (security_barrier = true) as
select id, season_division_id, team_id, final_points, final_position, updated_at, team_name_snapshot
from public.license_team_final_standings where final_position = 1;

create or replace view public.caleris_public_license_rounds with (security_barrier = true) as
select l.id, l.title, l.circuit_name, l.round_number
from public.license_rounds l
where exists (
  select 1 from public.caleris_race_results r
  where r.round_id = l.id and r.published_at is not null
);

create or replace view public.caleris_public_race_participants with (security_barrier = true) as
select m.id, m.character_name, m.team_id
from public.members m
where m.id in (
  select r.winner_member_id from public.caleris_race_results r
  where r.published_at is not null and r.winner_member_id is not null
  union
  select r.pole_member_id from public.caleris_race_results r
  where r.published_at is not null and r.pole_member_id is not null
  union
  select e.member_id
  from public.caleris_race_result_entries e
  join public.caleris_race_results r on r.round_id = e.round_id
  where r.published_at is not null and e.member_id is not null
);

create or replace view public.caleris_public_sponsorship_contracts with (security_barrier = true) as
select c.id, c.target_team_id
from public.caleris_sponsorship_contracts c
where exists (
  select 1 from public.caleris_sponsorship_story_events e
  where e.contract_id = c.id and e.visibility = 'public'
);

create or replace view public.caleris_public_team_profiles with (security_barrier = true) as
select team_id, logo_url, history, founded_year
from public.caleris_team_profiles;

create or replace view public.caleris_public_tax_rules with (security_barrier = true) as
select id, tax_scope, label, minimum_base, rate_percent, is_active, sort_order, tax_type
from public.caleris_tax_rules
where is_active is true and tax_type = 'wealth';

create or replace view public.caleris_public_prizepool_rules with (security_barrier = true) as
select division_key, recipient_type, final_position, prize_amount, is_active
from public.caleris_prizepool_rules where is_active is true;

create or replace view public.caleris_public_season_divisions with (security_barrier = true) as
select division_key, division_name, created_at, status
from public.license_season_divisions
where status is not null and status <> 'draft';

create or replace view public.caleris_public_member_directory with (security_barrier = true) as
select m.id, p.public_member_id
from public.members m
join public.profiles p on p.member_id = m.id
where p.public_member_id is not null
  and (
    exists (
      select 1 from public.license_final_standings s
      where s.member_id = m.id and s.final_position = 1
    )
    or exists (
      select 1
      from public.caleris_race_result_entries e
      join public.caleris_race_results r on r.round_id = e.round_id
      where e.member_id = m.id and r.published_at is not null
    )
  );

grant select on public.caleris_public_announcements to anon, authenticated;
grant select on public.caleris_public_sponsorship_stories to anon, authenticated;
grant select on public.caleris_public_race_results to anon, authenticated;
grant select on public.caleris_public_race_result_entries to anon, authenticated;
grant select on public.caleris_public_achievements to anon, authenticated;
grant select on public.caleris_public_final_standings to anon, authenticated;
grant select on public.caleris_public_team_final_standings to anon, authenticated;
grant select on public.caleris_public_license_rounds to anon, authenticated;
grant select on public.caleris_public_race_participants to anon, authenticated;
grant select on public.caleris_public_sponsorship_contracts to anon, authenticated;
grant select on public.caleris_public_team_profiles to anon, authenticated;
grant select on public.caleris_public_tax_rules to anon, authenticated;
grant select on public.caleris_public_prizepool_rules to anon, authenticated;
grant select on public.caleris_public_season_divisions to anon, authenticated;
grant select on public.caleris_public_member_directory to anon, authenticated;
