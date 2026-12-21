-- Make global circuit checks transaction-deferred so all divisions can be
-- rescheduled atomically without observing temporary cross-division date skew.
drop trigger if exists zz_license_rounds_global_circuit_usage_guard on public.license_rounds;
create constraint trigger zz_license_rounds_global_circuit_usage_guard
after insert or update on public.license_rounds
deferrable initially deferred
for each row execute function private.guard_global_season_circuit_usage();

-- Rescheduling the first official draft moves all mapped round windows with the
-- periods, preserving each round's local start/check-in times and duration.
create or replace function public.fia_reschedule_season_calendar(
  p_season_id uuid,
  p_start_date date
)
returns jsonb
language plpgsql
security definer
set search_path=''
as $$
declare
  v_season public.license_seasons%rowtype;
  v_period public.season_calendar_periods%rowtype;
  v_days integer;
  v_cursor date:=p_start_date;
  v_end date;
  v_count integer:=0;
  v_previous_off_end date;
  v_min_rounds integer;
  v_max_rounds integer;
  v_division_round_count integer;
  v_today date:=(now() at time zone 'Asia/Jakarta')::date;
begin
  if not public.is_caleris_fia_or_admin() then
    raise exception 'Hanya FIA atau Admin yang dapat reschedule kalender.';
  end if;
  if p_start_date is null or p_start_date<v_today then
    raise exception 'Tanggal mulai wajib valid dan tidak boleh sebelum tanggal Jakarta hari ini.';
  end if;
  select * into v_season from public.license_seasons where id=p_season_id for update;
  if not found or v_season.status<>'draft' then
    raise exception 'Reschedule hanya tersedia untuk season berstatus draft.';
  end if;
  if (select count(*) from public.season_calendar_periods where season_id=p_season_id)<>12 then
    raise exception 'Kalender belum lengkap 12 periode.';
  end if;

  if exists(
    select 1 from public.license_seasons previous
    where previous.season_key like 'caleris-masters-season-%'
      and previous.starts_on<v_season.starts_on
  ) then
    select off_period.ends_on into v_previous_off_end
    from public.license_seasons previous
    join public.season_calendar_periods off_period
      on off_period.season_id=previous.id and off_period.period_type='off_season'
    where previous.season_key like 'caleris-masters-season-%'
      and previous.starts_on<v_season.starts_on
    order by previous.starts_on desc limit 1;
    if v_previous_off_end is null or p_start_date<>v_previous_off_end+1 then
      raise exception 'Tanggal season ini dikunci otomatis berdasarkan Off Season sebelumnya: %.',v_previous_off_end+1;
    end if;
  end if;

  for v_period in
    select * from public.season_calendar_periods
    where season_id=p_season_id
    order by sort_order
    for update
  loop
    if v_period.period_type='pre_season' then
      v_days:=7;
    elsif v_period.period_type='race_break' then
      v_days:=2;
    elsif v_period.period_type='end_season' then
      v_days:=5;
    elsif v_period.period_type='off_season' then
      v_days:=7;
    elsif v_period.period_type='race_period' then
      select min(cnt),max(cnt),count(*)::integer
        into v_min_rounds,v_max_rounds,v_division_round_count
      from (
        select count(*)::integer cnt
        from public.season_period_rounds
        where period_id=v_period.id
        group by season_division_id
      ) x;
      if v_min_rounds<>5 or v_max_rounds<>5
        or v_division_round_count<>(select count(*) from public.license_season_divisions where season_id=p_season_id) then
        raise exception 'Race Period % harus memiliki tepat lima round untuk setiap divisi.',v_period.period_number;
      end if;
      v_days:=5;
    else
      raise exception 'Jenis periode tidak valid pada kalender.';
    end if;

    v_end:=v_cursor+v_days-1;
    update public.season_calendar_periods
    set starts_on=v_cursor,ends_on=v_end,updated_by=(select auth.uid())
    where id=v_period.id;

    if v_period.period_type='race_period' then
      update public.license_rounds r
      set checkin_opens_at=(
            ((v_cursor+(r.round_number-((v_period.period_number-1)*5)-1))::timestamp
              +((r.checkin_opens_at at time zone 'Asia/Jakarta')::time))
            at time zone 'Asia/Jakarta'
          ),
          checkin_closes_at=(
            ((v_cursor+(r.round_number-((v_period.period_number-1)*5)-1))::timestamp
              +((r.checkin_closes_at at time zone 'Asia/Jakarta')::time))
            at time zone 'Asia/Jakarta'
          ),
          race_starts_at=case when r.race_starts_at is null then null else
            (((v_cursor+(r.round_number-((v_period.period_number-1)*5)-1))::timestamp
              +((r.race_starts_at at time zone 'Asia/Jakarta')::time))
            at time zone 'Asia/Jakarta') end
      from public.season_period_rounds m
      where m.period_id=v_period.id and m.round_id=r.id;
    end if;

    v_cursor:=v_end+1;
    v_count:=v_count+1;
  end loop;

  update public.license_seasons
  set starts_on=p_start_date,ends_on=v_cursor-1
  where id=p_season_id;

  return jsonb_build_object(
    'season_id',p_season_id,'periods_updated',v_count,
    'round_dates_updated',(select count(*) from public.season_period_rounds m
      join public.season_calendar_periods p on p.id=m.period_id
      where p.season_id=p_season_id and p.period_type='race_period'),
    'starts_on',p_start_date,'ends_on',v_cursor-1
  );
end;
$$;
