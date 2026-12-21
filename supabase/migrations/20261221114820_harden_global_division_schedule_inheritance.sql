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
  v_source_division_id uuid;
  v_source_count integer;
  v_source_mapping_count integer;
  v_target_count integer;
  v_target_mapping_count integer;
  v_round record;
  v_new_round_id uuid;
begin
  select s.status into v_season_status
  from public.license_seasons s where s.id=new.season_id;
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
