begin;
create or replace function public.caleris_shop_prepare_order(
 p_user_id uuid,p_product_key text,p_quantity integer,p_team_id uuid,p_billing_mode text,p_request_key text
) returns jsonb language plpgsql security definer set search_path=''
as $function$
declare v_profile public.profiles%rowtype; v_member public.members%rowtype; v_product public.caleris_shop_catalog%rowtype;
 v_order public.caleris_shop_orders%rowtype; v_amount integer; v_order_id text;
begin
 if p_user_id is null or p_product_key is null or p_request_key is null or length(trim(p_request_key)) not between 8 and 80
  or p_quantity is null or p_quantity not between 1 and 20 then raise exception 'Checkout request tidak valid.'; end if;
 select * into v_profile from public.profiles where user_id=p_user_id;
 if not found or v_profile.member_id is null then raise exception 'Profil member tidak ditemukan.'; end if;
 select * into v_member from public.members where id=v_profile.member_id;
 if not found then raise exception 'Member tidak ditemukan.'; end if;
 select * into v_product from public.caleris_shop_catalog where product_key=p_product_key and is_listed;
 if not found or not v_product.checkout_enabled then raise exception 'Item belum tersedia untuk checkout.'; end if;
 if v_product.category in ('premium','bundle') and p_quantity<>1 then raise exception 'Premium dan bundle hanya dapat dibeli satu unit per order.'; end if;
 if v_product.category in ('personal_cash','team_cash') and p_quantity<>1 then raise exception 'Cash pack hanya dapat dibeli satu unit per order.'; end if;
 if v_product.category='team_cash' then
  if v_member.role<>'Owner' or v_member.team_id is null or p_team_id is distinct from v_member.team_id then raise exception 'Team Cash hanya dapat dibeli oleh Owner untuk tim miliknya.'; end if;
 elsif p_team_id is not null then raise exception 'Target tim tidak diperlukan untuk item ini.'; end if;
 if v_product.category='premium' and coalesce(p_billing_mode,'manual') not in ('manual','auto') then raise exception 'Pilihan perpanjangan Premium tidak valid.'; end if;
 if v_product.category<>'premium' and p_billing_mode is not null then raise exception 'Mode perpanjangan hanya berlaku untuk Premium.'; end if;
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('caleris-shop:'||p_user_id::text,0));
 select * into v_order from public.caleris_shop_orders where request_key=trim(p_request_key);
 if found then
  if v_order.buyer_user_id<>p_user_id or v_order.product_key<>p_product_key or v_order.quantity<>p_quantity then raise exception 'Request key sudah digunakan untuk order berbeda.'; end if;
  return jsonb_build_object('status',v_order.status,'order_id',v_order.order_id,'amount_idr',v_order.amount_idr,'redirect_url',v_order.redirect_url,'buyer_name',v_member.character_name,'product_name',v_product.product_name);
 end if;
 select * into v_order from public.caleris_shop_orders where buyer_user_id=p_user_id and status in ('created','pending') order by created_at desc limit 1 for update;
 if found then raise exception 'Selesaikan atau tunggu transaksi Shop sebelumnya terlebih dahulu.'; end if;
 v_amount:=v_product.price_idr*p_quantity; v_order_id:='CALERIS-SHOP-'||replace(gen_random_uuid()::text,'-','');
 insert into public.caleris_shop_orders(order_id,request_key,buyer_user_id,buyer_member_id,product_key,quantity,team_id,billing_mode,amount_idr)
 values(v_order_id,trim(p_request_key),p_user_id,v_member.id,p_product_key,p_quantity,p_team_id,case when v_product.category='premium' then coalesce(p_billing_mode,'manual') else null end,v_amount)
 returning * into v_order;
 return jsonb_build_object('status','created','order_id',v_order.order_id,'amount_idr',v_order.amount_idr,'product_name',v_product.product_name,'buyer_name',v_member.character_name);
end;
$function$;

create or replace function public.caleris_shop_store_snap_order(p_order_id text,p_snap_token text,p_redirect_url text)
returns jsonb language plpgsql security definer set search_path=''
as $function$
declare v_order public.caleris_shop_orders%rowtype;
begin
 if p_order_id is null or p_snap_token is null or p_redirect_url is null then raise exception 'Sesi pembayaran tidak valid.'; end if;
 update public.caleris_shop_orders set snap_token=p_snap_token,redirect_url=p_redirect_url,status='pending',updated_at=now()
 where order_id=p_order_id and status in ('created','pending') returning * into v_order;
 if not found then select * into v_order from public.caleris_shop_orders where order_id=p_order_id; if not found or v_order.status='paid' then raise exception 'Order tidak dapat diperbarui.'; end if; end if;
 return jsonb_build_object('stored',true,'order_id',v_order.order_id,'status',v_order.status);
end;
$function$;

create or replace function public.caleris_shop_finalize_order(
 p_order_id text,p_transaction_status text,p_gross_amount numeric,p_status_code text,p_fraud_status text,
 p_payment_type text,p_provider_transaction_id text,p_payload jsonb
) returns jsonb language plpgsql security definer set search_path=''
as $function$
declare v_order public.caleris_shop_orders%rowtype; v_product public.caleris_shop_catalog%rowtype;
 v_wallet public.economy_wallet_accounts%rowtype; v_bank public.economy_wallet_accounts%rowtype;
 v_member public.members%rowtype; v_subscription_id uuid; v_start timestamptz; v_amount_eur numeric; v_wallet_kind text; v_status text;
begin
 select * into v_order from public.caleris_shop_orders where order_id=p_order_id for update;
 if not found then raise exception 'Order Shop tidak ditemukan.'; end if;
 if p_gross_amount is distinct from v_order.amount_idr::numeric then raise exception 'Nominal pembayaran tidak cocok.'; end if;
 if v_order.status='paid' then return jsonb_build_object('status','already_paid','order_id',p_order_id); end if;
 if p_transaction_status in ('settlement','capture') then
  if coalesce(p_status_code,'')<>'200' or (p_fraud_status is not null and lower(p_fraud_status)<>'accept') then raise exception 'Pembayaran belum diterima.'; end if;
  select * into v_product from public.caleris_shop_catalog where product_key=v_order.product_key;
  select * into v_member from public.members where id=v_order.buyer_member_id;
  update public.caleris_shop_orders set status='paid',provider_transaction_id=coalesce(p_provider_transaction_id,provider_transaction_id),
   payment_type=p_payment_type,status_code=p_status_code,fraud_status=p_fraud_status,
   provider_payload=case when jsonb_typeof(p_payload)='object' then p_payload else '{}'::jsonb end,paid_at=now(),updated_at=now() where id=v_order.id;
  if v_product.category='multiplier' then
   insert into public.caleris_shop_inventory_units(member_id,product_key,order_id,unit_number)
   select v_order.buyer_member_id,v_order.product_key,v_order.id,n from generate_series(1,v_order.quantity) n
   on conflict(order_id,product_key,unit_number) do nothing;
  elsif v_product.category in ('premium','bundle') then
   select greatest(now(),coalesce(max(ends_at),now())) into v_start from public.caleris_premium_subscriptions where member_id=v_order.buyer_member_id and status='active';
   insert into public.caleris_premium_subscriptions(user_id,member_id,source_order_id,billing_mode,starts_at,ends_at)
   values(v_order.buyer_user_id,v_order.buyer_member_id,v_order.id,case when v_product.category='premium' then coalesce(v_order.billing_mode,'manual') else 'manual' end,v_start,v_start+interval '1 month')
   returning id into v_subscription_id;
  end if;
  if v_product.category in ('personal_cash','team_cash','bundle') then
   v_amount_eur:=coalesce((v_product.fulfillment->>'amount_eur')::numeric,0);
   if v_amount_eur>0 then
    if v_product.category='team_cash' then
     select * into v_wallet from public.economy_wallet_accounts where account_kind='team' and team_id=v_order.team_id and is_active for update;
    else
     v_wallet_kind:=case when v_member.role='Driver' then 'driver' when v_member.role in ('Owner','Principal') then 'team_owner' else 'public_member' end;
     select * into v_wallet from public.economy_wallet_accounts where account_kind=v_wallet_kind and
      (case when v_wallet_kind='public_member' then profile_user_id=v_order.buyer_user_id else member_id=v_order.buyer_member_id end) and is_active for update;
    end if;
    if v_wallet.id is null then raise exception 'Wallet tujuan pembelian Shop tidak ditemukan.'; end if;
    select * into v_bank from public.economy_wallet_accounts where account_kind='vreeo_bank' and is_active order by created_at limit 1 for update;
    if v_bank.id is null then raise exception 'VreeoBank tidak tersedia untuk settlement Shop.'; end if;
    perform private.post_economy_transaction(v_bank.id,v_wallet.id,v_amount_eur,'bank_reward','CALERIS Shop purchase · '||v_product.product_name,
     'caleris-shop:'||v_order.id::text||':cash',v_order.buyer_user_id,
     jsonb_build_object('shop_order_id',v_order.id,'product_key',v_order.product_key,'paid_idr',v_order.amount_idr,'cash_eur',v_amount_eur));
   end if;
  end if;
  return jsonb_build_object('status','paid','order_id',p_order_id,'subscription_id',v_subscription_id);
 end if;
 v_status:=case p_transaction_status when 'pending' then 'pending' when 'expire' then 'expired' when 'cancel' then 'cancelled' when 'deny' then 'denied' else 'failed' end;
 update public.caleris_shop_orders set status=v_status,provider_transaction_id=coalesce(p_provider_transaction_id,provider_transaction_id),
  payment_type=p_payment_type,status_code=p_status_code,fraud_status=p_fraud_status,
  provider_payload=case when jsonb_typeof(p_payload)='object' then p_payload else '{}'::jsonb end,updated_at=now()
 where id=v_order.id and status<>'paid';
 return jsonb_build_object('status',v_status,'order_id',p_order_id);
end;
$function$;

create or replace function public.caleris_shop_my_inventory()
returns jsonb language plpgsql stable security definer set search_path=''
as $function$
declare v_member_id uuid;
begin
 if auth.uid() is null then raise exception 'Login diperlukan.'; end if;
 select member_id into v_member_id from public.profiles where user_id=auth.uid();
 if v_member_id is null then raise exception 'Profil member tidak ditemukan.'; end if;
 return coalesce((select jsonb_agg(jsonb_build_object('product_key',product_key,'owned',owned,'unused',unused,'used',used))
 from (select product_key,count(*) owned,count(*) filter(where status='unused') unused,count(*) filter(where status='consumed') used
 from public.caleris_shop_inventory_units where member_id=v_member_id group by product_key) q),'[]'::jsonb);
end;
$function$;

revoke all on function public.caleris_shop_prepare_order(uuid,text,integer,uuid,text,text) from public,anon,authenticated;
revoke all on function public.caleris_shop_store_snap_order(text,text,text) from public,anon,authenticated;
revoke all on function public.caleris_shop_finalize_order(text,text,numeric,text,text,text,text,jsonb) from public,anon,authenticated;
grant execute on function public.caleris_shop_prepare_order(uuid,text,integer,uuid,text,text) to service_role;
grant execute on function public.caleris_shop_store_snap_order(text,text,text) to service_role;
grant execute on function public.caleris_shop_finalize_order(text,text,numeric,text,text,text,text,jsonb) to service_role;
revoke all on function public.caleris_shop_my_inventory() from public,anon;
grant execute on function public.caleris_shop_my_inventory() to authenticated;
commit;