begin;
create or replace function public.caleris_apply_premium_xp_multiplier()
returns trigger language plpgsql security definer set search_path=''
as $function$
declare v_subscription_id uuid;
begin
 if new.amount>0 and new.source_type<>'admin_adjustment' and coalesce((new.metadata->>'premium_multiplier_applied')::boolean,false)=false then
  select id into v_subscription_id from public.caleris_premium_subscriptions where member_id=new.member_id and status='active' and ends_at>now() order by ends_at desc limit 1;
  if v_subscription_id is not null then
   new.amount:=new.amount*2;
   new.metadata:=coalesce(new.metadata,'{}'::jsonb)||jsonb_build_object('premium_multiplier_applied',true,'premium_subscription_id',v_subscription_id,'premium_xp_multiplier',2);
  end if;
 end if;
 return new;
end;
$function$;
drop trigger if exists caleris_premium_xp_multiplier on public.caleris_xp_ledger;
create trigger caleris_premium_xp_multiplier before insert on public.caleris_xp_ledger for each row execute function public.caleris_apply_premium_xp_multiplier();
revoke all on function public.caleris_apply_premium_xp_multiplier() from public,anon,authenticated;
create or replace function public.caleris_refresh_predictive_intelligence_on_change()
returns trigger language plpgsql security definer set search_path=''
as $function$
begin perform public.caleris_refresh_intelligence_snapshot('predictive');return null;end;
$function$;
revoke all on function public.caleris_refresh_predictive_intelligence_on_change() from public,anon,authenticated;
drop trigger if exists caleris_intelligence_economy_prediction_refresh on public.economy_transactions;
create trigger caleris_intelligence_economy_prediction_refresh after insert on public.economy_transactions for each statement execute function public.caleris_refresh_predictive_intelligence_on_change();
drop trigger if exists caleris_intelligence_valuation_prediction_refresh on public.caleris_team_valuations;
create trigger caleris_intelligence_valuation_prediction_refresh after insert or update on public.caleris_team_valuations for each statement execute function public.caleris_refresh_predictive_intelligence_on_change();
drop trigger if exists caleris_intelligence_asset_prediction_refresh on public.caleris_member_assets;
create trigger caleris_intelligence_asset_prediction_refresh after insert or update or delete on public.caleris_member_assets for each statement execute function public.caleris_refresh_predictive_intelligence_on_change();
drop trigger if exists caleris_intelligence_sponsor_prediction_refresh on public.caleris_sponsorship_contracts;
create trigger caleris_intelligence_sponsor_prediction_refresh after insert or update or delete on public.caleris_sponsorship_contracts for each statement execute function public.caleris_refresh_predictive_intelligence_on_change();
commit;