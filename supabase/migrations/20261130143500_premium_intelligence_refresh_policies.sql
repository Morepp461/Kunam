begin;
create table if not exists public.caleris_premium_intelligence_snapshots(
 module_key text primary key check(module_key in ('economic','competition','team_market','predictive')),
 payload jsonb not null check(jsonb_typeof(payload)='object'),updated_at timestamptz not null default now()
);
alter table public.caleris_premium_intelligence_snapshots enable row level security;
revoke all on public.caleris_premium_intelligence_snapshots from public,anon,authenticated;
grant all on public.caleris_premium_intelligence_snapshots to service_role;
create or replace function public.caleris_refresh_intelligence_snapshot(p_module_key text)
returns void language plpgsql security definer set search_path=''
as $function$
declare v_payload jsonb;
begin
 if p_module_key='economic' then
  select jsonb_build_object(
   'wallet_count',count(*) filter(where account_kind in ('driver','team_owner','public_member','team')),
   'total_circulation_eur',coalesce(sum(balance) filter(where account_kind in ('driver','team_owner','public_member','team')),0),
   'personal_wallets_eur',coalesce(sum(balance) filter(where account_kind in ('driver','team_owner','public_member')),0),
   'team_wallets_eur',coalesce(sum(balance) filter(where account_kind='team'),0),
   'wealth_distribution',coalesce((select jsonb_agg(jsonb_build_object('band',band,'wallets',wallets,'total_eur',total_eur) order by band_order)
    from (select case when balance<1000000 then 'Under €1m' when balance<10000000 then '€1m–€10m' when balance<100000000 then '€10m–€100m' else '€100m+' end band,
      case when balance<1000000 then 1 when balance<10000000 then 2 when balance<100000000 then 3 else 4 end band_order,
      count(*) wallets,coalesce(sum(balance),0) total_eur from public.economy_wallet_accounts
     where is_active and account_kind in ('driver','team_owner','public_member','team') group by 1,2) d),'[]'::jsonb),
   'updated_at',now()) into v_payload from public.economy_wallet_accounts where is_active;
 elsif p_module_key='competition' then
  select jsonb_build_object('race_results',(select count(*) from public.caleris_race_results),
   'race_entries',(select count(*) from public.caleris_race_result_entries),
   'season_count',(select count(*) from public.license_seasons),'updated_at',now()) into v_payload;
 elsif p_module_key='team_market' then
  select jsonb_build_object('teams',(select count(*) from public.teams),
   'assets_catalog',(select count(*) from public.caleris_assets_catalog),
   'owned_assets',(select count(*) from public.caleris_member_assets),
   'active_sponsors',(select count(*) from public.caleris_sponsorship_contracts where status='active'),
   'valuations',(select count(*) from public.caleris_team_valuations),'updated_at',now()) into v_payload;
 elsif p_module_key='predictive' then
  select jsonb_build_object('status','unavailable','reason','Model prediksi tervalidasi belum dikonfigurasi untuk modul ini.',
   'source_refresh_at',now(),'updated_at',now()) into v_payload;
 else raise exception 'Intelligence module tidak dikenal.'; end if;
 insert into public.caleris_premium_intelligence_snapshots(module_key,payload,updated_at)
 values(p_module_key,v_payload,now()) on conflict(module_key) do update set payload=excluded.payload,updated_at=excluded.updated_at;
end;
$function$;
create or replace function public.caleris_refresh_competition_intelligence_on_change()
returns trigger language plpgsql security definer set search_path=''
as $function$
begin perform public.caleris_refresh_intelligence_snapshot('competition');perform public.caleris_refresh_intelligence_snapshot('predictive');return null;end;
$function$;
drop trigger if exists caleris_intelligence_race_results_refresh on public.caleris_race_results;
create trigger caleris_intelligence_race_results_refresh after insert or update or delete on public.caleris_race_results for each statement execute function public.caleris_refresh_competition_intelligence_on_change();
drop trigger if exists caleris_intelligence_race_entries_refresh on public.caleris_race_result_entries;
create trigger caleris_intelligence_race_entries_refresh after insert or update or delete on public.caleris_race_result_entries for each statement execute function public.caleris_refresh_competition_intelligence_on_change();
drop trigger if exists caleris_intelligence_final_standings_refresh on public.license_final_standings;
create trigger caleris_intelligence_final_standings_refresh after insert or update or delete on public.license_final_standings for each statement execute function public.caleris_refresh_competition_intelligence_on_change();
drop trigger if exists caleris_intelligence_team_standings_refresh on public.license_team_final_standings;
create trigger caleris_intelligence_team_standings_refresh after insert or update or delete on public.license_team_final_standings for each statement execute function public.caleris_refresh_competition_intelligence_on_change();
do $block$ declare j record; begin for j in select jobid from cron.job where jobname in ('caleris-premium-economic-hourly','caleris-premium-market-hourly') loop perform cron.unschedule(j.jobid); end loop; end; $block$;
select cron.schedule('caleris-premium-economic-hourly','0 * * * *',$job$select public.caleris_refresh_intelligence_snapshot('economic');$job$);
select cron.schedule('caleris-premium-market-hourly','0 * * * *',$job$select public.caleris_refresh_intelligence_snapshot('team_market');$job$);
select public.caleris_refresh_intelligence_snapshot('economic');
select public.caleris_refresh_intelligence_snapshot('competition');
select public.caleris_refresh_intelligence_snapshot('team_market');
select public.caleris_refresh_intelligence_snapshot('predictive');
create or replace function public.caleris_premium_intelligence_overview()
returns jsonb language plpgsql stable security definer set search_path=''
as $function$
declare v_member_id uuid; v_economic jsonb; v_competition jsonb; v_market jsonb; v_predictive jsonb;
begin
 if auth.uid() is null then raise exception 'Login diperlukan.'; end if;
 select member_id into v_member_id from public.profiles where user_id=auth.uid();
 if v_member_id is null or not exists(select 1 from public.caleris_premium_subscriptions s where s.member_id=v_member_id and s.status='active' and s.ends_at>now()) then raise exception 'CALERIS Intelligence memerlukan Premium aktif.'; end if;
 select payload into v_economic from public.caleris_premium_intelligence_snapshots where module_key='economic';
 select payload into v_competition from public.caleris_premium_intelligence_snapshots where module_key='competition';
 select payload into v_market from public.caleris_premium_intelligence_snapshots where module_key='team_market';
 select payload into v_predictive from public.caleris_premium_intelligence_snapshots where module_key='predictive';
 return jsonb_build_object('generated_at',now(),'economic',v_economic,'competition',v_competition,'team_market',v_market,'predictive',v_predictive);
end;
$function$;
revoke all on function public.caleris_refresh_intelligence_snapshot(text) from public,anon,authenticated;
grant execute on function public.caleris_refresh_intelligence_snapshot(text) to service_role;
revoke all on function public.caleris_refresh_competition_intelligence_on_change() from public,anon,authenticated;
revoke all on function public.caleris_premium_intelligence_overview() from public,anon;
grant execute on function public.caleris_premium_intelligence_overview() to authenticated;
commit;