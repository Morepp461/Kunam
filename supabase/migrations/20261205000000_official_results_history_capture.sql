create unique index if not exists caleris_career_history_race_result_once_idx
  on public.caleris_career_history_events(member_id,source_id,event_type)
  where source_table='caleris_race_results' and source_id is not null;
create unique index if not exists caleris_team_history_race_result_once_idx
  on public.caleris_team_history_events(team_id,source_id,event_type)
  where source_table='caleris_race_results' and source_id is not null;

create or replace function public.caleris_capture_official_race_history()
returns trigger language plpgsql security definer set search_path='' as $function$
declare
  v_season_id uuid;
  v_round_title text;
  v_round_number integer;
  v_division text;
  v_entry record;
  v_team record;
begin
  if NEW.published_at is null then return NEW; end if;
  if TG_OP='UPDATE' and OLD.published_at is not null then return NEW; end if;

  select sd.season_id,lr.title,lr.round_number,sd.division_name
  into v_season_id,v_round_title,v_round_number,v_division
  from public.license_rounds lr
  join public.license_season_divisions sd on sd.id=lr.season_division_id
  where lr.id=NEW.round_id;

  for v_entry in
    select e.member_id,e.team_id,e.finishing_position,e.finish_status,e.grid_position,e.fastest_lap_ms,
           e.driver_name_snapshot,e.team_name_snapshot
    from public.caleris_race_result_entries e
    where e.round_id=NEW.round_id and e.member_id is not null
  loop
    insert into public.caleris_career_history_events(
      member_id,team_id,season_id,event_type,source_table,source_id,visibility,summary,details,occurred_at
    ) values (
      v_entry.member_id,v_entry.team_id,v_season_id,'race_result_published','caleris_race_results',NEW.id,'public',
      coalesce(v_round_title,'Round '||coalesce(v_round_number::text,''))||' · Official result published',
      jsonb_build_object('round_id',NEW.round_id,'round_number',v_round_number,'division',v_division,
        'finishing_position',v_entry.finishing_position,'finish_status',v_entry.finish_status,
        'grid_position',v_entry.grid_position,'fastest_lap_ms',v_entry.fastest_lap_ms,
        'driver_name_snapshot',v_entry.driver_name_snapshot,'team_name_snapshot',v_entry.team_name_snapshot),
      NEW.published_at
    ) on conflict do nothing;
  end loop;

  for v_team in
    select e.team_id,max(e.team_name_snapshot) team_name,count(*) driver_entries,
           jsonb_agg(jsonb_build_object('member_id',e.member_id,'driver',e.driver_name_snapshot,'position',e.finishing_position,'status',e.finish_status)
             order by e.finishing_position nulls last) entries
    from public.caleris_race_result_entries e
    where e.round_id=NEW.round_id and e.team_id is not null
    group by e.team_id
  loop
    insert into public.caleris_team_history_events(
      team_id,season_id,event_type,source_table,source_id,visibility,summary,details,occurred_at
    ) values (
      v_team.team_id,v_season_id,'race_result_published','caleris_race_results',NEW.id,'public',
      coalesce(v_round_title,'Round '||coalesce(v_round_number::text,''))||' · Official team result published',
      jsonb_build_object('round_id',NEW.round_id,'round_number',v_round_number,'division',v_division,
        'team_name_snapshot',v_team.team_name,'driver_entries',v_team.driver_entries,'entries',v_team.entries),
      NEW.published_at
    ) on conflict do nothing;
  end loop;
  return NEW;
end; $function$;

revoke all on function public.caleris_capture_official_race_history() from public,anon,authenticated;
drop trigger if exists caleris_official_race_history_capture on public.caleris_race_results;
create trigger caleris_official_race_history_capture
after insert or update of published_at on public.caleris_race_results
for each row execute function public.caleris_capture_official_race_history();
