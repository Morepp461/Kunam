begin;

create schema if not exists private;

create table if not exists private.caleris_referral_program_state (
  singleton boolean primary key default true check (singleton),
  started_at timestamptz not null default clock_timestamp()
);
insert into private.caleris_referral_program_state(singleton)
values (true)
on conflict (singleton) do nothing;

create table if not exists public.caleris_referral_codes (
  member_id uuid primary key references public.members(id) on delete cascade,
  code text not null unique,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint caleris_referral_codes_code_format check (code ~ '^[A-Z0-9]{12}$')
);

create table if not exists public.caleris_referrals (
  id uuid primary key default gen_random_uuid(),
  referred_user_id uuid not null unique references auth.users(id) on delete restrict,
  referred_member_id uuid unique references public.members(id) on delete restrict,
  referrer_member_id uuid not null references public.members(id) on delete restrict,
  referral_code text not null,
  status text not null default 'pending'
    check (status in ('pending', 'qualified', 'invalidated')),
  qualification_role text
    check (qualification_role is null or qualification_role in ('Driver', 'Owner')),
  tier_at_qualification text
    check (tier_at_qualification is null or tier_at_qualification in ('Bronze', 'Silver', 'Gold', 'Platinum')),
  referrer_reward_eur numeric(20,2) not null default 0 check (referrer_reward_eur >= 0),
  qualified_at timestamptz,
  qualification_season_id uuid references public.license_seasons(id) on delete set null,
  qualification_period_id uuid references public.season_calendar_periods(id) on delete set null,
  qualification_period_title text,
  risk_status text not null default 'clear' check (risk_status in ('clear', 'review')),
  risk_reason text,
  risk_flagged_at timestamptz,
  risk_flagged_by uuid references auth.users(id) on delete set null,
  shop_bonus_order_id uuid unique references public.caleris_shop_orders(id) on delete restrict,
  shop_bonus_paid_at timestamptz,
  invalidated_at timestamptz,
  invalidated_by uuid references auth.users(id) on delete set null,
  invalidation_reason text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint caleris_referrals_qualified_fields_check check (
    (status <> 'qualified') or
    (referred_member_id is not null and qualification_role is not null and qualified_at is not null)
  ),
  constraint caleris_referrals_invalidation_fields_check check (
    (status <> 'invalidated') or
    (invalidated_at is not null and invalidation_reason is not null)
  )
);

create table if not exists public.caleris_referral_reward_events (
  id uuid primary key default gen_random_uuid(),
  referral_id uuid not null references public.caleris_referrals(id) on delete restrict,
  beneficiary_member_id uuid not null references public.members(id) on delete restrict,
  reward_kind text not null
    check (reward_kind in ('member_qualification', 'referrer_tier', 'shop_purchase', 'reversal')),
  amount_eur numeric(20,2) not null check (amount_eur > 0),
  transaction_id uuid not null unique references public.economy_transactions(id) on delete restrict,
  source_order_id uuid references public.caleris_shop_orders(id) on delete restrict,
  reversal_of_event_id uuid references public.caleris_referral_reward_events(id) on delete restrict,
  status text not null default 'paid' check (status in ('paid', 'reversed')),
  idempotency_key text not null unique,
  created_at timestamptz not null default now(),
  constraint caleris_referral_reward_reversal_kind_check check (
    (reward_kind = 'reversal' and reversal_of_event_id is not null)
    or (reward_kind <> 'reversal' and reversal_of_event_id is null)
  )
);

create unique index if not exists caleris_referral_reward_active_unique
  on public.caleris_referral_reward_events(referral_id, reward_kind, beneficiary_member_id)
  where status = 'paid' and reward_kind <> 'reversal';
create unique index if not exists caleris_referral_reward_reversal_unique
  on public.caleris_referral_reward_events(reversal_of_event_id)
  where reversal_of_event_id is not null;

create table if not exists public.caleris_referral_audit_logs (
  id uuid primary key default gen_random_uuid(),
  referral_id uuid not null references public.caleris_referrals(id) on delete restrict,
  action text not null,
  actor_user_id uuid references auth.users(id) on delete set null,
  reason text,
  previous_values jsonb not null default '{}'::jsonb check (jsonb_typeof(previous_values) = 'object'),
  new_values jsonb not null default '{}'::jsonb check (jsonb_typeof(new_values) = 'object'),
  created_at timestamptz not null default now()
);

create index if not exists caleris_referrals_referrer_status_idx
  on public.caleris_referrals(referrer_member_id, status, qualified_at desc);
create index if not exists caleris_referrals_created_at_idx
  on public.caleris_referrals(created_at desc);
create index if not exists caleris_referral_rewards_beneficiary_idx
  on public.caleris_referral_reward_events(beneficiary_member_id, status, created_at desc);
create index if not exists caleris_referral_audit_referral_idx
  on public.caleris_referral_audit_logs(referral_id, created_at desc);

alter table public.caleris_referral_codes enable row level security;
alter table public.caleris_referrals enable row level security;
alter table public.caleris_referral_reward_events enable row level security;
alter table public.caleris_referral_audit_logs enable row level security;

revoke all on public.caleris_referral_codes from public, anon, authenticated;
revoke all on public.caleris_referrals from public, anon, authenticated;
revoke all on public.caleris_referral_reward_events from public, anon, authenticated;
revoke all on public.caleris_referral_audit_logs from public, anon, authenticated;
grant all on public.caleris_referral_codes to service_role;
grant all on public.caleris_referrals to service_role;
grant all on public.caleris_referral_reward_events to service_role;
grant all on public.caleris_referral_audit_logs to service_role;

create or replace function private.caleris_referral_tier(p_qualified_count integer)
returns text
language sql
immutable
set search_path = ''
as $function$
  select case
    when coalesce(p_qualified_count, 0) >= 20 then 'Platinum'
    when coalesce(p_qualified_count, 0) >= 10 then 'Gold'
    when coalesce(p_qualified_count, 0) >= 5 then 'Silver'
    when coalesce(p_qualified_count, 0) >= 1 then 'Bronze'
    else 'None'
  end;
$function$;

create or replace function private.caleris_referral_tier_reward(p_qualified_count integer)
returns numeric
language sql
immutable
set search_path = ''
as $function$
  select case
    when coalesce(p_qualified_count, 0) >= 20 then 2000000::numeric
    when coalesce(p_qualified_count, 0) >= 10 then 1500000::numeric
    when coalesce(p_qualified_count, 0) >= 5 then 1000000::numeric
    else 500000::numeric
  end;
$function$;

create or replace function private.ensure_caleris_referral_code(p_member_id uuid)
returns text
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_role text;
  v_code text;
begin
  select m.role into v_role
  from public.members m
  where m.id = p_member_id;

  if not found or v_role not in ('Driver', 'Owner', 'FIA') then
    update public.caleris_referral_codes
    set is_active = false, updated_at = now()
    where member_id = p_member_id;
    return null;
  end if;

  select c.code into v_code
  from public.caleris_referral_codes c
  where c.member_id = p_member_id;

  if found then
    update public.caleris_referral_codes
    set is_active = true, updated_at = now()
    where member_id = p_member_id;
    return v_code;
  end if;

  loop
    v_code := upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 12));
    begin
      insert into public.caleris_referral_codes(member_id, code, is_active)
      values (p_member_id, v_code, true);
      return v_code;
    exception when unique_violation then
      if exists (
        select 1 from public.caleris_referral_codes c where c.member_id = p_member_id
      ) then
        select c.code into v_code
        from public.caleris_referral_codes c
        where c.member_id = p_member_id;
        update public.caleris_referral_codes
        set is_active = true, updated_at = now()
        where member_id = p_member_id;
        return v_code;
      end if;
    end;
  end loop;
end;
$function$;

create or replace function private.sync_caleris_referral_code()
returns trigger
language plpgsql
security definer
set search_path = ''
as $function$
begin
  if new.role in ('Driver', 'Owner', 'FIA') then
    perform private.ensure_caleris_referral_code(new.id);
  else
    update public.caleris_referral_codes
    set is_active = false, updated_at = now()
    where member_id = new.id;
  end if;
  return new;
end;
$function$;

drop trigger if exists caleris_referral_code_member_sync on public.members;
create trigger caleris_referral_code_member_sync
after insert or update of role on public.members
for each row execute function private.sync_caleris_referral_code();

do $backfill$
declare
  v_member record;
begin
  for v_member in
    select m.id
    from public.members m
    where m.role in ('Driver', 'Owner', 'FIA')
  loop
    perform private.ensure_caleris_referral_code(v_member.id);
  end loop;
end;
$backfill$;

create or replace function private.caleris_referral_member_wallet(p_member_id uuid)
returns uuid
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_role text;
  v_user_id uuid;
  v_wallet_id uuid;
begin
  select m.role into v_role
  from public.members m
  where m.id = p_member_id;

  if not found then
    raise exception 'Member wallet referral tidak ditemukan.';
  end if;

  select p.user_id into v_user_id
  from public.profiles p
  where p.member_id = p_member_id
  order by p.updated_at desc
  limit 1;

  if v_role = 'Driver' then
    select w.id into v_wallet_id
    from public.economy_wallet_accounts w
    where w.account_kind = 'driver' and w.member_id = p_member_id and w.is_active
    for update;
  elsif v_role = 'Owner' then
    select w.id into v_wallet_id
    from public.economy_wallet_accounts w
    where w.account_kind = 'team_owner' and w.member_id = p_member_id and w.is_active
    for update;
  elsif v_role = 'FIA' then
    select w.id into v_wallet_id
    from public.economy_wallet_accounts w
    where w.account_kind = 'public_member' and w.profile_user_id = v_user_id and w.is_active
    for update;
  else
    raise exception 'Role penerima reward referral tidak memenuhi syarat.';
  end if;

  if v_wallet_id is null then
    raise exception 'Wallet penerima reward referral belum tersedia.';
  end if;

  return v_wallet_id;
end;
$function$;

create or replace function private.caleris_referral_post_reward(
  p_referral_id uuid,
  p_beneficiary_member_id uuid,
  p_reward_kind text,
  p_amount_eur numeric,
  p_source_order_id uuid default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_existing uuid;
  v_wallet_id uuid;
  v_bank_id uuid;
  v_transaction jsonb;
  v_transaction_id uuid;
  v_event_id uuid;
  v_idempotency_key text;
  v_actor_user_id uuid;
begin
  if p_reward_kind not in ('member_qualification', 'referrer_tier', 'shop_purchase') then
    raise exception 'Jenis reward referral tidak valid.';
  end if;
  if p_amount_eur is null or p_amount_eur <= 0 then
    raise exception 'Nominal reward referral tidak valid.';
  end if;

  select e.transaction_id into v_existing
  from public.caleris_referral_reward_events e
  where e.referral_id = p_referral_id
    and e.beneficiary_member_id = p_beneficiary_member_id
    and e.reward_kind = p_reward_kind
    and e.status = 'paid'
  order by e.created_at desc
  limit 1;

  if v_existing is not null then
    return v_existing;
  end if;

  select r.referred_user_id into v_actor_user_id
  from public.caleris_referrals r where r.id = p_referral_id;
  if v_actor_user_id is null then raise exception 'Referral tidak ditemukan untuk reward.'; end if;

  v_wallet_id := private.caleris_referral_member_wallet(p_beneficiary_member_id);

  select w.id into v_bank_id
  from public.economy_wallet_accounts w
  where w.account_kind = 'vreeo_bank' and w.is_active
  order by w.created_at
  limit 1
  for update;

  if v_bank_id is null then
    raise exception 'VreeoBank tidak tersedia untuk reward referral.';
  end if;

  v_event_id := gen_random_uuid();
  v_idempotency_key := 'caleris-referral:' || v_event_id::text;

  v_transaction := private.post_economy_transaction(
    v_bank_id,
    v_wallet_id,
    p_amount_eur,
    'bank_reward',
    case p_reward_kind
      when 'member_qualification' then 'CALERIS Referral · New member qualification'
      when 'referrer_tier' then 'CALERIS Referral · Tier reward'
      else 'CALERIS Referral · Shop purchase bonus'
    end,
    v_idempotency_key,
    v_actor_user_id,
    jsonb_build_object(
      'referral_id', p_referral_id,
      'reward_kind', p_reward_kind,
      'source_order_id', p_source_order_id
    ),
    null,
    false
  );

  v_transaction_id := (v_transaction ->> 'transaction_id')::uuid;

  insert into public.caleris_referral_reward_events(
    id, referral_id, beneficiary_member_id, reward_kind, amount_eur,
    transaction_id, source_order_id, status, idempotency_key
  )
  values (
    v_event_id, p_referral_id, p_beneficiary_member_id, p_reward_kind, p_amount_eur,
    v_transaction_id, p_source_order_id, 'paid', v_idempotency_key
  );

  return v_transaction_id;
end;
$function$;

create or replace function private.caleris_referral_reverse_event(
  p_event_id uuid,
  p_actor_id uuid
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_event public.caleris_referral_reward_events%rowtype;
  v_existing_reversal uuid;
  v_result jsonb;
  v_transaction_id uuid;
  v_event_id uuid;
  v_idempotency_key text;
begin
  select * into v_event
  from public.caleris_referral_reward_events e
  where e.id = p_event_id
  for update;

  if not found then
    raise exception 'Reward event referral tidak ditemukan.';
  end if;
  if v_event.status = 'reversed' then
    return v_event.transaction_id;
  end if;

  select e.transaction_id into v_existing_reversal
  from public.caleris_referral_reward_events e
  where e.reversal_of_event_id = v_event.id
  limit 1;

  if v_existing_reversal is not null then
    update public.caleris_referral_reward_events
    set status = 'reversed'
    where id = v_event.id;
    return v_existing_reversal;
  end if;

  v_result := public.admin_reverse_economy_transaction(v_event.transaction_id, p_actor_id);
  v_transaction_id := (v_result ->> 'transaction_id')::uuid;
  v_event_id := gen_random_uuid();
  v_idempotency_key := 'caleris-referral-reversal:' || v_event.id::text;

  insert into public.caleris_referral_reward_events(
    id, referral_id, beneficiary_member_id, reward_kind, amount_eur,
    transaction_id, source_order_id, reversal_of_event_id, status, idempotency_key
  )
  values (
    v_event_id, v_event.referral_id, v_event.beneficiary_member_id, 'reversal', v_event.amount_eur,
    v_transaction_id, v_event.source_order_id, v_event.id, 'reversed', v_idempotency_key
  );

  update public.caleris_referral_reward_events
  set status = 'reversed'
  where id = v_event.id;

  return v_transaction_id;
end;
$function$;

create or replace function private.caleris_referral_pay_tier(p_referral_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_referral public.caleris_referrals%rowtype;
  v_count integer;
  v_tier text;
  v_reward numeric;
begin
  select * into v_referral
  from public.caleris_referrals r
  where r.id = p_referral_id
  for update;

  if not found or v_referral.status <> 'qualified' then
    return;
  end if;

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('caleris-referral-tier:' || v_referral.referrer_member_id::text, 0)
  );

  select count(*)::integer into v_count
  from public.caleris_referrals r
  where r.referrer_member_id = v_referral.referrer_member_id
    and r.status = 'qualified'
    and r.id <> v_referral.id;

  v_count := v_count + 1;
  v_tier := private.caleris_referral_tier(v_count);
  v_reward := private.caleris_referral_tier_reward(v_count);

  update public.caleris_referrals
  set tier_at_qualification = v_tier,
      referrer_reward_eur = v_reward,
      updated_at = now()
  where id = v_referral.id;

  perform private.caleris_referral_post_reward(
    v_referral.id,
    v_referral.referrer_member_id,
    'referrer_tier',
    v_reward,
    null
  );
end;
$function$;

create or replace function private.caleris_referral_pay_shop(p_referral_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_referral public.caleris_referrals%rowtype;
  v_amount_idr numeric;
begin
  select * into v_referral
  from public.caleris_referrals r
  where r.id = p_referral_id
  for update;

  if not found or v_referral.status = 'invalidated' or v_referral.shop_bonus_order_id is null then
    return;
  end if;

  select o.amount_idr into v_amount_idr
  from public.caleris_shop_orders o
  where o.id = v_referral.shop_bonus_order_id
    and o.status = 'paid';

  if not found or v_amount_idr < 50000 then
    return;
  end if;

  perform private.caleris_referral_post_reward(
    v_referral.id,
    v_referral.referrer_member_id,
    'shop_purchase',
    1000000,
    v_referral.shop_bonus_order_id
  );

  update public.caleris_referrals
  set shop_bonus_paid_at = coalesce(shop_bonus_paid_at, now()),
      updated_at = now()
  where id = v_referral.id;
end;
$function$;

create or replace function private.process_caleris_referral_qualification(
  p_user_id uuid,
  p_member_id uuid
)
returns void
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_member public.members%rowtype;
  v_referral public.caleris_referrals%rowtype;
  v_season_id uuid;
  v_period_id uuid;
  v_period_title text;
begin
  if p_user_id is null or p_member_id is null then
    return;
  end if;

  select * into v_member
  from public.members m
  where m.id = p_member_id;

  if not found or v_member.role not in ('Driver', 'Owner') or v_member.team_id is null then
    return;
  end if;

  if not exists (select 1 from public.teams t where t.id = v_member.team_id) then
    return;
  end if;

  if exists (
    select 1
    from public.caleris_team_inactivity_states s
    where s.team_id = v_member.team_id
      and s.status <> 'active'
  ) then
    return;
  end if;

  select * into v_referral
  from public.caleris_referrals r
  where r.referred_user_id = p_user_id
  for update;

  if not found or v_referral.status <> 'pending' then
    return;
  end if;

  select s.id into v_season_id
  from public.license_seasons s
  where s.status = 'active'
  order by s.starts_on desc, s.created_at desc
  limit 1;

  if v_season_id is not null then
    select p.id, p.title into v_period_id, v_period_title
    from public.season_calendar_periods p
    where p.season_id = v_season_id
      and (now() at time zone 'Asia/Jakarta')::date between p.starts_on and p.ends_on
    order by p.sort_order desc
    limit 1;
  end if;

  update public.caleris_referrals
  set referred_member_id = p_member_id,
      qualification_role = v_member.role,
      status = 'qualified',
      qualified_at = now(),
      qualification_season_id = v_season_id,
      qualification_period_id = v_period_id,
      qualification_period_title = v_period_title,
      updated_at = now()
  where id = v_referral.id;

  perform private.caleris_referral_post_reward(
    v_referral.id,
    p_member_id,
    'member_qualification',
    2500000,
    null
  );

  perform private.caleris_referral_pay_tier(v_referral.id);
  perform private.caleris_referral_pay_shop(v_referral.id);

  insert into public.caleris_referral_audit_logs(
    referral_id, action, actor_user_id, new_values
  )
  values (
    v_referral.id,
    'qualified',
    auth.uid(),
    jsonb_build_object('member_id', p_member_id, 'role', v_member.role, 'team_id', v_member.team_id)
  );
end;
$function$;

create or replace function private.caleris_referral_qualification_from_member()
returns trigger
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_user_id uuid;
begin
  select p.user_id into v_user_id
  from public.profiles p
  where p.member_id = new.id
  order by p.updated_at desc
  limit 1;

  if v_user_id is not null then
    perform private.process_caleris_referral_qualification(v_user_id, new.id);
  end if;

  return new;
end;
$function$;

create or replace function private.caleris_referral_qualification_from_profile()
returns trigger
language plpgsql
security definer
set search_path = ''
as $function$
begin
  if new.member_id is not null and new.member_id is distinct from old.member_id then
    perform private.process_caleris_referral_qualification(new.user_id, new.member_id);
  end if;
  return new;
end;
$function$;

drop trigger if exists caleris_referral_qualification_member_sync on public.members;
create trigger caleris_referral_qualification_member_sync
after insert or update of role, team_id on public.members
for each row execute function private.caleris_referral_qualification_from_member();

drop trigger if exists caleris_referral_qualification_profile_sync on public.profiles;
create trigger caleris_referral_qualification_profile_sync
after update of member_id on public.profiles
for each row execute function private.caleris_referral_qualification_from_profile();

create or replace function private.process_caleris_referral_shop_bonus(p_order_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_order public.caleris_shop_orders%rowtype;
  v_referral public.caleris_referrals%rowtype;
begin
  select * into v_order
  from public.caleris_shop_orders o
  where o.id = p_order_id
  for update;

  if not found or v_order.status <> 'paid' or v_order.amount_idr < 50000 then
    return;
  end if;

  select * into v_referral
  from public.caleris_referrals r
  where r.referred_user_id = v_order.buyer_user_id
    and r.status <> 'invalidated'
  for update;

  if not found then
    return;
  end if;

  if v_referral.shop_bonus_order_id is null then
    update public.caleris_referrals
    set shop_bonus_order_id = v_order.id,
        updated_at = now()
    where id = v_referral.id
    returning * into v_referral;

    insert into public.caleris_referral_audit_logs(
      referral_id, action, actor_user_id, new_values
    )
    values (
      v_referral.id,
      'shop_purchase_qualified',
      v_order.buyer_user_id,
      jsonb_build_object('shop_order_id', v_order.id, 'amount_idr', v_order.amount_idr)
    );
  end if;

  perform private.caleris_referral_pay_shop(v_referral.id);
end;
$function$;

create or replace function public.caleris_referral_capture(p_referral_code text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_user_id uuid := auth.uid();
  v_user_created_at timestamptz;
  v_program_started_at timestamptz;
  v_member_id uuid;
  v_referrer_member_id uuid;
  v_referrer_user_id uuid;
  v_existing public.caleris_referrals%rowtype;
  v_referral_id uuid;
  v_code text := upper(btrim(coalesce(p_referral_code, '')));
begin
  if v_user_id is null then
    raise exception 'Login diperlukan untuk menggunakan referral.';
  end if;
  if v_code !~ '^[A-Z0-9]{12}$' then
    raise exception 'Kode referral tidak valid.';
  end if;

  select u.created_at into v_user_created_at
  from auth.users u
  where u.id = v_user_id;

  select s.started_at into v_program_started_at
  from private.caleris_referral_program_state s
  where s.singleton = true;

  if v_user_created_at is null or v_program_started_at is null or v_user_created_at < v_program_started_at then
    raise exception 'Referral hanya tersedia untuk akun baru setelah program dimulai.';
  end if;

  select p.member_id into v_member_id
  from public.profiles p
  where p.user_id = v_user_id;

  if v_member_id is not null then
    raise exception 'Referral hanya dapat ditetapkan sebelum role member aktif.';
  end if;

  select c.member_id into v_referrer_member_id
  from public.caleris_referral_codes c
  where c.code = v_code and c.is_active = true;

  if v_referrer_member_id is null then
    raise exception 'Kode referral tidak ditemukan atau tidak aktif.';
  end if;

  select p.user_id into v_referrer_user_id
  from public.profiles p
  where p.member_id = v_referrer_member_id
  order by p.updated_at desc
  limit 1;

  if v_referrer_user_id is null or v_referrer_user_id = v_user_id then
    raise exception 'Referral diri sendiri tidak diperbolehkan.';
  end if;

  select * into v_existing
  from public.caleris_referrals r
  where r.referred_user_id = v_user_id
  for update;

  if found then
    if v_existing.referrer_member_id = v_referrer_member_id then
      return jsonb_build_object('ok', true, 'status', v_existing.status, 'already_captured', true);
    end if;
    raise exception 'Referrer sudah terkunci dan tidak dapat diganti.';
  end if;

  insert into public.caleris_referrals(
    referred_user_id, referrer_member_id, referral_code, status
  )
  values (
    v_user_id, v_referrer_member_id, v_code, 'pending'
  )
  returning id into v_referral_id;

  insert into public.caleris_referral_audit_logs(
    referral_id, action, actor_user_id, new_values
  )
  values (
    v_referral_id,
    'captured',
    v_user_id,
    jsonb_build_object('referrer_member_id', v_referrer_member_id, 'referral_code', v_code)
  );

  return jsonb_build_object('ok', true, 'status', 'pending', 'referral_id', v_referral_id);
end;
$function$;

create or replace function public.caleris_referral_my_dashboard()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $function$
declare
  v_user_id uuid := auth.uid();
  v_member_id uuid;
  v_role text;
  v_code text;
  v_count integer;
  v_pending integer;
  v_tier text;
  v_referrals jsonb;
  v_rewards numeric;
  v_shop_count integer;
  v_my_referral jsonb;
  v_member_reward numeric;
begin
  if v_user_id is null then
    raise exception 'Login diperlukan.';
  end if;

  select p.member_id into v_member_id
  from public.profiles p
  where p.user_id = v_user_id;

  select m.role into v_role
  from public.members m
  where m.id = v_member_id;

  select jsonb_build_object(
    'status', r.status,
    'referrer_name', coalesce(m.character_name, p.web_nickname, 'Member'),
    'referrer_role', m.role,
    'qualification_role', r.qualification_role,
    'qualified_at', r.qualified_at,
    'member_reward_paid', exists (
      select 1 from public.caleris_referral_reward_events e
      where e.referral_id = r.id
        and e.reward_kind = 'member_qualification'
        and e.status = 'paid'
    )
  ) into v_my_referral
  from public.caleris_referrals r
  left join public.members m on m.id = r.referrer_member_id
  left join public.profiles p on p.member_id = r.referrer_member_id
  where r.referred_user_id = v_user_id;

  select coalesce(sum(e.amount_eur), 0) into v_member_reward
  from public.caleris_referral_reward_events e
  join public.caleris_referrals r on r.id = e.referral_id
  where r.referred_user_id = v_user_id
    and e.reward_kind = 'member_qualification'
    and e.status = 'paid';

  if v_member_id is null or v_role not in ('Driver', 'Owner', 'FIA') then
    return jsonb_build_object(
      'eligible', false,
      'role', v_role,
      'my_referral', v_my_referral,
      'member_reward_eur', v_member_reward
    );
  end if;

  select c.code into v_code
  from public.caleris_referral_codes c
  where c.member_id = v_member_id and c.is_active = true;

  v_count := (
    select count(*)::integer
    from public.caleris_referrals r
    where r.referrer_member_id = v_member_id and r.status = 'qualified'
  );
  v_pending := (
    select count(*)::integer
    from public.caleris_referrals r
    where r.referrer_member_id = v_member_id and r.status = 'pending'
  );
  v_tier := private.caleris_referral_tier(v_count);

  select coalesce(sum(e.amount_eur), 0) into v_rewards
  from public.caleris_referral_reward_events e
  where e.beneficiary_member_id = v_member_id
    and e.status = 'paid'
    and e.reward_kind in ('referrer_tier', 'shop_purchase');

  select count(*)::integer into v_shop_count
  from public.caleris_referral_reward_events e
  where e.beneficiary_member_id = v_member_id
    and e.status = 'paid'
    and e.reward_kind = 'shop_purchase';

  select coalesce(jsonb_agg(q.item order by q.created_at desc), '[]'::jsonb)
  into v_referrals
  from (
    select
      jsonb_build_object(
        'id', r.id,
        'status', r.status,
        'qualification_role', r.qualification_role,
        'qualification_season_id', r.qualification_season_id,
        'qualification_season_title', qs.title,
        'qualification_period_title', r.qualification_period_title,
        'risk_status', r.risk_status,
        'risk_reason', r.risk_reason,
        'tier_at_qualification', r.tier_at_qualification,
        'referrer_reward_eur', r.referrer_reward_eur,
        'qualified_at', r.qualified_at,
        'created_at', r.created_at,
        'shop_bonus_paid', exists (
          select 1 from public.caleris_referral_reward_events e
          where e.referral_id = r.id and e.reward_kind = 'shop_purchase' and e.status = 'paid'
        )
      ) as item,
      r.created_at
    from public.caleris_referrals r
    where r.referrer_member_id = v_member_id
    order by r.created_at desc
    limit 100
  ) q;

  return jsonb_build_object(
    'eligible', true,
    'role', v_role,
    'my_referral', v_my_referral,
    'member_reward_eur', v_member_reward,
    'referral_code', v_code,
    'qualified_referrals', v_count,
    'pending_referrals', v_pending,
    'current_tier', v_tier,
    'total_referrer_rewards_eur', v_rewards,
    'shop_bonus_count', v_shop_count,
    'referrals', v_referrals
  );
end;
$function$;

create or replace function public.caleris_referral_admin_list()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $function$
declare
  v_referrals jsonb;
  v_referrers jsonb;
  v_audit jsonb;
  v_stats jsonb;
  v_role_stats jsonb;
  v_season_stats jsonb;
  v_period_stats jsonb;
  v_month_stats jsonb;
begin
  if auth.uid() is null or not exists (
    select 1 from public.site_admins a where a.user_id = auth.uid()
  ) then
    raise exception 'Akses Admin diperlukan.';
  end if;

  select coalesce(jsonb_agg(q.item order by q.created_at desc), '[]'::jsonb)
  into v_referrals
  from (
    select
      jsonb_build_object(
        'id', r.id,
        'status', r.status,
        'referral_code', r.referral_code,
        'created_at', r.created_at,
        'qualified_at', r.qualified_at,
        'qualification_role', r.qualification_role,
        'tier_at_qualification', r.tier_at_qualification,
        'referrer_reward_eur', r.referrer_reward_eur,
        'shop_bonus_paid_at', r.shop_bonus_paid_at,
        'invalidated_at', r.invalidated_at,
        'invalidation_reason', r.invalidation_reason,
        'referrer_member_id', r.referrer_member_id,
        'referrer_name', coalesce(rm.character_name, rp.web_nickname, 'Member'),
        'referrer_role', rm.role,
        'referrer_member_code', rm.member_code,
        'referred_user_id', r.referred_user_id,
        'referred_member_id', r.referred_member_id,
        'referred_name', coalesce(tm.character_name, tp.web_nickname, 'New member'),
        'referred_role', tm.role,
        'referred_member_code', tm.member_code
      ) as item,
      r.created_at
    from public.caleris_referrals r
    left join public.members rm on rm.id = r.referrer_member_id
    left join public.profiles rp on rp.member_id = r.referrer_member_id
    left join public.members tm on tm.id = r.referred_member_id
    left join public.profiles tp on tp.user_id = r.referred_user_id
    left join public.license_seasons qs on qs.id = r.qualification_season_id
    order by r.created_at desc
    limit 500
  ) q;

  select coalesce(jsonb_agg(jsonb_build_object(
    'member_id', m.id,
    'member_name', m.character_name,
    'member_role', m.role,
    'member_code', m.member_code,
    'referral_code', c.code
  ) order by m.character_name), '[]'::jsonb)
  into v_referrers
  from public.caleris_referral_codes c
  join public.members m on m.id = c.member_id
  where c.is_active = true and m.role in ('Driver', 'Owner', 'FIA');

  select coalesce(jsonb_agg(q.item order by q.created_at desc), '[]'::jsonb)
  into v_audit
  from (
    select
      jsonb_build_object(
        'id', a.id,
        'referral_id', a.referral_id,
        'action', a.action,
        'actor_user_id', a.actor_user_id,
        'reason', a.reason,
        'previous_values', a.previous_values,
        'new_values', a.new_values,
        'created_at', a.created_at
      ) as item,
      a.created_at
    from public.caleris_referral_audit_logs a
    order by a.created_at desc
    limit 200
  ) q;

  select jsonb_build_object(
    'total', count(*),
    'pending', count(*) filter (where r.status = 'pending'),
    'qualified', count(*) filter (where r.status = 'qualified'),
    'invalidated', count(*) filter (where r.status = 'invalidated'),
    'review_required', count(*) filter (where r.risk_status = 'review'),
    'shop_bonus_count', (select count(*) from public.caleris_referral_reward_events e where e.reward_kind = 'shop_purchase' and e.status = 'paid'),
    'shop_bonus_total_eur', coalesce((select sum(e.amount_eur) from public.caleris_referral_reward_events e where e.reward_kind = 'shop_purchase' and e.status = 'paid'), 0),
    'member_rewards_eur', coalesce((
      select sum(e.amount_eur) from public.caleris_referral_reward_events e
      where e.reward_kind = 'member_qualification' and e.status = 'paid'
    ), 0),
    'referrer_rewards_eur', coalesce((
      select sum(e.amount_eur) from public.caleris_referral_reward_events e
      where e.reward_kind in ('referrer_tier', 'shop_purchase') and e.status = 'paid'
    ), 0)
  )
  into v_stats
  from public.caleris_referrals r;

  select coalesce(jsonb_agg(jsonb_build_object('role', q.role, 'count', q.total) order by q.role), '[]'::jsonb)
  into v_role_stats
  from (
    select r.qualification_role as role, count(*)::integer as total
    from public.caleris_referrals r
    where r.status = 'qualified'
    group by r.qualification_role
  ) q;

  select coalesce(jsonb_agg(jsonb_build_object(
    'season_id', q.season_id,
    'season', coalesce(s.title, 'Belum tercatat'),
    'count', q.total
  ) order by s.starts_on desc nulls last), '[]'::jsonb)
  into v_season_stats
  from (
    select r.qualification_season_id as season_id, count(*)::integer as total
    from public.caleris_referrals r
    where r.status = 'qualified'
    group by r.qualification_season_id
  ) q
  left join public.license_seasons s on s.id = q.season_id;

  select coalesce(jsonb_agg(jsonb_build_object(
    'period', coalesce(q.period_title, 'Belum tercatat'),
    'count', q.total
  ) order by q.period_title), '[]'::jsonb)
  into v_period_stats
  from (
    select r.qualification_period_title as period_title, count(*)::integer as total
    from public.caleris_referrals r
    where r.status = 'qualified'
    group by r.qualification_period_title
  ) q;

  select coalesce(jsonb_agg(jsonb_build_object('month', q.month, 'count', q.total) order by q.month desc), '[]'::jsonb)
  into v_month_stats
  from (
    select to_char(date_trunc('month', r.qualified_at), 'YYYY-MM') as month, count(*)::integer as total
    from public.caleris_referrals r
    where r.status = 'qualified'
    group by date_trunc('month', r.qualified_at)
    order by date_trunc('month', r.qualified_at) desc
    limit 24
  ) q;

  return jsonb_build_object(
    'referrals', v_referrals,
    'eligible_referrers', v_referrers,
    'audit_logs', v_audit,
    'stats', v_stats || jsonb_build_object(
      'qualification_by_role', v_role_stats,
      'qualification_by_season', v_season_stats,
      'qualification_by_period', v_period_stats,
      'qualification_by_month', v_month_stats
    )
  );
end;
$function$;

create or replace function public.caleris_referral_admin_reassign(
  p_referral_id uuid,
  p_new_referrer_member_id uuid,
  p_reason text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_actor uuid := auth.uid();
  v_referral public.caleris_referrals%rowtype;
  v_new_referrer_role text;
  v_old_referrer uuid;
  v_event record;
begin
  if v_actor is null or not exists (
    select 1 from public.site_admins a where a.user_id = v_actor
  ) then
    raise exception 'Akses Admin diperlukan.';
  end if;
  if p_referral_id is null or p_new_referrer_member_id is null
    or length(btrim(coalesce(p_reason, ''))) not between 3 and 240 then
    raise exception 'Referral, referrer baru, dan alasan wajib diisi.';
  end if;

  select * into v_referral
  from public.caleris_referrals r
  where r.id = p_referral_id
  for update;

  if not found or v_referral.status = 'invalidated' then
    raise exception 'Referral tidak ditemukan atau sudah dibatalkan.';
  end if;

  select m.role into v_new_referrer_role
  from public.members m
  join public.caleris_referral_codes c on c.member_id = m.id and c.is_active
  where m.id = p_new_referrer_member_id
    and m.role in ('Driver', 'Owner', 'FIA');

  if not found then
    raise exception 'Referrer baru tidak eligible atau kode referral nonaktif.';
  end if;

  if exists (
    select 1 from public.profiles p
    where p.member_id = p_new_referrer_member_id and p.user_id = v_referral.referred_user_id
  ) then
    raise exception 'Self-referral tidak diperbolehkan.';
  end if;

  v_old_referrer := v_referral.referrer_member_id;
  if v_old_referrer = p_new_referrer_member_id then
    raise exception 'Referrer tidak berubah.';
  end if;

  for v_event in
    select e.id
    from public.caleris_referral_reward_events e
    where e.referral_id = v_referral.id
      and e.reward_kind in ('referrer_tier', 'shop_purchase')
      and e.status = 'paid'
  loop
    perform private.caleris_referral_reverse_event(v_event.id, v_actor);
  end loop;

  update public.caleris_referrals
  set referrer_member_id = p_new_referrer_member_id,
      referral_code = (
        select c.code from public.caleris_referral_codes c
        where c.member_id = p_new_referrer_member_id
      ),
      updated_at = now()
  where id = v_referral.id;

  if v_referral.status = 'qualified' then
    perform private.caleris_referral_pay_tier(v_referral.id);
  end if;
  perform private.caleris_referral_pay_shop(v_referral.id);

  insert into public.caleris_referral_audit_logs(
    referral_id, action, actor_user_id, reason, previous_values, new_values
  )
  values (
    v_referral.id,
    'referrer_reassigned',
    v_actor,
    btrim(p_reason),
    jsonb_build_object('referrer_member_id', v_old_referrer),
    jsonb_build_object('referrer_member_id', p_new_referrer_member_id)
  );

  return jsonb_build_object('ok', true, 'referral_id', v_referral.id);
end;
$function$;

create or replace function public.caleris_referral_admin_invalidate(
  p_referral_id uuid,
  p_reason text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_actor uuid := auth.uid();
  v_referral public.caleris_referrals%rowtype;
  v_event record;
begin
  if v_actor is null or not exists (
    select 1 from public.site_admins a where a.user_id = v_actor
  ) then
    raise exception 'Akses Admin diperlukan.';
  end if;
  if p_referral_id is null or length(btrim(coalesce(p_reason, ''))) not between 3 and 240 then
    raise exception 'Referral dan alasan pembatalan wajib diisi.';
  end if;

  select * into v_referral
  from public.caleris_referrals r
  where r.id = p_referral_id
  for update;

  if not found then
    raise exception 'Referral tidak ditemukan.';
  end if;
  if v_referral.status = 'invalidated' then
    return jsonb_build_object('ok', true, 'status', 'invalidated', 'already_invalidated', true);
  end if;

  for v_event in
    select e.id
    from public.caleris_referral_reward_events e
    where e.referral_id = v_referral.id
      and e.reward_kind <> 'reversal'
      and e.status = 'paid'
  loop
    perform private.caleris_referral_reverse_event(v_event.id, v_actor);
  end loop;

  update public.caleris_referrals
  set status = 'invalidated',
      invalidated_at = now(),
      invalidated_by = v_actor,
      invalidation_reason = btrim(p_reason),
      updated_at = now()
  where id = v_referral.id;

  insert into public.caleris_referral_audit_logs(
    referral_id, action, actor_user_id, reason, previous_values, new_values
  )
  values (
    v_referral.id,
    'invalidated',
    v_actor,
    btrim(p_reason),
    jsonb_build_object('status', v_referral.status),
    jsonb_build_object('status', 'invalidated')
  );

  return jsonb_build_object('ok', true, 'status', 'invalidated');
end;
$function$;

create or replace function public.caleris_referral_admin_flag_review(
  p_referral_id uuid,
  p_reason text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_actor uuid := auth.uid();
  v_referral public.caleris_referrals%rowtype;
begin
  if v_actor is null or not exists (select 1 from public.site_admins a where a.user_id = v_actor) then
    raise exception 'Akses Admin diperlukan.';
  end if;
  if p_referral_id is null or length(btrim(coalesce(p_reason, ''))) not between 3 and 240 then
    raise exception 'Referral dan alasan review wajib diisi.';
  end if;
  select * into v_referral from public.caleris_referrals r where r.id = p_referral_id for update;
  if not found then raise exception 'Referral tidak ditemukan.'; end if;
  update public.caleris_referrals
  set risk_status = 'review', risk_reason = btrim(p_reason), risk_flagged_at = now(),
      risk_flagged_by = v_actor, updated_at = now()
  where id = v_referral.id;
  insert into public.caleris_referral_audit_logs(referral_id, action, actor_user_id, reason, previous_values, new_values)
  values (v_referral.id, 'flagged_for_review', v_actor, btrim(p_reason),
    jsonb_build_object('risk_status', v_referral.risk_status),
    jsonb_build_object('risk_status', 'review'));
  return jsonb_build_object('ok', true, 'risk_status', 'review');
end;
$function$;

create or replace function public.caleris_referral_admin_clear_review(
  p_referral_id uuid,
  p_reason text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_actor uuid := auth.uid();
  v_referral public.caleris_referrals%rowtype;
begin
  if v_actor is null or not exists (select 1 from public.site_admins a where a.user_id = v_actor) then
    raise exception 'Akses Admin diperlukan.';
  end if;
  if p_referral_id is null or length(btrim(coalesce(p_reason, ''))) not between 3 and 240 then
    raise exception 'Referral dan alasan penyelesaian review wajib diisi.';
  end if;
  select * into v_referral from public.caleris_referrals r where r.id = p_referral_id for update;
  if not found then raise exception 'Referral tidak ditemukan.'; end if;
  update public.caleris_referrals
  set risk_status = 'clear', risk_reason = null, risk_flagged_at = null,
      risk_flagged_by = null, updated_at = now()
  where id = v_referral.id;
  insert into public.caleris_referral_audit_logs(referral_id, action, actor_user_id, reason, previous_values, new_values)
  values (v_referral.id, 'review_cleared', v_actor, btrim(p_reason),
    jsonb_build_object('risk_status', v_referral.risk_status, 'risk_reason', v_referral.risk_reason),
    jsonb_build_object('risk_status', 'clear'));
  return jsonb_build_object('ok', true, 'risk_status', 'clear');
end;
$function$;

create or replace function public.caleris_referral_admin_restore(
  p_referral_id uuid,
  p_reason text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_actor uuid := auth.uid();
  v_referral public.caleris_referrals%rowtype;
begin
  if v_actor is null or not exists (
    select 1 from public.site_admins a where a.user_id = v_actor
  ) then
    raise exception 'Akses Admin diperlukan.';
  end if;
  if p_referral_id is null or length(btrim(coalesce(p_reason, ''))) not between 3 and 240 then
    raise exception 'Referral dan alasan pemulihan wajib diisi.';
  end if;

  select * into v_referral
  from public.caleris_referrals r
  where r.id = p_referral_id
  for update;

  if not found or v_referral.status <> 'invalidated' then
    raise exception 'Hanya referral yang dibatalkan yang dapat dipulihkan.';
  end if;

  update public.caleris_referrals
  set status = 'pending',
      invalidated_at = null,
      invalidated_by = null,
      invalidation_reason = null,
      tier_at_qualification = null,
      referrer_reward_eur = 0,
      qualified_at = null,
      qualification_role = null,
      qualification_season_id = null,
      qualification_period_id = null,
      qualification_period_title = null,
      updated_at = now()
  where id = v_referral.id;

  insert into public.caleris_referral_audit_logs(
    referral_id, action, actor_user_id, reason, previous_values, new_values
  )
  values (
    v_referral.id,
    'restored',
    v_actor,
    btrim(p_reason),
    jsonb_build_object('status', 'invalidated'),
    jsonb_build_object('status', 'pending')
  );

  if v_referral.referred_member_id is not null then
    perform private.process_caleris_referral_qualification(
      v_referral.referred_user_id,
      v_referral.referred_member_id
    );
  end if;

  if v_referral.shop_bonus_order_id is not null then
    perform private.caleris_referral_pay_shop(v_referral.id);
  end if;

  return jsonb_build_object('ok', true, 'status', 'restored');
end;
$function$;

revoke all on function public.caleris_referral_capture(text) from public, anon;
grant execute on function public.caleris_referral_capture(text) to authenticated;

revoke all on function public.caleris_referral_my_dashboard() from public, anon;
grant execute on function public.caleris_referral_my_dashboard() to authenticated;

revoke all on function public.caleris_referral_admin_list() from public, anon;
grant execute on function public.caleris_referral_admin_list() to authenticated;

revoke all on function public.caleris_referral_admin_reassign(uuid, uuid, text) from public, anon;
grant execute on function public.caleris_referral_admin_reassign(uuid, uuid, text) to authenticated;

revoke all on function public.caleris_referral_admin_invalidate(uuid, text) from public, anon;
grant execute on function public.caleris_referral_admin_invalidate(uuid, text) to authenticated;

revoke all on function public.caleris_referral_admin_restore(uuid, text) from public, anon;
revoke all on function public.caleris_referral_admin_flag_review(uuid, text) from public, anon;
revoke all on function public.caleris_referral_admin_clear_review(uuid, text) from public, anon;
grant execute on function public.caleris_referral_admin_restore(uuid, text) to authenticated;
grant execute on function public.caleris_referral_admin_flag_review(uuid, text) to authenticated;
grant execute on function public.caleris_referral_admin_clear_review(uuid, text) to authenticated;

revoke all on function private.caleris_referral_tier(integer) from public, anon, authenticated, service_role;
revoke all on function private.caleris_referral_tier_reward(integer) from public, anon, authenticated, service_role;
revoke all on function private.ensure_caleris_referral_code(uuid) from public, anon, authenticated, service_role;
revoke all on function private.sync_caleris_referral_code() from public, anon, authenticated, service_role;
revoke all on function private.caleris_referral_member_wallet(uuid) from public, anon, authenticated, service_role;
revoke all on function private.caleris_referral_post_reward(uuid, uuid, text, numeric, uuid) from public, anon, authenticated, service_role;
revoke all on function private.caleris_referral_reverse_event(uuid, uuid) from public, anon, authenticated, service_role;
revoke all on function private.caleris_referral_pay_tier(uuid) from public, anon, authenticated, service_role;
revoke all on function private.caleris_referral_pay_shop(uuid) from public, anon, authenticated, service_role;
revoke all on function private.process_caleris_referral_qualification(uuid, uuid) from public, anon, authenticated, service_role;
revoke all on function private.caleris_referral_qualification_from_member() from public, anon, authenticated, service_role;
revoke all on function private.caleris_referral_qualification_from_profile() from public, anon, authenticated, service_role;
revoke all on function private.process_caleris_referral_shop_bonus(uuid) from public, anon, authenticated, service_role;

do $patch_shop$
declare
  v_definition text;
  v_old text := 'return jsonb_build_object(''status'',''paid'',''order_id'',p_order_id,''subscription_id'',v_subscription_id);';
  v_new text := 'perform private.process_caleris_referral_shop_bonus(v_order.id); return jsonb_build_object(''status'',''paid'',''order_id'',p_order_id,''subscription_id'',v_subscription_id);';
begin
  select pg_get_functiondef(
    'public.caleris_shop_finalize_order(text,text,numeric,text,text,text,text,jsonb)'::regprocedure
  ) into v_definition;

  if position(v_old in v_definition) = 0 then
    raise exception 'Shop finalize integration anchor did not match the reviewed function.';
  end if;

  v_definition := replace(v_definition, v_old, v_new);
  execute v_definition;
end;
$patch_shop$;

commit;