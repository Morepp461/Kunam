begin;
create table if not exists public.caleris_shop_payment_settings(singleton boolean primary key default true check(singleton),provider text not null default 'midtrans' check(provider='midtrans'),environment text not null default 'sandbox' check(environment in ('sandbox','production')),is_configured boolean not null default false,webhook_verified boolean not null default false,recurring_enabled boolean not null default false,updated_at timestamptz not null default now(),updated_by uuid);
insert into public.caleris_shop_payment_settings(singleton) values(true) on conflict(singleton) do nothing;
alter table public.caleris_shop_payment_settings enable row level security;
revoke all on public.caleris_shop_payment_settings from public,anon,authenticated;
grant all on public.caleris_shop_payment_settings to service_role;
create or replace function public.admin_get_shop_payment_settings()
returns jsonb language plpgsql stable security definer set search_path=''
as $function$
declare v public.caleris_shop_payment_settings%rowtype;
begin if auth.uid() is null or not exists(select 1 from public.site_admins where user_id=auth.uid()) then raise exception 'Akses Admin diperlukan.'; end if;
 select * into v from public.caleris_shop_payment_settings where singleton=true;
 return jsonb_build_object('provider',v.provider,'environment',v.environment,'is_configured',v.is_configured,'webhook_verified',v.webhook_verified,'recurring_enabled',v.recurring_enabled,'updated_at',v.updated_at);end;
$function$;
create or replace function public.admin_set_shop_catalog_item(p_product_key text,p_price_idr integer,p_is_listed boolean,p_checkout_enabled boolean)
returns jsonb language plpgsql security definer set search_path=''
as $function$
declare v_old public.caleris_shop_catalog%rowtype;v_new public.caleris_shop_catalog%rowtype;v_config public.caleris_shop_payment_settings%rowtype;
begin
 if auth.uid() is null or not exists(select 1 from public.site_admins where user_id=auth.uid()) then raise exception 'Akses Admin diperlukan.';end if;
 if p_price_idr is null or p_price_idr<1 then raise exception 'Harga produk tidak valid.';end if;
 select * into v_config from public.caleris_shop_payment_settings where singleton=true;
 if p_checkout_enabled and (not coalesce(v_config.is_configured,false) or not coalesce(v_config.webhook_verified,false)) then raise exception 'Checkout belum dapat diaktifkan sebelum konfigurasi merchant dan webhook Midtrans diverifikasi.';end if;
 select * into v_old from public.caleris_shop_catalog where product_key=p_product_key for update;
 if not found then raise exception 'Produk Shop tidak ditemukan.';end if;
 update public.caleris_shop_catalog set price_idr=p_price_idr,is_listed=p_is_listed,checkout_enabled=p_checkout_enabled,updated_at=now(),updated_by=auth.uid() where product_key=p_product_key returning * into v_new;
 insert into public.caleris_shop_catalog_audit(product_key,old_values,new_values,changed_by) values(p_product_key,to_jsonb(v_old),to_jsonb(v_new),auth.uid());
 return jsonb_build_object('product_key',v_new.product_key,'price_idr',v_new.price_idr,'is_listed',v_new.is_listed,'checkout_enabled',v_new.checkout_enabled);
end;
$function$;
alter function public.caleris_shop_prepare_order(uuid,text,integer,uuid,text,text) rename to caleris_shop_prepare_order_legacy;
create or replace function public.caleris_shop_prepare_order(p_user_id uuid,p_product_key text,p_quantity integer,p_team_id uuid,p_billing_mode text,p_request_key text)
returns jsonb language plpgsql security definer set search_path=''
as $function$
declare v_config public.caleris_shop_payment_settings%rowtype;
begin
 select * into v_config from public.caleris_shop_payment_settings where singleton=true;
 if not coalesce(v_config.is_configured,false) or not coalesce(v_config.webhook_verified,false) then raise exception 'Pembayaran Shop belum diaktifkan oleh Admin.';end if;
 if p_billing_mode='auto' and not coalesce(v_config.recurring_enabled,false) then raise exception 'Auto-renew belum diaktifkan pada akun Midtrans merchant.';end if;
 return public.caleris_shop_prepare_order_legacy(p_user_id,p_product_key,p_quantity,p_team_id,p_billing_mode,p_request_key);
end;
$function$;
revoke all on function public.admin_get_shop_payment_settings() from public,anon;
grant execute on function public.admin_get_shop_payment_settings() to authenticated;
revoke all on function public.caleris_shop_prepare_order(uuid,text,integer,uuid,text,text) from public,anon,authenticated;
grant execute on function public.caleris_shop_prepare_order(uuid,text,integer,uuid,text,text) to service_role;
commit;