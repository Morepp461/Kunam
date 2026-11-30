-- Extend official race result entries with per-driver pit-stop and penalty data.
-- Applied first to caleris-masters-testing. Production database is intentionally untouched.

alter table public.caleris_race_result_entries
  add column if not exists pit_stops integer not null default 0,
  add column if not exists penalty_ms integer not null default 0;

do $$
begin
  if not exists (select 1 from pg_constraint where conname = 'caleris_race_result_entries_pit_stops_nonnegative') then
    alter table public.caleris_race_result_entries
      add constraint caleris_race_result_entries_pit_stops_nonnegative check (pit_stops >= 0);
  end if;
  if not exists (select 1 from pg_constraint where conname = 'caleris_race_result_entries_penalty_ms_nonnegative') then
    alter table public.caleris_race_result_entries
      add constraint caleris_race_result_entries_penalty_ms_nonnegative check (penalty_ms >= 0);
  end if;
end $$;

create or replace function public.fia_submit_race_classification_v2(
  p_round_id uuid,
  p_entries jsonb,
  p_driver_of_day_member_id uuid,
  p_pole_time_ms integer,
  p_circuit_name text,
  p_circuit_country_code text
)
returns jsonb
language plpgsql
security definer
set search_path to ''
as $function$
declare
  v_round public.license_rounds%rowtype;
  v_result jsonb;
  v_entry_count integer;
  v_number_count integer;
begin
  if (select auth.uid()) is null or not public.is_caleris_fia_or_admin() then
    raise exception 'Hanya FIA atau Admin yang dapat mengesahkan hasil race.';
  end if;
  if p_round_id is null then raise exception 'Round wajib dipilih.'; end if;
  if p_pole_time_ms is null or p_pole_time_ms <= 0 then raise exception 'Pole lap time wajib diisi.'; end if;
  if nullif(trim(p_circuit_name),'') is null or p_circuit_country_code !~ '^[A-Z]{2}$' then
    raise exception 'Circuit dan negara circuit wajib dipilih.';
  end if;
  if jsonb_typeof(p_entries) is distinct from 'array' or jsonb_array_length(p_entries)=0 then
    raise exception 'Data klasifikasi race wajib berupa daftar Driver.';
  end if;
  select * into v_round from public.license_rounds where id=p_round_id for update;
  if not found or v_round.status='closed' then raise exception 'Round tidak tersedia atau sudah ditutup.'; end if;
  if not exists (
    select 1 from public.caleris_circuits c
    where lower(trim(c.name))=lower(trim(p_circuit_name)) and c.country_code=p_circuit_country_code
  ) then raise exception 'Circuit tidak ditemukan di Circuit Pool.'; end if;
  if exists (
    select 1
    from jsonb_to_recordset(p_entries) as x(
      member_id uuid,driver_number integer,driver_country text,driver_flag text,
      finish_status text,laps_behind integer,gap_ms integer,pit_stops integer,penalty_ms integer
    )
    where x.member_id is null
      or x.driver_number is null or x.driver_number<=0
      or nullif(trim(x.driver_country),'') is null
      or nullif(trim(x.driver_flag),'') is null
      or (x.finish_status='dnf' and (x.laps_behind is null or x.laps_behind<0))
      or (x.finish_status<>'dnf' and x.laps_behind is not null)
      or (x.gap_ms is not null and x.gap_ms<0)
      or x.pit_stops is null or x.pit_stops<0
      or x.penalty_ms is null or x.penalty_ms<0
  ) then raise exception 'Nomor mobil, negara, bendera, laps behind, gap, pit stop, atau penalti tidak valid.'; end if;
  select count(*),count(distinct x.driver_number) into v_entry_count,v_number_count
  from jsonb_to_recordset(p_entries) as x(driver_number integer);
  if v_entry_count<>v_number_count then raise exception 'Nomor mobil tidak boleh duplikat dalam satu race.'; end if;

  update public.license_rounds
  set circuit_name=trim(p_circuit_name),circuit_country_code=p_circuit_country_code
  where id=p_round_id;

  v_result:=public.fia_submit_race_classification(p_round_id,p_entries,p_driver_of_day_member_id);

  update public.caleris_race_result_entries e
  set driver_number=x.driver_number,
      driver_country=trim(x.driver_country),
      driver_flag=trim(x.driver_flag),
      laps_behind=x.laps_behind,
      gap_ms=x.gap_ms,
      pit_stops=x.pit_stops,
      penalty_ms=x.penalty_ms
  from jsonb_to_recordset(p_entries) as x(
    member_id uuid,driver_number integer,driver_country text,driver_flag text,
    laps_behind integer,gap_ms integer,pit_stops integer,penalty_ms integer
  )
  where e.round_id=p_round_id and e.member_id=x.member_id;

  update public.caleris_race_results set pole_time_ms=p_pole_time_ms where round_id=p_round_id;
  return coalesce(v_result,'{}'::jsonb)||jsonb_build_object(
    'circuit_name',trim(p_circuit_name),
    'circuit_country_code',p_circuit_country_code,
    'pole_time_ms',p_pole_time_ms,
    'metadata_snapshots_saved',true
  );
end;
$function$;

comment on column public.caleris_race_result_entries.pit_stops is
  'Number of pit stops entered by FIA for this driver in the official race classification.';
comment on column public.caleris_race_result_entries.penalty_ms is
  'Total time penalty in milliseconds entered by FIA for this driver in the official race classification.';
