-- Stage 3 division lifecycle core. Historical standings and snapshots are never rewritten.
create table if not exists public.caleris_division_tier_catalog (
 division_key text primary key, tier smallint not null unique check(tier between 1 and 5),
 division_name text not null, promotion_places smallint not null default 0 check(promotion_places between 0 and 2),
 relegation_places smallint not null default 0 check(relegation_places between 0 and 2),
 team_capacity smallint not null default 12 check(team_capacity=12),
 driver_capacity smallint not null default 24 check(driver_capacity=24),
 is_enabled boolean not null default true, updated_at timestamptz not null default now()
);
insert into public.caleris_division_tier_catalog(division_key,tier,division_name,promotion_places,relegation_places) values
 ('premio',1,'Caleris Premio',0,1),('zwei',2,'Caleris Zwei',1,2),
 ('tres',3,'Caleris Tres',2,2),('rookies',4,'Caleris Rookies',2,2),
 ('development',5,'Caleris Development',2,0)
on conflict(division_key) do update set tier=excluded.tier,division_name=excluded.division_name,
 promotion_places=excluded.promotion_places,relegation_places=excluded.relegation_places,
 team_capacity=12,driver_capacity=24,is_enabled=true,updated_at=now();

create table if not exists public.caleris_division_transition_runs(
 id uuid primary key default gen_random_uuid(), season_id uuid not null unique references public.license_seasons(id) on delete restrict,
 status text not null default 'processing' check(status in ('processing','completed','needs_admin')),
 result jsonb not null default '{}'::jsonb,error_message text,started_at timestamptz not null default now(),
 completed_at timestamptz,updated_at timestamptz not null default now()
);
create table if not exists public.caleris_division_transition_events(
 id uuid primary key default gen_random_uuid(),season_id uuid not null references public.license_seasons(id) on delete restrict,
 team_id uuid not null references public.teams(id) on delete restrict,replacement_team_id uuid references public.teams(id) on delete restrict,
 event_type text not null,from_division_key text,to_division_key text,final_points numeric,final_position integer,
 created_at timestamptz not null default now(),unique(season_id,team_id,event_type)
);
create table if not exists public.caleris_division_activation_runs(
 id uuid primary key default gen_random_uuid(),season_id uuid not null references public.license_seasons(id) on delete restrict,
 division_key text not null references public.caleris_division_tier_catalog(division_key),
 status text not null default 'processing' check(status in ('processing','completed','needs_admin')),
 result jsonb not null default '{}'::jsonb,error_message text,created_at timestamptz not null default now(),
 updated_at timestamptz not null default now(),unique(season_id,division_key)
);
alter table public.caleris_division_tier_catalog enable row level security;
alter table public.caleris_division_transition_runs enable row level security;
alter table public.caleris_division_transition_events enable row level security;
alter table public.caleris_division_activation_runs enable row level security;
drop policy if exists "Authenticated members read division tier catalog" on public.caleris_division_tier_catalog;
create policy "Authenticated members read division tier catalog" on public.caleris_division_tier_catalog for select to authenticated using(true);
drop policy if exists "Admins read division transition runs" on public.caleris_division_transition_runs;
create policy "Admins read division transition runs" on public.caleris_division_transition_runs for select to authenticated using(public.is_caleris_fia_or_admin());
drop policy if exists "Admins read division transition events" on public.caleris_division_transition_events;
create policy "Admins read division transition events" on public.caleris_division_transition_events for select to authenticated using(public.is_caleris_fia_or_admin());
drop policy if exists "Admins read division activation runs" on public.caleris_division_activation_runs;
create policy "Admins read division activation runs" on public.caleris_division_activation_runs for select to authenticated using(public.is_caleris_fia_or_admin());

create or replace function private.caleris_is_valid_human_team(p_team_id uuid)
returns boolean language sql stable security definer set search_path to ''
as $$
 select exists(select 1 from public.teams t where t.id=p_team_id
  and not exists(select 1 from public.caleris_ai_teams ai where ai.team_id=t.id)
  and exists(select 1 from public.members m where m.team_id=t.id and m.role='Owner')
  and not exists(select 1 from public.caleris_team_inactivity_states s
    where s.team_id=t.id and s.status in ('frozen','awaiting_compensation')));
$$;
create or replace function private.caleris_is_active_division_team(p_team_id uuid)
returns boolean language sql stable security definer set search_path to ''
as $$
 select exists(select 1 from public.caleris_ai_teams ai where ai.team_id=p_team_id and ai.population_state='active')
   or private.caleris_is_valid_human_team(p_team_id);
$$;
create or replace function private.caleris_notify_division_admins(p_key text,p_title text,p_body text,p_metadata jsonb default '{}'::jsonb)
returns integer language plpgsql security definer set search_path to ''
as $$
declare v_count integer;
begin
 insert into public.caleris_notifications(member_id,category,title,body,href,metadata,idempotency_key)
 select p.member_id,'admin_alert',p_title,p_body,'/admin/operations',coalesce(p_metadata,'{}'::jsonb),p_key||':'||p.member_id::text
 from public.site_admins a join public.profiles p on p.user_id=a.user_id
 where p.member_id is not null on conflict(idempotency_key) do nothing;
 get diagnostics v_count=row_count; return v_count;
end;
$$;

create or replace function private.caleris_apply_division_transition(p_season_id uuid)
returns jsonb language plpgsql security definer set search_path to ''
as $$
declare
 v_season public.license_seasons%rowtype; v_run public.caleris_division_transition_runs%rowtype;
 v_lower record; v_upper record; v_bottom record; v_move record; v_reserve uuid;
 v_active integer; v_standings integer; v_reserves integer; v_bottom_ai integer;
 v_lowest text; v_max_tier integer; v_promote integer; v_relegate integer;
 v_moved integer:=0; v_rotated integer:=0; v_result jsonb;
begin
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('division-transition:'||p_season_id::text,0));
 select * into v_season from public.license_seasons where id=p_season_id for update;
 if not found or v_season.status<>'completed' then return jsonb_build_object('status','skipped','reason','season_not_completed'); end if;
 if not exists(select 1 from public.license_season_divisions where season_id=p_season_id)
  or exists(select 1 from public.license_season_divisions where season_id=p_season_id and status<>'completed') then
  return jsonb_build_object('status','skipped','reason','divisions_not_finalized');
 end if;
 insert into public.caleris_division_transition_runs(season_id,status) values(p_season_id,'processing') on conflict(season_id) do nothing;
 select * into v_run from public.caleris_division_transition_runs where season_id=p_season_id for update;
 if v_run.status='completed' then return coalesce(v_run.result,jsonb_build_object('status','completed','idempotent',true)); end if;
 update public.caleris_division_transition_runs set status='processing',error_message=null,updated_at=now() where id=v_run.id;
 create temporary table if not exists pg_temp.caleris_stage3_moves(
  team_id uuid primary key,from_key text not null,to_key text not null,event_type text not null,
  final_points numeric,final_position integer) on commit drop;
 create temporary table if not exists pg_temp.caleris_stage3_bottom_ai(
  team_id uuid primary key,division_key text not null,final_points numeric,final_position integer) on commit drop;
 truncate table pg_temp.caleris_stage3_moves; truncate table pg_temp.caleris_stage3_bottom_ai;
 select max(c.tier) into v_max_tier from public.license_season_divisions d
 join public.caleris_division_tier_catalog c on c.division_key=d.division_key and c.is_enabled where d.season_id=p_season_id;
 if v_max_tier is null then
  update public.caleris_division_transition_runs set status='completed',result=jsonb_build_object('status','completed','moves',0),
   completed_at=now(),updated_at=now() where id=v_run.id;
  return jsonb_build_object('status','completed','moves',0);
 end if;
 for v_lower in
  select d.id division_id,d.division_key,c.tier,c.promotion_places from public.license_season_divisions d
  join public.caleris_division_tier_catalog c on c.division_key=d.division_key and c.is_enabled
  where d.season_id=p_season_id and c.tier>1 and c.tier<=v_max_tier order by c.tier
 loop
  select d.id division_id,d.division_key,c.relegation_places into v_upper
  from public.license_season_divisions d join public.caleris_division_tier_catalog c on c.division_key=d.division_key
  where d.season_id=p_season_id and c.tier=v_lower.tier-1;
  if not found then continue; end if;
  v_promote:=v_lower.promotion_places; v_relegate:=v_upper.relegation_places;
  if v_promote<>v_relegate then
   update public.caleris_division_transition_runs set status='needs_admin',error_message='Promotion/relegation counts do not balance.',
    result=jsonb_build_object('status','needs_admin','upper',v_upper.division_key,'lower',v_lower.division_key),updated_at=now() where id=v_run.id;
   perform private.caleris_notify_division_admins('division-transition:'||p_season_id||':rule-mismatch',
    'Division transition needs Admin review','Promotion and relegation counts are not balanced.',
    jsonb_build_object('season_id',p_season_id,'upper',v_upper.division_key,'lower',v_lower.division_key));
   return jsonb_build_object('status','needs_admin','reason','promotion_relegation_count_mismatch');
  end if;
  select count(*) into v_active from public.teams t where lower(t.division_key)=lower(v_upper.division_key) and private.caleris_is_active_division_team(t.id);
  select count(*) into v_standings from public.license_team_final_standings fs join public.teams t on t.id=fs.team_id
   where fs.season_division_id=v_upper.division_id and lower(t.division_key)=lower(v_upper.division_key) and private.caleris_is_active_division_team(t.id);
  if v_active<>12 or v_standings<>12 then
   update public.caleris_division_transition_runs set status='needs_admin',error_message='Upper division capacity or standings invalid.',
    result=jsonb_build_object('status','needs_admin','division_key',v_upper.division_key,'active',v_active,'standings',v_standings),updated_at=now() where id=v_run.id;
   perform private.caleris_notify_division_admins('division-transition:'||p_season_id||':capacity:'||v_upper.division_key,
    'Division transition blocked by roster integrity','The active roster and standings must each contain exactly 12 valid teams.',
    jsonb_build_object('season_id',p_season_id,'division_key',v_upper.division_key,'active',v_active,'standings',v_standings));
   return jsonb_build_object('status','needs_admin','reason','upper_division_capacity_invalid');
  end if;
  select count(*) into v_active from public.teams t where lower(t.division_key)=lower(v_lower.division_key) and private.caleris_is_active_division_team(t.id);
  select count(*) into v_standings from public.license_team_final_standings fs join public.teams t on t.id=fs.team_id
   where fs.season_division_id=v_lower.division_id and lower(t.division_key)=lower(v_lower.division_key) and private.caleris_is_active_division_team(t.id);
  if v_active<>12 or v_standings<>12 then
   update public.caleris_division_transition_runs set status='needs_admin',error_message='Lower division capacity or standings invalid.',
    result=jsonb_build_object('status','needs_admin','division_key',v_lower.division_key,'active',v_active,'standings',v_standings),updated_at=now() where id=v_run.id;
   perform private.caleris_notify_division_admins('division-transition:'||p_season_id||':capacity:'||v_lower.division_key,
    'Division transition blocked by roster integrity','The active roster and standings must each contain exactly 12 valid teams.',
    jsonb_build_object('season_id',p_season_id,'division_key',v_lower.division_key,'active',v_active,'standings',v_standings));
   return jsonb_build_object('status','needs_admin','reason','lower_division_capacity_invalid');
  end if;
  insert into pg_temp.caleris_stage3_moves(team_id,from_key,to_key,event_type,final_points,final_position)
  with ranked as (
   select fs.team_id,fs.final_points,fs.final_position,row_number() over(order by fs.final_points desc,fs.final_position,fs.team_id) rn
   from public.license_team_final_standings fs join public.teams t on t.id=fs.team_id
   where fs.season_division_id=v_lower.division_id and lower(t.division_key)=lower(v_lower.division_key) and private.caleris_is_active_division_team(t.id))
  select team_id,v_lower.division_key,v_upper.division_key,'automatic_promotion',final_points,final_position from ranked where rn<=v_promote;
  insert into pg_temp.caleris_stage3_moves(team_id,from_key,to_key,event_type,final_points,final_position)
  with ranked as (
   select fs.team_id,fs.final_points,fs.final_position,row_number() over(order by fs.final_points asc,fs.final_position desc,fs.team_id desc) rn
   from public.license_team_final_standings fs join public.teams t on t.id=fs.team_id
   where fs.season_division_id=v_upper.division_id and lower(t.division_key)=lower(v_upper.division_key) and private.caleris_is_active_division_team(t.id))
  select team_id,v_upper.division_key,v_lower.division_key,'automatic_relegation',final_points,final_position from ranked where rn<=v_relegate;
 end loop;
 select d.division_key into v_lowest from public.license_season_divisions d
 join public.caleris_division_tier_catalog c on c.division_key=d.division_key and c.is_enabled
 where d.season_id=p_season_id order by c.tier desc limit 1;
 with ranked as (
  select fs.team_id,fs.final_points,fs.final_position,row_number() over(order by fs.final_points asc,fs.final_position desc,fs.team_id desc) rn
  from public.license_team_final_standings fs join public.license_season_divisions d on d.id=fs.season_division_id
  join public.teams t on t.id=fs.team_id where d.season_id=p_season_id and lower(d.division_key)=lower(v_lowest)
   and lower(t.division_key)=lower(v_lowest) and private.caleris_is_active_division_team(t.id))
 select count(*) into v_bottom_ai from ranked join public.caleris_ai_teams ai on ai.team_id=ranked.team_id and ai.population_state='active' where ranked.rn<=2;
 select count(*) into v_reserves from public.caleris_ai_teams where population_state='reserve';
 if v_reserves<v_bottom_ai then
  update public.caleris_division_transition_runs set status='needs_admin',error_message='Reserve AI Team pool insufficient for bottom division protection.',
   result=jsonb_build_object('status','needs_admin','division_key',v_lowest,'reserve_available',v_reserves,'reserve_required',v_bottom_ai),updated_at=now() where id=v_run.id;
  perform private.caleris_notify_division_admins('division-transition:'||p_season_id||':reserve-shortage',
   'Bottom division needs reserve AI Teams','No promotion/relegation changes were applied because the reserve pool is insufficient.',
   jsonb_build_object('season_id',p_season_id,'division_key',v_lowest,'reserve_available',v_reserves,'reserve_required',v_bottom_ai));
  return jsonb_build_object('status','needs_admin','reason','reserve_ai_pool_insufficient');
 end if;
 insert into pg_temp.caleris_stage3_bottom_ai(team_id,division_key,final_points,final_position)
 with ranked as (
  select fs.team_id,fs.final_points,fs.final_position,row_number() over(order by fs.final_points asc,fs.final_position desc,fs.team_id desc) rn
  from public.license_team_final_standings fs join public.license_season_divisions d on d.id=fs.season_division_id
  join public.teams t on t.id=fs.team_id where d.season_id=p_season_id and lower(d.division_key)=lower(v_lowest)
   and lower(t.division_key)=lower(v_lowest) and private.caleris_is_active_division_team(t.id))
 select ranked.team_id,v_lowest,ranked.final_points,ranked.final_position from ranked
 join public.caleris_ai_teams ai on ai.team_id=ranked.team_id and ai.population_state='active' where ranked.rn<=2;
 for v_move in select * from pg_temp.caleris_stage3_moves order by from_key,to_key,team_id loop
  update public.teams set division_key=v_move.to_key where id=v_move.team_id;
  insert into public.caleris_division_transition_events(season_id,team_id,event_type,from_division_key,to_division_key,final_points,final_position)
  values(p_season_id,v_move.team_id,v_move.event_type,v_move.from_key,v_move.to_key,v_move.final_points,v_move.final_position)
  on conflict(season_id,team_id,event_type) do nothing;
  v_moved:=v_moved+1;
 end loop;
 for v_bottom in select * from pg_temp.caleris_stage3_bottom_ai order by final_points,final_position desc,team_id loop
  select ai.team_id into v_reserve from public.caleris_ai_teams ai join public.teams t on t.id=ai.team_id
   where ai.population_state='reserve' order by ai.created_at,ai.ai_code limit 1 for update of ai,t;
  if v_reserve is null then raise exception 'Reserve AI Team pool changed during locked transition.'; end if;
  update public.caleris_ai_teams set population_state='reserve',bankrupt_at=null,bankrupt_reason=null,updated_at=now()
   where team_id=v_bottom.team_id and population_state='active';
  update public.teams set division_key=null,takeover_listed=false where id=v_bottom.team_id;
  update public.caleris_ai_teams set population_state='active',bankrupt_at=null,bankrupt_reason=null,last_activity_at=now(),updated_at=now()
   where team_id=v_reserve and population_state='reserve';
  update public.teams set division_key=v_bottom.division_key where id=v_reserve;
  insert into public.caleris_division_transition_events(season_id,team_id,replacement_team_id,event_type,from_division_key,to_division_key,final_points,final_position)
   values(p_season_id,v_bottom.team_id,v_reserve,'bottom_division_ai_reserve_rotation',v_bottom.division_key,v_bottom.division_key,v_bottom.final_points,v_bottom.final_position)
   on conflict(season_id,team_id,event_type) do nothing;
  v_rotated:=v_rotated+1;
 end loop;
 v_result:=jsonb_build_object('status','completed','season_id',p_season_id,'promotion_relegation_moves',v_moved,
  'bottom_division_ai_rotations',v_rotated,'lowest_active_division',v_lowest);
 update public.caleris_division_transition_runs set status='completed',result=v_result,error_message=null,completed_at=now(),updated_at=now() where id=v_run.id;
 return v_result;
end;
$$;

create or replace function private.caleris_prepare_next_division(p_next_season_id uuid)
returns jsonb language plpgsql security definer set search_path to ''
as $$
declare
 v_next public.license_seasons%rowtype; v_prior public.license_seasons%rowtype; v_division record;
 v_tier integer; v_key text; v_name text; v_ids uuid[]; v_reserves integer; v_humans integer; v_ais integer; v_active integer;
 v_run public.caleris_division_activation_runs%rowtype; v_transition public.caleris_division_transition_runs%rowtype;
begin
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('division-activation:'||p_next_season_id::text,0));
 select * into v_next from public.license_seasons where id=p_next_season_id for update;
 if not found or v_next.status<>'draft' then return jsonb_build_object('status','skipped','reason','next_season_not_draft'); end if;
 select * into v_prior from public.license_seasons s where s.status='completed' and s.ends_on<v_next.starts_on
  and exists(select 1 from public.license_season_divisions d where d.season_id=s.id)
  and not exists(select 1 from public.license_season_divisions d where d.season_id=s.id and d.status<>'completed')
  order by s.ends_on desc,s.created_at desc limit 1;
 if not found then return jsonb_build_object('status','skipped','reason','no_completed_prior_season'); end if;
 select * into v_transition from public.caleris_division_transition_runs where season_id=v_prior.id;
 if found and v_transition.status<>'completed' then
  return jsonb_build_object('status','needs_admin','reason','prior_division_transition_not_completed');
 end if;
 select max(c.tier) into v_tier from public.license_season_divisions d
  join public.caleris_division_tier_catalog c on c.division_key=d.division_key and c.is_enabled where d.season_id=v_prior.id;
 if v_tier is null or v_tier>=5 then return jsonb_build_object('status','skipped','reason','division_limit_reached'); end if;
 for v_division in select d.division_key,c.tier from public.license_season_divisions d
  join public.caleris_division_tier_catalog c on c.division_key=d.division_key and c.is_enabled
  where d.season_id=v_prior.id order by c.tier loop
  select count(*) into v_active from public.teams t where lower(t.division_key)=lower(v_division.division_key) and private.caleris_is_active_division_team(t.id);
  select count(*) into v_ais from public.teams t join public.caleris_ai_teams ai on ai.team_id=t.id and ai.population_state='active'
   where lower(t.division_key)=lower(v_division.division_key);
  select count(*) into v_humans from public.teams t where lower(t.division_key)=lower(v_division.division_key) and private.caleris_is_valid_human_team(t.id);
  if v_active<>12 or v_ais<>0 or v_humans<>12 then
   return jsonb_build_object('status','skipped','reason','active_divisions_not_fully_human','division_key',v_division.division_key);
  end if;
 end loop;
 select division_key,division_name into v_key,v_name from public.caleris_division_tier_catalog where tier=v_tier+1 and is_enabled;
 if v_key is null then return jsonb_build_object('status','skipped','reason','next_tier_not_configured'); end if;
 insert into public.caleris_division_activation_runs(season_id,division_key,status) values(p_next_season_id,v_key,'processing')
  on conflict(season_id,division_key) do nothing;
 select * into v_run from public.caleris_division_activation_runs where season_id=p_next_season_id and division_key=v_key for update;
 if v_run.status='completed' then return coalesce(v_run.result,jsonb_build_object('status','completed','idempotent',true)); end if;
 select count(*) into v_reserves from public.caleris_ai_teams where population_state='reserve';
 if v_reserves<12 then
  update public.caleris_division_activation_runs set status='needs_admin',error_message='Fewer than 12 reserve AI Teams are available.',updated_at=now() where id=v_run.id;
  perform private.caleris_notify_division_admins('division-activation:'||p_next_season_id||':'||v_key||':reserve-shortage',
   'New division activation blocked','The next division '||v_name||' needs 12 reserve AI Teams; only '||v_reserves||' are available. No partial division was activated.',
   jsonb_build_object('season_id',p_next_season_id,'division_key',v_key,'reserve_available',v_reserves,'reserve_required',12));
  return jsonb_build_object('status','needs_admin','reason','reserve_ai_pool_insufficient');
 end if;
 select array_agg(team_id order by created_at,ai_code) into v_ids from
  (select team_id,created_at,ai_code from public.caleris_ai_teams where population_state='reserve' order by created_at,ai_code limit 12) q;
 if coalesce(cardinality(v_ids),0)<>12 then
  update public.caleris_division_activation_runs set status='needs_admin',error_message='Reserve selection did not return 12 records.',updated_at=now() where id=v_run.id;
  perform private.caleris_notify_division_admins('division-activation:'||p_next_season_id||':'||v_key||':integrity',
   'New division activation needs Admin recovery','Reserve selection failed integrity validation. No division was activated.',
   jsonb_build_object('season_id',p_next_season_id,'division_key',v_key));
  return jsonb_build_object('status','needs_admin','reason','reserve_selection_integrity_failure');
 end if;
 insert into public.license_season_divisions(season_id,division_key,division_name,status)
  values(p_next_season_id,v_key,v_name,'draft') on conflict(season_id,division_key) do nothing;
 update public.caleris_ai_teams set population_state='active',bankrupt_at=null,bankrupt_reason=null,last_activity_at=now(),updated_at=now()
  where team_id=any(v_ids) and population_state='reserve';
 if (select count(*) from public.caleris_ai_teams where team_id=any(v_ids) and population_state='active')<>12 then
  raise exception 'Reserve AI Team activation did not update exactly 12 entities.';
 end if;
 update public.teams set division_key=v_key where id=any(v_ids);
 update public.caleris_division_activation_runs set status='completed',
  result=jsonb_build_object('status','completed','division_key',v_key,'division_name',v_name,'activated_ai_teams',12,'driver_capacity',24),
  error_message=null,updated_at=now() where id=v_run.id;
 return jsonb_build_object('status','completed','division_key',v_key,'division_name',v_name,'activated_ai_teams',12,'driver_capacity',24);
end;
$$;

create or replace function private.caleris_on_season_completed()
returns trigger language plpgsql security definer set search_path to ''
as $$
begin
 if old.status='active' and new.status='completed' then perform private.caleris_apply_division_transition(new.id); end if;
 return new;
end;
$$;
drop trigger if exists caleris_apply_division_transition_on_season_completed on public.license_seasons;
create trigger caleris_apply_division_transition_on_season_completed after update of status on public.license_seasons
for each row execute function private.caleris_on_season_completed();

create or replace function private.process_season_lifecycle()
returns jsonb language plpgsql security definer set search_path to ''
as $$
declare
 v_today date:=(now() at time zone 'Asia/Jakarta')::date; v_completed integer:=0; v_contracts_ended integer:=0;
 v_activated integer:=0; v_candidate uuid; v_candidates integer; v_roster jsonb; v_review_season_id uuid;
 v_pending_team record; v_division_activation jsonb;
begin
 for v_review_season_id in select s.id from public.license_seasons s where s.status='active'
  and s.ends_on >= (select effective_from from public.caleris_team_inactivity_config where singleton=true)
  and exists(select 1 from public.season_calendar_periods p where p.season_id=s.id and p.period_type='end_season' and v_today between p.starts_on and p.ends_on)
  and exists(select 1 from public.license_season_divisions d where d.season_id=s.id)
  and not exists(select 1 from public.license_season_divisions d where d.season_id=s.id and d.status<>'completed')
 loop perform private.evaluate_team_inactivity(v_review_season_id); end loop;
 with completed_seasons as (
  update public.license_seasons s set status='completed' where s.status='active'
   and exists(select 1 from public.season_calendar_periods p where p.season_id=s.id and p.period_type='end_season' and v_today between p.starts_on and p.ends_on)
   and exists(select 1 from public.license_season_divisions d where d.season_id=s.id)
   and not exists(select 1 from public.license_season_divisions d where d.season_id=s.id and d.status<>'completed')
   returning s.id
 ), ended_contracts as (
  update public.economy_driver_contracts c set status='ended',updated_at=now()
   where c.status='active' and c.season_id in(select id from completed_seasons) returning c.id
 )
 select (select count(*) from completed_seasons),(select count(*) from ended_contracts) into v_completed,v_contracts_ended;
 for v_pending_team in select team_id,frozen_after_season_id from public.caleris_team_inactivity_states where status='awaiting_compensation'
 loop perform private.process_team_freeze_compensation(v_pending_team.team_id,v_pending_team.frozen_after_season_id); end loop;
 if not exists(select 1 from public.license_seasons where status='active') then
  select count(*),(array_agg(n.id order by n.starts_on,n.created_at))[1] into v_candidates,v_candidate
  from public.license_seasons n where n.status='draft' and n.starts_on<=v_today
   and (select count(*) from public.season_calendar_periods p where p.season_id=n.id)=12
   and (not exists(select 1 from public.license_seasons prior where prior.status='completed')
    or exists(select 1 from public.license_seasons prev join public.season_calendar_periods offp
      on offp.season_id=prev.id and offp.period_type='off_season'
      where prev.status='completed' and n.starts_on=offp.ends_on+1 and v_today>offp.ends_on));
  if v_candidates=1 then
   v_division_activation:=private.caleris_prepare_next_division(v_candidate);
   if coalesce(v_division_activation->>'status','')<>'needs_admin' then
    v_roster:=private.sync_season_roster(v_candidate);
    if coalesce((v_roster->>'ready')::boolean,false) then
     update public.license_seasons set status='active' where id=v_candidate and status='draft';
     if found then update public.license_season_divisions set status='active' where season_id=v_candidate and status='draft'; v_activated:=1; end if;
    end if;
   else v_roster:=jsonb_build_object('ready',false,'reason','division_activation_needs_admin'); end if;
  end if;
 end if;
 return jsonb_build_object('today',v_today,'seasons_completed',v_completed,'contracts_ended',v_contracts_ended,
  'seasons_activated',v_activated,'roster_sync',v_roster,
  'division_activation',coalesce(v_division_activation,jsonb_build_object('status','not_required')));
end;
$$;
SQL
CREATE OR REPLACE FUNCTION private.caleris_replace_ai_team_with_human_team(p_new_team_id uuid, p_division_key text, p_registration_id uuid, p_actor_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_active_count integer;v_ai_team_id uuid;v_ai_code text;v_season public.license_seasons%rowtype;v_division_id uuid;
 v_points numeric:=0;v_standing_position integer;v_next_position integer;v_team_name text;v_driver record;v_assignment_id uuid;
 v_existing public.caleris_ai_team_replacement_events%rowtype;
begin
 select * into v_existing from public.caleris_ai_team_replacement_events where registration_id=p_registration_id;
 if found then return jsonb_build_object('replaced',true,'displaced_ai_team_id',v_existing.displaced_ai_team_id,'new_team_id',v_existing.new_team_id,'idempotent',true); end if;
 if p_division_key not in ('premio','zwei','tres','rookies','development') then raise exception 'Divisi penggantian AI tidak valid.'; end if;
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
 update public.caleris_ai_teams set population_state='reserve',bankrupt_at=null,bankrupt_reason=null,updated_at=now() where team_id=v_ai_team_id and population_state='active';
 if not found then raise exception 'Status AI Team berubah saat proses penggantian.'; end if;
 update public.teams set takeover_listed=false where id=v_ai_team_id;
 update public.teams set division_key=null where id=v_ai_team_id;
 if exists(select 1 from public.members m join public.caleris_ai_drivers ai on ai.member_id=m.id where m.team_id=v_ai_team_id and m.role='Driver'
  and not exists(select 1 from public.economy_driver_contracts c where c.member_id=m.id and c.team_id=v_ai_team_id and c.season_id=v_season.id and c.status='active')) then
  raise exception 'AI Driver pada tim yang digantikan tidak memiliki kontrak Season aktif. Penggantian dibatalkan.';
 end if;
 for v_driver in
  select m.id member_id,c.id contract_id,c.season_id,c.annual_salary,legacy.id legacy_contract_id,coalesce(legacy.ends_on,v_season.ends_on) contract_end_date
  from public.members m join public.caleris_ai_drivers ai on ai.member_id=m.id
  join public.economy_driver_contracts c on c.member_id=m.id and c.team_id=v_ai_team_id and c.season_id=v_season.id and c.status='active'
  left joinlateral(select ct.id,ct.ends_on from public.contracts ct where ct.member_id=m.id and ct.team_id=v_ai_team_id and ct.status='active'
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
$function$
;