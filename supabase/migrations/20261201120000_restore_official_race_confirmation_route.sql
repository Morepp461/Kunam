begin;

update public.caleris_race_points_rules
set pole_bonus = 0
where lower(session_type) = 'sprint'
  and pole_bonus <> 0;

do $$
begin
  if exists (
    select 1 from public.caleris_race_points_rules
    where lower(session_type) = 'sprint' and pole_bonus <> 0
  ) then
    raise exception 'Sprint pole bonus must be zero.';
  end if;

  if not exists (
    select 1 from public.caleris_race_points_rules
    where lower(session_type) = 'race' and position = 1 and pole_bonus = 2
  ) then
    raise exception 'Race P1 pole bonus must remain 2.';
  end if;
end $$;

commit;
