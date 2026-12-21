create or replace function public.fia_recommend_caleris_schedule(
  p_start_date date,
  p_change_count integer default 2
)
returns jsonb
language plpgsql
security definer
set search_path=''
as $$
declare
  v_today date:=(now() at time zone 'Asia/Jakarta')::date;
  v_start_date date;
  v_previous_season_id uuid;
  v_previous_title text;
  v_previous_status text;
  v_previous_off_end date;
  v_previous_circuits uuid[];
  v_candidate_circuits uuid[];
  v_schedule uuid[];
  v_changes jsonb:='[]'::jsonb;
  v_schedule_json jsonb:='[]'::jsonb;
  v_change_count integer:=0;
  v_position integer;
  v_period_number integer;
  v_day_number integer;
  v_round_number integer;
  v_old record;
  v_new record;
  v_division_count integer;
begin
  if (select auth.uid()) is null or not public.is_caleris_fia_or_admin() then
    raise exception 'FIA AI Assistant hanya dapat digunakan oleh FIA atau Admin.';
  end if;
  if exists(
    select 1 from public.license_seasons s
    where s.status='draft' and s.season_key not like 'ARCHIVED_QA_%'
  ) then
    raise exception 'FIA AI Assistant menunggu season draft diselesaikan atau diarsipkan secara resmi.';
  end if;

  select s.id,s.title,s.status,off_period.ends_on
    into v_previous_season_id,v_previous_title,v_previous_status,v_previous_off_end
  from public.license_seasons s
  left join lateral (
    select p.ends_on from public.season_calendar_periods p
    where p.season_id=s.id and p.period_type='off_season'
    order by p.sort_order desc limit 1
  ) off_period on true
  where s.season_key like 'caleris-masters-season-%'
  order by s.starts_on desc,s.created_at desc
  limit 1;

  if exists(
    select 1 from public.license_seasons s
    where s.status='active'
      and s.season_key not like 'ARCHIVED_QA_%'
      and s.id is distinct from v_previous_season_id
  ) then
    raise exception 'Masih ada season legacy aktif yang belum menjadi season resmi. Selesaikan atau arsipkan secara resmi sebelum membuat season baru.';
  end if;

  if v_previous_season_id is null then
    if p_start_date is null or p_start_date<v_today then
      raise exception 'Tanggal Pre Season awal wajib valid sebelum AI Assistant menyusun kalender pertama.';
    end if;
    v_start_date:=p_start_date;
    v_change_count:=0;
    select array_agg(c.id order by
      num_nonnulls(c.total_laps,c.avg_track_temp_c,c.drs_zones,c.straights,c.low_speed_corners,c.high_speed_corners,c.grip_level) desc,
      c.total_laps desc nulls last,c.drs_zones desc nulls last,c.name
    ) into v_candidate_circuits
    from public.caleris_circuits c;
    if coalesce(cardinality(v_candidate_circuits),0)<25 then
      raise exception 'Circuit Pool baru memiliki % sirkuit. AI Assistant membutuhkan minimal 25 sirkuit unik untuk menyusun jadwal awal.',coalesce(cardinality(v_candidate_circuits),0);
    end if;
    v_schedule:=v_candidate_circuits[1:25];
  else
    if v_previous_status<>'completed' or v_previous_off_end is null then
      raise exception 'AI Assistant baru dapat menyusun jadwal setelah season sebelumnya selesai dan Off Season tersedia.';
    end if;
    v_start_date:=v_previous_off_end+1;
    if p_start_date is not null and p_start_date<>v_start_date then
      raise exception 'Tanggal Pre Season berikutnya otomatis: %.',v_start_date;
    end if;
    if p_change_count not between 1 and 3 then
      raise exception 'AI Assistant hanya boleh menawarkan perubahan 1 sampai 3 sirkuit per season.';
    end if;

    select count(*) into v_division_count
    from public.license_season_divisions d where d.season_id=v_previous_season_id;
    if v_division_count<1 or exists(
      select d.id
      from public.license_season_divisions d
      left join public.license_rounds r on r.season_division_id=d.id and r.session_type='race'
      where d.season_id=v_previous_season_id
      group by d.id
      having count(r.id)<>25 or count(r.circuit_id)<>25 or count(distinct r.circuit_id)<>25
    ) then
      raise exception 'Season sebelumnya belum memiliki 25 round dan 25 sirkuit valid pada setiap divisi.';
    end if;
    if exists(
      select r.round_number
      from public.license_rounds r
      join public.license_season_divisions d on d.id=r.season_division_id
      where d.season_id=v_previous_season_id and r.session_type='race'
      group by r.round_number
      having count(distinct r.season_division_id)<>v_division_count
        or count(distinct r.circuit_id)<>1
        or count(distinct ((r.checkin_opens_at at time zone 'Asia/Jakarta')::date))<>1
    ) then
      raise exception 'Jadwal sebelumnya belum konsisten secara global untuk seluruh divisi.';
    end if;

    select array_agg(r.circuit_id order by r.round_number)
      into v_previous_circuits
    from public.license_rounds r
    join public.license_season_divisions d on d.id=r.season_division_id
    where d.season_id=v_previous_season_id and d.division_key='premio' and r.session_type='race';
    if coalesce(cardinality(v_previous_circuits),0)<>25 then
      raise exception 'Jadwal sirkuit season sebelumnya tidak lengkap untuk rekomendasi AI.';
    end if;

    select array_agg(c.id order by
      num_nonnulls(c.total_laps,c.avg_track_temp_c,c.drs_zones,c.straights,c.low_speed_corners,c.high_speed_corners,c.grip_level) desc,
      c.total_laps desc nulls last,c.drs_zones desc nulls last,c.name
    ) into v_candidate_circuits
    from public.caleris_circuits c
    where not (c.id=any(v_previous_circuits));
    v_schedule:=v_previous_circuits;
    -- Offer up to the requested number of changes. Preserve the full schedule
    -- when no unused candidate exists, or offer only the available candidates.
    v_change_count:=least(p_change_count,coalesce(cardinality(v_candidate_circuits),0));
    if v_change_count>0 then
    for v_position in 1..v_change_count loop
      v_round_number:=floor((25.0*v_position)/(v_change_count+1))::integer;
      v_schedule[v_round_number]:=v_candidate_circuits[v_position];
      select r.circuit_id,c.name,c.country_code
        into v_old
      from public.license_rounds r
      join public.license_season_divisions d on d.id=r.season_division_id
      join public.caleris_circuits c on c.id=r.circuit_id
      where d.season_id=v_previous_season_id and d.division_key='premio'
        and r.round_number=v_round_number;
      select c.id,c.name,c.country_code into v_new
      from public.caleris_circuits c where c.id=v_candidate_circuits[v_position];
      v_period_number:=((v_round_number-1)/5)+1;
      v_day_number:=((v_round_number-1)%5)+1;
      v_changes:=v_changes||jsonb_build_array(jsonb_build_object(
        'round_number',v_round_number,'period_number',v_period_number,'day_number',v_day_number,
        'race_date',v_start_date+7+((v_period_number-1)*7)+(v_day_number-1),
        'previous_circuit_id',v_old.circuit_id,'previous_circuit',v_old.name,
        'recommended_circuit_id',v_new.id,'recommended_circuit',v_new.name,
        'country_code',v_new.country_code
      ));
    end loop;
    end if;
  end if;

  for v_period_number in 1..5 loop
    v_schedule_json:=v_schedule_json||jsonb_build_array(jsonb_build_object(
      'period_number',v_period_number,
      'circuits',to_jsonb(v_schedule[((v_period_number-1)*5+1):(v_period_number*5)])
    ));
  end loop;

  return jsonb_build_object(
    'assistant','FIA AI Schedule Assistant',
    'source_season_id',v_previous_season_id,
    'source_season_title',v_previous_title,
    'target_start_date',v_start_date,
    'is_initial_schedule',v_previous_season_id is null,
    'changed_circuits',v_change_count,
    'preserved_circuits',25-v_change_count,
    'schedule',v_schedule_json,
    'changes',v_changes,
    'recommendation_basis','Circuit Pool technical completeness, track characteristics, global uniqueness, and previous-season continuity.'
  );
end;
$$;

revoke all on function public.fia_recommend_caleris_schedule(date,integer) from public,anon;
grant execute on function public.fia_recommend_caleris_schedule(date,integer) to authenticated;

-- Race Periods are always five days and every division has exactly five mapped rounds.


