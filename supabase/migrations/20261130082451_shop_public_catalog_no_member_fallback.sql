begin;
create or replace function public.caleris_premium_my_status()
returns jsonb language plpgsql stable security definer set search_path=''
as $function$
declare v_member_id uuid; v_sub public.caleris_premium_subscriptions%rowtype;
begin
 if auth.uid() is null then raise exception 'Login diperlukan.'; end if;
 select member_id into v_member_id from public.profiles where user_id=auth.uid();
 if v_member_id is null then return jsonb_build_object('is_active',false,'subscription_id',null,'starts_at',null,'ends_at',null,'billing_mode',null,'custom_id_request_available',false); end if;
 select * into v_sub from public.caleris_premium_subscriptions where member_id=v_member_id and status='active' and ends_at>now() order by ends_at desc limit 1;
 return jsonb_build_object('is_active',found,'subscription_id',case when found then v_sub.id else null end,
  'starts_at',case when found then v_sub.starts_at else null end,'ends_at',case when found then v_sub.ends_at else null end,
  'billing_mode',case when found then v_sub.billing_mode else null end,'custom_id_request_available',case when found then not v_sub.custom_id_request_used else false end);
end;
$function$;
create or replace function public.caleris_shop_my_inventory()
returns jsonb language plpgsql stable security definer set search_path=''
as $function$
declare v_member_id uuid;
begin
 if auth.uid() is null then raise exception 'Login diperlukan.'; end if;
 select member_id into v_member_id from public.profiles where user_id=auth.uid();
 if v_member_id is null then return '[]'::jsonb; end if;
 return coalesce((select jsonb_agg(jsonb_build_object('product_key',product_key,'owned',owned,'unused',unused,'used',used))
 from (select product_key,count(*) owned,count(*) filter(where status='unused') unused,count(*) filter(where status='consumed') used
 from public.caleris_shop_inventory_units where member_id=v_member_id group by product_key) q),'[]'::jsonb);
end;
$function$;
create or replace function public.caleris_shop_my_unused_units()
returns jsonb language plpgsql stable security definer set search_path=''
as $function$
declare v_member_id uuid;
begin
 if auth.uid() is null then raise exception 'Login diperlukan.'; end if;
 select member_id into v_member_id from public.profiles where user_id=auth.uid();
 if v_member_id is null then return '[]'::jsonb; end if;
 return coalesce((select jsonb_agg(jsonb_build_object('id',id,'product_key',product_key,'created_at',created_at) order by created_at,id)
 from public.caleris_shop_inventory_units where member_id=v_member_id and status='unused'),'[]'::jsonb);
end;
$function$;
commit;