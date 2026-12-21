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

create or replace function private.assert_caleris_global_period_integrity(p_period_id uuid)
returns void
language plpgsql
security definer
set search_path=''
as $$
declare
  v_period public.season_calendar_periods%rowtype;
  v_division_count integer;
  v_season_key text;
begin
  select * into v_period from public.season_calendar_periods where id=p_period_id;
  if not found then return; end if;
  select s.season_key into v_season_key from public.license_seasons s where s.id=v_period.season_id;
  if v_season_key not like 'caleris-masters-season-%' or v_period.period_type<>'race_period' then return; end if;
  if v_period.ends_on-v_period.starts_on<>4 then
    raise exception 'Setiap Race Period wajib berlangsung tepat lima hari.';
  end if;

  select count(*) into v_division_count
  from public.license_season_divisions d where d.season_id=v_period.season_id;
  if v_division_count<1 then
    raise exception 'Race Period harus terhubung dengan minimal satu divisi.';
  end if;

  if exists(
    select d.id
    from public.license_season_divisions d
    left join public.season_period_rounds m on m.season_division_id=d.id and m.period_id=v_period.id
    where d.season_id=v_period.season_id
    group by d.id
    having count(m.round_id)<>5
  ) then
    raise exception 'Setiap divisi wajib memiliki tepat lima round pada setiap Race Period.';
  end if;

  if exists(
    select r.round_number
    from public.season_period_rounds m
    join public.license_rounds r on r.id=m.round_id
    join public.license_season_divisions d on d.id=m.season_division_id
    where m.period_id=v_period.id
    group by r.round_number
    having count(distinct r.season_division_id)<>v_division_count
      or count(distinct r.circuit_id)<>1
      or count(distinct ((r.checkin_opens_at at time zone 'Asia/Jakarta')::date))<>1
  ) then
    raise exception 'Setiap hari balapan wajib menggunakan satu sirkuit dan tanggal global yang sama di seluruh divisi.';
  end if;

  if exists(
    select 1
    from public.season_period_rounds m
    join public.license_rounds r on r.id=m.round_id
    where m.period_id=v_period.id
      and (
        r.circuit_id is null
        or r.round_number not between ((v_period.period_number-1)*5+1) and (v_period.period_number*5)
        or (r.checkin_opens_at at time zone 'Asia/Jakarta')::date
          <> v_period.starts_on+(r.round_number-((v_period.period_number-1)*5)-1)
      )
  ) then
    raise exception 'Pemetaan round, sirkuit, atau tanggal tidak sesuai dengan urutan lima hari Race Period.';
  end if;
end;
$$;


create or replace function private.guard_global_season_circuit_usage()
returns trigger
language plpgsql
security definer
set search_path=''
as $$
declare
  v_season_id uuid;
  v_season_key text;
  v_race_date date;
begin
  if new.circuit_id is null or new.session_type<>'race' then return new; end if;
  select d.season_id,s.season_key into v_season_id,v_season_key
  from public.license_season_divisions d join public.license_seasons s on s.id=d.season_id
  where d.id=new.season_division_id;
  if v_season_id is null or v_season_key not like 'caleris-masters-season-%' then return new; end if;
  v_race_date:=(coalesce(new.race_starts_at,new.checkin_opens_at) at time zone 'Asia/Jakarta')::date;

  if exists(
    select 1
    from public.license_rounds other_round
    join public.license_season_divisions other_division on other_division.id=other_round.season_division_id
    where other_division.season_id=v_season_id
      and other_round.id<>new.id
      and other_round.session_type='race'
      and other_round.circuit_id=new.circuit_id
      and (
        (coalesce(other_round.race_starts_at,other_round.checkin_opens_at) at time zone 'Asia/Jakarta')::date<>v_race_date
        or other_round.round_number<>new.round_number
        or other_round.season_division_id=new.season_division_id
      )
  ) then
    raise exception 'Sirkuit hanya boleh digunakan sekali per season. Penggunaan lintas divisi hanya diizinkan pada round dan tanggal global yang sama.';
  end if;
  return new;
end;
$$;


-- Harden automatic schedule inheritance for new divisions.
-- A division may only be added to a draft season with a complete source schedule.
create or replace function private.clone_global_rounds_for_new_division()
returns trigger
language plpgsql
security definer
set search_path=''
as $$
declare
  v_season_status text;
  v_season_key text;
  v_source_division_id uuid;
  v_source_count integer;
  v_source_mapping_count integer;
  v_target_count integer;
  v_target_mapping_count integer;
  v_round record;
  v_new_round_id uuid;
begin
  select s.status,s.season_key into v_season_status,v_season_key
  from public.license_seasons s where s.id=new.season_id;
  if v_season_key not like 'caleris-masters-season-%' then return new; end if;
  if v_season_status is distinct from 'draft' then
    if exists(select 1 from public.season_calendar_periods p where p.season_id=new.season_id) then
      raise exception 'Divisi baru hanya dapat menerima jadwal global pada season berstatus draft.';
    end if;
    return new;
  end if;

  if not exists(select 1 from public.season_calendar_periods p where p.season_id=new.season_id) then
    return new;
  end if;

  select d.id,count(r.id)::integer into v_source_division_id,v_source_count
  from public.license_season_divisions d
  left join public.license_rounds r on r.season_division_id=d.id and r.session_type='race'
  where d.season_id=new.season_id and d.id<>new.id
  group by d.id
  order by case when d.division_key='premio' then 0 else 1 end,d.created_at
  limit 1;

  if v_source_division_id is null or v_source_count<>25 then
    raise exception 'Divisi baru tidak dapat ditambahkan: sumber jadwal global harus memiliki tepat 25 round.';
  end if;

  select count(*) into v_source_mapping_count
  from public.season_period_rounds m
  join public.license_rounds r on r.id=m.round_id
  where r.season_division_id=v_source_division_id;
  if v_source_mapping_count<>25 then
    raise exception 'Divisi baru tidak dapat ditambahkan: pemetaan sumber harus memiliki tepat 25 round kalender.';
  end if;

  select count(*) into v_target_count
  from public.license_rounds r where r.season_division_id=new.id and r.session_type='race';
  select count(*) into v_target_mapping_count
  from public.season_period_rounds m where m.season_division_id=new.id;
  if v_target_count>0 or v_target_mapping_count>0 then
    if v_target_count=25 and v_target_mapping_count=25 then return new; end if;
    raise exception 'Divisi baru sudah memiliki jadwal parsial; diperlukan pemulihan Admin.';
  end if;

  for v_round in
    select r.*,m.period_id
    from public.license_rounds r
    join public.season_period_rounds m on m.round_id=r.id
    where r.season_division_id=v_source_division_id
    order by r.round_number
  loop
    insert into public.license_rounds(
      season_division_id,round_number,title,checkin_opens_at,checkin_closes_at,
      status,session_type,circuit_id,circuit_name,circuit_country_code,
      race_starts_at,race_duration_minutes
    ) values(
      new.id,v_round.round_number,v_round.title,v_round.checkin_opens_at,v_round.checkin_closes_at,
      'scheduled',v_round.session_type,v_round.circuit_id,v_round.circuit_name,v_round.circuit_country_code,
      v_round.race_starts_at,v_round.race_duration_minutes
    ) returning id into v_new_round_id;
    insert into public.season_period_rounds(period_id,season_division_id,round_id)
    values(v_round.period_id,new.id,v_new_round_id);
  end loop;

  select count(*) into v_target_count
  from public.license_rounds r where r.season_division_id=new.id and r.session_type='race';
  select count(*) into v_target_mapping_count
  from public.season_period_rounds m where m.season_division_id=new.id;
  if v_target_count<>25 or v_target_mapping_count<>25 then
    raise exception 'Divisi baru gagal menerima tepat 25 round dan 25 pemetaan kalender global.';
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
  v_season_key text;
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
  select s.season_key,s.starts_on,s.ends_on into v_season_key,v_season_start,v_season_end
  from public.license_seasons s where s.id=p_season_id;
  if not found or v_season_key not like 'caleris-masters-season-%' then return; end if;
  if v_season_start is distinct from v_first_start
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
