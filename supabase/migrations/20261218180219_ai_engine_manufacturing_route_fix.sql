-- Allow the existing, explicitly tagged Team engine-manufacturing charge route.
CREATE OR REPLACE FUNCTION private.post_economy_transaction(p_source_account_id uuid, p_destination_account_id uuid, p_amount numeric, p_event_type text, p_description text, p_idempotency_key text, p_actor_id uuid, p_metadata jsonb DEFAULT '{}'::jsonb, p_reversal_of uuid DEFAULT NULL::uuid, p_allow_pending boolean DEFAULT false)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
 v_source public.economy_wallet_accounts%rowtype;
 v_destination public.economy_wallet_accounts%rowtype;
 v_existing public.economy_transactions%rowtype;
 v_original public.economy_transactions%rowtype;
 v_transaction_id uuid;
begin
 if p_amount is null or p_amount<=0 or p_amount>999999999999999999.99 or p_amount<>round(p_amount,2) then raise exception 'Nominal transaksi tidak valid.'; end if;
 if p_source_account_id is null or p_destination_account_id is null or p_source_account_id=p_destination_account_id then raise exception 'Wallet tidak valid.'; end if;
 if p_event_type not in ('checkin_reward','prize','bank_reward','sponsor_payout','bank_funding','tax','fine','transfer','admin_adjustment','reversal','payroll','loan_disbursement','loan_repayment','development_upgrade','team_hq_upgrade','contract_compensation','asset_purchase','asset_sale','asset_buyback','driver_scouting') then raise exception 'Jenis transaksi tidak dikenal.'; end if;
 if p_idempotency_key is null or length(trim(p_idempotency_key)) not between 8 and 180 then raise exception 'Idempotency key tidak valid.'; end if;
 if p_description is null or length(trim(p_description)) not between 1 and 240 then raise exception 'Deskripsi transaksi tidak valid.'; end if;
 if p_metadata is null or jsonb_typeof(p_metadata)<>'object' then raise exception 'Metadata transaksi tidak valid.'; end if;
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_idempotency_key,0));
 select * into v_existing from public.economy_transactions where idempotency_key=p_idempotency_key;
 if found then
  if v_existing.source_account_id<>p_source_account_id or v_existing.destination_account_id<>p_destination_account_id or v_existing.amount<>p_amount or v_existing.event_type<>p_event_type then raise exception 'Idempotency key digunakan transaksi berbeda.'; end if;
  return jsonb_build_object('transaction_id',v_existing.id,'status','duplicate');
 end if;
 if p_event_type='reversal' then
  if p_reversal_of is null then raise exception 'Referensi reversal wajib ada.'; end if;
  select * into v_original from public.economy_transactions where id=p_reversal_of for update;
  if not found or v_original.reversal_of is not null then raise exception 'Transaksi asal tidak valid.'; end if;
  if v_original.source_account_id<>p_destination_account_id or v_original.destination_account_id<>p_source_account_id or v_original.amount<>p_amount then raise exception 'Reversal tidak cocok.'; end if;
 elsif p_reversal_of is not null then raise exception 'Referensi reversal hanya untuk reversal.';
 end if;
 perform 1 from public.economy_wallet_accounts where id in (p_source_account_id,p_destination_account_id) order by id for update;
 select * into v_source from public.economy_wallet_accounts where id=p_source_account_id;
 select * into v_destination from public.economy_wallet_accounts where id=p_destination_account_id;
 if v_source.id is null or v_destination.id is null or not v_source.is_active or not v_destination.is_active then raise exception 'Wallet tidak ditemukan atau nonaktif.'; end if;
 if p_event_type='checkin_reward' and (v_source.account_kind<>'vreeo_bank' or v_destination.account_kind not in ('driver','team_owner','public_member')) then
  raise exception 'Rute reward check-in tidak valid.';
 elsif p_event_type in ('prize','bank_reward') and (v_source.account_kind<>'vreeo_bank' or v_destination.account_kind in ('vreeo_bank','sponsor_source')) then
  raise exception 'Rute reward Bank tidak valid.';
 elsif p_event_type='sponsor_payout' and (v_source.account_kind<>'vreeo_bank' or v_destination.account_kind in ('vreeo_bank','sponsor_source')) then
  raise exception 'Rute sponsor tidak valid.';
 elsif p_event_type='bank_funding' and (v_source.account_kind<>'sponsor_source' or v_destination.account_kind<>'vreeo_bank') then
  raise exception 'Rute funding Bank tidak valid.';
 elsif p_event_type in ('tax','fine') and (v_destination.account_kind<>'vreeo_bank' or v_source.account_kind in ('vreeo_bank','sponsor_source')) then
  raise exception 'Rute pajak/denda tidak valid.';
 elsif p_event_type='transfer' and (v_source.account_kind in ('vreeo_bank','sponsor_source') or v_destination.account_kind in ('vreeo_bank','sponsor_source')) then
  raise exception 'Rute transfer tidak valid.'; elsif p_event_type='asset_purchase' and (v_source.account_kind not in ('driver','team_owner','public_member') or v_destination.account_kind<>'vreeo_bank') then
  raise exception 'Rute pembelian aset tidak valid.';
 elsif p_event_type='asset_sale' then
  raise exception 'Perdagangan aset antar-member dinonaktifkan.';
 elsif p_event_type='asset_buyback' and (v_source.account_kind not in ('driver','team_owner','public_member') or v_destination.account_kind<>'vreeo_bank') then raise exception 'Rute buyback aset tidak valid.';
 elsif p_event_type='admin_adjustment' and not (
  (v_source.account_kind='admin_adjustment_clearing' and v_destination.account_kind in ('driver','team_owner','team'))
  or (v_destination.account_kind='admin_adjustment_clearing' and v_source.account_kind in ('driver','team_owner','team'))
  or (v_source.account_kind='vreeo_bank' and v_destination.account_kind in ('driver','team_owner','team'))
  or (v_source.account_kind='team' and v_destination.account_kind='vreeo_bank'
   and p_metadata->>'engine_manufacturing'='true'
   and (p_metadata ? 'registration_id' or (p_metadata ? 'ai_code' and nullif(p_metadata->>'team_id','')::uuid=v_source.team_id)))
 ) then
  raise exception 'Rute penyesuaian tidak valid.';
 elsif p_event_type='development_upgrade' and (v_source.account_kind not in ('driver','team') or v_destination.account_kind<>'development_shop') then
  raise exception 'Rute pembayaran Development tidak valid.';
 elsif p_event_type='driver_scouting' and (v_source.account_kind<>'team' or v_destination.account_kind<>'vreeo_bank' or v_source.team_id is null or v_source.team_id is distinct from nullif(p_metadata->>'team_id','')::uuid or p_metadata->>'purpose'<>'driver_scouting') then
  raise exception 'Rute pembayaran Driver Scouting tidak valid.';
 elsif p_event_type='team_hq_upgrade' and (v_source.account_kind<>'team' or v_destination.account_kind<>'vreeo_bank' or v_source.team_id is null or v_source.team_id is distinct from nullif(p_metadata->>'team_id','')::uuid) then
  raise exception 'Rute pembayaran Team HQ tidak valid.';
 elsif p_event_type='contract_compensation' and (
  v_source.account_kind<>'team' or v_destination.account_kind<>'driver'
  or v_source.team_id is distinct from nullif(p_metadata->>'team_id','')::uuid
  or v_destination.member_id is distinct from nullif(p_metadata->>'member_id','')::uuid
  or not (
    exists(select 1 from public.caleris_driver_contract_terms t where t.team_id=v_source.team_id and t.member_id=v_destination.member_id and t.status='active')
    or exists(select 1 from public.economy_driver_contracts c where c.team_id=v_source.team_id and c.member_id=v_destination.member_id and c.status in ('active','ended','suspended','pending_registration'))
  )
 ) then
  raise exception 'Rute kompensasi pemutusan kontrak tidak valid.';
 elsif p_event_type='payroll' and (
  v_source.account_kind<>'team' or v_destination.account_kind<>'driver' or not exists(
   select 1 from public.members m where m.id=v_destination.member_id and m.role='Driver'
    and (m.team_id=v_source.team_id or exists(
     select 1 from public.caleris_driver_move_negotiations n
     where n.id=nullif(p_metadata->>'loan_negotiation_id','')::uuid and n.driver_member_id=m.id
      and n.move_type='loan' and n.status in ('loan_active','loan_returned')
      and n.loan_season_id=nullif(p_metadata->>'season_id','')::uuid
      and v_source.team_id in (n.buyer_team_id,n.seller_team_id)
    ))
  )
 ) then raise exception 'Payroll harus berasal dari tim kontrak Driver atau salah satu tim pada Driver Loan aktif/selesai.';
 end if;
 if v_source.balance<p_amount and v_source.account_kind not in ('sponsor_source','admin_adjustment_clearing') and not (p_event_type='sponsor_payout' and v_source.account_kind='vreeo_bank') and p_event_type not in ('tax','fine') then
  if p_allow_pending then return null; end if;
  raise exception 'Saldo sumber tidak mencukupi.';
 end if;
 insert into public.economy_transactions(event_type,source_account_id,destination_account_id,amount,idempotency_key,description,metadata,created_by,reversal_of)
 values(p_event_type,p_source_account_id,p_destination_account_id,p_amount,p_idempotency_key,trim(p_description),p_metadata,p_actor_id,p_reversal_of)
 returning id into v_transaction_id;
 insert into public.economy_entries(transaction_id,account_id,entry_side,amount)
 values(v_transaction_id,p_source_account_id,'outflow',p_amount),(v_transaction_id,p_destination_account_id,'inflow',p_amount);
 update public.economy_wallet_accounts set balance=balance-p_amount,updated_at=now() where id=p_source_account_id;
 update public.economy_wallet_accounts set balance=balance+p_amount,updated_at=now() where id=p_destination_account_id;
 return jsonb_build_object('transaction_id',v_transaction_id,'status','posted');
end;
$function$
;