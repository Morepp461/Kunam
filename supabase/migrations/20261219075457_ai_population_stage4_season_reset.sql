begin;

create table if not exists public.caleris_ai_stage4_reset_runs (
  id uuid primary key default gen_random_uuid(),
  season_id uuid not null unique references public.license_seasons(id) on delete restrict,
  reset_mode text not null check (reset_mode in ('seasonal','global')),
  season_number integer not null check (season_number > 0),
  status text not null default 'completed' check (status in ('completed')),
  teams_reset integer not null default 0,
  drivers_reset integer not null default 0,
  development_points_awarded integer not null default 0,
  result jsonb not null default '{}'::jsonb,
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now()
);

create table if not exists public.caleris_ai_stage4_reset_events (
  id uuid primary key default gen_random_uuid(),
  run_id uuid not null references public.caleris_ai_stage4_reset_runs(id) on delete restrict,
  entity_kind text not null check (entity_kind in ('team','driver')),
  entity_id uuid not null,
  attribute_key text not null,
  previous_value numeric not null,
  new_value numeric not null,
  created_at timestamptz not null default now(),
  unique(run_id, entity_kind, entity_id, attribute_key)
);

alter table public.caleris_ai_stage4_reset_runs enable row level security;
alter table public.caleris_ai_stage4_reset_events enable row level security;
revoke all on public.caleris_ai_stage4_reset_runs, public.caleris_ai_stage4_reset_events from public, anon, authenticated;
grant select on public.caleris_ai_stage4_reset_runs, public.caleris_ai_stage4_reset_events to authenticated;
grant all on public.caleris_ai_stage4_reset_runs, public.caleris_ai_stage4_reset_events to service_role;

drop policy if exists caleris_ai_stage4_reset_runs_admin_read on public.caleris_ai_stage4_reset_runs;
create policy caleris_ai_stage4_reset_runs_admin_read on public.caleris_ai_stage4_reset_runs
 for select to authenticated using (exists(select 1 from public.site_admins a where a.user_id=(select auth.uid())));
drop policy if exists caleris_ai_stage4_reset_events_admin_read on public.caleris_ai_stage4_reset_events;
create policy caleris_ai_stage4_reset_events_admin_read on public.caleris_ai_stage4_reset_events
 for select to authenticated using (exists(select 1 from public.site_admins a where a.user_id=(select auth.uid())));

create or replace function public.admin_run_ai_stage4_season_reset(p_season_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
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
  v_key text;
  v_old numeric;
  v_new numeric;
  v_reduction numeric;
  v_team_count integer := 0;
  v_driver_count integer := 0;
  v_dp_count integer := 0;
  v_member_id uuid;
  v_team_id uuid;
  v_member record;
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
      perform private.award_development_token(
        'TDP',null,v_team_id,20,'admin_adjustment',v_run.id,
        'ai-stage4-global-reset:'||p_season_id::text||':team:'||v_team_id::text,
        'Global Reset Season '||v_season_number||' · +20 Development Points',v_actor
      );
      v_dp_count:=v_dp_count+1;
    end loop;
    for v_member_id in
      select m.id from public.members m where m.role='Driver' order by m.id
    loop
      perform private.award_development_token(
        'DDP',v_member_id,null,20,'admin_adjustment',v_run.id,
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

  for v_member in
    select distinct p.member_id
    from public.profiles p
    join public.members m on m.id=p.member_id
    where p.member_id is not null
      and (m.role='Driver' or m.role in ('Owner','Principal'))
      and (m.role='Driver' or exists(select 1 from public.teams t where t.id=m.team_id))
  loop
    perform private.enqueue_caleris_notification(
      v_member.member_id,'season_reset',
      case when v_mode='global' then 'Global Season Reset selesai' else 'Season Reset selesai' end,
      case when v_mode='global'
        then 'Atribut Development telah direset ke 50 dan entitas menerima 20 Development Points.'
        else 'Atribut Development mengalami penyesuaian Seasonal Reset.'
      end,
      '/dashboard',
      'ai-stage4-reset:'||p_season_id::text||':member:'||v_member.member_id::text,
      jsonb_build_object('season_id',p_season_id,'season_number',v_season_number,'reset_mode',v_mode),
      null
    );
  end loop;

  return v_result;
end;
$function$;

revoke all on function public.admin_run_ai_stage4_season_reset(uuid) from public,anon;
grant execute on function public.admin_run_ai_stage4_season_reset(uuid) to authenticated,service_role;

commit;
