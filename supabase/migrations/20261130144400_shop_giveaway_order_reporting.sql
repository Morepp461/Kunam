begin;
create or replace function public.admin_list_shop_orders()
returns jsonb language plpgsql stable security definer set search_path=''
as $function$
begin
 if auth.uid() is null or not exists(select 1 from public.site_admins where user_id=auth.uid()) then raise exception 'Akses Admin diperlukan.'; end if;
 return coalesce((select jsonb_agg(jsonb_build_object(
  'order_id',o.order_id,'member_name',m.character_name,'product_key',o.product_key,
  'amount_idr',case when o.provider_payload->>'source'='admin_giveaway' then 0 else o.amount_idr end,
  'quantity',o.quantity,'status',o.status,'billing_mode',o.billing_mode,
  'created_at',o.created_at,'paid_at',o.paid_at,
  'source',coalesce(o.provider_payload->>'source','payment')
 ) order by o.created_at desc) from public.caleris_shop_orders o
 join public.members m on m.id=o.buyer_member_id),'[]'::jsonb);
end;
$function$;
revoke all on function public.admin_list_shop_orders() from public,anon;
grant execute on function public.admin_list_shop_orders() to authenticated;
commit;