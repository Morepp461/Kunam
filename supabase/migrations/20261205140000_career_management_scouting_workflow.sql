-- CALERIS Career Management: authenticated asynchronous Driver Scouting workflow.
-- Reuses the existing Team Wallet -> VreeoBank ledger and existing Data Analytics Center.
begin;

alter table public.economy_transactions
  drop constraint if exists economy_transactions_event_type_check;
alter table public.economy_transactions
  add constraint economy_transactions_event_type_check
  check (event_type = any(array[
    'checkin_reward','prize','bank_reward','sponsor_payout','bank_funding',
    'tax','fine','transfer','admin_adjustment','reversal','payroll',
    'loan_disbursement','loan_repayment','development_upgrade','team_hq_upgrade',
    'merchandise_sale','merchandise_production','contract_compensation',
    'asset_purchase','asset_sale','asset_buyback','driver_scouting'
  ]::text[]));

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
$function$;


create unique index if not exists caleris_scouting_transaction_unique_idx
  on public.caleris_driver_scouting_reports(economy_transaction_id)
  where economy_transaction_id is not null;

create or replace function public.caleris_list_scouting_candidates()
returns jsonb
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_user uuid := (select auth.uid());
  v_member public.members%rowtype;
  v_team_id uuid;
  v_result jsonb;
begin
  if v_user is null then raise exception 'Authentication required.'; end if;
  select m.* into v_member
  from public.profiles p
  join public.members m on m.id=p.member_id
  where p.user_id=v_user;
  if not found or v_member.role<>'Owner' then
    raise exception 'Only Team Owner can access scouting candidates.';
  end if;

  select t.team_id into v_team_id
  from public.caleris_team_owner_tenures t
  where t.owner_member_id=v_member.id and t.ended_at is null
  order by t.started_at desc limit 1;
  if v_team_id is null then raise exception 'Active Team Owner tenure required.'; end if;
  if exists(select 1 from public.caleris_team_inactivity_states s
    where s.team_id=v_team_id and s.status in ('awaiting_compensation','frozen')) then
    raise exception 'Inactive team cannot start scouting.';
  end if;

  select coalesce(jsonb_agg(jsonb_build_object(
    'member_id',m.id,
    'character_name',m.character_name,
    'license',m.license,
    'team_id',m.team_id,
    'team_name',t.name,
    'division_key',t.division_key,
    'is_free_agent',m.team_id is null
  ) order by m.character_name,m.id),'[]'::jsonb)
  into v_result
  from public.members m
  left join public.teams t on t.id=m.team_id
  where m.role='Driver' and m.id<>v_member.id;

  return v_result;
end;
$function$;

create or replace function public.caleris_request_driver_scouting(
  p_target_member_id uuid,
  p_report_depth text,
  p_idempotency_key text
)
returns jsonb
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_user uuid := (select auth.uid());
  v_member public.members%rowtype;
  v_target public.members%rowtype;
  v_team public.teams%rowtype;
  v_team_id uuid;
  v_facility public.caleris_team_hq_facilities%rowtype;
  v_config public.caleris_team_hq_facility_configs%rowtype;
  v_wallet public.economy_wallet_accounts%rowtype;
  v_bank public.economy_wallet_accounts%rowtype;
  v_existing public.economy_transactions%rowtype;
  v_cost numeric(18,2);
  v_hours integer;
  v_slots integer;
  v_active integer;
  v_tx jsonb;
  v_tx_id uuid;
  v_report_id uuid;
  v_report public.caleris_driver_scouting_reports%rowtype;
begin
  if v_user is null then raise exception 'Authentication required.'; end if;
  if p_idempotency_key is null or length(btrim(p_idempotency_key)) not between 8 and 180 then
    raise exception 'Invalid idempotency key.';
  end if;
  if p_report_depth is null or p_report_depth not in ('basic','standard','advanced') then
    raise exception 'Invalid scouting report depth.';
  end if;

  select m.* into v_member
  from public.profiles p
  join public.members m on m.id=p.member_id
  where p.user_id=v_user
  for update of m;
  if not found or v_member.role<>'Owner' then
    raise exception 'Only Team Owner can request scouting.';
  end if;

  select t.team_id into v_team_id
  from public.caleris_team_owner_tenures t
  where t.owner_member_id=v_member.id and t.ended_at is null
  order by t.started_at desc limit 1;
  if v_team_id is null then raise exception 'Active Team Owner tenure required.'; end if;

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('driver-scouting:'||v_team_id::text,0)
  );

  select * into v_team from public.teams where id=v_team_id for update;
  if not found then raise exception 'Team not found.'; end if;
  if exists(select 1 from public.caleris_team_inactivity_states s
    where s.team_id=v_team_id and s.status in ('awaiting_compensation','frozen')) then
    raise exception 'Inactive team cannot start scouting.';
  end if;

  select * into v_target from public.members
  where id=p_target_member_id and role='Driver';
  if not found or v_target.id=v_member.id then raise exception 'Eligible Driver not found.'; end if;

  select * into v_config
  from public.caleris_team_hq_facility_configs
  where facility_key='data_analytics_center' and is_enabled;
  if not found then raise exception 'Data Analytics Center is unavailable.'; end if;

  select * into v_facility
  from public.caleris_team_hq_facilities
  where team_id=v_team_id and facility_key='data_analytics_center'
  for update;
  if not found or v_facility.level<1 then
    raise exception 'Data Analytics Center level 1 is required for scouting.';
  end if;

  if lower(coalesce(v_team.division_key,'')) like '%zwei%' then
    if v_facility.level>v_config.max_level_zwei then raise exception 'Facility level exceeds division limit.'; end if;
  else
    if v_facility.level>v_config.max_level_premio then raise exception 'Facility level exceeds division limit.'; end if;
  end if;

  v_slots:=case
    when v_facility.level between 1 and 2 then 1
    when v_facility.level between 3 and 4 then 2
    when v_facility.level between 5 and 6 then 3
    when v_facility.level between 7 and 8 then 4
    else 0
  end;
  select count(*) into v_active
  from public.caleris_driver_scouting_reports s
  where s.team_id=v_team_id and s.status in ('pending','in_progress');
  if v_active>=v_slots then raise exception 'Active scouting capacity is full.'; end if;

  v_cost:=case p_report_depth
    when 'basic' then 250000
    when 'standard' then 750000
    when 'advanced' then 1500000
  end;
  v_hours:=case p_report_depth
    when 'basic' then 12
    when 'standard' then 24
    when 'advanced' then 48
  end;

  select * into v_wallet
  from public.economy_wallet_accounts
  where account_kind='team' and team_id=v_team_id and is_active
  for update;
  if not found then raise exception 'Team Wallet is unavailable.'; end if;
  select * into v_bank
  from public.economy_wallet_accounts
  where account_kind='vreeo_bank' and is_active
  for update;
  if not found then raise exception 'VreeoBank is unavailable.'; end if;

  select * into v_existing
  from public.economy_transactions
  where idempotency_key=btrim(p_idempotency_key)
  for update;
  if found then
    if v_existing.event_type<>'driver_scouting'
       or v_existing.source_account_id<>v_wallet.id
       or v_existing.destination_account_id<>v_bank.id
       or v_existing.amount<>v_cost
       or v_existing.metadata->>'team_id' is distinct from v_team_id::text
       or v_existing.metadata->>'target_member_id' is distinct from p_target_member_id::text
       or v_existing.metadata->>'report_depth' is distinct from p_report_depth then
      raise exception 'Scouting idempotency key conflict.';
    end if;
    select * into v_report
    from public.caleris_driver_scouting_reports
    where economy_transaction_id=v_existing.id;
    if not found then raise exception 'Existing scouting payment has no linked report; manual review required.'; end if;
    return jsonb_build_object('status','duplicate','report_id',v_report.id,'transaction_id',v_existing.id);
  end if;

  v_tx:=private.post_economy_transaction(
    v_wallet.id,v_bank.id,v_cost,'driver_scouting',
    'Driver scouting: '||initcap(p_report_depth)||' report',
    btrim(p_idempotency_key),v_user,
    jsonb_build_object(
      'purpose','driver_scouting','team_id',v_team_id,
      'target_member_id',p_target_member_id,'report_depth',p_report_depth
    ),
    null,false
  );
  v_tx_id:=nullif(v_tx->>'transaction_id','')::uuid;
  if v_tx_id is null then raise exception 'Scouting payment was not posted.'; end if;

  insert into public.caleris_driver_scouting_reports(
    owner_member_id,team_id,target_member_id,report_depth,status,
    requested_at,starts_at,completes_at,cost_eur,economy_transaction_id
  ) values(
    v_member.id,v_team_id,p_target_member_id,p_report_depth,'pending',
    now(),now(),now()+make_interval(hours=>v_hours),v_cost,v_tx_id
  ) returning id into v_report_id;

  insert into public.caleris_career_management_audit(
    actor_user_id,actor_member_id,entity_type,entity_id,action,after_state
  ) values(
    v_user,v_member.id,'driver_scouting_report',v_report_id,'scouting_requested',
    jsonb_build_object(
      'team_id',v_team_id,'target_member_id',p_target_member_id,
      'report_depth',p_report_depth,'cost_eur',v_cost,
      'completes_at',now()+make_interval(hours=>v_hours),'transaction_id',v_tx_id
    )
  );

  return jsonb_build_object(
    'status','pending','report_id',v_report_id,'transaction_id',v_tx_id,
    'cost_eur',v_cost,'duration_hours',v_hours
  );
end;
$function$;

create or replace function private.build_driver_scouting_report(p_report_id uuid)
returns jsonb
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_report public.caleris_driver_scouting_reports%rowtype;
  v_target public.members%rowtype;
  v_target_team public.teams%rowtype;
  v_owner_team public.teams%rowtype;
  v_attributes jsonb;
  v_recent_results jsonb;
  v_facts jsonb;
  v_estimates jsonb:='{}'::jsonb;
  v_payload jsonb;
  v_round_count integer:=0;
  v_activity_count integer:=0;
  v_finish_count integer:=0;
  v_dnf_count integer:=0;
  v_penalty_count integer:=0;
  v_total_points numeric:=0;
  v_avg_position numeric;
  v_recent_avg numeric;
  v_previous_avg numeric;
  v_position_stddev numeric;
  v_finish_rate numeric:=0;
  v_penalty_free_rate numeric:=0;
  v_performance_index numeric;
  v_latest_result_at timestamptz;
  v_rounds_since_latest integer:=0;
  v_completeness numeric:=0;
  v_sample_size numeric:=0;
  v_recency numeric:=0;
  v_confidence numeric:=0;
  v_available_sections integer:=0;
  v_team_fit jsonb;
  v_personality_estimate jsonb;
begin
  select * into v_report
  from public.caleris_driver_scouting_reports
  where id=p_report_id
  for update;
  if not found then raise exception 'Scouting report not found.'; end if;

  select * into v_target from public.members where id=v_report.target_member_id;
  if not found or v_target.role<>'Driver' then raise exception 'Scouting target is unavailable.'; end if;
  if v_target.team_id is not null then
    select * into v_target_team from public.teams where id=v_target.team_id;
  end if;
  select * into v_owner_team from public.teams where id=v_report.team_id;

  select a.attributes into v_attributes
  from public.caleris_driver_attributes a
  where a.member_id=v_target.id;

  with results as (
    select
      e.id,e.round_id,e.finish_status,e.finishing_position,e.penalty_ms,
      coalesce(rs.points_total,0) as points_total,
      coalesce(r.race_starts_at,r.created_at,e.recorded_at) as result_at,
      r.round_number,s.title as season_title,
      count(*) over(partition by e.round_id) as field_size,
      row_number() over(order by coalesce(r.race_starts_at,r.created_at,e.recorded_at) desc,r.round_number desc,e.id) as rn
    from public.caleris_race_result_entries e
    join public.license_rounds r on r.id=e.round_id
    join public.license_season_divisions d on d.id=r.season_division_id
    join public.license_seasons s on s.id=d.season_id
    left join public.license_round_standings rs on rs.round_id=e.round_id and rs.member_id=e.member_id
    where e.member_id=v_target.id and r.race_lifecycle_status='completed'
  )
  select
    count(*) filter(where rn<=12),
    count(*) filter(where rn<=12 and finish_status='finished'),
    count(*) filter(where rn<=12 and finish_status='dnf'),
    count(*) filter(where rn<=12 and coalesce(penalty_ms,0)>0),
    coalesce(sum(points_total) filter(where rn<=12),0),
    avg(finishing_position) filter(where rn<=12 and finish_status='finished'),
    stddev_samp(finishing_position) filter(where rn<=12 and finish_status='finished'),
    max(result_at),
    avg(finishing_position) filter(where rn between 1 and 3 and finish_status='finished'),
    avg(finishing_position) filter(where rn between 4 and 6 and finish_status='finished'),
    avg(100*(1-(finishing_position-1)::numeric/greatest(1,field_size-1))) filter(where rn<=12 and finish_status='finished')
  into
    v_round_count,v_finish_count,v_dnf_count,v_penalty_count,v_total_points,
    v_avg_position,v_position_stddev,v_latest_result_at,v_recent_avg,v_previous_avg,v_performance_index
  from results;

  select count(*)::integer into v_activity_count
  from public.caleris_career_history_events h
  where h.member_id=v_target.id and h.visibility='public';

  if v_round_count>0 then
    select count(*)::integer into v_rounds_since_latest
    from public.license_rounds r
    where r.race_lifecycle_status='completed'
      and coalesce(r.race_starts_at,r.created_at)>v_latest_result_at;
  end if;

  if v_target.character_name is not null then v_available_sections:=v_available_sections+1; end if;
  if v_target.license is not null then v_available_sections:=v_available_sections+1; end if;
  if v_attributes is not null then v_available_sections:=v_available_sections+1; end if;
  if v_round_count>0 then v_available_sections:=v_available_sections+1; end if;
  if v_total_points>0 or v_round_count>0 then v_available_sections:=v_available_sections+1; end if;
  if v_activity_count>0 then v_available_sections:=v_available_sections+1; end if;

  v_completeness:=round(v_available_sections::numeric/6*100,2);
  v_sample_size:=round(
    50*least(1,v_round_count::numeric/12)
    +50*least(1,v_activity_count::numeric/10),2
  );
  v_recency:=case when v_round_count=0 then 0
    else round(100*greatest(0,1-least(12,v_rounds_since_latest)::numeric/12),2)
  end;
  v_confidence:=round(v_completeness*0.5+v_sample_size*0.25+v_recency*0.25,3);
  v_finish_rate:=case when v_round_count=0 then 0 else round(v_finish_count::numeric/v_round_count*100,2) end;
  v_penalty_free_rate:=case when v_round_count=0 then 0 else round((v_round_count-v_penalty_count)::numeric/v_round_count*100,2) end;

  with results as (
    select
      e.id,e.round_id,e.finish_status,e.finishing_position,e.penalty_ms,
      coalesce(rs.points_total,0) as points_total,
      coalesce(r.race_starts_at,r.created_at,e.recorded_at) as result_at,
      r.round_number,s.title as season_title,
      row_number() over(order by coalesce(r.race_starts_at,r.created_at,e.recorded_at) desc,r.round_number desc,e.id) as rn
    from public.caleris_race_result_entries e
    join public.license_rounds r on r.id=e.round_id
    join public.license_season_divisions d on d.id=r.season_division_id
    join public.license_seasons s on s.id=d.season_id
    left join public.license_round_standings rs on rs.round_id=e.round_id and rs.member_id=e.member_id
    where e.member_id=v_target.id and r.race_lifecycle_status='completed'
  )
  select coalesce(jsonb_agg(jsonb_build_object(
    'season',season_title,'round',round_number,'finish_status',finish_status,
    'finishing_position',finishing_position,'points',points_total,'penalty_ms',penalty_ms,
    'result_at',result_at
  ) order by result_at desc),'[]'::jsonb)
  into v_recent_results from results where rn<=12;

  v_facts:=jsonb_build_object(
    'profile',jsonb_build_object(
      'character_name',v_target.character_name,
      'license',v_target.license,
      'current_team',v_target_team.name,
      'current_division',v_target_team.division_key
    ),
    'attributes',coalesce(v_attributes,'{}'::jsonb),
    'competition',jsonb_build_object(
      'sampled_race_rounds',v_round_count,
      'finishes',v_finish_count,
      'dnf',v_dnf_count,
      'finish_rate_pct',v_finish_rate,
      'average_finish_position',round(v_avg_position,2),
      'total_points',v_total_points,
      'recent_results',v_recent_results
    )
  );

  if v_report.report_depth in ('standard','advanced') then
    v_estimates:=jsonb_build_object(
      'performance_trend',case
        when v_recent_avg is null or v_previous_avg is null then 'insufficient_data'
        when v_recent_avg<v_previous_avg then 'improving'
        when v_recent_avg>v_previous_avg then 'declining'
        else 'stable' end,
      'position_consistency_stddev',round(v_position_stddev,2),
      'career_experience_rounds',(
        select count(distinct e.round_id)::integer
        from public.caleris_race_result_entries e
        join public.license_rounds r on r.id=e.round_id
        where e.member_id=v_target.id and r.race_lifecycle_status='completed'
      ),
      'performance_index_estimate',round(v_performance_index,2),
      'finish_rate_estimate',v_finish_rate
    );
  end if;

  if v_report.report_depth='advanced' then
    v_team_fit:=jsonb_build_object(
      'target_team_division',v_owner_team.division_key,
      'driver_current_division',v_target_team.division_key,
      'division_alignment',case
        when v_target_team.division_key is null then 'unknown'
        when lower(v_target_team.division_key)=lower(v_owner_team.division_key) then 'same_division'
        else 'cross_division' end,
      'classification','estimate'
    );
    v_personality_estimate:=jsonb_build_object(
      'competitiveness',case when v_performance_index is null then null else round(v_performance_index,2) end,
      'discipline',case when v_finish_rate is null then null else v_finish_rate end,
      'professionalism',case when v_penalty_free_rate is null then null else v_penalty_free_rate end,
      'other_traits','unavailable_without_verified_activity_source',
      'classification','estimate_not_personality_profile'
    );
    v_estimates:=v_estimates||jsonb_build_object(
      'team_fit',v_team_fit,
      'personality',v_personality_estimate,
      'professional_tendencies',jsonb_build_object(
        'finish_rate',v_finish_rate,
        'penalty_free_rate',v_penalty_free_rate,
        'classification','estimate'
      )
    );
  end if;

  v_payload:=jsonb_build_object(
    'report_depth',v_report.report_depth,
    'generated_at',now(),
    'confidence_level',v_confidence,
    'confidence_note','Confidence measures source coverage, sample size and recency; it does not measure Driver quality.',
    'facts',v_facts,
    'estimates',v_estimates,
    'privacy_note','Only public identity and official competition records are included. Unavailable or private information is not inferred.'
  );

  update public.caleris_driver_scouting_reports
  set status='completed',confidence_level=v_confidence,
      factual_data=v_facts,estimates=v_estimates,report_payload=v_payload,
      completed_at=now(),updated_at=now()
  where id=p_report_id;

  return v_payload;
end;
$function$;

create or replace function public.caleris_refresh_driver_scouting_reports()
returns jsonb
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_user uuid := (select auth.uid());
  v_member public.members%rowtype;
  v_team_id uuid;
  v_started integer:=0;
  v_completed integer:=0;
  v_report record;
begin
  if v_user is null then raise exception 'Authentication required.'; end if;
  select m.* into v_member
  from public.profiles p join public.members m on m.id=p.member_id
  where p.user_id=v_user;
  if not found or v_member.role<>'Owner' then raise exception 'Only Team Owner can refresh scouting reports.'; end if;
  select t.team_id into v_team_id from public.caleris_team_owner_tenures t
  where t.owner_member_id=v_member.id and t.ended_at is null
  order by t.started_at desc limit 1;
  if v_team_id is null then raise exception 'Active Team Owner tenure required.'; end if;

  update public.caleris_driver_scouting_reports
  set status='in_progress',updated_at=now()
  where team_id=v_team_id and status='pending' and starts_at<=now();
  get diagnostics v_started=row_count;

  for v_report in
    select id from public.caleris_driver_scouting_reports
    where team_id=v_team_id and status='in_progress' and completes_at<=now()
    order by completes_at,id
    for update
  loop
    perform private.build_driver_scouting_report(v_report.id);
    v_completed:=v_completed+1;
  end loop;

  return jsonb_build_object('started_count',v_started,'completed_count',v_completed);
end;
$function$;

create or replace function public.caleris_get_driver_scouting_report(p_report_id uuid)
returns jsonb
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_user uuid := (select auth.uid());
  v_member public.members%rowtype;
  v_team_id uuid;
  v_report public.caleris_driver_scouting_reports%rowtype;
begin
  if v_user is null then raise exception 'Authentication required.'; end if;
  select m.* into v_member
  from public.profiles p join public.members m on m.id=p.member_id
  where p.user_id=v_user;
  if not found or v_member.role<>'Owner' then raise exception 'Only Team Owner can read scouting reports.'; end if;
  select t.team_id into v_team_id from public.caleris_team_owner_tenures t
  where t.owner_member_id=v_member.id and t.ended_at is null
  order by t.started_at desc limit 1;
  if v_team_id is null then raise exception 'Active Team Owner tenure required.'; end if;
  select * into v_report from public.caleris_driver_scouting_reports
  where id=p_report_id and owner_member_id=v_member.id and team_id=v_team_id;
  if not found then raise exception 'Scouting report not found.'; end if;
  if v_report.status<>'completed' then
    return jsonb_build_object(
      'id',v_report.id,'status',v_report.status,'report_depth',v_report.report_depth,
      'requested_at',v_report.requested_at,'completes_at',v_report.completes_at
    );
  end if;
  return v_report.report_payload;
end;
$function$;

revoke all on function public.caleris_list_scouting_candidates() from public,anon;
grant execute on function public.caleris_list_scouting_candidates() to authenticated;
revoke all on function public.caleris_request_driver_scouting(uuid,text,text) from public,anon;
grant execute on function public.caleris_request_driver_scouting(uuid,text,text) to authenticated;
revoke all on function public.caleris_refresh_driver_scouting_reports() from public,anon;
grant execute on function public.caleris_refresh_driver_scouting_reports() to authenticated;
revoke all on function public.caleris_get_driver_scouting_report(uuid) from public,anon;
grant execute on function public.caleris_get_driver_scouting_report(uuid) to authenticated;
revoke all on function private.build_driver_scouting_report(uuid) from public,anon,authenticated;

commit;
