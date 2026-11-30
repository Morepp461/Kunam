create or replace function public.fia_confirm_qualification_input(
  p_division_id uuid,
  p_season_id uuid,
  p_round_number integer,
  p_entries jsonb,
  p_metadata jsonb default '{}'::jsonb
) returns jsonb
language plpgsql
security definer
set search_path=''
as $$
declare
  v_user uuid := (select auth.uid());
  v_existing public.caleris_race_input_sessions%rowtype;
  v_registered integer;
  v_count integer;
begin
  if v_user is null or not public.is_caleris_fia_or_admin() then
    raise exception 'Hanya FIA atau Admin yang dapat mengesahkan Qualification.';
  end if;
  if p_division_id is null or p_season_id is null or p_round_number < 1
     or jsonb_typeof(p_entries) is distinct from 'array'
     or jsonb_array_length(p_entries)=0 then
    raise exception 'Division, season, round, dan klasifikasi Qualification wajib valid.';
  end if;
  if not exists (
    select 1 from public.license_season_divisions d
    join public.license_seasons s on s.id=d.season_id
    where d.id=p_division_id and d.season_id=p_season_id
  ) then raise exception 'Division tidak terhubung dengan season yang dipilih.'; end if;
  if not exists (
    select 1 from public.license_rounds r
    where r.season_division_id=p_division_id and r.round_number=p_round_number
      and r.session_type='race' and r.status<>'closed'
  ) then raise exception 'Round ini belum memiliki jadwal Race aktif.'; end if;

  select * into v_existing
  from public.caleris_race_input_sessions
  where division_id=p_division_id and season_id=p_season_id
    and round_number=p_round_number and session_type='qualification'
  for update;
  if found and v_existing.status='confirmed' then
    raise exception 'Qualification sudah dikonfirmasi dan dikunci.';
  end if;

  select count(*) into v_registered
  from public.license_season_members sm
  join public.members m on m.id=sm.member_id
  where sm.season_division_id=p_division_id and sm.season_id=p_season_id
    and not sm.is_hiatus and m.role='Driver';
  select count(*) into v_count
  from jsonb_to_recordset(p_entries) as x(member_id uuid,position integer);
  if v_count<>v_registered then
    raise exception 'Qualification harus memuat seluruh Driver aktif yang terdaftar (%).',v_registered;
  end if;
  if exists (
    select 1 from jsonb_to_recordset(p_entries) as x(member_id uuid,position integer)
    left join public.license_season_members sm
      on sm.member_id=x.member_id and sm.season_division_id=p_division_id
      and sm.season_id=p_season_id and not sm.is_hiatus
    left join public.members m on m.id=x.member_id
    where x.member_id is null or x.position is null or x.position<1
      or sm.id is null or m.role is distinct from 'Driver'
  ) then raise exception 'Driver atau posisi Qualification tidak valid.'; end if;
  if (select count(distinct x.member_id) from jsonb_to_recordset(p_entries) as x(member_id uuid))<>v_registered
     or (select count(distinct x.position) from jsonb_to_recordset(p_entries) as x(position integer))<>v_registered
     or (select min(x.position) from jsonb_to_recordset(p_entries) as x(position integer))<>1
     or (select max(x.position) from jsonb_to_recordset(p_entries) as x(position integer))<>v_registered then
    raise exception 'Driver dan posisi Qualification tidak boleh duplikat atau berlubang.';
  end if;

  insert into public.caleris_race_input_sessions(
    division_id,season_id,round_number,session_type,status,entries,metadata,created_by,updated_at
  ) values (
    p_division_id,p_season_id,p_round_number,'qualification','confirmed',
    p_entries,coalesce(p_metadata,'{}'::jsonb)||jsonb_build_object('confirmedAt',now(),'confirmedBy',v_user),
    v_user,now()
  )
  on conflict(division_id,season_id,round_number,session_type)
  do update set status='confirmed',entries=excluded.entries,metadata=excluded.metadata,updated_at=now();

  return jsonb_build_object('status','confirmed','division_id',p_division_id,
    'season_id',p_season_id,'round_number',p_round_number,'drivers',v_registered);
end;
$$;

revoke all on function public.fia_confirm_qualification_input(uuid,uuid,integer,jsonb,jsonb) from public,anon,service_role;
grant execute on function public.fia_confirm_qualification_input(uuid,uuid,integer,jsonb,jsonb) to authenticated;
