begin;

create table if not exists public.caleris_shop_catalog (
  product_key text primary key,
  product_name text not null,
  description text not null,
  category text not null check (category in ('premium','multiplier','personal_cash','team_cash','bundle')),
  price_idr integer not null check (price_idr > 0),
  fulfillment jsonb not null default '{}'::jsonb check (jsonb_typeof(fulfillment)='object'),
  is_listed boolean not null default true,
  checkout_enabled boolean not null default false,
  sort_order integer not null default 100,
  updated_at timestamptz not null default now(),
  updated_by uuid
);
alter table public.caleris_shop_catalog enable row level security;
revoke all on public.caleris_shop_catalog from public, anon, authenticated;
grant select on public.caleris_shop_catalog to authenticated;

insert into public.caleris_shop_catalog
(product_key,product_name,description,category,price_idr,fulfillment,sort_order)
values
('premium_monthly','Premium Account','Akses Premium selama satu bulan, termasuk kosmetik eksklusif, 2× XP, centang biru, Custom Member ID request, dan CALERIS Intelligence.','premium',49999,'{"period_months":1}',10),
('hq_building_multiplier','Multiplier HQ Building','Mengurangi 50% sisa durasi satu proyek pembangunan atau upgrade HQ. Maksimal satu unit per proyek.','multiplier',19999,'{"target":"hq_project","reduction_percent":50,"max_per_target":1}',20),
('team_development_multiplier','Multiplier Team Development','Mengurangi satu jam dari sisa durasi pekerjaan Team Development. Maksimal lima unit per pekerjaan.','multiplier',9999,'{"target":"team_development_job","reduction_hours":1,"max_per_target":5}',30),
('training_progress_multiplier','Multiplier Training Progress','Mengurangi satu jam dari sisa durasi satu sesi Driver Training. Maksimal lima unit per sesi.','multiplier',9999,'{"target":"driver_training","reduction_hours":1,"max_per_target":5}',40),
('personal_cash_lite','Personal Cash Lite','€5.000.000 masuk ke Personal Wallet.','personal_cash',19999,'{"wallet":"personal","amount_eur":5000000}',50),
('personal_cash_medium','Personal Cash Medium','€15.000.000 masuk ke Personal Wallet.','personal_cash',54999,'{"wallet":"personal","amount_eur":15000000}',60),
('personal_cash_large','Personal Cash Large','€50.000.000 masuk ke Personal Wallet.','personal_cash',99999,'{"wallet":"personal","amount_eur":50000000}',70),
('team_cash_lite','Team Cash Lite','€20.000.000 masuk ke Team Wallet yang dimiliki pembeli.','team_cash',24999,'{"wallet":"team","amount_eur":20000000}',80),
('team_cash_medium','Team Cash Medium','€50.000.000 masuk ke Team Wallet yang dimiliki pembeli.','team_cash',54999,'{"wallet":"team","amount_eur":50000000}',90),
('team_cash_large','Team Cash Large','€100.000.000 masuk ke Team Wallet yang dimiliki pembeli.','team_cash',99999,'{"wallet":"team","amount_eur":100000000}',100),
('caleris_bundling_mega_pack','CALERIS BUNDLING MEGA PACK','Premium Account satu bulan + €15.000.000 ke Personal Wallet. Hemat Rp14.999 dibanding pembelian terpisah.','bundle',89999,'{"premium_months":1,"wallet":"personal","amount_eur":15000000}',110)
on conflict (product_key) do update set
 product_name=excluded.product_name,description=excluded.description,category=excluded.category,
 price_idr=excluded.price_idr,fulfillment=excluded.fulfillment,sort_order=excluded.sort_order,
 updated_at=now();

create table if not exists public.caleris_shop_orders (
 id uuid primary key default gen_random_uuid(),
 order_id text not null unique,
 request_key text not null unique,
 buyer_user_id uuid not null,
 buyer_member_id uuid not null references public.members(id) on delete restrict,
 product_key text not null references public.caleris_shop_catalog(product_key),
 quantity integer not null default 1 check(quantity between 1 and 20),
 team_id uuid references public.teams(id) on delete restrict,
 billing_mode text check(billing_mode in ('manual','auto')),
 amount_idr integer not null check(amount_idr > 0),
 currency text not null default 'IDR' check(currency='IDR'),
 status text not null default 'created' check(status in ('created','pending','paid','expired','cancelled','denied','failed')),
 snap_token text,
 redirect_url text,
 provider_transaction_id text unique,
 payment_type text,
 status_code text,
 fraud_status text,
 provider_payload jsonb not null default '{}'::jsonb check(jsonb_typeof(provider_payload)='object'),
 paid_at timestamptz,
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);
create index if not exists caleris_shop_orders_buyer_idx on public.caleris_shop_orders(buyer_user_id,created_at desc);
create unique index if not exists caleris_shop_orders_one_open_per_buyer_idx
 on public.caleris_shop_orders(buyer_user_id) where status in ('created','pending');
alter table public.caleris_shop_orders enable row level security;
revoke all on public.caleris_shop_orders from public,anon,authenticated;
grant all on public.caleris_shop_orders to service_role;

create table if not exists public.caleris_shop_inventory_units (
 id uuid primary key default gen_random_uuid(),
 member_id uuid not null references public.members(id) on delete restrict,
 product_key text not null references public.caleris_shop_catalog(product_key),
 order_id uuid not null references public.caleris_shop_orders(id) on delete restrict,
 unit_number integer not null check(unit_number > 0),
 status text not null default 'unused' check(status in ('unused','consumed')),
 target_type text,
 target_id uuid,
 consumed_at timestamptz,
 created_at timestamptz not null default now(),
 unique(order_id,product_key,unit_number)
);
create index if not exists caleris_shop_inventory_member_idx on public.caleris_shop_inventory_units(member_id,product_key,status);
alter table public.caleris_shop_inventory_units enable row level security;
revoke all on public.caleris_shop_inventory_units from public,anon,authenticated;
grant select on public.caleris_shop_inventory_units to authenticated;
grant all on public.caleris_shop_inventory_units to service_role;

create table if not exists public.caleris_premium_subscriptions (
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null,
 member_id uuid not null references public.members(id) on delete restrict,
 source_order_id uuid not null unique references public.caleris_shop_orders(id) on delete restrict,
 billing_mode text not null check(billing_mode in ('manual','auto')),
 status text not null default 'active' check(status in ('active','expired')),
 starts_at timestamptz not null default now(),
 ends_at timestamptz not null,
 custom_id_request_used boolean not null default false,
 created_at timestamptz not null default now(),
 check(ends_at > starts_at)
);
create index if not exists caleris_premium_member_expiry_idx on public.caleris_premium_subscriptions(member_id,ends_at desc);
alter table public.caleris_premium_subscriptions enable row level security;
revoke all on public.caleris_premium_subscriptions from public,anon,authenticated;
grant select on public.caleris_premium_subscriptions to authenticated;
grant all on public.caleris_premium_subscriptions to service_role;

create table if not exists public.caleris_premium_custom_id_requests (
 id uuid primary key default gen_random_uuid(),
 subscription_id uuid not null references public.caleris_premium_subscriptions(id) on delete restrict,
 member_id uuid not null references public.members(id) on delete restrict,
 requested_member_id text not null,
 status text not null default 'pending' check(status in ('pending','approved','rejected')),
 reviewed_by uuid,
 reviewed_at timestamptz,
 rejection_reason text,
 created_at timestamptz not null default now(),
 unique(subscription_id),
 check(length(trim(requested_member_id)) between 3 and 24)
);
alter table public.caleris_premium_custom_id_requests enable row level security;
revoke all on public.caleris_premium_custom_id_requests from public,anon,authenticated;
grant select,insert on public.caleris_premium_custom_id_requests to authenticated;
grant all on public.caleris_premium_custom_id_requests to service_role;

create or replace function public.caleris_shop_catalog_public()
returns jsonb
language plpgsql stable security definer set search_path=''
as $function$
begin
 if auth.uid() is null then raise exception 'Login diperlukan.'; end if;
 return coalesce((select jsonb_agg(jsonb_build_object(
  'product_key',product_key,'product_name',product_name,'description',description,
  'category',category,'price_idr',price_idr,'fulfillment',fulfillment,
  'checkout_enabled',checkout_enabled
 ) order by sort_order) from public.caleris_shop_catalog where is_listed), '[]'::jsonb);
end;
$function$;

create or replace function public.caleris_premium_my_status()
returns jsonb
language plpgsql stable security definer set search_path=''
as $function$
declare v_member_id uuid; v_sub public.caleris_premium_subscriptions%rowtype;
begin
 if auth.uid() is null then raise exception 'Login diperlukan.'; end if;
 select member_id into v_member_id from public.profiles where user_id=auth.uid();
 if v_member_id is null then raise exception 'Profil member tidak ditemukan.'; end if;
 select * into v_sub from public.caleris_premium_subscriptions
 where member_id=v_member_id and status='active' and ends_at>now()
 order by ends_at desc limit 1;
 return jsonb_build_object('is_active',found,'subscription_id',case when found then v_sub.id else null end,
  'starts_at',case when found then v_sub.starts_at else null end,
  'ends_at',case when found then v_sub.ends_at else null end,
  'billing_mode',case when found then v_sub.billing_mode else null end,
  'custom_id_request_available',case when found then not v_sub.custom_id_request_used else false end);
end;
$function$;

create or replace function public.caleris_premium_intelligence_overview()
returns jsonb
language plpgsql stable security definer set search_path=''
as $function$
declare v_member_id uuid;
begin
 if auth.uid() is null then raise exception 'Login diperlukan.'; end if;
 select member_id into v_member_id from public.profiles where user_id=auth.uid();
 if v_member_id is null or not exists(
  select 1 from public.caleris_premium_subscriptions s
  where s.member_id=v_member_id and s.status='active' and s.ends_at>now()
 ) then raise exception 'CALERIS Intelligence memerlukan Premium aktif.'; end if;
 return jsonb_build_object(
  'generated_at',now(),
  'economic',jsonb_build_object(
   'wallet_count',(select count(*) from public.economy_wallet_accounts where is_active),
   'total_circulation_eur',(select coalesce(sum(balance),0) from public.economy_wallet_accounts where is_active),
   'personal_wallets_eur',(select coalesce(sum(balance),0) from public.economy_wallet_accounts where is_active and account_kind in ('driver','team_owner','public_member')),
   'team_wallets_eur',(select coalesce(sum(balance),0) from public.economy_wallet_accounts where is_active and account_kind='team'),
   'updated_at',now()
  ),
  'competition',jsonb_build_object(
   'race_results',(select count(*) from public.caleris_race_results),
   'race_entries',(select count(*) from public.caleris_race_result_entries),
   'season_count',(select count(*) from public.license_seasons),
   'updated_at',now()
  ),
  'team_market',jsonb_build_object(
   'teams',(select count(*) from public.teams),
   'assets_catalog',(select count(*) from public.caleris_assets_catalog),
   'owned_assets',(select count(*) from public.caleris_member_assets),
   'active_sponsors',(select count(*) from public.caleris_sponsorship_contracts where status='active'),
   'valuations',(select count(*) from public.caleris_team_valuations),
   'updated_at',now()
  ),
  'predictive',jsonb_build_object(
   'status','unavailable',
   'reason','Model prediksi tervalidasi belum dikonfigurasi untuk modul ini.',
   'updated_at',now()
  )
 );
end;
$function$;

revoke all on function public.caleris_shop_catalog_public() from public,anon;
grant execute on function public.caleris_shop_catalog_public() to authenticated;
revoke all on function public.caleris_premium_my_status() from public,anon;
grant execute on function public.caleris_premium_my_status() to authenticated;
revoke all on function public.caleris_premium_intelligence_overview() from public,anon;
grant execute on function public.caleris_premium_intelligence_overview() to authenticated;

commit;