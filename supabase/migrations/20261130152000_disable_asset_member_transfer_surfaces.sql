begin;

-- Retire all member-to-member listing surfaces while preserving audit history.
update public.caleris_asset_market_listings
set status='cancelled',updated_at=now()
where status='active';

revoke all on public.caleris_asset_market_listings from public,anon,authenticated,service_role;
revoke all on function public.caleris_assets_list(uuid,numeric) from public,anon,authenticated,service_role;
revoke all on function public.caleris_assets_cancel_listing(uuid) from public,anon,authenticated,service_role;
revoke all on function public.caleris_assets_buy_listing(uuid,text) from public,anon,authenticated,service_role;

do $disable_asset_transfer$
declare d text;
 old_route text;
 new_route text;
begin
 d:=pg_get_functiondef('private.post_economy_transaction(uuid,uuid,numeric,text,text,text,uuid,jsonb,uuid,boolean)'::regprocedure);
 old_route:='elsif p_event_type=''asset_sale'' and (v_source.account_kind not in (''driver'',''team_owner'',''public_member'') or v_destination.account_kind not in (''driver'',''team_owner'',''public_member'')) then'||chr(10)||'  raise exception ''Rute penjualan aset tidak valid.'';';
 new_route:='elsif p_event_type=''asset_sale'' then'||chr(10)||'  raise exception ''Perdagangan aset antar-member dinonaktifkan.'';';
 if position(old_route in d)=0 then
  if position(new_route in d)>0 then return; end if;
  raise exception 'Asset transfer route changed; refusing to patch.';
 end if;
 d:=replace(d,old_route,new_route);
 execute d;
end
$disable_asset_transfer$;

commit;