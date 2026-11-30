begin;

create table if not exists public.caleris_premium_cosmetic_catalog (
  cosmetic_key text primary key,
  cosmetic_type text not null check(cosmetic_type in ('frame','background')),
  display_name text not null,
  description text not null default '',
  sort_order integer not null default 0,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);
insert into public.caleris_premium_cosmetic_catalog(cosmetic_key,cosmetic_type,display_name,description,sort_order) values
 ('frame_royal_gold','frame','Royal Gold','Animated gold crown frame',10),
 ('frame_crimson_race','frame','Crimson Race','Red motorsport edge frame',20),
 ('frame_ice_circuit','frame','Ice Circuit','Cool blue circuit frame',30),
 ('frame_carbon_fiber','frame','Carbon Fiber','Carbon weave frame',40),
 ('frame_emerald_paddock','frame','Emerald Paddock','Emerald green frame',50),
 ('frame_violet_pulse','frame','Violet Pulse','Violet animated frame',60),
 ('background_midnight_garage','background','Midnight Garage','Dark garage ambience',10),
 ('background_golden_hour','background','Golden Hour','Warm gold moving gradient',20),
 ('background_crimson_grid','background','Crimson Grid','Red race-grid texture',30),
 ('background_ice_storm','background','Ice Storm','Blue ice particles effect',40),
 ('background_emerald_track','background','Emerald Track','Green trackside ambience',50),
 ('background_violet_nebula','background','Violet Nebula','Violet moving atmosphere',60)
on conflict(cosmetic_key) do update set cosmetic_type=excluded.cosmetic_type,display_name=excluded.display_name,description=excluded.description,sort_order=excluded.sort_order,is_active=true;

create table if not exists public.caleris_premium_profile_cosmetics (
 user_id uuid primary key references auth.users(id) on delete cascade,
 member_id uuid references public.members(id) on delete set null,
 frame_key text references public.caleris_premium_cosmetic_catalog(cosmetic_key),
 background_key text references public.caleris_premium_cosmetic_catalog(cosmetic_key),
 updated_at timestamptz not null default now(),
 check(frame_key is null or frame_key like 'frame\_%'),
 check(background_key is null or background_key like 'background\_%')
);
alter table public.caleris_premium_cosmetic_catalog enable row level security;
alter table public.caleris_premium_profile_cosmetics enable row level security;
revoke all on public.caleris_premium_cosmetic_catalog from public,anon,authenticated;
revoke all on public.caleris_premium_profile_cosmetics from public,anon,authenticated;
grant all on public.caleris_premium_cosmetic_catalog to service_role;
grant all on public.caleris_premium_profile_cosmetics to service_role;

create or replace function public.member_get_premium_cosmetics()
returns jsonb language plpgsql stable security definer set search_path=''
as $function$
declare v_member_id uuid; v_active boolean; v_frame text; v_background text;
begin
 if auth.uid() is null then raise exception 'Login diperlukan.'; end if;
 select member_id into v_member_id from public.profiles where user_id=auth.uid();
 select exists(select 1 from public.site_admins where user_id=auth.uid()) or exists(
  select 1 from public.caleris_premium_subscriptions s where s.member_id=v_member_id
   and s.status='active' and s.ends_at>now()
 ) into v_active;
 select frame_key,background_key into v_frame,v_background
 from public.caleris_premium_profile_cosmetics where user_id=auth.uid();
 return jsonb_build_object(
  'is_premium',coalesce(v_active,false),
  'selected_frame',case when v_active then v_frame else null end,
  'selected_background',case when v_active then v_background else null end,
  'frames',(select coalesce(jsonb_agg(jsonb_build_object('key',cosmetic_key,'name',display_name,'description',description) order by sort_order),'[]'::jsonb) from public.caleris_premium_cosmetic_catalog where cosmetic_type='frame' and is_active),
  'backgrounds',(select coalesce(jsonb_agg(jsonb_build_object('key',cosmetic_key,'name',display_name,'description',description) order by sort_order),'[]'::jsonb) from public.caleris_premium_cosmetic_catalog where cosmetic_type='background' and is_active)
 );
end;
$function$;

create or replace function public.member_save_premium_cosmetics(p_frame_key text,p_background_key text)
returns jsonb language plpgsql security definer set search_path=''
as $function$
declare v_member_id uuid;
begin
 if auth.uid() is null then raise exception 'Login diperlukan.'; end if;
 select member_id into v_member_id from public.profiles where user_id=auth.uid();
 if not (exists(select 1 from public.site_admins where user_id=auth.uid()) or exists(
  select 1 from public.caleris_premium_subscriptions s where s.member_id=v_member_id
   and s.status='active' and s.ends_at>now()
 )) then raise exception 'Kosmetik profil hanya tersedia untuk Premium aktif.'; end if;
 if p_frame_key is not null and not exists(select 1 from public.caleris_premium_cosmetic_catalog where cosmetic_key=p_frame_key and cosmetic_type='frame' and is_active) then raise exception 'Pilihan frame tidak valid.'; end if;
 if p_background_key is not null and not exists(select 1 from public.caleris_premium_cosmetic_catalog where cosmetic_key=p_background_key and cosmetic_type='background' and is_active) then raise exception 'Pilihan background tidak valid.'; end if;
 insert into public.caleris_premium_profile_cosmetics(user_id,member_id,frame_key,background_key,updated_at)
 values(auth.uid(),v_member_id,p_frame_key,p_background_key,now())
 on conflict(user_id) do update set member_id=excluded.member_id,frame_key=excluded.frame_key,background_key=excluded.background_key,updated_at=now();
 return jsonb_build_object('success',true,'frame_key',p_frame_key,'background_key',p_background_key);
end;
$function$;

create table if not exists public.caleris_shop_giveaways (
 id uuid primary key default gen_random_uuid(),
 order_id uuid not null unique references public.caleris_shop_orders(id) on delete restrict,
 target_user_id uuid not null references auth.users(id) on delete restrict,
 target_member_id uuid not null references public.members(id) on delete restrict,
 product_key text not null references public.caleris_shop_catalog(product_key),
 quantity integer not null check(quantity between 1 and 20),
 source_kind text not null default 'admin' check(source_kind in ('admin','event')),
 source_ref uuid,
 reason text not null check(length(trim(reason)) between 3 and 240),
 granted_by uuid references auth.users(id) on delete restrict,
 created_at timestamptz not null default now()
);
create index if not exists caleris_shop_giveaways_target_idx on public.caleris_shop_giveaways(target_member_id,created_at desc);
alter table public.caleris_shop_giveaways enable row level security;
revoke all on public.caleris_shop_giveaways from public,anon,authenticated;
grant all on public.caleris_shop_giveaways to service_role;

create or replace function public.admin_search_shop_giveaway_targets(p_query text)
returns jsonb language plpgsql stable security definer set search_path=''
as $function$
declare v_query text:=trim(coalesce(p_query,''));
begin
 if auth.uid() is null or not exists(select 1 from public.site_admins where user_id=auth.uid()) then raise exception 'Akses Admin diperlukan.'; end if;
 if length(v_query)<2 then return '[]'::jsonb; end if;
 return coalesce((select jsonb_agg(jsonb_build_object(
  'user_id',p.user_id,'member_id',p.member_id,'public_member_id',p.public_member_id,
  'member_code',m.member_code,'display_name',coalesce(nullif(trim(concat_ws(' ',p.first_name,p.last_name)),''),p.web_nickname,m.character_name,'Member'),
  'role',m.role,'team_id',m.team_id,'team_name',t.name
 ) order by coalesce(p.web_nickname,m.character_name,p.public_member_id) limit 15)
 from public.profiles p join public.members m on m.id=p.member_id
 left join public.teams t on t.id=m.team_id
 where p.member_id is not null and p.account_status in ('public','active','admin')
 and (p.public_member_id ilike '%'||v_query||'%' or m.member_code ilike '%'||v_query||'%'
  or p.web_nickname ilike '%'||v_query||'%' or m.character_name ilike '%'||v_query||'%')), '[]'::jsonb);
end;
$function$;

create or replace function public.admin_grant_shop_item(
 p_target_user_id uuid,p_product_key text,p_quantity integer,p_reason text,
 p_source_kind text default 'admin',p_source_ref uuid default null
) returns jsonb language plpgsql security definer set search_path=''
as $function$
declare
 v_actor uuid:=auth.uid(); v_member_id uuid; v_role text; v_team_id uuid;
 v_product public.caleris_shop_catalog%rowtype; v_order_id uuid; v_order_code text;
 v_request_key text; v_fulfillment jsonb; v_amount numeric; v_source_wallet uuid; v_destination_wallet uuid;
 v_months integer; v_result jsonb; v_giveaway_id uuid; v_unit integer;
begin
 if v_actor is null or not exists(select 1 from public.site_admins where user_id=v_actor) then raise exception 'Akses Admin diperlukan.'; end if;
 if p_target_user_id is null or p_product_key is null or p_quantity is null or p_quantity<1 or p_quantity>20 then raise exception 'Target, produk, atau jumlah tidak valid.'; end if;
 if length(trim(coalesce(p_reason,''))) not between 3 and 240 then raise exception 'Alasan giveaway wajib 3–240 karakter.'; end if;
 if p_source_kind not in ('admin','event') then raise exception 'Sumber giveaway tidak valid.'; end if;
 if p_source_kind='event' and p_source_ref is null then raise exception 'Referensi event wajib diisi.'; end if;
 select p.member_id,m.role,m.team_id into v_member_id,v_role,v_team_id
 from public.profiles p join public.members m on m.id=p.member_id where p.user_id=p_target_user_id and p.account_status in ('public','active','admin');
 if v_member_id is null then raise exception 'Target harus memiliki akun member yang terhubung.'; end if;
 select * into v_product from public.caleris_shop_catalog where product_key=p_product_key and is_listed;
 if not found then raise exception 'Produk Shop tidak ditemukan atau tidak ditampilkan.'; end if;
 v_fulfillment:=v_product.fulfillment;
 if v_product.category='team_cash' and (v_role<>'Owner' or v_team_id is null) then raise exception 'Team Cash hanya dapat diberikan kepada akun Owner yang memiliki tim.'; end if;
 v_order_id:=gen_random_uuid(); v_order_code:='GIFT-'||upper(substr(replace(v_order_id::text,'-',''),1,20)); v_request_key:='giveaway:'||v_order_id::text;
 insert into public.caleris_shop_orders(order_id,request_key,buyer_user_id,buyer_member_id,product_key,quantity,team_id,billing_mode,amount_idr,currency,status,provider_payload,paid_at)
 values(v_order_code,v_request_key,p_target_user_id,v_member_id,p_product_key,p_quantity,
  case when v_product.category='team_cash' then v_team_id else null end,'manual',1,'IDR','paid',
  jsonb_build_object('source','admin_giveaway','reason',trim(p_reason),'granted_by',v_actor,'source_kind',p_source_kind,'source_ref',p_source_ref),now())
 returning id into v_order_id;
 if v_product.category='multiplier' then
  for v_unit in 1..p_quantity loop
   insert into public.caleris_shop_inventory_units(member_id,product_key,order_id,unit_number,status)
   values(v_member_id,p_product_key,v_order_id,v_unit,'unused');
  end loop;
 elsif v_product.category in ('premium','bundle') then
  v_months:=greatest(1,coalesce(nullif(v_fulfillment->>'period_months','')::integer,nullif(v_fulfillment->>'premium_months','')::integer,1));
  insert into public.caleris_premium_subscriptions(user_id,member_id,source_order_id,billing_mode,status,starts_at,ends_at)
  values(p_target_user_id,v_member_id,v_order_id,'manual','active',
   greatest(now(),coalesce((select max(s.ends_at) from public.caleris_premium_subscriptions s where s.member_id=v_member_id and s.status='active' and s.ends_at>now()),now())),
   greatest(now(),coalesce((select max(s.ends_at) from public.caleris_premium_subscriptions s where s.member_id=v_member_id and s.status='active' and s.ends_at>now()),now()))+make_interval(months=>v_months));
 end if;
 if v_product.category in ('personal_cash','team_cash','bundle') then
  v_amount:=coalesce(nullif(v_fulfillment->>'amount_eur','')::numeric,0)*p_quantity;
  if v_amount>0 then
   select id into v_source_wallet from public.economy_wallet_accounts where account_kind='vreeo_bank' and is_active order by created_at limit 1;
   if v_product.category='team_cash' then
    select id into v_destination_wallet from public.economy_wallet_accounts where account_kind='team' and team_id=v_team_id and is_active for update;
   else
    select id into v_destination_wallet from public.economy_wallet_accounts where profile_user_id=p_target_user_id and account_kind=case when v_role='Driver' then 'driver' when v_role='Owner' then 'team_owner' else 'public_member' end and is_active order by created_at desc limit 1 for update;
   end if;
   if v_source_wallet is null or v_destination_wallet is null then raise exception 'Wallet sumber atau tujuan tidak ditemukan.'; end if;
   v_result:=private.post_economy_transaction(v_source_wallet,v_destination_wallet,v_amount,'bank_reward',
    'Shop giveaway: '||v_product.product_name,'shop-giveaway:'||v_order_id::text,v_actor,
    jsonb_build_object('shop_order_id',v_order_id,'product_key',p_product_key,'giveaway',true,'source_kind',p_source_kind,'source_ref',p_source_ref),null,false);
  end if;
 end if;
 insert into public.caleris_shop_giveaways(order_id,target_user_id,target_member_id,product_key,quantity,source_kind,source_ref,reason,granted_by)
 values(v_order_id,p_target_user_id,v_member_id,p_product_key,p_quantity,p_source_kind,p_source_ref,trim(p_reason),v_actor)
 returning id into v_giveaway_id;
 return jsonb_build_object('giveaway_id',v_giveaway_id,'order_id',v_order_id,'product_key',p_product_key,'quantity',p_quantity,'target_member_id',v_member_id,'status','granted');
end;
$function$;

revoke all on function public.member_get_premium_cosmetics() from public,anon;
grant execute on function public.member_get_premium_cosmetics() to authenticated;
revoke all on function public.member_save_premium_cosmetics(text,text) from public,anon;
grant execute on function public.member_save_premium_cosmetics(text,text) to authenticated;
revoke all on function public.admin_search_shop_giveaway_targets(text) from public,anon;
grant execute on function public.admin_search_shop_giveaway_targets(text) to authenticated;
revoke all on function public.admin_grant_shop_item(uuid,text,integer,text,text,uuid) from public,anon;
grant execute on function public.admin_grant_shop_item(uuid,text,integer,text,text,uuid) to authenticated;

commit;