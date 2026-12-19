begin;
create table if not exists public.caleris_development_reset_bonus_accounts (
 id uuid primary key default gen_random_uuid(),
 asset_type text not null check(asset_type in ('DDP','TDP')),
 member_id uuid references public.members(id) on delete restrict,
 team_id uuid references public.teams(id) on delete restrict,
 balance numeric not null default 0 check(balance>=0),
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now(),
 last_awarded_source_id uuid references public.caleris_ai_stage4_reset_runs(id) on delete restrict,
 check((asset_type='DDP' and member_id is not null and team_id is null) or (asset_type='TDP' and team_id is not null and member_id is null))
);
create unique index if not exists caleris_development_reset_bonus_ddp_unique on public.caleris_development_reset_bonus_accounts(member_id) where asset_type='DDP';
create unique index if not exists caleris_development_reset_bonus_tdp_unique on public.caleris_development_reset_bonus_accounts(team_id) where asset_type='TDP';

create table if not exists public.caleris_development_reset_bonus_ledger (
 id uuid primary key default gen_random_uuid(),
 account_id uuid not null references public.caleris_development_reset_bonus_accounts(id) on delete restrict,
 delta numeric not null check(delta<>0),
 source_type text not null check(source_type in ('global_reset_bonus','attribute_upgrade')),
 source_id uuid,
 idempotency_key text not null unique,
 description text not null,
 metadata jsonb not null default '{}'::jsonb,
 created_by uuid references auth.users(id) on delete set null,
 created_at timestamptz not null default now()
);
alter table public.caleris_development_reset_bonus_accounts enable row level security;
alter table public.caleris_development_reset_bonus_ledger enable row level security;
revoke all on public.caleris_development_reset_bonus_accounts,public.caleris_development_reset_bonus_ledger from public,anon,authenticated;
grant all on public.caleris_development_reset_bonus_accounts,public.caleris_development_reset_bonus_ledger to service_role;

alter table public.caleris_driver_development_history drop constraint if exists caleris_driver_development_history_payment_method_check;
alter table public.caleris_driver_development_history add constraint caleris_driver_development_history_payment_method_check check(payment_method in ('cash','token','reset_bonus'));
alter table public.caleris_team_development_part_history drop constraint if exists caleris_team_development_part_history_payment_method_check;
alter table public.caleris_team_development_part_history add constraint caleris_team_development_part_history_payment_method_check check(payment_method in ('cash','token','reset_bonus'));

create or replace function private.award_development_reset_bonus(
 p_asset_type text,p_member_id uuid,p_team_id uuid,p_amount numeric,p_source_id uuid,
 p_idempotency_key text,p_description text,p_actor_id uuid
) returns uuid language plpgsql security definer set search_path='' as $function$
declare v_account_id uuid;
begin
 if p_amount is null or p_amount<=0 or p_amount<>round(p_amount,2) then return null; end if;
 if p_asset_type='DDP' and p_member_id is not null and p_team_id is null then
  insert into public.caleris_development_reset_bonus_accounts(asset_type,member_id) values('DDP',p_member_id)
  on conflict(member_id) where asset_type='DDP' do nothing;
  select id into v_account_id from public.caleris_development_reset_bonus_accounts where asset_type='DDP' and member_id=p_member_id for update;
 elsif p_asset_type='TDP' and p_team_id is not null and p_member_id is null then
  insert into public.caleris_development_reset_bonus_accounts(asset_type,team_id) values('TDP',p_team_id)
  on conflict(team_id) where asset_type='TDP' do nothing;
  select id into v_account_id from public.caleris_development_reset_bonus_accounts where asset_type='TDP' and team_id=p_team_id for update;
 else raise exception 'Global Reset bonus target is invalid.'; end if;
 if exists(select 1 from public.caleris_development_reset_bonus_ledger where idempotency_key=p_idempotency_key) then return v_account_id; end if;
 insert into public.caleris_development_reset_bonus_ledger(account_id,delta,source_type,source_id,idempotency_key,description,created_by)
 values(v_account_id,p_amount,'global_reset_bonus',p_source_id,p_idempotency_key,p_description,p_actor_id);
 update public.caleris_development_reset_bonus_accounts set balance=balance+p_amount,last_awarded_source_id=p_source_id,updated_at=now() where id=v_account_id;
 return v_account_id;
end;
$function$;
revoke all on function private.award_development_reset_bonus(text,uuid,uuid,numeric,uuid,text,text,uuid) from public,anon,authenticated;
grant execute on function private.award_development_reset_bonus(text,uuid,uuid,numeric,uuid,text,text,uuid) to service_role;

create or replace function public.member_get_development_reset_bonus(p_asset_type text)
returns jsonb language plpgsql security definer set search_path='' as $function$
declare v_user_id uuid:=(select auth.uid());v_member public.members%rowtype;v_balance numeric:=0;
begin
 if v_user_id is null then raise exception 'Sesi login tidak ditemukan.'; end if;
 select m.* into v_member from public.profiles p join public.members m on m.id=p.member_id where p.user_id=v_user_id;
 if not found then raise exception 'Profil member tidak ditemukan.'; end if;
 if p_asset_type='DDP' and v_member.role='Driver' then
  select balance into v_balance from public.caleris_development_reset_bonus_accounts where asset_type='DDP' and member_id=v_member.id;
 elsif p_asset_type='TDP' and v_member.role in ('Owner','Principal') and v_member.team_id is not null then
  select balance into v_balance from public.caleris_development_reset_bonus_accounts where asset_type='TDP' and team_id=v_member.team_id;
 else raise exception 'Akun tidak berhak melihat Global Reset Bonus ini.'; end if;
 return jsonb_build_object('asset_type',p_asset_type,'balance',coalesce(v_balance,0));
end;
$function$;
revoke all on function public.member_get_development_reset_bonus(text) from public,anon;
grant execute on function public.member_get_development_reset_bonus(text) to authenticated,service_role;

create unique index if not exists caleris_announcements_reset_season_unique
 on public.caleris_announcements(season_id,category)
 where category in ('seasonal_reset','global_reset');

CREATE OR REPLACE FUNCTION public.member_upgrade_development_attribute_legacy(p_actor_id uuid, p_scope text, p_attribute_key text, p_new_value numeric, p_payment_method text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
 v_member public.members%rowtype; v_profile public.profiles%rowtype;
 v_old numeric(5,2); v_delta numeric(5,2); v_cash_rate numeric(20,2);
 v_cash_cost numeric(20,2):=0; v_token_cost numeric(20,2):=0;
 v_cash_wallet_id uuid; v_treasury_id uuid; v_dev public.caleris_development_accounts%rowtype; v_bonus public.caleris_development_reset_bonus_accounts%rowtype;
 v_attr_id uuid; v_history_id uuid; v_cash_remaining numeric(20,2); v_token_remaining numeric(20,2);
 v_idempotency text; v_tx jsonb; v_license_tier text; v_team_division text; v_pit_crew_level numeric:=0; v_now timestamptz:=now(); v_bonus_remaining numeric(20,2);
begin
 if p_actor_id is null or p_scope is null or p_scope not in ('team','driver') or p_payment_method is null or p_payment_method not in ('cash','token','reset_bonus') then raise exception 'Data upgrade Development tidak valid.'; end if;
 if p_new_value is null or p_new_value<50 or p_new_value>100 or p_new_value<>round(p_new_value,2) then raise exception 'Nilai atribut harus 50 sampai 100.'; end if;
 select * into v_profile from public.profiles where user_id=p_actor_id;
 if not found or v_profile.member_id is null then raise exception 'Profil member tidak ditemukan.'; end if;
 select * into v_member from public.members where id=v_profile.member_id for update;
 if not found then raise exception 'Member tidak ditemukan.'; end if;
 if p_scope='team' then
  if v_member.role not in ('Owner','Principal') or v_member.team_id is null then raise exception 'Hanya Owner atau Principal tim yang dapat upgrade atribut tim.'; end if;
  select current_value,id into v_old,v_attr_id from public.caleris_team_development_parts where team_id=v_member.team_id and part_key=p_attribute_key for update;
  select lower(regexp_replace(coalesce(t.division_key,''),'[^a-z]','','g')) into v_team_division from public.teams t where t.id=v_member.team_id;
  if v_team_division not in ('premio','zwei') then raise exception 'Divisi tim belum ditetapkan sebagai Caleris Premio atau Caleris Zwei.'; end if;
  select cash_eur_per_point into v_cash_rate from public.caleris_team_development_division_pricing where division_key=v_team_division and part_key=p_attribute_key and is_configured;
 else
  if v_member.role<>'Driver' then raise exception 'Hanya Driver yang dapat upgrade atribut driver.'; end if;
  select current_value,id into v_old,v_attr_id from public.caleris_driver_development_attributes where member_id=v_member.id and attribute_key=p_attribute_key for update;
  select license_tier into v_license_tier from public.caleris_development_license_tier_mapping where license_label=trim(coalesce(v_member.license,'')) and is_active;
  if v_license_tier is null then
   v_license_tier:=case
    when lower(coalesce(v_member.license,'')) like '%super%' then 'super'
    when lower(coalesce(v_member.license,'')) like '%gold%' then 'gold'
    when lower(coalesce(v_member.license,'')) like '%silver%' then 'silver'
    when lower(coalesce(v_member.license,'')) like '%bronze%' then 'bronze'
    else 'bronze'
   end;
  end if;
  select cash_eur_per_point into v_cash_rate from public.caleris_driver_development_tier_pricing where license_tier=v_license_tier and attribute_key=p_attribute_key and is_configured;
 end if;
 if v_attr_id is null then raise exception 'Atribut tidak ditemukan.'; end if;
 if p_new_value<=v_old then raise exception 'Upgrade harus menaikkan nilai atribut.'; end if;
 v_delta:=p_new_value-v_old;
 if v_delta<=0 then raise exception 'Perubahan nilai atribut tidak valid.'; end if;
 if p_payment_method='cash' then
  if v_cash_rate is null or v_cash_rate<=0 then raise exception 'Harga cash atribut belum dikonfigurasi Admin.'; end if;
  
  v_cash_cost:=round(v_delta*v_cash_rate,2);
  if p_scope='team' and p_attribute_key='pit_stop_efficiency' then
    v_pit_crew_level:=least(8,greatest(0,coalesce((private.team_hq_effects_for_team(v_member.team_id)->>'pit_stop_efficiency_bonus')::numeric,0)));
    if v_pit_crew_level>0 then
      v_cash_cost:=round(v_cash_cost*power(0.9::numeric,v_pit_crew_level),2);
    end if;
  end if;
  
  if p_scope='driver' then select id into v_cash_wallet_id from public.economy_wallet_accounts where account_kind='driver' and member_id=v_member.id and is_active for update;
  else select id into v_cash_wallet_id from public.economy_wallet_accounts where account_kind='team' and team_id=v_member.team_id and is_active for update; end if;
  if v_cash_wallet_id is null then raise exception 'Wallet cash untuk Development tidak ditemukan.'; end if;
  select id into v_treasury_id from public.economy_wallet_accounts where account_kind='development_shop' and is_active order by created_at limit 1 for update;
  if v_treasury_id is null then raise exception 'Development Treasury belum tersedia.'; end if;
  v_idempotency:='development-upgrade:'||md5(v_member.id::text||':'||p_scope||':'||p_attribute_key||':'||v_old::text||':'||p_new_value::text||':'||p_payment_method);
  v_tx:=private.post_economy_transaction(v_cash_wallet_id,v_treasury_id,v_cash_cost,'development_upgrade','Development upgrade · '||p_attribute_key,v_idempotency,p_actor_id,
   jsonb_build_object('member_id',v_member.id,'team_id',v_member.team_id,'scope',p_scope,'attribute_key',p_attribute_key,'previous_value',v_old,'new_value',p_new_value,'point_delta',v_delta,'cash_eur_per_point',v_cash_rate,'license_tier',v_license_tier,'team_division',v_team_division));
  select balance into v_cash_remaining from public.economy_wallet_accounts where id=v_cash_wallet_id;
 else
  v_token_cost:=v_delta;
  if p_scope='driver' and v_member.team_id is not null then
    v_token_cost:=greatest(0.01,round(v_delta*(1-least(50,greatest(0,coalesce((private.team_hq_effects_for_team(v_member.team_id)->>'driver_development_efficiency_bonus_percent')::numeric,0)))/100),2));
  elsif p_scope='team' then
    v_token_cost:=greatest(0.01,round(v_delta*(1-least(50,greatest(0,coalesce((private.team_hq_effects_for_team(v_member.team_id)->>'research_efficiency_bonus_percent')::numeric,0)))/100),2));
  end if;
  if p_payment_method='reset_bonus' then
   if p_scope='driver' then
    select * into v_bonus from public.caleris_development_reset_bonus_accounts where asset_type='DDP' and member_id=v_member.id for update;
   else
    select * into v_bonus from public.caleris_development_reset_bonus_accounts where asset_type='TDP' and team_id=v_member.team_id for update;
   end if;
   if v_bonus.id is null then raise exception 'Saldo Global Reset Bonus belum tersedia.'; end if;
   if v_bonus.balance<v_token_cost then raise exception 'Saldo Global Reset Bonus tidak mencukupi.'; end if;
   update public.caleris_development_reset_bonus_accounts set balance=balance-v_token_cost,updated_at=v_now where id=v_bonus.id;
   insert into public.caleris_development_reset_bonus_ledger(account_id,delta,source_type,description,idempotency_key,created_by,metadata)
   values(v_bonus.id,-v_token_cost,'attribute_upgrade',initcap(p_scope)||' Global Reset instant upgrade: '||p_attribute_key,
    'reset-bonus-upgrade:'||p_scope||':'||coalesce(v_bonus.last_awarded_source_id::text,'unscoped')||':'||md5(v_member.id::text||':'||p_attribute_key||':'||v_old::text||':'||p_new_value::text),
    p_actor_id,jsonb_build_object('attribute_key',p_attribute_key,'previous_value',v_old,'new_value',p_new_value,'point_cost',v_token_cost,'payment_method','reset_bonus','instant',true));
   v_bonus_remaining:=v_bonus.balance-v_token_cost;
  else
   if p_scope='driver' then select * into v_dev from public.caleris_development_accounts where asset_type='DDP' and member_id=v_member.id for update;
   else select * into v_dev from public.caleris_development_accounts where asset_type='TDP' and team_id=v_member.team_id for update; end if;
   if v_dev.id is null then raise exception 'Saldo Development Token belum tersedia.'; end if;
   if v_dev.balance<v_token_cost then raise exception 'Saldo token Development tidak mencukupi.'; end if;
   update public.caleris_development_accounts set balance=balance-v_token_cost,updated_at=v_now where id=v_dev.id;
   insert into public.caleris_development_ledger(account_id,delta,source_type,description,idempotency_key,created_by,metadata)
   values(v_dev.id,-v_token_cost,'attribute_upgrade',initcap(p_scope)||' free Development reward: '||p_attribute_key,
    'attribute-upgrade:'||p_scope||':'||md5(v_member.id::text||':'||p_attribute_key||':'||v_old::text||':'||p_new_value::text),
    p_actor_id,jsonb_build_object('attribute_key',p_attribute_key,'previous_value',v_old,'new_value',p_new_value,'point_cost',v_token_cost,'payment_method','token','free_race_reward',true));
   v_token_remaining:=v_dev.balance-v_token_cost;
  end if;
 end if;
 if p_scope='team' then
  update public.caleris_team_development_parts set current_value=p_new_value,updated_at=v_now,updated_by=p_actor_id where id=v_attr_id;
  insert into public.caleris_team_development_part_history(team_id,part_key,previous_value,new_value,tdp_spent,created_by,cash_eur_spent,payment_method)
  values(v_member.team_id,p_attribute_key,v_old,p_new_value,v_token_cost,p_actor_id,v_cash_cost,p_payment_method) returning id into v_history_id;
 else
  update public.caleris_driver_development_attributes set current_value=p_new_value,updated_at=v_now,updated_by=p_actor_id where id=v_attr_id;
  insert into public.caleris_driver_development_history(member_id,attribute_key,previous_value,new_value,ddp_spent,created_by,cash_eur_spent,payment_method)
  values(v_member.id,p_attribute_key,v_old,p_new_value,v_token_cost,p_actor_id,v_cash_cost,p_payment_method) returning id into v_history_id;
 end if;
 return jsonb_build_object('scope',p_scope,'attribute_key',p_attribute_key,'previous_value',v_old,'new_value',p_new_value,'point_delta',v_delta,'payment_method',p_payment_method,'cash_spent',v_cash_cost,'token_spent',case when p_payment_method='reset_bonus' then 0 else v_token_cost end,'reset_bonus_spent',case when p_payment_method='reset_bonus' then v_token_cost else 0 end,'remaining_cash',v_cash_remaining,'remaining_tokens',v_token_remaining,'remaining_reset_bonus',v_bonus_remaining,'instant',p_payment_method='reset_bonus','transaction',v_tx,'history_id',v_history_id);
end;
$function$;

revoke all on function public.member_upgrade_development_attribute_legacy(uuid,text,text,numeric,text) from public,anon;
grant execute on function public.member_upgrade_development_attribute_legacy(uuid,text,text,numeric,text) to authenticated,service_role;

CREATE OR REPLACE FUNCTION public.member_start_team_development_job(p_actor_id uuid, p_attribute_key text, p_new_value numeric, p_payment_method text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
 v_member public.members%rowtype; v_result jsonb; v_history_id uuid; v_job_id uuid;
 v_previous numeric(5,2); v_new numeric(5,2); v_delta numeric(5,2); v_cash numeric(20,2); v_token numeric(20,2);
 v_now timestamptz:=clock_timestamp(); v_due timestamptz;
begin
 if p_actor_id is null then raise exception 'Aktor upgrade tidak valid.'; end if;
 select m.* into v_member from public.profiles p join public.members m on m.id=p.member_id
 where p.user_id=p_actor_id and m.role in ('Owner','Principal') and m.team_id is not null for update of m;
 if not found then raise exception 'Hanya Owner atau Principal tim yang dapat memulai Team Development.'; end if;
 if exists(select 1 from public.caleris_team_development_jobs where team_id=v_member.team_id and part_key=p_attribute_key and status='running') then
  raise exception 'Atribut ini masih memiliki pekerjaan Development yang berjalan.';
 end if;
 v_result:=public.member_upgrade_development_attribute_legacy(p_actor_id,'team',p_attribute_key,p_new_value,p_payment_method);
 if p_payment_method='reset_bonus' then return v_result||jsonb_build_object('status','completed','job_id',null,'duration_hours',0,'completes_at',v_now,'instant',true); end if;
 v_history_id:=nullif(v_result->>'history_id','')::uuid;
 v_previous:=(v_result->>'previous_value')::numeric; v_new:=(v_result->>'new_value')::numeric;
 v_delta:=(v_result->>'point_delta')::numeric; v_cash:=coalesce((v_result->>'cash_spent')::numeric,0);
 v_token:=coalesce((v_result->>'token_spent')::numeric,0);
 if v_history_id is null or v_delta is null or v_delta<=0 then raise exception 'Riwayat upgrade tidak valid.'; end if;
 update public.caleris_team_development_parts set current_value=v_previous,updated_at=v_now,updated_by=p_actor_id
 where team_id=v_member.team_id and part_key=p_attribute_key and current_value=v_new;
 if not found then raise exception 'Atribut berubah saat pekerjaan sedang dibuat.'; end if;
 delete from public.caleris_team_development_part_history where id=v_history_id;
 v_due:=v_now+make_interval(secs=>ceil(v_delta*3*3600)::integer);
 insert into public.caleris_team_development_jobs(team_id,part_key,requested_by,previous_value,new_value,point_delta,
  payment_method,cash_eur_spent,token_spent,started_at,completes_at)
 values(v_member.team_id,p_attribute_key,p_actor_id,v_previous,v_new,v_delta,p_payment_method,v_cash,v_token,v_now,v_due)
 returning id into v_job_id;
 return v_result||jsonb_build_object('status','running','job_id',v_job_id,'duration_hours',v_delta*3,'completes_at',v_due);
end;
$function$;

revoke all on function public.member_start_team_development_job(uuid,text,numeric,text) from public,anon;
grant execute on function public.member_start_team_development_job(uuid,text,numeric,text) to authenticated,service_role;

CREATE OR REPLACE FUNCTION public.admin_run_ai_stage4_season_reset(p_season_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_actor uuid := (select auth.uid());
  v_season public.license_seasons%rowtype;
  v_season_number integer;
  v_mode text;
  v_today date := (now() at time zone 'Asia/Jakarta')::date;
  v_off_season boolean;
  v_run public.caleris_ai_stage4_reset_runs%rowtype;
  v_team record;
  v_driver record;
  v_old numeric;
  v_new numeric;
  v_reduction numeric;
  v_team_count integer := 0;
  v_driver_count integer := 0;
  v_dp_count integer := 0;
  v_member_id uuid;
  v_team_id uuid;
  v_result jsonb;
begin
  if v_actor is null or not exists(select 1 from public.site_admins a where a.user_id=v_actor) then
    raise exception 'Akses Admin diperlukan.';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('ai-stage4-reset:'||p_season_id::text,0));
  select * into v_season from public.license_seasons where id=p_season_id for update;
  if not found then raise exception 'Season tidak ditemukan.'; end if;

  select exists(
    select 1 from public.season_calendar_periods p
    where p.season_id=p_season_id and p.period_type='off_season'
      and v_today between p.starts_on and p.ends_on
  ) into v_off_season;
  if not v_off_season then raise exception 'Season Reset hanya dapat dijalankan pada periode Off Season.'; end if;

  select count(*)::integer into v_season_number
  from public.license_seasons s
  where (s.starts_on,s.created_at,s.id) <= (v_season.starts_on,v_season.created_at,v_season.id);
  if v_season_number < 1 then raise exception 'Nomor season tidak valid.'; end if;
  v_mode := case when mod(v_season_number,5)=0 then 'global' else 'seasonal' end;

  select * into v_run from public.caleris_ai_stage4_reset_runs where season_id=p_season_id;
  if found then
    return coalesce(v_run.result,'{}'::jsonb) || jsonb_build_object('status','completed','idempotent',true);
  end if;

  insert into public.caleris_ai_stage4_reset_runs(season_id,reset_mode,season_number,created_by)
  values(p_season_id,v_mode,v_season_number,v_actor) returning * into v_run;

  for v_team in
    select p.team_id,p.part_key,p.current_value
    from public.caleris_team_development_parts p
    join public.teams t on t.id=p.team_id
    order by p.team_id,p.part_key
    for update of p
  loop
    v_old:=v_team.current_value;
    if v_mode='global' then
      v_new:=50;
    elsif v_old>=55 then
      v_reduction:=5 + floor(random()*6);
      v_new:=greatest(50,v_old-v_reduction);
    else
      continue;
    end if;
    if v_new is distinct from v_old then
      update public.caleris_team_development_parts
      set current_value=v_new,base_value=v_new,updated_at=now(),updated_by=v_actor
      where team_id=v_team.team_id and part_key=v_team.part_key;
      insert into public.caleris_ai_stage4_reset_events(run_id,entity_kind,entity_id,attribute_key,previous_value,new_value)
      values(v_run.id,'team',v_team.team_id,v_team.part_key,v_old,v_new);
    end if;
  end loop;

  for v_driver in
    select a.member_id,a.attribute_key,a.current_value
    from public.caleris_driver_development_attributes a
    join public.members m on m.id=a.member_id and m.role='Driver'
    order by a.member_id,a.attribute_key
    for update of a
  loop
    v_old:=v_driver.current_value;
    if v_mode='global' then
      v_new:=50;
    elsif v_old>=55 then
      v_reduction:=5 + floor(random()*6);
      v_new:=greatest(50,v_old-v_reduction);
    else
      continue;
    end if;
    if v_new is distinct from v_old then
      update public.caleris_driver_development_attributes
      set current_value=v_new,updated_at=now(),updated_by=v_actor
      where member_id=v_driver.member_id and attribute_key=v_driver.attribute_key;
      insert into public.caleris_ai_stage4_reset_events(run_id,entity_kind,entity_id,attribute_key,previous_value,new_value)
      values(v_run.id,'driver',v_driver.member_id,v_driver.attribute_key,v_old,v_new);
    end if;
  end loop;

  select count(distinct entity_id) filter(where entity_kind='team'),
         count(distinct entity_id) filter(where entity_kind='driver')
    into v_team_count,v_driver_count
  from public.caleris_ai_stage4_reset_events where run_id=v_run.id;

  if v_mode='global' then
    for v_team_id in select t.id from public.teams t order by t.id loop
      perform private.award_development_reset_bonus(
        'TDP',null,v_team_id,20,v_run.id,
        'ai-stage4-global-reset:'||p_season_id::text||':team:'||v_team_id::text,
        'Global Reset Season '||v_season_number||' · +20 Development Points',v_actor
      );
      v_dp_count:=v_dp_count+1;
    end loop;
    for v_member_id in
      select m.id from public.members m where m.role='Driver' order by m.id
    loop
      perform private.award_development_reset_bonus(
        'DDP',v_member_id,null,20,v_run.id,
        'ai-stage4-global-reset:'||p_season_id::text||':driver:'||v_member_id::text,
        'Global Reset Season '||v_season_number||' · +20 Development Points',v_actor
      );
      v_dp_count:=v_dp_count+1;
    end loop;
  end if;

  v_result:=jsonb_build_object(
    'status','completed','season_id',p_season_id,'season_number',v_season_number,
    'reset_mode',v_mode,'teams_reset',v_team_count,'drivers_reset',v_driver_count,
    'development_point_accounts_awarded',v_dp_count,'development_points_per_entity',case when v_mode='global' then 20 else 0 end
  );
  update public.caleris_ai_stage4_reset_runs
  set teams_reset=v_team_count,drivers_reset=v_driver_count,
      development_points_awarded=case when v_mode='global' then v_dp_count*20 else 0 end,
      result=v_result
  where id=v_run.id;

  insert into public.caleris_announcements(title,body,category,season_id,is_published,published_at,created_by)
  values(
    case when v_mode='global' then 'Global Reset Season '||v_season_number||' selesai' else 'Seasonal Reset Season '||v_season_number||' selesai' end,
    case when v_mode='global'
      then 'Seluruh atribut Team dan Driver telah dikembalikan ke 50. Setiap entitas menerima 20 Development Points bonus untuk upgrade instan.'
      else 'Seasonal Reset telah selesai. Atribut eligible disesuaikan dengan pengurangan independen 5–10 poin dan minimum 50.'
    end,
    case when v_mode='global' then 'global_reset' else 'seasonal_reset' end,
    p_season_id,true,now(),v_actor
  )
  on conflict do nothing;

  return v_result;
end;
$function$;

revoke all on function public.admin_run_ai_stage4_season_reset(uuid) from public,anon;
grant execute on function public.admin_run_ai_stage4_season_reset(uuid) to authenticated,service_role;

commit;
