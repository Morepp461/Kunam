begin;
create or replace function private.enforce_shop_giveaway_quantity()
returns trigger language plpgsql set search_path=''
as $function$
declare v_category text;
begin
 select category into v_category from public.caleris_shop_catalog where product_key=new.product_key;
 if v_category in ('premium','bundle') and new.quantity<>1 then
  raise exception 'Premium dan Bundling Mega Pack hanya dapat diberikan satu paket per giveaway. Ulangi pemberian jika diperlukan.';
 end if;
 return new;
end;
$function$;
drop trigger if exists caleris_shop_giveaway_quantity_guard on public.caleris_shop_giveaways;
create trigger caleris_shop_giveaway_quantity_guard before insert on public.caleris_shop_giveaways
for each row execute function private.enforce_shop_giveaway_quantity();
commit;