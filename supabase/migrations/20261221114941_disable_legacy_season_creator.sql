-- Disable the legacy one-argument season creator so no client can bypass
-- the authoritative global 25-day schedule and Circuit Pool selection.
create or replace function public.fia_create_caleris_season(p_start_date date)
returns jsonb
language plpgsql
security definer
set search_path=''
as $$
begin
  if (select auth.uid()) is null or not public.is_caleris_fia_or_admin() then
    raise exception 'Hanya Admin atau FIA yang dapat mengelola season CALERIS MASTERS.';
  end if;
  raise exception 'Season setup lama dinonaktifkan. Gunakan setup atomic dengan 25 sirkuit global dan jadwal waktu seluruh divisi.';
end;
$$;

revoke all on function public.fia_create_caleris_season(date) from public,anon,authenticated;
