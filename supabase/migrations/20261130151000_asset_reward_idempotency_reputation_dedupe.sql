begin;

create or replace function private.caleris_assets_market_value(p_member_id uuid)
returns numeric language sql stable security definer set search_path=''
as $function$
 select coalesce(sum(c.market_value_eur),0)
 from public.caleris_member_assets a
 join public.caleris_assets_catalog c on c.asset_code=a.asset_code
 where a.member_id=p_member_id and a.ownership_status='owned';
$function$;

-- Legacy driver reputation stored a market-value bonus. New asset rewards are
-- represented only by the canonical asset reward claims, preventing double count.
create or replace function private.caleris_assets_reputation_bonus(p_member_id uuid)
returns integer language sql stable security definer set search_path=''
as $function$ select 0; $function$;

create or replace view public.caleris_user_reputation
with (security_invoker=true) as
with scores as (
 select m.id as member_id,m.role as member_role,
  greatest(
   coalesce(dr.score-coalesce(nullif(dr.metrics->>'asset_reputation_bonus','')::integer,0),0),
   coalesce((orx.score*100),0)
  ) as base_score,
  dr.score as driver_score,orx.score*100 as owner_score,
  dr.metrics as driver_metrics,orx.metrics as owner_metrics,
  greatest(coalesce(dr.calculated_at,'epoch'::timestamptz),coalesce(orx.calculated_at,'epoch'::timestamptz)) as calculated_at,
  coalesce((select sum(rc.reputation_awarded) from public.caleris_asset_reward_claims rc
   where rc.member_id=m.id and rc.reputation_active),0) as asset_rep
 from public.members m
 left join public.caleris_driver_reputation dr on dr.member_id=m.id
 left join public.caleris_owner_reputation orx on orx.member_id=m.id
)
select member_id,member_role,least(9999,base_score+asset_rep)::integer as score,
 case when least(9999,base_score+asset_rep)>=7000 then 'Elite'
  when least(9999,base_score+asset_rep)>=4500 then 'World'
  when least(9999,base_score+asset_rep)>=2500 then 'National'
  when least(9999,base_score+asset_rep)>=1000 then 'Local' else 'Junior' end as band,
 jsonb_build_object('driver_activity',coalesce(driver_metrics,'{}'::jsonb),
  'team_owner_activity',coalesce(owner_metrics,'{}'::jsonb),
  'driver_score',coalesce(driver_score,0),'team_owner_score',coalesce(owner_score,0),
  'asset_reputation',asset_rep,'base_score',base_score) as metrics,
 calculated_at
from scores;

create or replace function public.caleris_assets_buyback(p_asset_id uuid,p_idempotency_key text)
returns jsonb language plpgsql security definer set search_path=''
as $function$
declare
 v_uid uuid:=auth.uid(); v_member uuid:=public.caleris_current_member_id();
 v_asset public.caleris_member_assets%rowtype; v_catalog public.caleris_assets_catalog%rowtype;
 v_wallet uuid; v_bank uuid; v_multiplier numeric; v_completed integer:=0;
 v_current_value numeric; v_payout numeric; v_tx jsonb; v_tx_id uuid;
 v_existing public.economy_transactions%rowtype;
begin
 if v_uid is null or v_member is null then raise exception 'member_profile_required'; end if;
 if p_idempotency_key is null or length(trim(p_idempotency_key)) not between 8 and 150 then raise exception 'invalid_idempotency_key'; end if;
 select * into v_existing from public.economy_transactions
 where idempotency_key='assets:buyback:'||trim(p_idempotency_key);
 if found then
  if v_existing.event_type<>'asset_buyback' or v_existing.metadata->>'member_id'<>v_member::text
   or v_existing.metadata->>'asset_id'<>p_asset_id::text then raise exception 'idempotency_key_reused'; end if;
  return jsonb_build_object('status','duplicate','asset_id',p_asset_id,'transaction_id',v_existing.id,
   'payout_eur',v_existing.amount,'current_value_eur',v_existing.metadata->>'current_value_eur',
   'completed_seasons',v_existing.metadata->>'completed_seasons');
 end if;
 select * into v_asset from public.caleris_member_assets
 where id=p_asset_id and member_id=v_member and ownership_status='owned' for update;
 if not found then raise exception 'asset_not_owned'; end if;
 select * into v_catalog from public.caleris_assets_catalog where asset_code=v_asset.asset_code;
 if not found then raise exception 'asset_catalog_missing'; end if;
 if v_asset.acquisition_season_id is not null then
  select count(*) into v_completed from public.license_seasons s
  join public.license_seasons acquired on acquired.id=v_asset.acquisition_season_id
  where s.status='completed' and s.starts_on>acquired.starts_on
   and s.starts_on<=(select max(x.starts_on) from public.license_seasons x where x.status in ('active','completed'));
 end if;
 v_current_value:=round(v_catalog.market_value_eur*(1-least(0.24,v_completed*0.015)),2);
 select payout_cap_multiplier into v_multiplier from public.caleris_asset_buyback_config where tier=v_catalog.tier;
 v_multiplier:=coalesce(v_multiplier,1.0);
 if v_catalog.tier<=3 then v_payout:=least(v_asset.acquisition_price_eur,v_current_value);
 else v_payout:=least(v_asset.acquisition_price_eur*v_multiplier,v_current_value*v_multiplier); end if;
 if v_payout<=0 then raise exception 'asset_buyback_value_zero'; end if;
 v_wallet:=private.caleris_assets_member_wallet(v_member);
 select id into v_bank from public.economy_wallet_accounts where account_kind='vreeo_bank' and is_active;
 if v_wallet is null or v_bank is null then raise exception 'asset_buyback_wallet_unavailable'; end if;
 v_tx:=private.post_economy_transaction(v_bank,v_wallet,v_payout,'asset_buyback',
  'Assets Marketplace buyback: '||v_catalog.brand_name||' '||v_catalog.asset_class,
  'assets:buyback:'||trim(p_idempotency_key),v_uid,
  jsonb_build_object('member_id',v_member,'asset_id',v_asset.id,'asset_code',v_asset.asset_code,
   'tier',v_catalog.tier,'completed_seasons',v_completed,'depreciation_rate',least(0.24,v_completed*0.015),
   'current_value_eur',v_current_value,'payout_eur',v_payout),null,false);
 v_tx_id:=(v_tx->>'transaction_id')::uuid;
 if v_tx->>'status'='posted' then
  update public.caleris_member_assets set ownership_status='sold_back' where id=v_asset.id;
  update public.caleris_asset_reward_claims set reputation_active=false,updated_at=now()
   where member_id=v_member and asset_code=v_asset.asset_code and first_asset_id=v_asset.id;
  insert into public.caleris_asset_audit_events(asset_id,event_type,actor_member_id,from_member_id,amount_eur,transaction_id,metadata)
  values(v_asset.id,'sale_transfer',v_member,v_member,v_payout,v_tx_id,
   jsonb_build_object('buyback',true,'completed_seasons',v_completed,'current_value_eur',v_current_value));
 end if;
 return jsonb_build_object('status',v_tx->>'status','asset_id',v_asset.id,'transaction_id',v_tx_id,
  'payout_eur',v_payout,'current_value_eur',v_current_value,'completed_seasons',v_completed);
end;
$function$;

revoke all on function private.caleris_assets_market_value(uuid) from public,anon,authenticated;
revoke all on function private.caleris_assets_reputation_bonus(uuid) from public,anon,authenticated;
revoke all on function public.caleris_assets_buyback(uuid,text) from public,anon;
grant execute on function public.caleris_assets_buyback(uuid,text) to authenticated;

commit;