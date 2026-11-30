begin;
create or replace function public.caleris_shop_my_unused_units()
returns jsonb language plpgsql stable security definer set search_path=''
as $function$
declare v_member_id uuid;
begin
 if auth.uid() is null then raise exception 'Login diperlukan.'; end if;
 select member_id into v_member_id from public.profiles where user_id=auth.uid();
 if v_member_id is null then raise exception 'Profil member tidak ditemukan.'; end if;
 return coalesce((select jsonb_agg(jsonb_build_object('id',id,'product_key',product_key,'created_at',created_at)
  order by created_at,id) from public.caleris_shop_inventory_units where member_id=v_member_id and status='unused'),'[]'::jsonb);
end;
$function$;

create or replace function public.member_list_team_development_jobs()
returns jsonb language plpgsql stable security definer set search_path=''
as $function$
declare v_team_id uuid;
begin
 if auth.uid() is null then raise exception 'Login diperlukan.'; end if;
 select m.team_id into v_team_id from public.profiles p join public.members m on m.id=p.member_id
 where p.user_id=auth.uid() and m.role in ('Owner','Principal');
 if v_team_id is null then raise exception 'Akses Team Development tidak tersedia.'; end if;
 return coalesce((select jsonb_agg(jsonb_build_object('id',id,'part_key',part_key,'previous_value',previous_value,
  'new_value',new_value,'point_delta',point_delta,'started_at',started_at,'completes_at',completes_at,'status',status)
  order by started_at desc) from public.caleris_team_development_jobs where team_id=v_team_id and status='running'),'[]'::jsonb);
end;
$function$;

create table if not exists public.caleris_shop_catalog_audit (
 id uuid primary key default gen_random_uuid(),
 product_key text not null references public.caleris_shop_catalog(product_key),
 old_values jsonb not null default '{}'::jsonb,
 new_values jsonb not null default '{}'::jsonb,
 changed_by uuid not null,
 changed_at timestamptz not null default now()
);
alter table public.caleris_shop_catalog_audit enable row level security;
revoke all on public.caleris_shop_catalog_audit from public,anon,authenticated;
grant all on public.caleris_shop_catalog_audit to service_role;

create or replace function public.admin_set_shop_catalog_item(
 p_product_key text,p_price_idr integer,p_is_listed boolean,p_checkout_enabled boolean
) returns jsonb language plpgsql security definer set search_path=''
as $function$
declare v_old public.caleris_shop_catalog%rowtype; v_new public.caleris_shop_catalog%rowtype;
begin
 if auth.uid() is null or not exists(select 1 from public.site_admins where user_id=auth.uid()) then
  raise exception 'Akses Admin diperlukan.';
 end if;
 if p_price_idr is null or p_price_idr<1 then raise exception 'Harga produk tidak valid.'; end if;
 select * into v_old from public.caleris_shop_catalog where product_key=p_product_key for update;
 if not found then raise exception 'Produk Shop tidak ditemukan.'; end if;
 update public.caleris_shop_catalog set price_idr=p_price_idr,is_listed=p_is_listed,
  checkout_enabled=p_checkout_enabled,updated_at=now(),updated_by=auth.uid()
 where product_key=p_product_key returning * into v_new;
 insert into public.caleris_shop_catalog_audit(product_key,old_values,new_values,changed_by)
 values(p_product_key,to_jsonb(v_old),to_jsonb(v_new),auth.uid());
 return jsonb_build_object('product_key',v_new.product_key,'price_idr',v_new.price_idr,
  'is_listed',v_new.is_listed,'checkout_enabled',v_new.checkout_enabled);
end;
$function$;

create or replace function public.member_submit_premium_custom_id(p_requested_member_id text)
returns jsonb language plpgsql security definer set search_path=''
as $function$
declare v_member_id uuid; v_sub public.caleris_premium_subscriptions%rowtype; v_request_id uuid;
 v_value text:=trim(coalesce(p_requested_member_id,''));
begin
 if auth.uid() is null then raise exception 'Login diperlukan.'; end if;
 select member_id into v_member_id from public.profiles where user_id=auth.uid();
 if v_member_id is null then raise exception 'Profil member tidak ditemukan.'; end if;
 if v_value !~ '^[A-Za-z0-9_-]{3,24}$' then raise exception 'Custom Member ID harus 3–24 karakter, hanya huruf, angka, underscore, atau tanda hubung.'; end if;
 if lower(v_value) ~ '(admin|administrator|moderator|system|official|fia|support|caleris)' then
  raise exception 'Custom Member ID menggunakan kata yang dilindungi.';
 end if;
 if exists(select 1 from public.members where lower(member_code)=lower(v_value)) then raise exception 'Custom Member ID sudah digunakan.'; end if;
 select * into v_sub from public.caleris_premium_subscriptions
 where member_id=v_member_id and status='active' and ends_at>now()
 order by ends_at desc limit 1 for update;
 if not found then raise exception 'Pengajuan Custom Member ID memerlukan Premium aktif.'; end if;
 if v_sub.custom_id_request_used then raise exception 'Kesempatan Custom Member ID untuk periode Premium ini sudah digunakan.'; end if;
 insert into public.caleris_premium_custom_id_requests(subscription_id,member_id,requested_member_id)
 values(v_sub.id,v_member_id,v_value) returning id into v_request_id;
 update public.caleris_premium_subscriptions set custom_id_request_used=true where id=v_sub.id;
 return jsonb_build_object('request_id',v_request_id,'status','pending');
end;
$function$;

create or replace function public.admin_review_premium_custom_id(
 p_request_id uuid,p_approve boolean,p_rejection_reason text default null
) returns jsonb language plpgsql security definer set search_path=''
as $function$
declare v_request public.caleris_premium_custom_id_requests%rowtype;
begin
 if auth.uid() is null or not exists(select 1 from public.site_admins where user_id=auth.uid()) then
  raise exception 'Akses Admin diperlukan.';
 end if;
 select * into v_request from public.caleris_premium_custom_id_requests where id=p_request_id for update;
 if not found then raise exception 'Pengajuan Custom Member ID tidak ditemukan.'; end if;
 if v_request.status<>'pending' then raise exception 'Pengajuan sudah diputuskan.'; end if;
 if p_approve then
  if exists(select 1 from public.members where lower(member_code)=lower(v_request.requested_member_id) and id<>v_request.member_id) then
   raise exception 'Custom Member ID sudah digunakan oleh member lain.';
  end if;
  update public.members set member_code=v_request.requested_member_id where id=v_request.member_id;
  update public.caleris_premium_custom_id_requests set status='approved',reviewed_by=auth.uid(),reviewed_at=now(),rejection_reason=null where id=p_request_id;
 else
  update public.caleris_premium_custom_id_requests set status='rejected',reviewed_by=auth.uid(),reviewed_at=now(),
   rejection_reason=nullif(trim(coalesce(p_rejection_reason,'')),'') where id=p_request_id;
 end if;
 return jsonb_build_object('request_id',p_request_id,'status',case when p_approve then 'approved' else 'rejected' end);
end;
$function$;

revoke all on function public.caleris_shop_my_unused_units() from public,anon;
grant execute on function public.caleris_shop_my_unused_units() to authenticated;
revoke all on function public.member_list_team_development_jobs() from public,anon;
grant execute on function public.member_list_team_development_jobs() to authenticated;
revoke all on function public.admin_set_shop_catalog_item(text,integer,boolean,boolean) from public,anon,authenticated;
grant execute on function public.admin_set_shop_catalog_item(text,integer,boolean,boolean) to authenticated;
revoke all on function public.member_submit_premium_custom_id(text) from public,anon;
grant execute on function public.member_submit_premium_custom_id(text) to authenticated;
revoke all on function public.admin_review_premium_custom_id(uuid,boolean,text) from public,anon;
grant execute on function public.admin_review_premium_custom_id(uuid,boolean,text) to authenticated;
commit;