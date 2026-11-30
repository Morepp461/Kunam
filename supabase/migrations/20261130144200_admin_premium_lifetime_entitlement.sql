begin;

-- Site administrators receive Premium permanently without a subscription row.
create or replace function public.caleris_premium_my_status()
returns jsonb
language plpgsql stable security definer set search_path=''
as $function$
declare
 v_member_id uuid;
 v_sub public.caleris_premium_subscriptions%rowtype;
begin
 if auth.uid() is null then raise exception 'Login diperlukan.'; end if;

 if exists(select 1 from public.site_admins where user_id=auth.uid()) then
  return jsonb_build_object(
   'is_active',true,
   'subscription_id',null,
   'starts_at',null,
   'ends_at',null,
   'billing_mode','lifetime',
   'custom_id_request_available',false,
   'is_lifetime',true,
   'entitlement_source','site_admin'
  );
 end if;

 select member_id into v_member_id from public.profiles where user_id=auth.uid();
 if v_member_id is null then raise exception 'Profil member tidak ditemukan.'; end if;
 select * into v_sub from public.caleris_premium_subscriptions
 where member_id=v_member_id and status='active' and ends_at>now()
 order by ends_at desc limit 1;

 return jsonb_build_object(
  'is_active',found,
  'subscription_id',case when found then v_sub.id else null end,
  'starts_at',case when found then v_sub.starts_at else null end,
  'ends_at',case when found then v_sub.ends_at else null end,
  'billing_mode',case when found then v_sub.billing_mode else null end,
  'custom_id_request_available',case when found then not v_sub.custom_id_request_used else false end,
  'is_lifetime',false,
  'entitlement_source',case when found then 'subscription' else null end
 );
end;
$function$;

create or replace function public.caleris_premium_intelligence_overview()
returns jsonb
language plpgsql stable security definer set search_path=''
as $function$
declare v_member_id uuid; v_is_admin boolean;
begin
 if auth.uid() is null then raise exception 'Login diperlukan.'; end if;
 select exists(select 1 from public.site_admins where user_id=auth.uid()) into v_is_admin;
 select member_id into v_member_id from public.profiles where user_id=auth.uid();
 if not v_is_admin and (v_member_id is null or not exists(
  select 1 from public.caleris_premium_subscriptions s
  where s.member_id=v_member_id and s.status='active' and s.ends_at>now()
 )) then raise exception 'CALERIS Intelligence memerlukan Premium aktif.'; end if;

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

create or replace function public.caleris_apply_premium_xp_multiplier()
returns trigger language plpgsql security definer set search_path=''
as $function$
declare v_subscription_id uuid; v_is_admin boolean;
begin
 if new.amount>0
  and new.source_type<>'admin_adjustment'
  and coalesce((new.metadata->>'premium_multiplier_applied')::boolean,false)=false
 then
  select exists(select 1 from public.site_admins where user_id=(
   select p.user_id from public.profiles p where p.member_id=new.member_id limit 1
  )) into v_is_admin;
  if v_is_admin then
   new.amount:=new.amount*2;
   new.metadata:=coalesce(new.metadata,'{}'::jsonb)||jsonb_build_object(
    'premium_multiplier_applied',true,'premium_entitlement_source','site_admin','premium_xp_multiplier',2
   );
  else
   select id into v_subscription_id from public.caleris_premium_subscriptions
   where member_id=new.member_id and status='active' and ends_at>now()
   order by ends_at desc limit 1;
   if v_subscription_id is not null then
    new.amount:=new.amount*2;
    new.metadata:=coalesce(new.metadata,'{}'::jsonb)||jsonb_build_object(
     'premium_multiplier_applied',true,'premium_subscription_id',v_subscription_id,'premium_xp_multiplier',2
    );
   end if;
  end if;
 end if;
 return new;
end;
$function$;

commit;
