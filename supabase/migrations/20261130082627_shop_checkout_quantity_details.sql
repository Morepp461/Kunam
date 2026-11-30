begin;
create or replace function public.caleris_shop_prepare_order(p_user_id uuid,p_product_key text,p_quantity integer,p_team_id uuid,p_billing_mode text,p_request_key text)
returns jsonb language plpgsql security definer set search_path=''
as $function$
declare v_config public.caleris_shop_payment_settings%rowtype;v_result jsonb;v_unit_price integer;
begin
 select * into v_config from public.caleris_shop_payment_settings where singleton=true;
 if not coalesce(v_config.is_configured,false) or not coalesce(v_config.webhook_verified,false) then raise exception 'Pembayaran Shop belum diaktifkan oleh Admin.';end if;
 if p_billing_mode='auto' and not coalesce(v_config.recurring_enabled,false) then raise exception 'Auto-renew belum diaktifkan pada akun Midtrans merchant.';end if;
 v_result:=public.caleris_shop_prepare_order_legacy(p_user_id,p_product_key,p_quantity,p_team_id,p_billing_mode,p_request_key);
 select price_idr into v_unit_price from public.caleris_shop_catalog where product_key=p_product_key;
 return v_result||jsonb_build_object('quantity',p_quantity,'unit_price_idr',v_unit_price);
end;
$function$;
revoke all on function public.caleris_shop_prepare_order(uuid,text,integer,uuid,text,text) from public,anon,authenticated;
grant execute on function public.caleris_shop_prepare_order(uuid,text,integer,uuid,text,text) to service_role;
commit;