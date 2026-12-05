-- Rebuild season-scoped Rivalry candidates after official result-entry Team snapshots are restored.
-- The refresh is idempotent and uses only completed official rounds.
begin;

do $refresh$
declare
  v_season record;
begin
  for v_season in
    select distinct s.id
    from public.license_seasons s
    join public.license_season_divisions d on d.season_id=s.id
    join public.license_rounds r on r.season_division_id=d.id
    where r.race_lifecycle_status='completed'
      and s.status in ('active','completed')
    order by s.id
  loop
    perform private.refresh_caleris_rivalries_for_season(v_season.id);
  end loop;
end;
$refresh$;

commit;
