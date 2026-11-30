begin;

-- Sprint scoring has no Pole Position bonus. Keep Race's configured bonus unchanged.
update public.caleris_race_points_rules
set pole_bonus=0, updated_at=now()
where session_type='sprint' and pole_bonus<>0;

do $$
begin
  if exists (
    select 1 from public.caleris_race_points_rules
    where session_type='sprint' and pole_bonus<>0
  ) then
    raise exception 'Sprint pole bonus must remain zero.';
  end if;
  if not exists (
    select 1 from public.caleris_race_points_rules
    where session_type='race' and finishing_position=1 and pole_bonus=2 and is_active
  ) then
    raise exception 'Race P1 pole bonus must remain configured at 2 points.';
  end if;
end;
$$;

commit;
