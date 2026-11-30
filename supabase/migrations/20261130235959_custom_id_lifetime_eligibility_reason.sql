begin;
create or replace function public.caleris_premium_my_status()
returns jsonb language plpgsql stable security definer set search_path=''
as $function$
declare v_member_id uuid; v_sub public.caleris_premium_subscriptions%rowtype; v_is_admin boolean; v_request_exists boolean;
begin
 if auth.uid() is null then raise exception 'Login diperlukan.'; end if;
 select exists(select 1 from public.site_admins where user_id=auth.uid()) into v_is_admin;
 select member_id into v_member_id from public.profiles where user_id=auth.uid();
 if v_is_admin then
  select exists(select 1 from public.caleris_premium_custom_id_requests r where r.member_id=v_member_id) into v_request_exists;
  return jsonb_build_object(
   'is_active',true,'subscription_id',null,'starts_at',null,'ends_at',null,'billing_mode','lifetime',
   'custom_id_request_available',v_member_id is not null and not v_request_exists,
   'custom_id_request_reason',case
    when v_member_id is null then 'Akun Admin belum terhubung ke record member. Jenis ID yang dapat diubah perlu ditentukan terlebih dahulu.'
    when v_request_exists then 'Pengajuan Custom Member ID lifetime sudah tercatat.'
    else null end,
   'is_lifetime',true,'entitlement_source','site_admin'
  );
 end if;
 if v_member_id is null then raise exception 'Profil member tidak ditemukan.'; end if;
 select * into v_sub from public.caleris_premium_subscriptions
 where member_id=v_member_id and status='active' and ends_at>now()
 order by ends_at desc limit 1;
 return jsonb_build_object(
  'is_active',found,'subscription_id',case when found then v_sub.id else null end,
  'starts_at',case when found then v_sub.starts_at else null end,
  'ends_at',case when found then v_sub.ends_at else null end,
  'billing_mode',case when found then v_sub.billing_mode else null end,
  'custom_id_request_available',case when found then not v_sub.custom_id_request_used else false end,
  'custom_id_request_reason',case when found and v_sub.custom_id_request_used then 'Kesempatan Custom Member ID untuk periode Premium ini sudah digunakan.' else null end,
  'is_lifetime',false,'entitlement_source',case when found then 'subscription' else null end
 );
end;
$function$;
revoke all on function public.caleris_premium_my_status() from public,anon;
grant execute on function public.caleris_premium_my_status() to authenticated;
commit;