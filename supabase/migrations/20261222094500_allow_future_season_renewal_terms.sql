-- A renewal may span future seasons that have not been created yet.
-- The existing season-insert trigger materializes the remaining term as each season is opened.
create or replace function private.apply_driver_renewal_contract_terms(
  p_member_id uuid,
  p_team_id uuid,
  p_first_season_id uuid,
  p_annual_salary numeric,
  p_duration_seasons integer,
  p_created_by uuid
) returns jsonb
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_driver public.members%rowtype;
  v_first public.license_seasons%rowtype;
  v_min numeric;
  v_max numeric;
  v_season record;
  v_count integer:=0;
  v_contract_id uuid;
  v_term_id uuid;
  v_rows integer;
begin
  if p_duration_seasons is null or p_duration_seasons not between 1 and 5 then
    raise exception 'Durasi kontrak harus 1 sampai 5 season.';
  end if;
  if p_annual_salary is null or p_annual_salary<=0 or p_annual_salary<>round(p_annual_salary,2) then
    raise exception 'Gaji tahunan tidak valid.';
  end if;
  select * into v_driver from public.members
  where id=p_member_id and role='Driver' and team_id=p_team_id;
  if not found then raise exception 'Driver tidak lagi terdaftar pada tim yang mengajukan renewal.'; end if;
  select salary_min_eur,salary_max_eur into v_min,v_max
  from public.caleris_driver_salary_bands
  where lower(license_label)=lower(case when upper(v_driver.license)='A' then 'Super License' else v_driver.license end);
  if v_min is null or p_annual_salary<v_min or p_annual_salary>v_max then
    raise exception 'Gaji harus berada dalam salary band lisensi Driver.';
  end if;
  select * into v_first from public.license_seasons
  where id=p_first_season_id and status in ('draft','active');
  if not found then raise exception 'Season pertama renewal tidak tersedia.'; end if;
  if exists(
    select 1 from public.economy_driver_contracts c
    join public.license_seasons s on s.id=c.season_id
    where c.member_id=p_member_id and c.status in ('active','pending_registration','suspended')
      and s.starts_on>=v_first.starts_on
      and s.id in (select id from public.license_seasons
        where starts_on>=v_first.starts_on and status in ('draft','active')
        order by starts_on limit p_duration_seasons)
  ) then
    raise exception 'Driver sudah memiliki kontrak pada salah satu season renewal.';
  end if;

  insert into public.caleris_driver_contract_terms(
    first_season_id,team_id,member_id,annual_salary,duration_seasons,created_by
  ) values (
    p_first_season_id,p_team_id,p_member_id,p_annual_salary,p_duration_seasons,p_created_by
  ) returning id into v_term_id;

  for v_season in
    select id from public.license_seasons
    where starts_on>=v_first.starts_on and status in ('draft','active')
    order by starts_on limit p_duration_seasons
  loop
    insert into public.economy_driver_contracts(
      season_id,team_id,member_id,annual_salary,status,created_by
    ) values (
      v_season.id,p_team_id,p_member_id,p_annual_salary,'active',p_created_by
    ) on conflict(season_id,member_id) do nothing
    returning id into v_contract_id;
    get diagnostics v_rows=row_count;
    if v_rows=0 then
      raise exception 'Kontrak season sudah tercatat. Renewal dibatalkan agar data lama tidak tertimpa.';
    end if;
    v_count:=v_count+1;
  end loop;
  if v_count=0 then raise exception 'Belum ada season yang tersedia untuk mengaktifkan renewal.'; end if;
  return jsonb_build_object('term_id',v_term_id,'first_season_id',p_first_season_id,
    'duration_seasons',p_duration_seasons,'materialized_seasons',v_count,'annual_salary',p_annual_salary);
end;
$function$;
revoke all on function private.apply_driver_renewal_contract_terms(uuid,uuid,uuid,numeric,integer,uuid) from public,anon,authenticated;
