begin;
create or replace function public.admin_get_shop_catalog()
returns jsonb language plpgsql stable security definer set search_path=''
as $function$
begin if auth.uid() is null or not exists(select 1 from public.site_admins where user_id=auth.uid()) then raise exception 'Akses Admin diperlukan.'; end if;
 return coalesce((select jsonb_agg(to_jsonb(c) order by sort_order) from public.caleris_shop_catalog c),'[]'::jsonb);end;
$function$;
create or replace function public.admin_list_premium_custom_id_requests()
returns jsonb language plpgsql stable security definer set search_path=''
as $function$
begin if auth.uid() is null or not exists(select 1 from public.site_admins where user_id=auth.uid()) then raise exception 'Akses Admin diperlukan.'; end if;
 return coalesce((select jsonb_agg(jsonb_build_object('id',r.id,'member_id',r.member_id,'member_name',m.character_name,'current_member_code',m.member_code,'requested_member_id',r.requested_member_id,'status',r.status,'created_at',r.created_at,'reviewed_at',r.reviewed_at,'rejection_reason',r.rejection_reason) order by r.created_at desc) from public.caleris_premium_custom_id_requests r join public.members m on m.id=r.member_id),'[]'::jsonb);end;
$function$;
create or replace function public.admin_list_shop_orders()
returns jsonb language plpgsql stable security definer set search_path=''
as $function$
begin if auth.uid() is null or not exists(select 1 from public.site_admins where user_id=auth.uid()) then raise exception 'Akses Admin diperlukan.'; end if;
 return coalesce((select jsonb_agg(jsonb_build_object('order_id',o.order_id,'member_name',m.character_name,'product_key',o.product_key,'amount_idr',o.amount_idr,'quantity',o.quantity,'status',o.status,'billing_mode',o.billing_mode,'created_at',o.created_at,'paid_at',o.paid_at) order by o.created_at desc) from public.caleris_shop_orders o join public.members m on m.id=o.buyer_member_id),'[]'::jsonb);end;
$function$;
create or replace function public.member_get_my_custom_id_request()
returns jsonb language plpgsql stable security definer set search_path=''
as $function$
declare v_member_id uuid;
begin if auth.uid() is null then raise exception 'Login diperlukan.'; end if;
 select member_id into v_member_id from public.profiles where user_id=auth.uid();
 if v_member_id is null then raise exception 'Profil member tidak ditemukan.'; end if;
 return coalesce((select jsonb_agg(jsonb_build_object('requested_member_id',requested_member_id,'status',status,'created_at',created_at,'reviewed_at',reviewed_at,'rejection_reason',rejection_reason) order by created_at desc) from public.caleris_premium_custom_id_requests where member_id=v_member_id),'[]'::jsonb);
end;
$function$;
revoke all on function public.admin_get_shop_catalog() from public,anon;
revoke all on function public.admin_list_premium_custom_id_requests() from public,anon;
revoke all on function public.admin_list_shop_orders() from public,anon;
revoke all on function public.member_get_my_custom_id_request() from public,anon;
grant execute on function public.admin_get_shop_catalog() to authenticated;
grant execute on function public.admin_list_premium_custom_id_requests() to authenticated;
grant execute on function public.admin_list_shop_orders() to authenticated;
grant execute on function public.member_get_my_custom_id_request() to authenticated;
commit;