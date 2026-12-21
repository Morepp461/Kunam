-- Permit whole-calendar date shifts while still validating the final contiguous
-- 12-period calendar and every global round date at transaction commit.
create or replace function private.guard_season_calendar_period()
returns trigger
language plpgsql
set search_path=''
as $$
begin
  if new.id is distinct from old.id or new.season_id is distinct from old.season_id
    or new.period_type is distinct from old.period_type or new.period_number is distinct from old.period_number
    or new.sort_order is distinct from old.sort_order or new.created_by is distinct from old.created_by
    or new.created_at is distinct from old.created_at then
    raise exception 'Identitas, jenis, dan urutan periode kalender tidak dapat diubah.';
  end if;
  if current_setting('calerismasters.calendar_reschedule',true) is distinct from 'on'
    and exists(select 1 from public.season_calendar_periods other
      where other.season_id=old.season_id and other.id<>old.id
        and daterange(new.starts_on,new.ends_on,'[]') && daterange(other.starts_on,other.ends_on,'[]')) then
    raise exception 'Tanggal reschedule tidak boleh bertabrakan dengan periode lain.';
  end if;
  return new;
end;
$$;

create or replace function private.assert_caleris_season_calendar_integrity(p_season_id uuid)
returns void
language plpgsql
security definer
set search_path=''
as $$
declare
  v_period public.season_calendar_periods%rowtype;
  v_expected_types text[]:=array[
    'pre_season','race_period','race_break','race_period','race_break','race_period',
    'race_break','race_period','race_break','race_period','end_season','off_season'
  ];
  v_expected_days integer[]:=array[7,5,2,5,2,5,2,5,2,5,5,7];
  v_index integer:=0;
  v_previous_end date;
  v_first_start date;
  v_season_start date;
  v_season_end date;
begin
  for v_period in
    select * from public.season_calendar_periods
    where season_id=p_season_id order by sort_order
  loop
    v_index:=v_index+1;
    if v_index>12 or v_period.sort_order<>v_index
      or v_period.period_type is distinct from v_expected_types[v_index] then
      raise exception 'Kalender season wajib mengikuti urutan 12 periode CALERIS yang tetap.';
    end if;
    if v_period.ends_on-v_period.starts_on<>v_expected_days[v_index]-1 then
      raise exception 'Durasi periode % tidak sesuai aturan kalender CALERIS.',v_period.title;
    end if;
    if v_index=1 then
      v_first_start:=v_period.starts_on;
    elsif v_period.starts_on<>v_previous_end+1 then
      raise exception 'Kalender season harus berurutan tanpa overlap atau celah tanggal.';
    end if;
    v_previous_end:=v_period.ends_on;
  end loop;
  if v_index<>12 then
    raise exception 'Kalender season wajib memiliki tepat 12 periode.';
  end if;
  select s.starts_on,s.ends_on into v_season_start,v_season_end
  from public.license_seasons s where s.id=p_season_id;
  if not found or v_season_start is distinct from v_first_start
    or v_season_end is distinct from v_previous_end then
    raise exception 'Tanggal awal/akhir season harus sama dengan batas kalender 12 periode.';
  end if;
end;
$$;

create or replace function private.trigger_assert_caleris_season_calendar_integrity()
returns trigger
language plpgsql
security definer
set search_path=''
as $$
declare
  v_season_id uuid;
begin
  if tg_table_name='license_seasons' then
    if tg_op='DELETE' then v_season_id:=old.id; else v_season_id:=new.id; end if;
  else
    if tg_op='DELETE' then v_season_id:=old.season_id; else v_season_id:=new.season_id; end if;
  end if;
  perform private.assert_caleris_season_calendar_integrity(v_season_id);
  return null;
end;
$$;

drop trigger if exists season_calendar_sequence_integrity on public.season_calendar_periods;
create constraint trigger season_calendar_sequence_integrity
after insert or update or delete on public.season_calendar_periods
deferrable initially deferred
for each row execute function private.trigger_assert_caleris_season_calendar_integrity();

drop trigger if exists license_seasons_calendar_insert_integrity on public.license_seasons;
create constraint trigger license_seasons_calendar_insert_integrity
after insert on public.license_seasons
deferrable initially deferred
for each row execute function private.trigger_assert_caleris_season_calendar_integrity();

drop trigger if exists license_seasons_calendar_dates_integrity on public.license_seasons;
create constraint trigger license_seasons_calendar_dates_integrity
after update of starts_on,ends_on on public.license_seasons
deferrable initially deferred
for each row execute function private.trigger_assert_caleris_season_calendar_integrity();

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

  perform set_config('calerismasters.calendar_reschedule','on',true);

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


revoke all on function private.assert_caleris_season_calendar_integrity(uuid) from public,anon,authenticated,service_role;
revoke all on function private.trigger_assert_caleris_season_calendar_integrity() from public,anon,authenticated,service_role;
