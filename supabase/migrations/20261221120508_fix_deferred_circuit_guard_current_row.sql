-- Deferred constraint triggers must read the final row state, not the stale NEW
-- image captured by an earlier insert/update before an atomic calendar reschedule.
create or replace function private.guard_global_season_circuit_usage()
returns trigger
language plpgsql
security definer
set search_path=''
as $$
declare
  v_current public.license_rounds%rowtype;
  v_season_id uuid;
  v_season_key text;
  v_race_date date;
begin
  if tg_op='DELETE' then return null; end if;
  select * into v_current
  from public.license_rounds r where r.id=new.id;
  if not found or v_current.circuit_id is null or v_current.session_type<>'race' then return null; end if;

  select d.season_id,s.season_key into v_season_id,v_season_key
  from public.license_season_divisions d
  join public.license_seasons s on s.id=d.season_id
  where d.id=v_current.season_division_id;
  if v_season_id is null or v_season_key not like 'caleris-masters-season-%' then return null; end if;

  v_race_date:=(coalesce(v_current.race_starts_at,v_current.checkin_opens_at) at time zone 'Asia/Jakarta')::date;
  if exists(
    select 1
    from public.license_rounds other_round
    join public.license_season_divisions other_division on other_division.id=other_round.season_division_id
    where other_division.season_id=v_season_id
      and other_round.id<>v_current.id
      and other_round.session_type='race'
      and other_round.circuit_id=v_current.circuit_id
      and (
        (coalesce(other_round.race_starts_at,other_round.checkin_opens_at) at time zone 'Asia/Jakarta')::date<>v_race_date
        or other_round.round_number<>v_current.round_number
        or other_round.season_division_id=v_current.season_division_id
      )
  ) then
    raise exception 'Sirkuit hanya boleh digunakan sekali per season. Penggunaan lintas divisi hanya diizinkan pada round dan tanggal global yang sama.';
  end if;
  return null;
end;
$$;
