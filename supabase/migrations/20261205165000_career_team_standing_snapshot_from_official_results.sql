-- Preserve official historical Team attribution for Rivalry and standings.
-- Only copy the immutable team_id already stored on the matching official race result entry.
begin;

create or replace function private.snapshot_season_standing_identity()
returns trigger
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_division_id uuid;
  v_season_id uuid;
  v_roster public.license_season_roster_snapshots%rowtype;
  v_result public.caleris_race_result_entries%rowtype;
begin
  if tg_table_name='license_round_standings' then
    select d.id,d.season_id into v_division_id,v_season_id
    from public.license_rounds r
    join public.license_season_divisions d on d.id=r.season_division_id
    where r.id=new.round_id;
  else
    v_division_id:=new.season_division_id;
    select season_id into v_season_id
    from public.license_season_divisions
    where id=v_division_id;
  end if;

  if v_season_id is not null and tg_table_name<>'license_team_final_standings' then
    select * into v_roster
    from public.license_season_roster_snapshots
    where season_id=v_season_id
      and season_division_id=v_division_id
      and member_id=new.member_id;

    if found then
      new.driver_name_snapshot:=coalesce(new.driver_name_snapshot,v_roster.driver_name_snapshot);
      new.team_id_snapshot:=coalesce(new.team_id_snapshot,v_roster.team_id);
      new.team_name_snapshot:=coalesce(new.team_name_snapshot,v_roster.team_name_snapshot);
    elsif tg_table_name='license_round_standings' then
      -- Result-entry identity is frozen by its own BEFORE trigger. Never read
      -- current members.team_id here to reconstruct a past affiliation.
      select * into v_result
      from public.caleris_race_result_entries e
      where e.round_id=new.round_id and e.member_id=new.member_id
      order by e.recorded_at desc,e.id
      limit 1;

      if found then
        new.driver_name_snapshot:=coalesce(new.driver_name_snapshot,v_result.driver_name_snapshot);
        new.team_id_snapshot:=coalesce(new.team_id_snapshot,v_result.team_id);
        new.team_name_snapshot:=coalesce(new.team_name_snapshot,v_result.team_name_snapshot);
      end if;
    end if;
  elsif v_season_id is not null then
    select team_name_snapshot into new.team_name_snapshot
    from public.license_season_team_snapshots
    where season_id=v_season_id
      and season_division_id=v_division_id
      and team_id=new.team_id;
  end if;
  return new;
end;
$function$;

-- Backfill only from the matching official result entry's already-frozen team_id.
-- Rows without an official team_id remain NULL; no current roster data is consulted.
update public.license_round_standings rs
set team_id_snapshot=e.team_id
from public.caleris_race_result_entries e
where e.round_id=rs.round_id
  and e.member_id=rs.member_id
  and e.team_id is not null
  and rs.team_id_snapshot is null;

commit;
