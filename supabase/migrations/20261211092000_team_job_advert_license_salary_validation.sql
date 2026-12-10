-- Job Advert salary validation follows the selected minimum Driver license.
-- Salary maximum is only required to be strictly greater than salary minimum.
begin;

create or replace function private.guard_caleris_job_advert()
returns trigger
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_actor public.members%rowtype;
  v_band public.caleris_driver_salary_bands%rowtype;
begin
  select member.*
    into v_actor
  from public.profiles as profile
  join public.members as member on member.id=profile.member_id
  where profile.user_id=(select auth.uid());

  if not found or v_actor.role<>'Owner' or v_actor.team_id is distinct from new.team_id then
    if not exists(select 1 from public.site_admins as admin where admin.user_id=(select auth.uid())) then
      raise exception 'Lowongan hanya dapat diterbitkan oleh Team Owner untuk timnya sendiri.';
    end if;
  end if;

  if new.position_kind='Driver' then
    select band.*
      into v_band
    from public.caleris_driver_salary_bands as band
    where lower(band.license_label)=lower(
      case when upper(trim(coalesce(new.minimum_license,'')))='A'
        then 'Super License'
        else trim(coalesce(new.minimum_license,''))
      end
    )
    and band.license_label<>'A';

    if not found then
      raise exception 'Minimum Driver License harus dipilih dari lisensi resmi.';
    end if;
    if new.salary_min is null or new.salary_min<v_band.salary_min_eur then
      raise exception 'Salary minimum tidak boleh di bawah minimum resmi lisensi % (€%).',
        v_band.license_label,v_band.salary_min_eur;
    end if;
    if new.salary_max is null or new.salary_max<=new.salary_min then
      raise exception 'Salary maximum harus lebih besar dari salary minimum.';
    end if;
  else
    if new.position_kind<>'Team Owner' then
      raise exception 'Posisi lowongan tidak valid.';
    end if;
    new.minimum_license:=null;
    new.salary_min:=null;
    new.salary_max:=null;
  end if;

  return new;
end;
$function$;

revoke all on function private.guard_caleris_job_advert() from public,anon,authenticated;
commit;
