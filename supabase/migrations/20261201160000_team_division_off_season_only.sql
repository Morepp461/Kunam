-- Global Team division assignment is an Off Season operation only.
-- Use Jakarta local date because CALERIS season calendar operates on GMT+7.
create or replace function public.admin_set_team_division(p_team_id uuid,p_division_key text)
returns jsonb
language plpgsql
security definer
set search_path=''
as $$
declare
 v_off_season boolean;
begin
 if not exists(select 1 from public.site_admins where user_id=(select auth.uid())) then
  raise exception 'Hanya Admin yang dapat menetapkan divisi tim.';
 end if;

 select exists(
  select 1
  from public.license_seasons s
  join public.season_calendar_periods p on p.season_id=s.id
  where s.status='active'
    and p.period_type='off_season'
    and (timezone('Asia/Jakarta',now()))::date between p.starts_on and p.ends_on
 ) into v_off_season;

 if not v_off_season then
  raise exception 'Penetapan divisi tim hanya dapat dilakukan selama Off Season.';
 end if;

 if not exists(select 1 from public.teams where id=p_team_id) then
  raise exception 'Tim tidak ditemukan.';
 end if;

 if p_division_key is not null and not exists(
  select 1 from public.license_season_divisions where division_key=p_division_key
 ) then
  raise exception 'Divisi harus berasal dari division key yang sudah terdaftar di License Scoring Engine.';
 end if;

 update public.teams set division_key=p_division_key where id=p_team_id;
 return jsonb_build_object('team_id',p_team_id,'division_key',p_division_key,'effective_period','off_season');
end;
$$;

revoke all on function public.admin_set_team_division(uuid,text) from public,anon,service_role;
grant execute on function public.admin_set_team_division(uuid,text) to authenticated;
