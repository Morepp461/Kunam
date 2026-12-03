-- Public SEO pages: expose only explicitly public, read-only data.
-- Sensitive columns remain unavailable to anon through column-level grants.

grant select (id, title, body, category, division_key, published_at, created_at)
  on public.caleris_announcements to anon;
drop policy if exists "Public visitors read published announcements" on public.caleris_announcements;
create policy "Public visitors read published announcements"
  on public.caleris_announcements for select to anon
  using (is_published is true);

grant select (id, contract_id, event_type, headline, body, visibility, created_at)
  on public.caleris_sponsorship_story_events to anon;
drop policy if exists "Public visitors read public sponsorship stories" on public.caleris_sponsorship_story_events;
create policy "Public visitors read public sponsorship stories"
  on public.caleris_sponsorship_story_events for select to anon
  using (visibility = 'public');

grant select (id, round_id, winner_member_id, pole_member_id, published_at)
  on public.caleris_race_results to anon;
drop policy if exists "Public visitors read published race results" on public.caleris_race_results;
create policy "Public visitors read published race results"
  on public.caleris_race_results for select to anon
  using (published_at is not null);

grant select (round_id, member_id, team_id, team_name_snapshot, finishing_position, driver_name_snapshot, fastest_lap_ms)
  on public.caleris_race_result_entries to anon;
drop policy if exists "Public visitors read published race classifications" on public.caleris_race_result_entries;
create policy "Public visitors read published race classifications"
  on public.caleris_race_result_entries for select to anon
  using (round_id in (
    select r.round_id from public.caleris_race_results r where r.published_at is not null
  ));

grant select (id, title, description, awarded_at, target_kind)
  on public.caleris_achievements to anon;
drop policy if exists "Public visitors read awarded achievements" on public.caleris_achievements;
create policy "Public visitors read awarded achievements"
  on public.caleris_achievements for select to anon
  using (awarded_at is not null);

grant select (id, season_division_id, member_id, final_points, final_position, updated_at, driver_name_snapshot, team_id_snapshot, team_name_snapshot)
  on public.license_final_standings to anon;
drop policy if exists "Public visitors read season champions" on public.license_final_standings;
create policy "Public visitors read season champions"
  on public.license_final_standings for select to anon
  using (final_position = 1);

grant select (id, season_division_id, team_id, final_points, final_position, updated_at, team_name_snapshot)
  on public.license_team_final_standings to anon;
drop policy if exists "Public visitors read team champions" on public.license_team_final_standings;
create policy "Public visitors read team champions"
  on public.license_team_final_standings for select to anon
  using (final_position = 1);

grant select (id, title, circuit_name, round_number)
  on public.license_rounds to anon;
drop policy if exists "Public visitors read published race rounds" on public.license_rounds;
create policy "Public visitors read published race rounds"
  on public.license_rounds for select to anon
  using (id in (
    select r.round_id from public.caleris_race_results r where r.published_at is not null
  ));

grant select (id, character_name, team_id)
  on public.members to anon;
drop policy if exists "Public visitors read published race participants" on public.members;
create policy "Public visitors read published race participants"
  on public.members for select to anon
  using (
    id in (
      select r.winner_member_id from public.caleris_race_results r
      where r.published_at is not null and r.winner_member_id is not null
      union
      select r.pole_member_id from public.caleris_race_results r
      where r.published_at is not null and r.pole_member_id is not null
    )
    or id in (
      select e.member_id from public.caleris_race_result_entries e
      where e.member_id is not null
        and e.round_id in (
          select r.round_id from public.caleris_race_results r where r.published_at is not null
        )
    )
  );

grant select (id, target_team_id)
  on public.caleris_sponsorship_contracts to anon;
drop policy if exists "Public visitors read contracts referenced by public stories" on public.caleris_sponsorship_contracts;
create policy "Public visitors read contracts referenced by public stories"
  on public.caleris_sponsorship_contracts for select to anon
  using (id in (
    select e.contract_id from public.caleris_sponsorship_story_events e
    where e.visibility = 'public' and e.contract_id is not null
  ));

grant select (team_id, logo_url, history, founded_year)
  on public.caleris_team_profiles to anon;
drop policy if exists "Public visitors read public team profile fields" on public.caleris_team_profiles;
create policy "Public visitors read public team profile fields"
  on public.caleris_team_profiles for select to anon
  using (true);

grant select (id, tax_scope, label, minimum_base, rate_percent, is_active, sort_order, tax_type)
  on public.caleris_tax_rules to anon;
drop policy if exists "Public visitors read active wealth tax rules" on public.caleris_tax_rules;
create policy "Public visitors read active wealth tax rules"
  on public.caleris_tax_rules for select to anon
  using (is_active is true and tax_type = 'wealth');

grant select (division_key, recipient_type, final_position, prize_amount, is_active)
  on public.caleris_prizepool_rules to anon;
drop policy if exists "Public visitors read active prizepool rules" on public.caleris_prizepool_rules;
create policy "Public visitors read active prizepool rules"
  on public.caleris_prizepool_rules for select to anon
  using (is_active is true);

grant select (division_key, division_name, created_at, status)
  on public.license_season_divisions to anon;
drop policy if exists "Public visitors read non-draft season divisions" on public.license_season_divisions;
create policy "Public visitors read non-draft season divisions"
  on public.license_season_divisions for select to anon
  using (status is not null and status <> 'draft');

-- A deliberately narrow public identity view; never expose the full profiles or member directory views.
create or replace view public.caleris_public_member_directory
with (security_barrier = true) as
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

grant select (id, public_member_id) on public.caleris_public_member_directory to anon, authenticated;
