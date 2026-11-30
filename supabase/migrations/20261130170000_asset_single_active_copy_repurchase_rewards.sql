begin;

-- One active copy of a catalog item per member. Sold-back history remains intact.
do $guard$
begin
 if exists (
  select 1 from public.caleris_member_assets
  where ownership_status='owned'
  group by member_id,asset_code having count(*)>1
 ) then
  raise exception 'Duplicate active member assets exist; reconcile them before adding the unique index.';
 end if;
end
$guard$;

create unique index if not exists caleris_member_assets_one_active_copy
 on public.caleris_member_assets(member_id,asset_code)
 where ownership_status='owned';

-- Patch the established purchase RPC instead of replacing its ledger/idempotency behavior.
do $patch$
declare
 d text;
 old_decl text;
 new_decl text;
 old_catalog_guard text;
 new_catalog_guard text;
 old_reward text;
 new_reward text;
begin
 d:=pg_get_functiondef('public.caleris_assets_buy(text,text)'::regprocedure);

 old_decl:='v_xp integer; v_rep integer; v_claimed integer:=0;';
 new_decl:='v_xp integer; v_rep integer; v_claimed integer:=0; v_first_claim boolean:=false;';
 if position(old_decl in d)=0 then raise exception 'Asset purchase declaration changed; aborting migration.'; end if;
 d:=replace(d,old_decl,new_decl);

 old_catalog_guard:='if not found then raise exception ''asset_not_available''; end if;';
 new_catalog_guard:=old_catalog_guard||chr(10)||
 ' pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(v_member_id::text||'':''||v_asset.asset_code,0));'||chr(10)||
 ' if exists(select 1 from public.caleris_member_assets where member_id=v_member_id and asset_code=v_asset.asset_code and ownership_status=''owned'') then'||chr(10)||
 '  raise exception ''asset_already_owned'';'||chr(10)||
 ' end if;';
 if position(old_catalog_guard in d)=0 then raise exception 'Asset purchase catalog guard changed; aborting migration.'; end if;
 d:=replace(d,old_catalog_guard,new_catalog_guard);

 old_reward:='insert into public.caleris_asset_reward_claims(member_id,asset_code,first_asset_id,xp_awarded,reputation_awarded)'||chr(10)||
 '  values(v_member_id,v_asset.asset_code,v_asset_id,v_xp,v_rep)'||chr(10)||
 '  on conflict(member_id,asset_code) do nothing;'||chr(10)||
 '  get diagnostics v_claimed=row_count;'||chr(10)||
 '  if v_claimed=1 then';
 new_reward:='insert into public.caleris_asset_reward_claims(member_id,asset_code,first_asset_id,xp_awarded,reputation_awarded,reputation_active)'||chr(10)||
 '  values(v_member_id,v_asset.asset_code,v_asset_id,v_xp,v_rep,true)'||chr(10)||
 '  on conflict(member_id,asset_code) do update set reputation_active=true,updated_at=now()'||chr(10)||
 '   where public.caleris_asset_reward_claims.reputation_active=false'||chr(10)||
 '  returning (xmax=0) into v_first_claim;'||chr(10)||
 '  if v_first_claim then';
 if position(old_reward in d)=0 then raise exception 'Asset reward claim block changed; aborting migration.'; end if;
 d:=replace(d,old_reward,new_reward);

 execute d;
end
$patch$;

comment on index public.caleris_member_assets_one_active_copy is
 'Enforces at most one currently-owned copy of each catalog asset per member; sold-back history can be repurchased.';

commit;