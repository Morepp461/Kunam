begin;

alter table public.caleris_assets_catalog drop constraint if exists caleris_assets_catalog_category_check;
alter table public.caleris_assets_catalog add constraint caleris_assets_catalog_category_check
 check(category in ('motorcycles','cars','ships','aircraft_jets','houses','apartments','hotels','wristwatches','jewelry','fashion_accessories','mobile_phones','business_hospitality'));

insert into public.caleris_assets_catalog(asset_code,category,tier,brand_name,asset_class,price_eur,market_value_eur) values
('jewelry_tier_1','jewelry',1,'Aurore','Silver Pendant',50000,50000),
('jewelry_tier_2','jewelry',2,'Gemora','Gold Bracelet',150000,150000),
('jewelry_tier_3','jewelry',3,'Cartiera','Diamond Necklace',500000,500000),
('jewelry_tier_4','jewelry',4,'Van Cleefara','High Jewelry Set',2000000,2000000),
('jewelry_tier_5','jewelry',5,'Graffino','Collector Diamond Suite',7500000,7500000),
('fashion_accessories_tier_1','fashion_accessories',1,'Zarano','Everyday Collection',25000,25000),
('fashion_accessories_tier_2','fashion_accessories',2,'Mangoza','Premium Outfit',100000,100000),
('fashion_accessories_tier_3','fashion_accessories',3,'Pradelle','Designer Collection',400000,400000),
('fashion_accessories_tier_4','fashion_accessories',4,'Louis Vellon','Luxury Leather Collection',1500000,1500000),
('fashion_accessories_tier_5','fashion_accessories',5,'Chanelleux','Haute Couture Collection',5000000,5000000),
('mobile_phones_tier_1','mobile_phones',1,'Redmio','Essential Smartphone',12000,12000),
('mobile_phones_tier_2','mobile_phones',2,'Samsora','Premium Smartphone',25000,25000),
('mobile_phones_tier_3','mobile_phones',3,'Pixora','Flagship Smartphone',40000,40000),
('mobile_phones_tier_4','mobile_phones',4,'Aiphona','Pro Smartphone',65000,65000),
('mobile_phones_tier_5','mobile_phones',5,'Vertuzen','Collector Smartphone',120000,120000),
('business_hospitality_tier_1','business_hospitality',1,'Kopiku','Coffee Shop',250000,250000),
('business_hospitality_tier_2','business_hospitality',2,'Stayora','Boutique Guesthouse',900000,900000),
('business_hospitality_tier_3','business_hospitality',3,'Dineza','Restaurant',2500000,2500000),
('business_hospitality_tier_4','business_hospitality',4,'Grandell','Business Hotel',8500000,8500000),
('business_hospitality_tier_5','business_hospitality',5,'Imperiora','Luxury Hospitality Group',25000000,25000000)
on conflict(asset_code) do update set category=excluded.category,tier=excluded.tier,brand_name=excluded.brand_name,
 asset_class=excluded.asset_class,price_eur=excluded.price_eur,market_value_eur=excluded.market_value_eur,active=true;

alter table public.caleris_member_assets
 add column if not exists acquisition_season_id uuid references public.license_seasons(id) on delete restrict,
 add column if not exists ownership_status text not null default 'owned' check(ownership_status in ('owned','sold_back'));
update public.caleris_member_assets a set acquisition_season_id=s.id
from public.license_seasons s
where a.acquisition_season_id is null and s.status='active';

create table if not exists public.caleris_asset_reward_claims(
 member_id uuid not null references public.members(id) on delete restrict,
 asset_code text not null references public.caleris_assets_catalog(asset_code) on delete restrict,
 first_asset_id uuid not null references public.caleris_member_assets(id) on delete restrict,
 xp_awarded integer not null check(xp_awarded>=0),
 reputation_awarded integer not null check(reputation_awarded>=0),
 reputation_active boolean not null default true,
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now(),
 primary key(member_id,asset_code)
);
alter table public.caleris_asset_reward_claims enable row level security;
revoke all on public.caleris_asset_reward_claims from public,anon,authenticated;
grant select on public.caleris_asset_reward_claims to authenticated;
create policy caleris_asset_reward_claims_owner_read on public.caleris_asset_reward_claims
 for select to authenticated using(member_id=public.caleris_current_member_id());

create table if not exists public.caleris_asset_buyback_config(
 tier smallint primary key check(tier between 1 and 5),
 payout_cap_multiplier numeric(5,3) not null check(payout_cap_multiplier between 0.50 and 1.25),
 updated_at timestamptz not null default now(),
 updated_by uuid references auth.users(id)
);
insert into public.caleris_asset_buyback_config(tier,payout_cap_multiplier)
values(1,1.000),(2,1.000),(3,1.000),(4,1.000),(5,1.000)
on conflict(tier) do nothing;
alter table public.caleris_asset_buyback_config enable row level security;
revoke all on public.caleris_asset_buyback_config from public,anon,authenticated;
grant select on public.caleris_asset_buyback_config to authenticated;
create policy caleris_asset_buyback_config_read on public.caleris_asset_buyback_config
 for select to authenticated using(true);

alter table public.economy_transactions drop constraint if exists economy_transactions_event_type_check;
alter table public.economy_transactions add constraint economy_transactions_event_type_check
 check(event_type=any(array[
 'checkin_reward','prize','bank_reward','sponsor_payout','bank_funding','tax','fine','transfer',
 'admin_adjustment','reversal','payroll','loan_disbursement','loan_repayment','development_upgrade',
 'team_hq_upgrade','merchandise_sale','merchandise_production','contract_compensation','asset_purchase',
 'asset_sale','asset_buyback'
 ]::text[]));

do $patch$
declare d text; old_guard text; new_guard text; old_route text; new_route text;
begin
 d:=pg_get_functiondef('private.post_economy_transaction(uuid,uuid,numeric,text,text,text,uuid,jsonb,uuid,boolean)'::regprocedure);
 old_guard:='''asset_purchase'',''asset_sale'') then raise exception ''Jenis transaksi tidak dikenal.''; end if;';
 new_guard:='''asset_purchase'',''asset_sale'',''asset_buyback'') then raise exception ''Jenis transaksi tidak dikenal.''; end if;';
 if position(old_guard in d)=0 then raise exception 'Economy event allow-list changed; aborting migration.'; end if;
 d:=replace(d,old_guard,new_guard);
 old_route:='elsif p_event_type=''asset_sale'' and (v_source.account_kind not in (''driver'',''team_owner'',''public_member'') or v_destination.account_kind not in (''driver'',''team_owner'',''public_member'')) then'||chr(10)||'  raise exception ''Rute penjualan aset tidak valid.'';';
 new_route:=old_route||chr(10)||' elsif p_event_type=''asset_buyback'' and (v_source.account_kind not in (''driver'',''team_owner'',''public_member'') or v_destination.account_kind<>''vreeo_bank'') then raise exception ''Rute buyback aset tidak valid.'';';
 if position(old_route in d)=0 then raise exception 'Economy asset sale route changed; aborting migration.'; end if;
 d:=replace(d,old_route,new_route);
 execute d;
end $patch$;

create or replace function public.caleris_assets_buyback(p_asset_id uuid,p_idempotency_key text)
returns jsonb language plpgsql security definer set search_path=''
as $function$
declare
 v_uid uuid:=auth.uid(); v_member uuid:=public.caleris_current_member_id();
 v_asset public.caleris_member_assets%rowtype; v_catalog public.caleris_assets_catalog%rowtype;
 v_wallet uuid; v_bank uuid; v_multiplier numeric; v_completed integer:=0;
 v_current_value numeric; v_payout numeric; v_tx jsonb; v_tx_id uuid;
begin
 if v_uid is null or v_member is null then raise exception 'member_profile_required'; end if;
 if p_idempotency_key is null or length(trim(p_idempotency_key)) not between 8 and 150 then raise exception 'invalid_idempotency_key'; end if;
 select * into v_asset from public.caleris_member_assets where id=p_asset_id and member_id=v_member and ownership_status='owned' for update;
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
 if v_catalog.tier<=3 then
  v_payout:=least(v_asset.acquisition_price_eur,v_current_value);
 else
  v_payout:=least(v_asset.acquisition_price_eur*v_multiplier,v_current_value*v_multiplier);
 end if;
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

create or replace function public.caleris_assets_buy(p_asset_code text,p_idempotency_key text)
returns jsonb language plpgsql security definer set search_path=''
as $function$
declare
 v_uid uuid:=auth.uid(); v_member_id uuid:=public.caleris_current_member_id();
 v_asset public.caleris_assets_catalog%rowtype; v_wallet_id uuid; v_bank_id uuid;
 v_asset_id uuid:=gen_random_uuid(); v_tx jsonb; v_tx_id uuid; v_status text; v_metadata jsonb;
 v_xp integer; v_rep integer; v_claimed integer:=0;
begin
 if v_uid is null or v_member_id is null then raise exception 'member_profile_required'; end if;
 if p_idempotency_key is null or length(trim(p_idempotency_key)) not between 8 and 150 then raise exception 'invalid_idempotency_key'; end if;
 select * into v_asset from public.caleris_assets_catalog where asset_code=p_asset_code and active for share;
 if not found then raise exception 'asset_not_available'; end if;
 v_wallet_id:=private.caleris_assets_member_wallet(v_member_id);
 if v_wallet_id is null then raise exception 'personal_wallet_unavailable'; end if;
 select id into v_bank_id from public.economy_wallet_accounts where account_kind='vreeo_bank' and is_active;
 if v_bank_id is null then raise exception 'vreeo_bank_unavailable'; end if;
 v_tx:=private.post_economy_transaction(v_wallet_id,v_bank_id,v_asset.price_eur,'asset_purchase',
  'Assets Marketplace: '||v_asset.brand_name||' '||v_asset.asset_class,
  'assets:purchase:'||trim(p_idempotency_key),v_uid,
  jsonb_build_object('member_id',v_member_id,'asset_code',v_asset.asset_code,'asset_id',v_asset_id,
   'market_value_eur',v_asset.market_value_eur),null,false);
 v_tx_id:=(v_tx->>'transaction_id')::uuid; v_status:=v_tx->>'status';
 select metadata into v_metadata from public.economy_transactions where id=v_tx_id;
 v_asset_id:=nullif(v_metadata->>'asset_id','')::uuid;
 if v_asset_id is null then raise exception 'asset_transaction_metadata_missing'; end if;
 if not exists(select 1 from public.caleris_member_assets where id=v_asset_id) then
  insert into public.caleris_member_assets(id,member_id,asset_code,acquisition_price_eur,acquisition_transaction_id,acquisition_season_id)
  values(v_asset_id,v_member_id,v_asset.asset_code,v_asset.price_eur,v_tx_id,
   (select id from public.license_seasons where status='active' order by starts_on desc limit 1));
  insert into public.caleris_asset_audit_events(asset_id,event_type,actor_member_id,to_member_id,amount_eur,transaction_id,metadata)
  values(v_asset_id,'purchase',v_member_id,v_member_id,v_asset.price_eur,v_tx_id,
   jsonb_build_object('asset_code',v_asset.asset_code,'tax_eur',0));
  v_xp:=case v_asset.tier when 1 then 25 when 2 then 50 when 3 then 150 when 4 then 450 else 900 end;
  v_rep:=case v_asset.tier when 1 then 5 when 2 then 10 when 3 then 20 when 4 then 60 else 180 end;
  insert into public.caleris_asset_reward_claims(member_id,asset_code,first_asset_id,xp_awarded,reputation_awarded)
  values(v_member_id,v_asset.asset_code,v_asset_id,v_xp,v_rep)
  on conflict(member_id,asset_code) do nothing;
  get diagnostics v_claimed=row_count;
  if v_claimed=1 then
   insert into public.caleris_xp_ledger(member_id,amount,source_type,source_id,description,metadata)
   values(v_member_id,v_xp,'shop_purchase','asset:'||v_member_id::text||':'||v_asset.asset_code,
    'Pembelian aset Tier '||v_asset.tier,jsonb_build_object('asset_id',v_asset_id,'asset_code',v_asset.asset_code,'tier',v_asset.tier))
   on conflict(member_id,source_type,source_id) do nothing;
  end if;
 end if;
 return jsonb_build_object('status',v_status,'asset_id',v_asset_id,'transaction_id',v_tx_id,'price_eur',v_asset.price_eur);
end;
$function$;

create or replace function public.caleris_assets_get_dashboard()
returns jsonb language plpgsql stable security definer set search_path=''
as $function$
declare v_member uuid:=public.caleris_current_member_id(); v_wallet uuid; v_balance numeric:=0; v_role text; v_payload jsonb;
begin
 if auth.uid() is null or v_member is null then raise exception 'member_profile_required'; end if;
 select role into v_role from public.members where id=v_member;
 v_wallet:=private.caleris_assets_member_wallet(v_member);
 if v_wallet is not null then select balance into v_balance from public.economy_wallet_accounts where id=v_wallet and is_active; end if;
 select jsonb_build_object(
  'member_id',v_member,'member_role',v_role,'wallet_available',v_wallet is not null,'wallet_balance',coalesce(v_balance,0),
  'asset_market_value_eur',coalesce((select sum(round(c.market_value_eur*(1-least(0.24,coalesce((select count(*) from public.license_seasons s join public.license_seasons acq on acq.id=a.acquisition_season_id where s.status='completed' and s.starts_on>acq.starts_on),0)*0.015)),2))
    from public.caleris_member_assets a join public.caleris_assets_catalog c on c.asset_code=a.asset_code where a.member_id=v_member and a.ownership_status='owned'),0),
  'asset_reputation_bonus',coalesce((select sum(r.reputation_awarded) from public.caleris_asset_reward_claims r where r.member_id=v_member and r.reputation_active),0),
  'catalog',coalesce((select jsonb_agg(jsonb_build_object('asset_code',c.asset_code,'category',c.category,'tier',c.tier,'brand_name',c.brand_name,'asset_class',c.asset_class,'price_eur',c.price_eur,'market_value_eur',c.market_value_eur) order by c.category,c.tier) from public.caleris_assets_catalog c where c.active),'[]'::jsonb),
  'owned',coalesce((select jsonb_agg(jsonb_build_object('id',a.id,'asset_code',a.asset_code,'category',c.category,'tier',c.tier,'brand_name',c.brand_name,'asset_class',c.asset_class,'market_value_eur',c.market_value_eur,'current_value_eur',round(c.market_value_eur*(1-least(0.24,coalesce((select count(*) from public.license_seasons s join public.license_seasons acq on acq.id=a.acquisition_season_id where s.status='completed' and s.starts_on>acq.starts_on),0)*0.015)),2),'acquired_at',a.acquired_at,'acquisition_price_eur',a.acquisition_price_eur,'completed_seasons',coalesce((select count(*) from public.license_seasons s join public.license_seasons acq on acq.id=a.acquisition_season_id where s.status='completed' and s.starts_on>acq.starts_on),0)) order by a.acquired_at desc) from public.caleris_member_assets a join public.caleris_assets_catalog c on c.asset_code=a.asset_code where a.member_id=v_member and a.ownership_status='owned'),'[]'::jsonb)
 ) into v_payload;
 return v_payload;
end;
$function$;

create or replace view public.caleris_user_reputation
with (security_invoker=true) as
select
 m.id as member_id,
 m.role as member_role,
 least(9999,greatest(coalesce(dr.score,0),coalesce(orx.score*100,0))
   +coalesce((select sum(rc.reputation_awarded) from public.caleris_asset_reward_claims rc
     where rc.member_id=m.id and rc.reputation_active),0))::integer as score,
 case
  when least(9999,greatest(coalesce(dr.score,0),coalesce(orx.score*100,0))
   +coalesce((select sum(rc.reputation_awarded) from public.caleris_asset_reward_claims rc
     where rc.member_id=m.id and rc.reputation_active),0))>=7000 then 'Elite'
  when least(9999,greatest(coalesce(dr.score,0),coalesce(orx.score*100,0))
   +coalesce((select sum(rc.reputation_awarded) from public.caleris_asset_reward_claims rc
     where rc.member_id=m.id and rc.reputation_active),0))>=4500 then 'World'
  when least(9999,greatest(coalesce(dr.score,0),coalesce(orx.score*100,0))
   +coalesce((select sum(rc.reputation_awarded) from public.caleris_asset_reward_claims rc
     where rc.member_id=m.id and rc.reputation_active),0))>=2500 then 'National'
  when least(9999,greatest(coalesce(dr.score,0),coalesce(orx.score*100,0))
   +coalesce((select sum(rc.reputation_awarded) from public.caleris_asset_reward_claims rc
     where rc.member_id=m.id and rc.reputation_active),0))>=1000 then 'Local'
  else 'Junior'
 end as band,
 jsonb_build_object('driver_activity',coalesce(dr.metrics,'{}'::jsonb),
  'team_owner_activity',coalesce(orx.metrics,'{}'::jsonb),
  'driver_score',coalesce(dr.score,0),'team_owner_score',coalesce(orx.score*100,0),
  'asset_reputation',coalesce((select sum(rc.reputation_awarded) from public.caleris_asset_reward_claims rc
    where rc.member_id=m.id and rc.reputation_active),0)) as metrics,
 greatest(coalesce(dr.calculated_at,'epoch'::timestamptz),coalesce(orx.calculated_at,'epoch'::timestamptz)) as calculated_at
from public.members m
left join public.caleris_driver_reputation dr on dr.member_id=m.id
left join public.caleris_owner_reputation orx on orx.member_id=m.id;


do $public_profile_patch$
declare d text; old text; replacement text;
begin
 d:=pg_get_functiondef('public.caleris_get_public_digital_id(text)'::regprocedure);
 old:=$old
 replacement:=old||', ''user_reputation'',(select jsonb_build_object(''score'',r.score,''band'',r.band) from public.caleris_user_reputation r where r.member_id=m.id), ''total_fans'',coalesce((select sum(f.population) from public.caleris_fan_populations f where f.entity_kind=''driver'' and f.member_id=m.id),0)';
 if position(old in d)=0 then raise exception 'Public Digital ID member payload changed; aborting migration.'; end if;
 d:=replace(d,old,replacement);
 execute d;
end
$public_profile_patch$;


create or replace function public.admin_update_asset_buyback_cap(p_tier smallint,p_multiplier numeric)
returns jsonb language plpgsql security definer set search_path=''
as $function$
begin
 if auth.uid() is null or not exists(select 1 from public.site_admins where user_id=auth.uid()) then
  raise exception 'Admin access required.';
 end if;
 if p_tier not between 4 and 5 or p_multiplier is null or p_multiplier<1 or p_multiplier>1.25 then
  raise exception 'Tier 4-5 multiplier must be between 1.00 and 1.25.';
 end if;
 update public.caleris_asset_buyback_config set payout_cap_multiplier=p_multiplier,updated_at=now(),updated_by=auth.uid()
 where tier=p_tier;
 return jsonb_build_object('tier',p_tier,'payout_cap_multiplier',p_multiplier);
end;
$function$;
revoke all on function public.admin_update_asset_buyback_cap(smallint,numeric) from public,anon,service_role;
grant execute on function public.admin_update_asset_buyback_cap(smallint,numeric) to authenticated;

revoke all on function public.caleris_assets_list(uuid,numeric) from public,anon,authenticated;
revoke all on function public.caleris_assets_cancel_listing(uuid) from public,anon,authenticated;
revoke all on function public.caleris_assets_buy_listing(uuid,text) from public,anon,authenticated;
revoke all on function public.caleris_assets_buyback(uuid,text) from public,anon;
grant execute on function public.caleris_assets_get_dashboard() to authenticated;
grant execute on function public.caleris_assets_buy(text,text) to authenticated;
grant execute on function public.caleris_assets_buyback(uuid,text) to authenticated;

commit;
market_value_eur',case when m.role='Driver' then (select v.market_value_eur from public.caleris_driver_market_values v where v.member_id=m.id) else null end$old$;
 replacement:=old||', ''user_reputation'',(select jsonb_build_object(''score'',r.score,''band'',r.band) from public.caleris_user_reputation r where r.member_id=m.id), ''total_fans'',coalesce((select sum(f.population) from public.caleris_fan_populations f where f.entity_kind=''driver'' and f.member_id=m.id),0)';
 if position(old in d)=0 then raise exception 'Public Digital ID member payload changed; aborting migration.'; end if;
 d:=replace(d,old,replacement);
 execute d;
end
$public_profile_patch$;


create or replace function public.admin_update_asset_buyback_cap(p_tier smallint,p_multiplier numeric)
returns jsonb language plpgsql security definer set search_path=''
as $function$
begin
 if auth.uid() is null or not exists(select 1 from public.site_admins where user_id=auth.uid()) then
  raise exception 'Admin access required.';
 end if;
 if p_tier not between 4 and 5 or p_multiplier is null or p_multiplier<1 or p_multiplier>1.25 then
  raise exception 'Tier 4-5 multiplier must be between 1.00 and 1.25.';
 end if;
 update public.caleris_asset_buyback_config set payout_cap_multiplier=p_multiplier,updated_at=now(),updated_by=auth.uid()
 where tier=p_tier;
 return jsonb_build_object('tier',p_tier,'payout_cap_multiplier',p_multiplier);
end;
$function$;
revoke all on function public.admin_update_asset_buyback_cap(smallint,numeric) from public,anon,service_role;
grant execute on function public.admin_update_asset_buyback_cap(smallint,numeric) to authenticated;

revoke all on function public.caleris_assets_list(uuid,numeric) from public,anon,authenticated;
revoke all on function public.caleris_assets_cancel_listing(uuid) from public,anon,authenticated;
revoke all on function public.caleris_assets_buy_listing(uuid,text) from public,anon,authenticated;
revoke all on function public.caleris_assets_buyback(uuid,text) from public,anon;
grant execute on function public.caleris_assets_get_dashboard() to authenticated;
grant execute on function public.caleris_assets_buy(text,text) to authenticated;
grant execute on function public.caleris_assets_buyback(uuid,text) to authenticated;

commit;
