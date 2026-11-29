-- Enable Postgres Changes for the read-only standings progression charts.
-- The chart refreshes its authoritative data after result/points/roster or team identity changes.
do $migration$
declare
  v_table text;
begin
  if not exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    raise exception 'supabase_realtime publication is not available on this project.';
  end if;

  foreach v_table in array array[
    'license_round_standings',
    'caleris_race_result_entries',
    'caleris_race_results',
    'license_rounds',
    'license_season_members',
    'teams',
    'caleris_team_profiles'
  ] loop
    if to_regclass('public.' || v_table) is not null
      and not exists (
        select 1
        from pg_publication_tables
        where pubname = 'supabase_realtime'
          and schemaname = 'public'
          and tablename = v_table
      ) then
      execute format('alter publication supabase_realtime add table public.%I', v_table);
    end if;
  end loop;
end
$migration$;
