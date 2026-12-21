create or replace function public.fia_create_caleris_season(
  p_start_date date,
  p_schedule jsonb
)
returns jsonb
language plpgsql
security definer
set search_path=''
as $$
declare
  v_start_date date;
  v_today date:=(now() at time zone 'Asia/Jakarta')::date;
  v_previous_season_id uuid;
  v_previous_status text;
  v_previous_off_end date;
  v_previous_circuits uuid[];
  v_circuits uuid[];
  v_season_id uuid;
  v_season_number integer;
  v_season_key text;
  v_title text;
  v_premio_id uuid;
  v_zwei_id uuid;
  v_periods jsonb:='[]'::jsonb;
  v_period jsonb;
  v_circuit record;
  v_period_number integer;
  v_day_number integer;
  v_round_number integer;
  v_period_start date;
  v_period_end date;
  v_day_offset integer:=7;
  v_premio_rounds uuid[];
  v_zwei_rounds uuid[];
  v_round_id uuid;
  v_period_ids uuid[];
  v_change_count integer:=0;
  v_division_count integer;
  v_calendar jsonb;
begin
  if (select auth.uid()) is null or not public.is_caleris_fia_or_admin() then
    raise exception 'Hanya Admin atau FIA yang dapat membuat season CALERIS MASTERS.';
  end if;
  if jsonb_typeof(p_schedule) is distinct from 'array' or jsonb_array_length(p_schedule)<>5 then
    raise exception 'Jadwal wajib berisi tepat lima Race Period.';
  end if;
  if exists(
    select 1 from public.license_seasons
    where status='draft' and season_key not like 'ARCHIVED_QA_%'
  ) then
    raise exception 'Masih ada season berstatus draft (termasuk legacy/testing). Selesaikan atau arsipkan melalui workflow resmi sebelum membuat season baru.';
  end if;

  -- Season 1 uses the single manually selected Pre Season date.
  -- Every later season derives its date from the previous official Off Season.
  select s.id,s.status,off_period.ends_on
    into v_previous_season_id,v_previous_status,v_previous_off_end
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
      raise exception 'Tanggal mulai Pre Season Season 1 wajib diisi dan tidak boleh sebelum tanggal Jakarta hari ini.';
    end if;
    v_start_date:=p_start_date;
  else
    if v_previous_status<>'completed' or v_previous_off_end is null then
      raise exception 'Season sebelumnya harus selesai dan memiliki kalender Off Season lengkap sebelum jadwal season berikutnya dibuat.';
    end if;
    v_start_date:=v_previous_off_end+1;
    if p_start_date is not null and p_start_date<>v_start_date then
      raise exception 'Tanggal Pre Season season berikutnya dihitung otomatis dari akhir Off Season sebelumnya: %.',v_start_date;
    end if;

    select count(*) into v_division_count
    from public.license_season_divisions d
    where d.season_id=v_previous_season_id;
    if v_division_count<1 or exists(
      select d.id
      from public.license_season_divisions d
      left join public.license_rounds r on r.season_division_id=d.id and r.session_type='race'
      where d.season_id=v_previous_season_id
      group by d.id
      having count(r.id)<>25 or count(r.circuit_id)<>25 or count(distinct r.circuit_id)<>25
    ) then
      raise exception 'Jadwal season sebelumnya belum memiliki tepat 25 sirkuit unik dan 25 round valid pada setiap divisi.';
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
      raise exception 'Jadwal season sebelumnya tidak konsisten secara global antar-divisi.';
    end if;
    select array_agg(r.circuit_id order by r.round_number)
      into v_previous_circuits
    from public.license_rounds r
    join public.license_season_divisions d on d.id=r.season_division_id
    where d.season_id=v_previous_season_id and d.division_key='premio' and r.session_type='race';
    if coalesce(cardinality(v_previous_circuits),0)<>25 then
      raise exception 'Jadwal global season sebelumnya tidak dapat dijadikan dasar kesinambungan.';
    end if;
  end if;

  -- Validate five periods, five days per period, and 25 globally unique Circuit Pool IDs.
  for v_period in select value from jsonb_array_elements(p_schedule) loop
    v_period_number:=coalesce((v_period->>'period_number')::integer,0);
    if v_period_number<1 or v_period_number>5
      or jsonb_typeof(v_period->'circuits') is distinct from 'array'
      or jsonb_array_length(v_period->'circuits')<>5 then
      raise exception 'Setiap Race Period wajib memiliki tepat lima hari dan lima sirkuit.';
    end if;
    if exists(
      select 1 from jsonb_array_elements_text(v_period->'circuits') x
      where not exists(select 1 from public.caleris_circuits c where c.id=x.value::uuid)
    ) then
      raise exception 'Semua sirkuit wajib berasal dari Circuit Pool.';
    end if;
  end loop;
  if (select count(distinct (x->>'period_number')::integer) from jsonb_array_elements(p_schedule) x)<>5 then
    raise exception 'Race Period 1 sampai 5 wajib diisi tepat satu kali.';
  end if;
  select array_agg(x.value::uuid order by (p.value->>'period_number')::integer,x.ordinality)
    into v_circuits
  from jsonb_array_elements(p_schedule) p(value)
  cross join lateral jsonb_array_elements_text(p.value->'circuits') with ordinality x(value,ordinality);
  if coalesce(cardinality(v_circuits),0)<>25
    or (select count(distinct x) from unnest(v_circuits) x)<>25 then
    raise exception 'Satu season wajib menggunakan tepat 25 sirkuit unik secara global. Sirkuit tidak boleh digunakan ulang lintas Race Period maupun divisi.';
  end if;

  -- Preserve at least 22 of the previous 25 circuits. Manual edits are subject to the same 1–3 change cap.
  if v_previous_season_id is not null then
    select count(*) into v_change_count
    from generate_subscripts(v_circuits,1) i
    where v_circuits[i] is distinct from v_previous_circuits[i];
    if v_change_count>3 then
      raise exception 'Jadwal season baru hanya boleh mengganti maksimal 1–3 sirkuit dari season sebelumnya; perubahan saat ini: %.',v_change_count;
    end if;
  end if;

  select count(*)+1 into v_season_number
  from public.license_seasons
  where season_key like 'caleris-masters-season-%';
  v_season_key:='caleris-masters-season-'||v_season_number;
  while exists(select 1 from public.license_seasons where season_key=v_season_key) loop
    v_season_number:=v_season_number+1;
    v_season_key:='caleris-masters-season-'||v_season_number;
  end loop;
  v_title:='Caleris Masters Season '||v_season_number;

  insert into public.license_seasons(season_key,title,starts_on,ends_on,status,created_by)
  values(v_season_key,v_title,v_start_date,v_start_date+51,'draft',(select auth.uid()))
  returning id into v_season_id;

  insert into public.license_season_divisions(season_id,division_key,division_name,status)
  values(v_season_id,'premio','Caleris Premio','draft') returning id into v_premio_id;
  insert into public.license_season_divisions(season_id,division_key,division_name,status)
  values(v_season_id,'zwei','Caleris Zwei','draft') returning id into v_zwei_id;

  v_periods:=v_periods||jsonb_build_array(jsonb_build_object(
    'period_type','pre_season','title','Pre Season',
    'starts_on',v_start_date,'ends_on',v_start_date+6
  ));

  for v_period_number in 1..5 loop
    v_period_start:=v_start_date+v_day_offset;
    v_period_end:=v_period_start+4;
    v_premio_rounds:=array[]::uuid[];
    v_zwei_rounds:=array[]::uuid[];

    for v_day_number in 1..5 loop
      v_round_number:=(v_period_number-1)*5+v_day_number;
      select c.id,c.name,c.country_code into v_circuit
      from public.caleris_circuits c
      where c.id=v_circuits[v_round_number];

      insert into public.license_rounds(
        season_division_id,round_number,title,checkin_opens_at,checkin_closes_at,
        status,session_type,circuit_id,circuit_name,circuit_country_code
      ) values(
        v_premio_id,v_round_number,'Round '||lpad(v_round_number::text,2,'0'),
        ((v_period_start+v_day_number-1)::timestamp) at time zone 'Asia/Jakarta',
        ((v_period_start+v_day_number-1)::timestamp+time '23:59:59') at time zone 'Asia/Jakarta',
        'scheduled','race',v_circuit.id,v_circuit.name,v_circuit.country_code
      ) returning id into v_round_id;
      v_premio_rounds:=array_append(v_premio_rounds,v_round_id);

      insert into public.license_rounds(
        season_division_id,round_number,title,checkin_opens_at,checkin_closes_at,
        status,session_type,circuit_id,circuit_name,circuit_country_code
      ) values(
        v_zwei_id,v_round_number,'Round '||lpad(v_round_number::text,2,'0'),
        ((v_period_start+v_day_number-1)::timestamp) at time zone 'Asia/Jakarta',
        ((v_period_start+v_day_number-1)::timestamp+time '23:59:59') at time zone 'Asia/Jakarta',
        'scheduled','race',v_circuit.id,v_circuit.name,v_circuit.country_code
      ) returning id into v_round_id;
      v_zwei_rounds:=array_append(v_zwei_rounds,v_round_id);
    end loop;

    v_periods:=v_periods||jsonb_build_array(jsonb_build_object(
      'period_type','race_period','title','Race Period '||v_period_number,
      'starts_on',v_period_start,'ends_on',v_period_end,
      'assignments',jsonb_build_array(
        jsonb_build_object('season_division_id',v_premio_id,'round_ids',to_jsonb(v_premio_rounds)),
        jsonb_build_object('season_division_id',v_zwei_id,'round_ids',to_jsonb(v_zwei_rounds))
      )
    ));
    v_day_offset:=v_day_offset+5;
    if v_period_number<5 then
      v_periods:=v_periods||jsonb_build_array(jsonb_build_object(
        'period_type','race_break','title','Break Balancing '||v_period_number,
        'starts_on',v_start_date+v_day_offset,'ends_on',v_start_date+v_day_offset+1
      ));
      v_day_offset:=v_day_offset+2;
    end if;
  end loop;

  v_periods:=v_periods||jsonb_build_array(
    jsonb_build_object('period_type','end_season','title','End Season',
      'starts_on',v_start_date+v_day_offset,'ends_on',v_start_date+v_day_offset+4),
    jsonb_build_object('period_type','off_season','title','Off Season',
      'starts_on',v_start_date+v_day_offset+5,'ends_on',v_start_date+v_day_offset+11)
  );

  v_calendar:=public.fia_create_season_calendar(v_season_id,v_periods);
  return jsonb_build_object(
    'season_id',v_season_id,'season_key',v_season_key,'title',v_title,
    'event_name','Caleris Masters','divisions_created',2,
    'rounds_per_division',25,'global_race_days',25,'circuits_per_season',25,
    'periods_created',12,'starts_on',v_start_date,
    'ends_on',v_start_date+51,'changed_circuits_from_previous',v_change_count,
    'calendar',v_calendar
  );
end;
$$;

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
    if coalesce(cardinality(v_candidate_circuits),0)<p_change_count then
      raise exception 'Circuit Pool hanya memiliki % sirkuit baru yang belum digunakan. AI Assistant membutuhkan % kandidat untuk perubahan yang dipilih.',coalesce(cardinality(v_candidate_circuits),0),p_change_count;
    end if;

    v_schedule:=v_previous_circuits;
    v_change_count:=p_change_count;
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

