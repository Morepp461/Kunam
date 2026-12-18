-- CALERIS AI population Stage 2: canonical entity continuity and population safeguards.
begin;
create table if not exists public.caleris_ai_fixture_archives (
 team_id uuid primary key references public.teams(id) on delete restrict,
 original_division_key text not null,member_ids uuid[] not null default '{}'::uuid[],
 seed_version text not null,archive_reason text not null,archived_at timestamptz not null default now(),created_at timestamptz not null default now()
);
create table if not exists public.caleris_ai_population_seed_runs (
 seed_version text primary key,started_at timestamptz not null default now(),completed_at timestamptz,
 ai_team_count integer not null default 0,active_ai_team_count integer not null default 0,reserve_ai_team_count integer not null default 0,
 ai_driver_count integer not null default 0,archived_fixture_team_count integer not null default 0,metadata jsonb not null default '{}'::jsonb
);
create table if not exists public.caleris_ai_team_replacement_events (
 registration_id uuid primary key references public.caleris_member_registrations(id) on delete restrict,
 displaced_ai_team_id uuid not null references public.teams(id) on delete restrict,new_team_id uuid not null references public.teams(id) on delete restrict,
 division_key text not null,season_id uuid references public.license_seasons(id) on delete restrict,standing_points numeric not null default 0,
 standing_position integer,created_by uuid references auth.users(id) on delete set null,created_at timestamptz not null default now(),unique(new_team_id)
);
create table if not exists public.caleris_ai_driver_continuity_assignments (
 id uuid primary key default gen_random_uuid(),driver_member_id uuid not null references public.members(id) on delete restrict,
 source_ai_team_id uuid not null references public.teams(id) on delete restrict,receiving_team_id uuid not null references public.teams(id) on delete restrict,
 season_id uuid not null references public.license_seasons(id) on delete restrict,economy_contract_id uuid not null references public.economy_driver_contracts(id) on delete restrict,
 legacy_contract_id uuid references public.contracts(id) on delete restrict,contract_end_date date not null,annual_salary numeric not null check(annual_salary>0),
 status text not null default 'pending' check(status in ('pending','active','bench','completed')),
 created_by uuid references auth.users(id) on delete set null,created_at timestamptz not null default now(),
 activated_at timestamptz,benched_at timestamptz,completed_at timestamptz,completion_reason text,check(source_ai_team_id<>receiving_team_id)
);
create unique index if not exists caleris_ai_driver_continuity_one_live_assignment_idx on public.caleris_ai_driver_continuity_assignments(driver_member_id) where status in ('pending','active','bench');
create index if not exists caleris_ai_driver_continuity_team_status_idx on public.caleris_ai_driver_continuity_assignments(receiving_team_id,season_id,status);
alter table public.caleris_ai_fixture_archives enable row level security;
alter table public.caleris_ai_population_seed_runs enable row level security;
alter table public.caleris_ai_team_replacement_events enable row level security;
alter table public.caleris_ai_driver_continuity_assignments enable row level security;
revoke all on public.caleris_ai_fixture_archives,public.caleris_ai_population_seed_runs,public.caleris_ai_team_replacement_events,public.caleris_ai_driver_continuity_assignments from public,anon,authenticated;
grant all on public.caleris_ai_fixture_archives,public.caleris_ai_population_seed_runs,public.caleris_ai_team_replacement_events,public.caleris_ai_driver_continuity_assignments to service_role;
grant select on public.caleris_ai_fixture_archives,public.caleris_ai_population_seed_runs,public.caleris_ai_team_replacement_events,public.caleris_ai_driver_continuity_assignments to authenticated;
drop policy if exists caleris_ai_fixture_archives_admin_read on public.caleris_ai_fixture_archives;
create policy caleris_ai_fixture_archives_admin_read on public.caleris_ai_fixture_archives for select to authenticated using(exists(select 1 from public.site_admins a where a.user_id=(select auth.uid())));
drop policy if exists caleris_ai_population_seed_runs_admin_read on public.caleris_ai_population_seed_runs;
create policy caleris_ai_population_seed_runs_admin_read on public.caleris_ai_population_seed_runs for select to authenticated using(exists(select 1 from public.site_admins a where a.user_id=(select auth.uid())));
drop policy if exists caleris_ai_team_replacement_events_admin_read on public.caleris_ai_team_replacement_events;
create policy caleris_ai_team_replacement_events_admin_read on public.caleris_ai_team_replacement_events for select to authenticated using(exists(select 1 from public.site_admins a where a.user_id=(select auth.uid())));
drop policy if exists caleris_ai_driver_continuity_admin_read on public.caleris_ai_driver_continuity_assignments;
create policy caleris_ai_driver_continuity_admin_read on public.caleris_ai_driver_continuity_assignments for select to authenticated using(exists(select 1 from public.site_admins a where a.user_id=(select auth.uid())));
create or replace function private.caleris_ai_adjust_duration_seconds(p_entity_kind text,p_entity_id uuid,p_human_duration_seconds numeric)
returns integer language plpgsql stable security definer set search_path=''
as $function$
declare v_multiplier numeric;
begin
 if p_human_duration_seconds is null or p_human_duration_seconds<=0 then raise exception 'Durasi dasar AI tidak valid.'; end if;
 v_multiplier:=private.caleris_ai_duration_multiplier(p_entity_kind,p_entity_id);
 return (ceil((p_human_duration_seconds*v_multiplier)/60.0)*60)::integer;
end;
$function$;
revoke all on function private.caleris_ai_adjust_duration_seconds(text,uuid,numeric) from public,anon,authenticated;
grant execute on function private.caleris_ai_adjust_duration_seconds(text,uuid,numeric) to service_role;

CREATE OR REPLACE FUNCTION private.guard_driver_contract()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare
 v_driver public.members%rowtype;
 v_band public.caleris_driver_salary_bands%rowtype;
begin
 if tg_op='DELETE' then
  raise exception 'Kontrak Driver tidak dapat dihapus. Akhiri kontrak melalui alur lifecycle.';
 end if;
 if tg_op='UPDATE' then
  if new.id is distinct from old.id or new.season_id is distinct from old.season_id
    or new.member_id is distinct from old.member_id
    or new.annual_salary is distinct from old.annual_salary then
   raise exception 'Identitas, tim, season, dan nominal gaji kontrak terkunci setelah disepakati.';
  end if;
  if new.team_id is distinct from old.team_id then
   if not exists(select 1 from public.caleris_ai_driver_continuity_assignments a where a.driver_member_id=old.member_id and a.source_ai_team_id=old.team_id and a.receiving_team_id=new.team_id and a.economy_contract_id=old.id and a.status='pending') then
    raise exception 'Perpindahan tim kontrak hanya dapat dilakukan melalui AI continuity assignment.';
   end if;
  end if;
 else
  select * into v_driver from public.members where id=new.member_id;
  if not found or v_driver.role<>'Driver' then
   raise exception 'Kontrak hanya berlaku untuk karakter Driver.';
  end if;
  select * into v_band from public.caleris_driver_salary_bands
   where lower(license_label)=lower(trim(coalesce(v_driver.license,'')));
  if not found then raise exception 'Lisensi Driver belum memiliki rentang gaji resmi.'; end if;
  if new.annual_salary<v_band.salary_min_eur or new.annual_salary>v_band.salary_max_eur
    or new.annual_salary<>round(new.annual_salary,2) then
   raise exception 'Gaji tahunan harus berada pada rentang €% sampai €%.',v_band.salary_min_eur,v_band.salary_max_eur;
  end if;
 end if;
 if new.status in ('active','suspended') then
  select * into v_driver from public.members where id=new.member_id;
  if v_driver.team_id is distinct from new.team_id then
   raise exception 'Kontrak aktif hanya dapat dimiliki Driver yang sudah terdaftar pada tim tersebut.';
  end if;
 end if;
 if new.status='pending_registration' then
  select * into v_driver from public.members where id=new.member_id;
  if v_driver.team_id is not null and v_driver.team_id is distinct from new.team_id then
   raise exception 'Driver sudah terikat dengan tim lain.';
  end if;
 end if;
 return new;
end;
$function$;

CREATE OR REPLACE FUNCTION private.release_driver_role_after_contract_end()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if new.status is distinct from 'ended' then return new; end if;
  if exists(select 1 from public.economy_driver_contracts c where c.member_id=new.member_id and c.status='active') then return new; end if;
  if exists(select 1 from public.caleris_team_inactivity_states s where s.team_id=old.team_id and s.status='awaiting_compensation') then return new; end if;
  if exists(select 1 from public.caleris_ai_drivers ai where ai.member_id=new.member_id) then
    if exists(select 1 from public.caleris_driver_contract_terms t where t.member_id=new.member_id and t.status='active') then return new; end if;
    if exists(select 1 from public.contracts c where c.member_id=new.member_id and c.status='active' and (c.ends_on is null or c.ends_on>=current_date)) then return new; end if;
    update public.caleris_ai_driver_continuity_assignments set status='completed',completed_at=now(),completion_reason='contract_expired' where driver_member_id=new.member_id and status in ('active','bench','pending');
    update public.members set role='Driver',team_id=null where id=new.member_id and role='Driver';
  else
    update public.members set role=null,team_id=null where id=new.member_id and role='Driver';
  end if;
  update public.caleris_driver_move_negotiations set status='cancelled',updated_at=now()
  where driver_member_id=new.member_id and status in ('offered','negotiating','seller_accepted','pending_fia','approved_waiting_window','approved','loan_active');
  return new;
end;
$function$;

CREATE OR REPLACE FUNCTION private.sync_caleris_referral_code()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if exists(select 1 from public.caleris_ai_drivers ai where ai.member_id=new.id) then return new; end if;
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

CREATE OR REPLACE FUNCTION private.caleris_award_role_achievement()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if exists(select 1 from public.caleris_ai_drivers ai where ai.member_id=new.id) then return new; end if;
  if tg_op='UPDATE' and new.role is not distinct from old.role then return new; end if;
  case new.role
    when 'Driver' then perform private.award_caleris_achievement(new.id,'role_driver');
    when 'Owner' then perform private.award_caleris_achievement(new.id,'role_team_owner');
    when 'Principal' then perform private.award_caleris_achievement(new.id,'role_principal');
    when 'Agent' then perform private.award_caleris_achievement(new.id,'role_agent');
    else null;
  end case;
  return new;
end;
$function$;

CREATE OR REPLACE FUNCTION private.caleris_referral_qualification_from_member()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_user_id uuid;
begin
  if exists(select 1 from public.caleris_ai_drivers ai where ai.member_id=new.id) then return new; end if;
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

create or replace function private.caleris_ai_bench_continuity_drivers()
returns trigger language plpgsql security definer set search_path=''
as $function$
declare v_human_count integer;v_ai_count integer;v_excess integer;v_assignment uuid;
begin
 if new.status<>'active' or exists(select 1 from public.caleris_ai_drivers ai where ai.member_id=new.member_id) then return new; end if;
 select count(*) into v_human_count from public.economy_driver_contracts c join public.members m on m.id=c.member_id
 where c.season_id=new.season_id and c.team_id=new.team_id and c.status='active' and m.role='Driver'
 and not exists(select 1 from public.caleris_ai_drivers ai where ai.member_id=m.id);
 select count(*) into v_ai_count from public.caleris_ai_driver_continuity_assignments a
 where a.season_id=new.season_id and a.receiving_team_id=new.team_id and a.status='active';
 v_excess:=greatest(v_human_count+v_ai_count-2,0);
 while v_excess>0 loop
  select id into v_assignment from public.caleris_ai_driver_continuity_assignments where season_id=new.season_id and receiving_team_id=new.team_id and status='active'
   order by created_at,id limit 1 for update;
  exit when v_assignment is null;
  update public.caleris_ai_driver_continuity_assignments set status='bench',benched_at=now() where id=v_assignment and status='active';
  update public.license_season_members set is_hiatus=true where season_id=new.season_id and member_id=
   (select driver_member_id from public.caleris_ai_driver_continuity_assignments where id=v_assignment);
  v_assignment:=null;v_excess:=v_excess-1;
 end loop;
 return new;
end;
$function$;
drop trigger if exists caleris_ai_driver_continuity_bench_after_contract on public.economy_driver_contracts;
create trigger caleris_ai_driver_continuity_bench_after_contract after insert or update of status on public.economy_driver_contracts for each row execute function private.caleris_ai_bench_continuity_drivers();

create or replace function private.caleris_replace_ai_team_with_human_team(p_new_team_id uuid,p_division_key text,p_registration_id uuid,p_actor_id uuid)
returns jsonb language plpgsql security definer set search_path=''
as $function$
declare v_active_count integer;v_ai_team_id uuid;v_ai_code text;v_season public.license_seasons%rowtype;v_division_id uuid;
 v_points numeric:=0;v_standing_position integer;v_next_position integer;v_team_name text;v_driver record;v_assignment_id uuid;
 v_existing public.caleris_ai_team_replacement_events%rowtype;
begin
 select * into v_existing from public.caleris_ai_team_replacement_events where registration_id=p_registration_id;
 if found then return jsonb_build_object('replaced',true,'displaced_ai_team_id',v_existing.displaced_ai_team_id,'new_team_id',v_existing.new_team_id,'idempotent',true); end if;
 if p_division_key not in ('premio','zwei') then raise exception 'Divisi penggantian AI tidak valid.'; end if;
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('main-event-division:'||p_division_key,0));
 select count(*) into v_active_count from public.teams t where lower(t.division_key)=p_division_key
  and not exists(select 1 from public.caleris_ai_fixture_archives fa where fa.team_id=t.id)
  and not exists(select 1 from public.caleris_ai_teams ai where ai.team_id=t.id and ai.population_state='bankrupt');
 if v_active_count<=12 then return jsonb_build_object('replaced',false,'active_team_count',v_active_count); end if;
 if v_active_count<>13 then raise exception 'Slot divisi tidak konsisten. Penggantian AI dibatalkan.'; end if;
 select * into v_season from public.license_seasons where status='active' order by starts_on desc,created_at desc limit 1;
 select d.id into v_division_id from public.license_season_divisions d where d.season_id=v_season.id and lower(d.division_key)=p_division_key limit 1;
 select t.id,ai.ai_code,coalesce(fs.final_points,0),fs.final_position into v_ai_team_id,v_ai_code,v_points,v_standing_position
 from public.teams t join public.caleris_ai_teams ai on ai.team_id=t.id and ai.population_state='active'
 left join public.license_team_final_standings fs on fs.team_id=t.id and fs.season_division_id=v_division_id
 where lower(t.division_key)=p_division_key
 order by coalesce(fs.final_points,0) asc,coalesce(fs.final_position,2147483647) desc,ai.ai_code desc limit 1 for update of t,ai;
 if v_ai_team_id is null then raise exception 'Tidak ada AI Team aktif yang dapat digantikan pada divisi ini.'; end if;
 select name into v_team_name from public.teams where id=v_ai_team_id;
 if v_division_id is not null then
  insert into public.license_season_team_snapshots(season_id,season_division_id,team_id,team_name_snapshot) values(v_season.id,v_division_id,v_ai_team_id,v_team_name) on conflict(season_id,team_id) do nothing;
  select coalesce(max(final_position),0)+1 into v_next_position from public.license_team_final_standings where season_division_id=v_division_id;
  insert into public.license_team_final_standings(season_division_id,team_id,final_points,final_position,team_name_snapshot) values(v_division_id,v_ai_team_id,0,v_next_position,v_team_name) on conflict(season_division_id,team_id) do nothing;
 end if;
 update public.caleris_ai_teams set population_state='bankrupt',bankrupt_at=now(),bankrupt_reason='Replaced by approved Human Team registration',updated_at=now() where team_id=v_ai_team_id and population_state='active';
 if not found then raise exception 'Status AI Team berubah saat proses penggantian.'; end if;
 if exists(select 1 from public.members m join public.caleris_ai_drivers ai on ai.member_id=m.id where m.team_id=v_ai_team_id and m.role='Driver'
  and not exists(select 1 from public.economy_driver_contracts c where c.member_id=m.id and c.team_id=v_ai_team_id and c.season_id=v_season.id and c.status='active')) then
  raise exception 'AI Driver pada tim yang digantikan tidak memiliki kontrak Season aktif. Penggantian dibatalkan.';
 end if;
 for v_driver in
  select m.id member_id,c.id contract_id,c.season_id,c.annual_salary,legacy.id legacy_contract_id,coalesce(legacy.ends_on,v_season.ends_on) contract_end_date
  from public.members m join public.caleris_ai_drivers ai on ai.member_id=m.id
  join public.economy_driver_contracts c on c.member_id=m.id and c.team_id=v_ai_team_id and c.season_id=v_season.id and c.status='active'
  left join lateral(select ct.id,ct.ends_on from public.contracts ct where ct.member_id=m.id and ct.team_id=v_ai_team_id and ct.status='active'
   order by ct.ends_on desc nulls last,ct.created_at desc limit 1) legacy on true
  where m.team_id=v_ai_team_id and m.role='Driver' order by m.created_at,m.id for update of m,c
 loop
  insert into public.caleris_ai_driver_continuity_assignments(driver_member_id,source_ai_team_id,receiving_team_id,season_id,economy_contract_id,legacy_contract_id,contract_end_date,annual_salary,status,created_by)
  values(v_driver.member_id,v_ai_team_id,p_new_team_id,v_driver.season_id,v_driver.contract_id,v_driver.legacy_contract_id,coalesce(v_driver.contract_end_date,current_date),v_driver.annual_salary,'pending',p_actor_id) returning id into v_assignment_id;
  update public.members set team_id=p_new_team_id where id=v_driver.member_id and team_id=v_ai_team_id;
  if not found then raise exception 'AI Driver berubah saat continuity assignment.'; end if;
  update public.economy_driver_contracts set team_id=p_new_team_id,updated_by=p_actor_id,updated_at=now() where id=v_driver.contract_id and team_id=v_ai_team_id;
  if not found then raise exception 'Kontrak ekonomi AI Driver gagal dipindahkan.'; end if;
  update public.caleris_driver_contract_terms set team_id=p_new_team_id where member_id=v_driver.member_id and team_id=v_ai_team_id and status='active';
  update public.contracts set team_id=p_new_team_id where member_id=v_driver.member_id and team_id=v_ai_team_id and status='active';
  update public.caleris_ai_driver_continuity_assignments set status='active',activated_at=now() where id=v_assignment_id and status='pending';
 end loop;
 if v_division_id is not null then
  select name into v_team_name from public.teams where id=p_new_team_id;
  select coalesce(max(final_position),0)+1 into v_next_position from public.license_team_final_standings where season_division_id=v_division_id;
  insert into public.license_season_team_snapshots(season_id,season_division_id,team_id,team_name_snapshot) values(v_season.id,v_division_id,p_new_team_id,v_team_name) on conflict(season_id,team_id) do nothing;
  insert into public.license_team_final_standings(season_division_id,team_id,final_points,final_position,team_name_snapshot) values(v_division_id,p_new_team_id,0,v_next_position,v_team_name) on conflict(season_division_id,team_id) do nothing;
 end if;
 insert into public.caleris_ai_team_replacement_events(registration_id,displaced_ai_team_id,new_team_id,division_key,season_id,standing_points,standing_position,created_by)
 values(p_registration_id,v_ai_team_id,p_new_team_id,p_division_key,v_season.id,v_points,v_standing_position,p_actor_id);
 return jsonb_build_object('replaced',true,'displaced_ai_team_id',v_ai_team_id,'displaced_ai_code',v_ai_code,'new_team_id',p_new_team_id,
  'division_key',p_division_key,'standing_points',v_points,'standing_position',v_standing_position,
  'continuity_assignments',(select count(*) from public.caleris_ai_driver_continuity_assignments where source_ai_team_id=v_ai_team_id and receiving_team_id=p_new_team_id and status in ('active','bench')));
end;
$function$;
revoke all on function private.caleris_replace_ai_team_with_human_team(uuid,text,uuid,uuid) from public,anon,authenticated;

create or replace function private.season_driver_effective_team(p_season_id uuid,p_member_id uuid)
returns uuid
language sql stable security definer set search_path=''
as $$
  select case
    when loan.buyer_team_id is not null then loan.buyer_team_id
    when precontract.destination_team_id is not null then precontract.destination_team_id
    else m.team_id
  end
  from public.members m
  join public.license_seasons s on s.id=p_season_id
  join public.economy_driver_contracts c
    on c.season_id=s.id and c.member_id=m.id and c.status='active'
  left join lateral (
    select n.buyer_team_id
    from public.caleris_driver_move_negotiations n
    where n.driver_member_id=m.id
      and n.move_type='loan'
      and n.loan_season_id=s.id
      and n.seller_team_id=c.team_id
      and n.status in ('approved_waiting_window','loan_active')
      and n.loan_starts_on=s.starts_on
      and n.loan_ends_on=s.ends_on
      and (
        (n.status='approved_waiting_window' and m.team_id=n.seller_team_id)
        or (n.status='loan_active' and m.team_id=n.buyer_team_id)
      )
    order by n.created_at desc
    limit 1
  ) loan on true
  left join lateral (
    select pc.destination_team_id
    from public.caleris_driver_precontract_negotiations pc
    where pc.driver_member_id=m.id
      and pc.destination_team_id=c.team_id
      and pc.status in ('signed','activated')
      and s.starts_on>pc.contract_ends_on
      and exists(select 1 from public.contracts old_contract
        where old_contract.id=pc.origin_contract_id
          and old_contract.ends_on=pc.contract_ends_on
          and (pc.status='activated' or old_contract.status='active'))
      and (pc.status='activated' or m.team_id=pc.origin_team_id)
    order by pc.signed_at desc
    limit 1
  ) precontract on true
  where m.id=p_member_id
    and m.role='Driver'
    and not exists(select 1 from public.caleris_ai_driver_continuity_assignments a where a.driver_member_id=m.id and a.status='bench')
    and not exists(select 1 from public.caleris_ai_fixture_archives fa where fa.team_id=case when loan.buyer_team_id is not null then loan.buyer_team_id when precontract.destination_team_id is not null then precontract.destination_team_id else m.team_id end)
    and not exists(select 1 from public.caleris_ai_teams ai where ai.team_id=case when loan.buyer_team_id is not null then loan.buyer_team_id when precontract.destination_team_id is not null then precontract.destination_team_id else m.team_id end and ai.population_state='bankrupt')
    and not exists(
      select 1 from public.caleris_team_inactivity_states frozen
      where frozen.team_id=case
        when loan.buyer_team_id is not null then loan.buyer_team_id
        when precontract.destination_team_id is not null then precontract.destination_team_id
        else m.team_id end
        and frozen.status in ('frozen','awaiting_compensation')
    )
    and (
      c.team_id=m.team_id
      or loan.buyer_team_id is not null
      or precontract.destination_team_id is not null
    )
  order by c.created_at desc
  limit 1;
$$;
create or replace function private.sync_season_roster(p_season_id uuid)
returns jsonb
language plpgsql
security definer
set search_path=''
as $$
declare
  v_season public.license_seasons%rowtype;
  v_division record;
  v_driver_count integer;
  v_roster_count integer:=0;
  v_team_count integer:=0;
  v_period_count integer;
  v_race_period_count integer;
  v_break_count integer;
  v_unmapped integer;
begin
  select * into v_season
  from public.license_seasons
  where id=p_season_id
  for update;

  if not found or v_season.status<>'draft' then
    return jsonb_build_object('ready',false,'reason','target_season_not_draft');
  end if;

  select count(*) into v_period_count
  from public.season_calendar_periods where season_id=p_season_id;
  if not exists(select 1 from public.license_season_divisions where season_id=p_season_id) then
    return jsonb_build_object('ready',false,'reason','season_has_no_divisions');
  end if;
  select count(*) into v_race_period_count
  from public.season_calendar_periods where season_id=p_season_id and period_type='race_period';
  select count(*) into v_break_count
  from public.season_calendar_periods where season_id=p_season_id and period_type='race_break';

  if v_period_count<>12 or v_race_period_count<>5 or v_break_count<>4
    or not exists(select 1 from public.season_calendar_periods where season_id=p_season_id and period_type='pre_season')
    or not exists(select 1 from public.season_calendar_periods where season_id=p_season_id and period_type='end_season')
    or not exists(select 1 from public.season_calendar_periods where season_id=p_season_id and period_type='off_season') then
    return jsonb_build_object('ready',false,'reason','calendar_not_complete');
  end if;

  if (select array_agg(period_type order by sort_order) from public.season_calendar_periods where season_id=p_season_id)
    is distinct from array['pre_season','race_period','race_break','race_period','race_break','race_period','race_break','race_period','race_break','race_period','end_season','off_season']::text[] then
    return jsonb_build_object('ready',false,'reason','calendar_period_sequence_invalid');
  end if;

  if exists(
    select 1 from (
      select starts_on,lag(ends_on) over(order by sort_order) as previous_end
      from public.season_calendar_periods where season_id=p_season_id
    ) dates
    where previous_end is not null and starts_on<>previous_end+1
  ) then
    return jsonb_build_object('ready',false,'reason','calendar_dates_not_contiguous');
  end if;

  if exists(
    select 1
    from public.license_season_divisions d
    where d.season_id=p_season_id
      and (
        (select count(*) from public.season_calendar_periods p where p.season_id=p_season_id and p.period_type='race_period')<>5
        or exists(
          select 1 from public.season_calendar_periods p
          where p.season_id=p_season_id and p.period_type='race_period'
            and (select count(*) from public.season_period_rounds pr where pr.period_id=p.id and pr.season_division_id=d.id) not between 3 and 5
        )
      )
  ) then
    return jsonb_build_object('ready',false,'reason','race_period_round_count_invalid');
  end if;

  select count(*) into v_unmapped
  from public.license_rounds r
  join public.license_season_divisions d on d.id=r.season_division_id
  where d.season_id=p_season_id
    and not exists(select 1 from public.season_period_rounds pr where pr.round_id=r.id);
  if v_unmapped>0 then
    return jsonb_build_object('ready',false,'reason','rounds_not_mapped');
  end if;

  -- A transfer approved for the window must finish before the new roster is frozen.
  if exists(
    select 1 from public.caleris_driver_move_negotiations n
    where n.move_type='transfer'
      and n.status in ('approved','approved_waiting_window')
  ) then
    return jsonb_build_object('ready',false,'reason','approved_transfers_pending_execution');
  end if;

  for v_division in
    select d.id,d.division_key
    from public.license_season_divisions d
    where d.season_id=p_season_id
    order by d.division_key
  loop
    select count(*) into v_driver_count
    from public.members m
    where m.role='Driver'
      and private.season_driver_effective_team(p_season_id,m.id) is not null
      and exists(
        select 1 from public.teams t
        where t.id=private.season_driver_effective_team(p_season_id,m.id)
          and lower(t.division_key)=lower(v_division.division_key)
      );
    if v_driver_count=0 then
      return jsonb_build_object('ready',false,'reason','division_has_no_active_contracted_drivers','division_key',v_division.division_key);
    end if;
  end loop;

  -- Keep existing draft registration rows for audit; mark non-eligible rows as
  -- inactive rather than deleting them.
  update public.license_season_members sm
  set is_hiatus=true
  where sm.season_id=p_season_id
    and not exists(
      select 1
      from public.members m
      where m.id=sm.member_id and m.role='Driver'
        and private.season_driver_effective_team(p_season_id,m.id) is not null
        and exists(
          select 1 from public.teams t
          join public.license_season_divisions d
            on d.season_id=p_season_id and lower(d.division_key)=lower(t.division_key)
          where t.id=private.season_driver_effective_team(p_season_id,m.id)
            and d.id=sm.season_division_id
        )
    );

  insert into public.license_season_members(
    season_id,season_division_id,member_id,is_hiatus,preserved_license
  )
  select p_season_id,d.id,m.id,false,m.license
  from public.members m
  join public.teams t on t.id=private.season_driver_effective_team(p_season_id,m.id)
  join public.license_season_divisions d
    on d.season_id=p_season_id and lower(d.division_key)=lower(t.division_key)
  where m.role='Driver'
  on conflict(member_id,season_id) do update
    set season_division_id=excluded.season_division_id,
        is_hiatus=false,
        preserved_license=coalesce(excluded.preserved_license,public.license_season_members.preserved_license);

  insert into public.license_season_team_snapshots(season_id,season_division_id,team_id,team_name_snapshot)
  select p_season_id,d.id,t.id,t.name
  from public.license_season_divisions d
  join public.teams t on lower(t.division_key)=lower(d.division_key)
  where d.season_id=p_season_id
    and not exists(select 1 from public.caleris_ai_fixture_archives fa where fa.team_id=t.id)
    and not exists(select 1 from public.caleris_ai_teams ai where ai.team_id=t.id and ai.population_state='bankrupt')
  on conflict(season_id,team_id) do nothing;

  insert into public.license_season_roster_snapshots(
    season_id,season_division_id,member_id,team_id,contract_id,
    driver_name_snapshot,team_name_snapshot,annual_salary_snapshot
  )
  select p_season_id,d.id,m.id,t.id,c.id,
    coalesce(m.character_name,'Driver'),t.name,c.annual_salary
  from public.members m
  join public.teams t on t.id=private.season_driver_effective_team(p_season_id,m.id)
  join public.license_season_divisions d
    on d.season_id=p_season_id and lower(d.division_key)=lower(t.division_key)
  join public.economy_driver_contracts c
    on c.season_id=p_season_id and c.member_id=m.id and c.status='active'
  where m.role='Driver'
    and (
      c.team_id=t.id
      or exists(
        select 1 from public.caleris_driver_move_negotiations n
        where n.driver_member_id=m.id and n.move_type='loan'
          and n.loan_season_id=p_season_id and n.seller_team_id=c.team_id
          and n.buyer_team_id=t.id and n.status in ('approved_waiting_window','loan_active')
          and n.loan_starts_on=v_season.starts_on and n.loan_ends_on=v_season.ends_on
      )
    )
  on conflict(season_id,member_id) do nothing;

  select count(*) into v_roster_count
  from public.license_season_roster_snapshots where season_id=p_season_id;

  -- Seed the new championship tables with zero points. The prior season's
  -- standings and race results remain untouched under their original IDs.
  insert into public.license_round_standings(
    round_id,member_id,points_total,driver_name_snapshot,team_id_snapshot,team_name_snapshot
  )
  select r.id,s.member_id,0,s.driver_name_snapshot,s.team_id,s.team_name_snapshot
  from public.license_rounds r
  join public.license_season_divisions d on d.id=r.season_division_id
  join public.license_season_roster_snapshots s on s.season_division_id=d.id
  where d.season_id=p_season_id
  on conflict(round_id,member_id) do nothing;

  insert into public.license_final_standings(
    season_division_id,member_id,final_points,final_position,
    driver_name_snapshot,team_id_snapshot,team_name_snapshot
  )
  select s.season_division_id,s.member_id,0,
    row_number() over(partition by s.season_division_id order by s.driver_name_snapshot,s.member_id)::integer,
    s.driver_name_snapshot,s.team_id,s.team_name_snapshot
  from public.license_season_roster_snapshots s
  where s.season_id=p_season_id
  on conflict(season_division_id,member_id) do nothing;

  insert into public.license_team_final_standings(
    season_division_id,team_id,final_points,final_position,team_name_snapshot
  )
  select d.id,t.id,0,
    row_number() over(partition by d.id order by t.name,t.id)::integer,
    t.name
  from public.license_season_divisions d
  join public.teams t on lower(t.division_key)=lower(d.division_key)
  where d.season_id=p_season_id
    and not exists(select 1 from public.caleris_ai_fixture_archives fa where fa.team_id=t.id)
    and not exists(select 1 from public.caleris_ai_teams ai where ai.team_id=t.id and ai.population_state='bankrupt')
  on conflict(season_division_id,team_id) do nothing;

  select count(*) into v_team_count
  from public.license_team_final_standings fs
  join public.license_season_divisions d on d.id=fs.season_division_id
  where d.season_id=p_season_id;

  return jsonb_build_object(
    'ready',true,'season_id',p_season_id,
    'drivers_snapshotted',v_roster_count,'teams_in_standings',v_team_count,
    'round_standing_rows',(select count(*) from public.license_round_standings rs
      join public.license_rounds r on r.id=rs.round_id
      join public.license_season_divisions d on d.id=r.season_division_id
      where d.season_id=p_season_id)
  );
end;
$$;
create or replace function public.submit_main_event_registration_v2(p_payload jsonb)
returns jsonb
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_role text;
  v_division text;
  v_engine_choice text;
  v_engine_id uuid;
  v_engine_name text;
  v_count integer;
  v_ai_count integer;
  v_pending_count integer;
  v_available_slots integer;
  v_result jsonb;
  v_registration_id uuid;
begin
  if (select auth.uid()) is null then raise exception 'Silakan login terlebih dahulu.'; end if;
  if jsonb_typeof(p_payload)<>'object' then raise exception 'Data pendaftaran tidak valid.'; end if;
  v_role:=p_payload->>'requested_role';

  if v_role='Owner' then
    v_division:=lower(btrim(coalesce(p_payload->>'initial_division','')));
    if v_division not in ('premio','zwei') then raise exception 'Pilih divisi awal yang valid.'; end if;

    perform pg_catalog.pg_advisory_xact_lock(
      pg_catalog.hashtextextended('main-event-division:'||v_division,0)
    );
    select count(*) into v_count from public.teams t
    where lower(t.division_key)=v_division
      and not exists(select 1 from public.caleris_ai_fixture_archives fa where fa.team_id=t.id)
      and not exists(select 1 from public.caleris_ai_teams ai where ai.team_id=t.id and ai.population_state='bankrupt');
    select count(*) into v_ai_count from public.teams t
      join public.caleris_ai_teams ai on ai.team_id=t.id and ai.population_state='active'
    where lower(t.division_key)=v_division
      and not exists(select 1 from public.caleris_ai_fixture_archives fa where fa.team_id=t.id);
    select count(*) into v_pending_count from public.caleris_member_registrations r
    where r.requested_role='Owner' and r.status='pending' and r.initial_division=v_division;
    v_available_slots:=greatest(12-v_count,0)+v_ai_count;
    if v_count>12 or v_pending_count>=v_available_slots then
      raise exception 'Divisi tidak memiliki slot atau AI Team pengganti yang tersedia.';
    end if;

    v_engine_choice:=p_payload->>'engine_choice';
    if v_engine_choice not in ('new','buy') then raise exception 'Pilih opsi Engine.'; end if;

    if v_engine_choice='new' then
      v_engine_name:=nullif(btrim(p_payload->>'requested_engine_name'),'');
      if v_engine_name is null or length(v_engine_name) not between 2 and 60 then
        raise exception 'Nama Engine wajib diisi (2–60 karakter).';
      end if;
      if exists(select 1 from public.caleris_engines where lower(name)=lower(v_engine_name)) then
        raise exception 'Nama Engine sudah digunakan.';
      end if;
    else
      v_engine_id:=nullif(p_payload->>'selected_engine_id','')::uuid;
      if v_engine_id is null or not exists(
        select 1 from public.caleris_engines e
        where e.id=v_engine_id and e.is_active and e.is_for_sale
          and e.owner_team_id is not null
          and e.asking_price between 5000000 and 25000000
      ) then
        raise exception 'Engine yang dipilih tidak tersedia untuk dibeli.';
      end if;
    end if;
  end if;

  v_result:=public.submit_main_event_registration(p_payload);
  v_registration_id:=(v_result->>'registration_id')::uuid;
  if v_role='Owner' then
    update public.caleris_member_registrations
    set initial_division=v_division,
        engine_choice=v_engine_choice,
        requested_engine_name=case when v_engine_choice='new' then v_engine_name else null end,
        selected_engine_id=case when v_engine_choice='buy' then v_engine_id else null end
    where id=v_registration_id and user_id=(select auth.uid()) and status='pending';
  end if;
  return v_result;
end;
$function$;
create or replace function public.admin_review_main_event_registration_v2(
  p_registration_id uuid,
  p_decision text,
  p_review_note text default null
)
returns jsonb
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_actor uuid:=(select auth.uid());
  v_registration public.caleris_member_registrations%rowtype;
  v_result jsonb;
  v_team_id uuid;
  v_team_wallet uuid;
  v_owner_wallet uuid;
  v_driver_wallet uuid;
  v_bank_wallet uuid;
  v_seller_wallet uuid;
  v_balance numeric;
  v_engine_id uuid;
  v_engine_owner uuid;
  v_engine_price numeric;
  v_count integer;
  v_ai_count integer;
  v_pending_count integer;
  v_available_slots integer;
  v_ai_replacement jsonb;
  v_division text;
begin
  if v_actor is null or not exists(select 1 from public.site_admins where user_id=v_actor) then
    raise exception 'Akses administrator diperlukan.';
  end if;
  select * into v_registration
  from public.caleris_member_registrations
  where id=p_registration_id
  for update;
  if not found or v_registration.status<>'pending' then
    raise exception 'Pendaftaran tidak ditemukan atau sudah diproses.';
  end if;

  if p_decision='reject' then
    return public.admin_review_member_registration(p_registration_id,p_decision,p_review_note);
  end if;
  if p_decision<>'approve' then raise exception 'Keputusan tidak valid.'; end if;

  if v_registration.requested_role='Owner' then
    v_division:=v_registration.initial_division;
    if v_division not in ('premio','zwei') then raise exception 'Divisi awal tidak valid.'; end if;
    perform pg_catalog.pg_advisory_xact_lock(
      pg_catalog.hashtextextended('main-event-division:'||v_division,0)
    );
    select count(*) into v_count from public.teams t
    where lower(t.division_key)=v_division
      and not exists(select 1 from public.caleris_ai_fixture_archives fa where fa.team_id=t.id)
      and not exists(select 1 from public.caleris_ai_teams ai where ai.team_id=t.id and ai.population_state='bankrupt');
    select count(*) into v_ai_count from public.teams t
      join public.caleris_ai_teams ai on ai.team_id=t.id and ai.population_state='active'
    where lower(t.division_key)=v_division
      and not exists(select 1 from public.caleris_ai_fixture_archives fa where fa.team_id=t.id);
    select count(*) into v_pending_count from public.caleris_member_registrations r
    where r.requested_role='Owner' and r.status='pending' and r.initial_division=v_division and r.id<>p_registration_id;
    v_available_slots:=greatest(12-v_count,0)+v_ai_count;
    if v_count>12 or v_pending_count>=v_available_slots then
      raise exception 'Divisi tidak memiliki slot atau AI Team pengganti yang tersedia.';
    end if;

    if v_registration.engine_choice='buy' then
      select e.owner_team_id,e.asking_price into v_engine_owner,v_engine_price
      from public.caleris_engines e
      where e.id=v_registration.selected_engine_id and e.is_active and e.is_for_sale
        and e.owner_team_id is not null
      for update;
      if not found or v_engine_price not between 5000000 and 25000000 then
        raise exception 'Engine sudah tidak tersedia atau harga tidak valid.';
      end if;
    elsif v_registration.engine_choice<>'new'
      or nullif(btrim(v_registration.requested_engine_name),'') is null then
      raise exception 'Pilihan Engine pendaftaran tidak valid.';
    end if;
  end if;

  v_result:=public.admin_review_member_registration(p_registration_id,p_decision,p_review_note);

  if v_registration.requested_role='Driver' then
    select id into v_driver_wallet
    from public.economy_wallet_accounts
    where account_kind='driver'
      and member_id=(v_result->>'member_id')::uuid
      and is_active
    for update;
    select id into v_bank_wallet from public.economy_wallet_accounts
    where account_kind='vreeo_bank' and is_active order by created_at limit 1 for update;
    if v_driver_wallet is null or v_bank_wallet is null then
      raise exception 'Wallet Driver atau VreeoBank belum tersedia.';
    end if;
    perform private.post_economy_transaction(
      v_bank_wallet,v_driver_wallet,10000000,'bank_reward',
      'Main Event initial Driver capital','main-event-driver-capital:'||p_registration_id::text,
      v_actor,jsonb_build_object('registration_id',p_registration_id,'opening_capital',true),null,false
    );
  else
    v_team_id:=(v_result->>'team_id')::uuid;
    update public.teams set division_key=v_division where id=v_team_id;
    v_ai_replacement:=private.caleris_replace_ai_team_with_human_team(v_team_id,v_division,p_registration_id,v_actor);

    select id into v_team_wallet from public.economy_wallet_accounts
    where account_kind='team' and team_id=v_team_id and is_active for update;
    select id into v_owner_wallet from public.economy_wallet_accounts
    where account_kind='team_owner'
      and member_id=(v_result->>'member_id')::uuid and is_active for update;
    select id into v_bank_wallet from public.economy_wallet_accounts
    where account_kind='vreeo_bank' and is_active order by created_at limit 1 for update;
    if v_team_wallet is null or v_owner_wallet is null or v_bank_wallet is null then
      raise exception 'Wallet Team, Owner, atau VreeoBank belum tersedia.';
    end if;

    v_balance:=case when v_division='premio' then 800000000 else 500000000 end;
    perform private.post_economy_transaction(
      v_bank_wallet,v_team_wallet,v_balance,'bank_reward',
      'Main Event initial team capital · '||upper(v_division),
      'main-event-team-capital:'||p_registration_id::text,
      v_actor,jsonb_build_object('registration_id',p_registration_id,'division',v_division,'opening_capital',true),null,false
    );

    if v_registration.engine_choice='new' then
      if exists(select 1 from public.caleris_engines where lower(name)=lower(v_registration.requested_engine_name)) then
        raise exception 'Nama Engine sudah digunakan.';
      end if;
      perform private.post_economy_transaction(
        v_team_wallet,v_bank_wallet,80000000,'admin_adjustment',
        'New Engine manufacturing · '||v_registration.requested_engine_name,
        'main-event-new-engine:'||p_registration_id::text,
        v_actor,jsonb_build_object('registration_id',p_registration_id,'engine_manufacturing',true),null,false
      );
      insert into public.caleris_engines(
        name,manufacturer,country_of_origin,description,is_active,owner_team_id
      ) values (
        v_registration.requested_engine_name,v_registration.team_name,
        v_registration.team_base_nation,
        'Engine manufactured for '||v_registration.team_name,true,v_team_id
      ) returning id into v_engine_id;
    else
      select owner_team_id,asking_price into v_engine_owner,v_engine_price
      from public.caleris_engines
      where id=v_registration.selected_engine_id and is_for_sale
        and owner_team_id is not null
      for update;
      if not found or v_engine_owner=v_team_id then raise exception 'Engine tidak lagi tersedia.'; end if;
      select id into v_seller_wallet from public.economy_wallet_accounts
      where account_kind='team' and team_id=v_engine_owner and is_active for update;
      if v_seller_wallet is null then raise exception 'Wallet tim penjual tidak ditemukan.'; end if;
      perform private.post_economy_transaction(
        v_team_wallet,v_seller_wallet,v_engine_price,'transfer',
        'Engine purchase · '||v_registration.team_name,
        'main-event-engine-purchase:'||p_registration_id::text,
        v_actor,jsonb_build_object('registration_id',p_registration_id,'engine_id',v_registration.selected_engine_id,'seller_team_id',v_engine_owner),null,false
      );
      update public.caleris_engines
      set owner_team_id=v_team_id,is_for_sale=false,asking_price=null
      where id=v_registration.selected_engine_id;
      v_engine_id:=v_registration.selected_engine_id;
    end if;

    insert into public.caleris_team_engines(season_id,team_id,engine_id,assigned_by)
    select s.id,v_team_id,v_engine_id,v_actor
    from public.license_seasons s
    where s.status='active'
    order by s.created_at desc
    limit 1
    on conflict(season_id,team_id) do update
      set engine_id=excluded.engine_id,assigned_at=now(),assigned_by=excluded.assigned_by;

    if v_registration.engine_choice='buy' then
      delete from public.caleris_team_engines
      where team_id=v_engine_owner and engine_id=v_engine_id
        and season_id in (select id from public.license_seasons where status='active');
    end if;
  end if;

  return v_result||jsonb_build_object('ai_team_replacement',coalesce(v_ai_replacement,'{}'::jsonb),'initial_capital',case
    when v_registration.requested_role='Driver' then 10000000
    when v_division='premio' then 800000000
    when v_division='zwei' then 500000000
    else 0 end,'engine_id',v_engine_id);
end;
$function$;
create or replace view public.caleris_member_directory as
SELECT m.id,
    m.character_name,
    m.role,
    m.team_id,
    m.license,
    COALESCE(ai.public_member_id,p.public_member_id) AS public_member_id,
    COALESCE(ai.nationality,p.nationality,demo.nationality) AS nationality,
    p.avatar_path,
        COALESCE(ai.avatar_url,COALESCE(ai.hometown,CASE
            WHEN m.character_name ~~ 'TEST · %'::text THEN ('https://api.dicebear.com/9.x/personas/svg?seed='::text || replace(regexp_replace(m.character_name, '^TEST · '::text, ''::text), ' '::text, '%20'::text)) || '&backgroundColor=b6e3f4,c0aede,d1d4f9'::text
            ELSE NULL::text
        END) AS avatar_url,
        CASE
            WHEN m.character_name ~~ 'TEST · %'::text THEN COALESCE(p.hometown, demo.hometown)
            ELSE NULL::text
        END) AS hometown,
    (ai.member_id IS NOT NULL) AS is_ai,
    ai.biography AS ai_biography,
    ai.personality_key AS ai_personality_key,
    continuity.status AS continuity_status,
    m.member_code
   FROM members m
     LEFT JOIN profiles p ON p.member_id = m.id
     LEFT JOIN caleris_ai_drivers ai ON ai.member_id=m.id
     LEFT JOIN ( VALUES ('TEST · Aiden Mercer'::text,'United Kingdom'::text,'Bristol, United Kingdom'::text), ('TEST · Luca Bennett'::text,'Australia'::text,'Perth, Australia'::text), ('TEST · Mateo Silva'::text,'Brazil'::text,'São Paulo, Brazil'::text), ('TEST · Noah Fischer'::text,'Germany'::text,'Munich, Germany'::text), ('TEST · Ethan Laurent'::text,'France'::text,'Nice, France'::text), ('TEST · Kai Nakamura'::text,'Japan'::text,'Yokohama, Japan'::text), ('TEST · Theo Andersson'::text,'Sweden'::text,'Gothenburg, Sweden'::text), ('TEST · Rafael Costa'::text,'Portugal'::text,'Porto, Portugal'::text), ('TEST · Milan Petrov'::text,'Serbia'::text,'Belgrade, Serbia'::text), ('TEST · Oscar Lind'::text,'Denmark'::text,'Copenhagen, Denmark'::text), ('TEST · Enzo Moreau'::text,'France'::text,'Bordeaux, France'::text), ('TEST · Leon Hartmann'::text,'Germany'::text,'Hamburg, Germany'::text), ('TEST · Adrian Keller'::text,'Switzerland'::text,'Basel, Switzerland'::text), ('TEST · Arman Wijaya'::text,'Indonesia'::text,'Bandung, Indonesia'::text), ('TEST · Dario Novak'::text,'Croatia'::text,'Zagreb, Croatia'::text), ('TEST · Felix Romano'::text,'Italy'::text,'Rome, Italy'::text), ('TEST · Gabriel Santos'::text,'Brazil'::text,'Rio de Janeiro, Brazil'::text), ('TEST · Hugo Martin'::text,'Spain'::text,'Valencia, Spain'::text), ('TEST · Jasper Cole'::text,'United States'::text,'Austin, United States'::text), ('TEST · Mikael Rossi'::text,'Italy'::text,'Turin, Italy'::text), ('TEST · Nico Tanaka'::text,'Japan'::text,'Nagoya, Japan'::text), ('TEST · Ren Ito'::text,'Japan'::text,'Sapporo, Japan'::text), ('TEST · Soren Dahl'::text,'Norway'::text,'Oslo, Norway'::text), ('TEST · Tomas Varga'::text,'Hungary'::text,'Budapest, Hungary'::text)) demo(character_name, nationality, hometown) ON demo.character_name = m.character_name
     LEFT JOIN LATERAL (SELECT a.status FROM public.caleris_ai_driver_continuity_assignments a WHERE a.driver_member_id=m.id AND a.status IN ('active','bench') ORDER BY a.created_at DESC LIMIT 1) continuity ON true
  WHERE NOT EXISTS(SELECT 1 FROM public.caleris_ai_fixture_archives fa WHERE fa.team_id=m.team_id);
create or replace view public.caleris_driver_market_directory as
select m.id,m.character_name,m.role,m.team_id,m.license,coalesce(ai.nationality,p.nationality) as nationality,
 coalesce(a.attributes,'{}'::jsonb) as attributes,c.ends_on as contract_ends_on,
 case when m.team_id is null then 'Free Agent'
  when n.move_type='loan' and n.status=any(array['offered','negotiating','seller_accepted','pending_fia','approved_waiting_window','approved','loan_active']) then 'Loan List'
  when n.move_type='transfer' and n.status=any(array['offered','negotiating','seller_accepted','pending_fia','approved_waiting_window','approved']) then 'Transfer List'
  else 'Under Contract' end as market_status,
 coalesce(ai.public_member_id,p.public_member_id) as public_member_id,(ai.member_id is not null) as is_ai,
 ai.avatar_url,ai.hometown,continuity.status as continuity_status
from public.members m left join public.profiles p on p.member_id=m.id
left join public.caleris_ai_drivers ai on ai.member_id=m.id
left join public.caleris_driver_attributes a on a.member_id=m.id
left join lateral(select ct.ends_on from public.contracts ct where ct.member_id=m.id and ct.status='active' order by ct.ends_on desc nulls last,ct.created_at desc limit 1) c on true
left join lateral(select n.move_type,n.status from public.caleris_driver_move_negotiations n where n.driver_member_id=m.id
 and n.status=any(array['offered','negotiating','seller_accepted','pending_fia','approved_waiting_window','approved','loan_active']) order by n.created_at desc limit 1) n on true
left join lateral(select a.status from public.caleris_ai_driver_continuity_assignments a where a.driver_member_id=m.id and a.status in ('active','bench') order by a.created_at desc limit 1) continuity on true
where (m.role='Driver' or (m.role='Public' and m.team_id is null) or (m.role is null and m.team_id is null))
 and not exists(select 1 from public.caleris_ai_fixture_archives fa where fa.team_id=m.team_id);
create or replace view public.caleris_team_directory as
select t.id,t.name,t.division_key,t.takeover_listed,
 ((select v.total_valuation from public.caleris_team_valuations v where v.team_id=t.id order by v.assessed_at desc,v.id desc limit 1))::numeric as latest_valuation,
 coalesce(tp.main_color,'#7A263A') as main_color,coalesce(tp.secondary_color,'#C6A33A') as secondary_color,
 (ai.team_id is not null) as is_ai,ai.population_state
from public.teams t left join public.caleris_team_profiles tp on tp.team_id=t.id
left join public.caleris_ai_teams ai on ai.team_id=t.id
where not exists(select 1 from public.caleris_ai_fixture_archives fa where fa.team_id=t.id)
 and coalesce(ai.population_state,'active')='active';
commit;