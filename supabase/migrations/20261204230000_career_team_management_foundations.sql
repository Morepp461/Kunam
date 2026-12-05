-- CALERIS Career & Team Management: additive foundations.
-- Deliberately excludes Race Engine tables, functions, and migration ledger.
create table if not exists public.caleris_career_system_config (
  config_key text primary key,
  config_value jsonb not null default '{}'::jsonb,
  status text not null default 'unconfigured' check (status in ('unconfigured','ready','disabled')),
  source_reference text,
  updated_by uuid references auth.users(id) on delete set null,
  updated_at timestamptz not null default now()
);

create table if not exists public.caleris_driver_personality_profiles (
  member_id uuid primary key references public.members(id) on delete restrict,
  archetype text,
  traits jsonb not null default '{}'::jsonb,
  last_evaluated_at timestamptz,
  updated_at timestamptz not null default now(),
  constraint caleris_personality_traits_object check (jsonb_typeof(traits) = 'object')
);
create table if not exists public.caleris_driver_personality_events (
  id uuid primary key default gen_random_uuid(),
  member_id uuid not null references public.members(id) on delete restrict,
  trait_key text,
  previous_value jsonb,
  new_value jsonb,
  source_type text not null,
  source_ref uuid,
  reason text not null,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create table if not exists public.caleris_driver_mentality_states (
  member_id uuid primary key references public.members(id) on delete restrict,
  category_scores jsonb not null default '{}'::jsonb,
  overall_score numeric(6,3) check (overall_score between 0 and 100),
  evaluated_at timestamptz,
  evaluation_version text,
  updated_at timestamptz not null default now(),
  constraint caleris_mentality_categories_object check (jsonb_typeof(category_scores) = 'object')
);
create table if not exists public.caleris_driver_mentality_history (
  id uuid primary key default gen_random_uuid(),
  member_id uuid not null references public.members(id) on delete restrict,
  previous_overall numeric(6,3),
  new_overall numeric(6,3) not null check (new_overall between 0 and 100),
  category_snapshot jsonb not null default '{}'::jsonb,
  source_type text not null,
  source_ref uuid,
  reason text not null,
  evaluation_version text,
  created_at timestamptz not null default now()
);

create table if not exists public.caleris_driver_ratings (
  member_id uuid primary key references public.members(id) on delete restrict,
  overall_rating numeric(6,3) not null check (overall_rating between 0 and 100),
  division_key text,
  sample_count integer not null default 0 check (sample_count >= 0),
  calculated_at timestamptz not null default now(),
  algorithm_version text not null,
  public_explanation jsonb not null default '{}'::jsonb
);
create table if not exists public.caleris_driver_rating_history (
  id uuid primary key default gen_random_uuid(),
  member_id uuid not null references public.members(id) on delete restrict,
  previous_rating numeric(6,3),
  new_rating numeric(6,3) not null check (new_rating between 0 and 100),
  division_key text,
  sample_count integer not null default 0 check (sample_count >= 0),
  source_type text not null,
  source_ref uuid,
  algorithm_version text not null,
  created_at timestamptz not null default now()
);

create table if not exists public.caleris_driver_scouting_reports (
  id uuid primary key default gen_random_uuid(),
  owner_member_id uuid not null references public.members(id) on delete restrict,
  team_id uuid not null references public.teams(id) on delete restrict,
  target_member_id uuid not null references public.members(id) on delete restrict,
  report_depth text not null check (report_depth in ('basic','standard','advanced')),
  status text not null default 'pending' check (status in ('pending','in_progress','completed','cancelled','failed')),
  requested_at timestamptz not null default now(),
  starts_at timestamptz,
  completes_at timestamptz,
  confidence_level numeric(6,3) check (confidence_level between 0 and 100),
  factual_data jsonb not null default '{}'::jsonb,
  estimates jsonb not null default '{}'::jsonb,
  report_payload jsonb not null default '{}'::jsonb,
  cost_eur numeric(18,2),
  economy_transaction_id uuid,
  completed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists caleris_scouting_team_status_idx on public.caleris_driver_scouting_reports(team_id,status,requested_at desc);
create index if not exists caleris_scouting_target_idx on public.caleris_driver_scouting_reports(target_member_id,requested_at desc);

create table if not exists public.caleris_career_objective_catalog (
  id uuid primary key default gen_random_uuid(),
  objective_code text not null unique,
  eligible_role text not null check (eligible_role in ('Driver','Team Owner')),
  category text not null,
  difficulty text not null check (difficulty in ('easy','normal','hard')),
  title text not null,
  description text not null default '',
  source_metric text not null,
  target_definition jsonb not null default '{}'::jsonb,
  reward_definition jsonb not null default '{}'::jsonb,
  is_active boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create table if not exists public.caleris_career_objectives (
  id uuid primary key default gen_random_uuid(),
  owner_member_id uuid not null references public.members(id) on delete restrict,
  eligible_role text not null check (eligible_role in ('Driver','Team Owner')),
  catalog_id uuid not null references public.caleris_career_objective_catalog(id) on delete restrict,
  season_id uuid references public.license_seasons(id) on delete set null,
  status text not null default 'active' check (status in ('active','completed','cancelled','expired')),
  deadline timestamptz not null,
  progress_snapshot jsonb not null default '{}'::jsonb,
  selected_at timestamptz not null default now(),
  completed_at timestamptz,
  reward_claimed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists caleris_career_objectives_owner_status_idx on public.caleris_career_objectives(owner_member_id,status,deadline);
create unique index if not exists caleris_career_objectives_one_active_catalog_idx on public.caleris_career_objectives(owner_member_id,catalog_id) where status='active';
create table if not exists public.caleris_career_objective_milestones (
  id uuid primary key default gen_random_uuid(),
  objective_id uuid not null references public.caleris_career_objectives(id) on delete restrict,
  milestone_code text not null,
  title text not null,
  source_metric text not null,
  target_definition jsonb not null default '{}'::jsonb,
  progress_snapshot jsonb not null default '{}'::jsonb,
  completed_at timestamptz,
  created_at timestamptz not null default now(),
  unique(objective_id,milestone_code)
);

create table if not exists public.caleris_management_plans (
  id uuid primary key default gen_random_uuid(),
  owner_member_id uuid not null references public.members(id) on delete restrict,
  owner_role text not null check (owner_role in ('Driver','Team Owner')),
  horizon text not null check (horizon in ('short_term','long_term')),
  title text not null,
  description text not null default '',
  priority text not null check (priority in ('critical','high','medium','low')),
  status text not null default 'not_started' check (status in ('not_started','in_progress','on_track','at_risk','completed','failed','cancelled')),
  deadline timestamptz not null,
  progress_snapshot jsonb not null default '{}'::jsonb,
  evaluation_note text,
  season_id uuid references public.license_seasons(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  completed_at timestamptz,
  constraint caleris_management_plan_title_length check (length(trim(title)) between 1 and 120),
  constraint caleris_management_plan_description_length check (length(description) <= 2000)
);
create index if not exists caleris_management_plans_owner_status_idx on public.caleris_management_plans(owner_member_id,status,deadline);
create table if not exists public.caleris_management_plan_milestones (
  id uuid primary key default gen_random_uuid(),
  plan_id uuid not null references public.caleris_management_plans(id) on delete restrict,
  title text not null,
  deadline timestamptz,
  status text not null default 'not_started' check (status in ('not_started','in_progress','completed','failed')),
  progress_snapshot jsonb not null default '{}'::jsonb,
  completed_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.caleris_rivalries (
  id uuid primary key default gen_random_uuid(),
  rivalry_type text not null check (rivalry_type in ('driver','team','multi_party')),
  season_id uuid references public.license_seasons(id) on delete set null,
  status text not null default 'emerging' check (status in ('emerging','active','dormant','ended','official')),
  intensity text not null check (intensity in ('minor','emerging','competitive','intense','legendary')),
  started_at timestamptz not null default now(),
  ended_at timestamptz,
  evaluated_at timestamptz,
  statistics jsonb not null default '{}'::jsonb,
  source_version text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create table if not exists public.caleris_rivalry_participants (
  id uuid primary key default gen_random_uuid(),
  rivalry_id uuid not null references public.caleris_rivalries(id) on delete restrict,
  participant_type text not null check (participant_type in ('driver','team')),
  member_id uuid references public.members(id) on delete restrict,
  team_id uuid references public.teams(id) on delete restrict,
  display_name_snapshot text not null,
  created_at timestamptz not null default now(),
  constraint caleris_rivalry_participant_target check (
    (participant_type='driver' and member_id is not null and team_id is null) or
    (participant_type='team' and team_id is not null and member_id is null)
  )
);
create index if not exists caleris_rivalry_participants_rivalry_idx on public.caleris_rivalry_participants(rivalry_id);
create table if not exists public.caleris_rivalry_events (
  id uuid primary key default gen_random_uuid(),
  rivalry_id uuid not null references public.caleris_rivalries(id) on delete restrict,
  season_id uuid references public.license_seasons(id) on delete set null,
  event_type text not null,
  source_table text not null,
  source_id uuid,
  statistics_delta jsonb not null default '{}'::jsonb,
  intensity_before text,
  intensity_after text,
  occurred_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);

create table if not exists public.caleris_career_history_events (
  id uuid primary key default gen_random_uuid(),
  member_id uuid not null references public.members(id) on delete restrict,
  team_id uuid references public.teams(id) on delete set null,
  season_id uuid references public.license_seasons(id) on delete set null,
  event_type text not null,
  source_table text,
  source_id uuid,
  visibility text not null default 'private' check (visibility in ('private','team','public')),
  summary text not null,
  details jsonb not null default '{}'::jsonb,
  occurred_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);
create index if not exists caleris_career_history_member_date_idx on public.caleris_career_history_events(member_id,occurred_at desc);
create index if not exists caleris_career_history_team_date_idx on public.caleris_career_history_events(team_id,occurred_at desc);

create table if not exists public.caleris_career_management_audit (
  id uuid primary key default gen_random_uuid(),
  actor_user_id uuid references auth.users(id) on delete set null,
  actor_member_id uuid references public.members(id) on delete set null,
  entity_type text not null,
  entity_id uuid,
  action text not null,
  before_state jsonb,
  after_state jsonb,
  created_at timestamptz not null default now()
);
create index if not exists caleris_career_audit_entity_idx on public.caleris_career_management_audit(entity_type,entity_id,created_at desc);

-- All new tables are RPC-only. Clients cannot bypass authorization by writing rows directly.
do $$
declare r record;
begin
  for r in select unnest(array[
    'caleris_career_system_config','caleris_driver_personality_profiles','caleris_driver_personality_events',
    'caleris_driver_mentality_states','caleris_driver_mentality_history','caleris_driver_ratings',
    'caleris_driver_rating_history','caleris_driver_scouting_reports','caleris_career_objective_catalog',
    'caleris_career_objectives','caleris_career_objective_milestones','caleris_management_plans',
    'caleris_management_plan_milestones','caleris_rivalries','caleris_rivalry_participants',
    'caleris_rivalry_events','caleris_career_history_events','caleris_career_management_audit'
  ]) as table_name
  loop
    execute format('alter table public.%I enable row level security',r.table_name);
    execute format('revoke all on table public.%I from anon, authenticated',r.table_name);
  end loop;
end $$;

create or replace function public.caleris_get_career_management_dashboard()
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
  from public.profiles p join public.members m on m.id=p.member_id
  where p.user_id=v_user;
  if not found then raise exception 'Member profile not found.'; end if;

  if v_member.role='Team Owner' then
    select t.team_id into v_team_id
    from public.caleris_team_owner_tenures t
    where t.owner_member_id=v_member.id and t.ended_at is null
    order by t.started_at desc limit 1;
  elsif v_member.role='Driver' then
    v_team_id:=v_member.team_id;
  end if;

  select jsonb_build_object(
    'identity',jsonb_build_object('member_id',v_member.id,'role',v_member.role,'team_id',v_team_id,'character_name',v_member.character_name),
    'mentality',(select to_jsonb(x) from public.caleris_driver_mentality_states x where x.member_id=v_member.id),
    'personality',(select to_jsonb(x) from public.caleris_driver_personality_profiles x where x.member_id=v_member.id),
    'rating',(select to_jsonb(x) from public.caleris_driver_ratings x where x.member_id=v_member.id),
    'objectives',coalesce((select jsonb_agg(to_jsonb(o) order by o.deadline) from public.caleris_career_objectives o where o.owner_member_id=v_member.id),'[]'::jsonb),
    'plans',coalesce((select jsonb_agg(to_jsonb(p) order by p.deadline) from public.caleris_management_plans p where p.owner_member_id=v_member.id),'[]'::jsonb),
    'scouting',case when v_member.role='Team Owner' and v_team_id is not null then
      coalesce((select jsonb_agg(to_jsonb(s) order by s.requested_at desc) from public.caleris_driver_scouting_reports s where s.team_id=v_team_id),'[]'::jsonb)
      else '[]'::jsonb end,
    'rivalries',coalesce((select jsonb_agg(to_jsonb(r)) from public.caleris_rivalries r where exists(select 1 from public.caleris_rivalry_participants p where p.rivalry_id=r.id and (p.member_id=v_member.id or p.team_id=v_team_id))),'[]'::jsonb),
    'rivalry_participants',coalesce((select jsonb_agg(to_jsonb(p)) from public.caleris_rivalry_participants p join public.caleris_rivalries r on r.id=p.rivalry_id where exists(select 1 from public.caleris_rivalry_participants mine where mine.rivalry_id=r.id and (mine.member_id=v_member.id or mine.team_id=v_team_id))),'[]'::jsonb),
    'career_history',coalesce((select jsonb_agg(to_jsonb(h) order by h.occurred_at desc) from (
      select * from public.caleris_career_history_events h
      where h.member_id=v_member.id and h.visibility in ('private','team','public')
      order by h.occurred_at desc limit 100
    ) h),'[]'::jsonb),
    'active_objective_count',(select count(*) from public.caleris_career_objectives o where o.owner_member_id=v_member.id and o.status='active'),
    'active_plan_count',(select count(*) from public.caleris_management_plans p where p.owner_member_id=v_member.id and p.status not in ('completed','failed','cancelled')),
    'active_scouting_count',case when v_member.role='Team Owner' and v_team_id is not null then
      (select count(*) from public.caleris_driver_scouting_reports s where s.team_id=v_team_id and s.status in ('pending','in_progress')) else 0 end
  ) into v_result;
  return v_result;
end;
$function$;

create or replace function public.caleris_create_management_plan(
  p_horizon text,
  p_title text,
  p_description text,
  p_priority text,
  p_deadline timestamptz,
  p_milestones jsonb default '[]'::jsonb
) returns uuid
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_user uuid := (select auth.uid());
  v_member public.members%rowtype;
  v_role text;
  v_plan_id uuid;
  v_season_id uuid;
  v_item jsonb;
begin
  if v_user is null then raise exception 'Authentication required.'; end if;
  select m.* into v_member from public.profiles p join public.members m on m.id=p.member_id where p.user_id=v_user;
  if not found or v_member.role not in ('Driver','Team Owner') then raise exception 'Only Driver and Team Owner can create plans.'; end if;
  v_role:=v_member.role;
  if v_role='Team Owner' and not exists(select 1 from public.caleris_team_owner_tenures t where t.owner_member_id=v_member.id and t.ended_at is null) then
    raise exception 'Active Team Owner tenure required.';
  end if;
  if p_horizon not in ('short_term','long_term') then raise exception 'Invalid plan horizon.'; end if;
  if p_priority not in ('critical','high','medium','low') then raise exception 'Invalid plan priority.'; end if;
  if p_deadline is null or p_deadline<=now() then raise exception 'Deadline must be in the future.'; end if;
  if length(trim(coalesce(p_title,''))) not between 1 and 120 then raise exception 'Title must contain 1 to 120 characters.'; end if;
  if length(coalesce(p_description,''))>2000 then raise exception 'Description is too long.'; end if;
  if jsonb_typeof(coalesce(p_milestones,'[]'::jsonb))<>'array' or jsonb_array_length(coalesce(p_milestones,'[]'::jsonb))>30 then raise exception 'Milestones must be an array with at most 30 entries.'; end if;
  if (select count(*) from public.caleris_management_plans p where p.owner_member_id=v_member.id and p.status not in ('completed','failed','cancelled'))>=3 then
    raise exception 'Maximum 3 active plans per user.';
  end if;
  select id into v_season_id from public.license_seasons where status='active' order by starts_on desc limit 1;
  insert into public.caleris_management_plans(owner_member_id,owner_role,horizon,title,description,priority,deadline,season_id)
  values(v_member.id,v_role,p_horizon,trim(p_title),coalesce(p_description,''),p_priority,p_deadline,v_season_id)
  returning id into v_plan_id;
  for v_item in select value from jsonb_array_elements(coalesce(p_milestones,'[]'::jsonb))
  loop
    if length(trim(coalesce(v_item->>'title','')))=0 then raise exception 'Every milestone needs a title.'; end if;
    insert into public.caleris_management_plan_milestones(plan_id,title,deadline)
    values(v_plan_id,trim(v_item->>'title'),nullif(v_item->>'deadline','')::timestamptz);
  end loop;
  insert into public.caleris_career_management_audit(actor_user_id,actor_member_id,entity_type,entity_id,action,after_state)
  values(v_user,v_member.id,'management_plan',v_plan_id,'created',jsonb_build_object('horizon',p_horizon,'title',p_title,'priority',p_priority,'deadline',p_deadline));
  return v_plan_id;
end;
$function$;

create or replace function public.caleris_cancel_management_plan(p_plan_id uuid)
returns void
language plpgsql
security definer
set search_path=''
as $function$
declare v_user uuid := (select auth.uid()); v_member_id uuid; v_before jsonb;
begin
  if v_user is null then raise exception 'Authentication required.'; end if;
  select m.id into v_member_id from public.profiles p join public.members m on m.id=p.member_id where p.user_id=v_user;
  select to_jsonb(p) into v_before from public.caleris_management_plans p where p.id=p_plan_id and p.owner_member_id=v_member_id and p.status not in ('completed','failed','cancelled') for update;
  if v_before is null then raise exception 'Active plan not found.'; end if;
  update public.caleris_management_plans set status='cancelled',updated_at=now() where id=p_plan_id;
  insert into public.caleris_career_management_audit(actor_user_id,actor_member_id,entity_type,entity_id,action,before_state)
  values(v_user,v_member_id,'management_plan',p_plan_id,'cancelled',v_before);
end;
$function$;

create or replace function public.caleris_select_career_objective(p_catalog_id uuid,p_deadline timestamptz)
returns uuid
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_user uuid := (select auth.uid());
  v_member public.members%rowtype;
  v_catalog public.caleris_career_objective_catalog%rowtype;
  v_objective_id uuid;
  v_season_id uuid;
begin
  if v_user is null then raise exception 'Authentication required.'; end if;
  select m.* into v_member from public.profiles p join public.members m on m.id=p.member_id where p.user_id=v_user;
  if not found or v_member.role not in ('Driver','Team Owner') then raise exception 'Only Driver and Team Owner can select objectives.'; end if;
  if v_member.role='Team Owner' and not exists(select 1 from public.caleris_team_owner_tenures t where t.owner_member_id=v_member.id and t.ended_at is null) then raise exception 'Active Team Owner tenure required.'; end if;
  select * into v_catalog from public.caleris_career_objective_catalog c where c.id=p_catalog_id and c.is_active and c.eligible_role=v_member.role;
  if not found then raise exception 'Objective is unavailable for this role.'; end if;
  if p_deadline is null or p_deadline<=now() then raise exception 'Deadline must be in the future.'; end if;
  if (select count(*) from public.caleris_career_objectives o where o.owner_member_id=v_member.id and o.status='active')>=3 then raise exception 'Maximum 3 active objectives per user.'; end if;
  select id into v_season_id from public.license_seasons where status='active' order by starts_on desc limit 1;
  insert into public.caleris_career_objectives(owner_member_id,eligible_role,catalog_id,season_id,deadline)
  values(v_member.id,v_member.role,v_catalog.id,v_season_id,p_deadline) returning id into v_objective_id;
  insert into public.caleris_career_management_audit(actor_user_id,actor_member_id,entity_type,entity_id,action,after_state)
  values(v_user,v_member.id,'career_objective',v_objective_id,'selected',jsonb_build_object('catalog_id',v_catalog.id,'deadline',p_deadline));
  return v_objective_id;
end;
$function$;

create or replace function public.caleris_cancel_career_objective(p_objective_id uuid)
returns void
language plpgsql
security definer
set search_path=''
as $function$
declare v_user uuid := (select auth.uid()); v_member_id uuid; v_before jsonb;
begin
  if v_user is null then raise exception 'Authentication required.'; end if;
  select m.id into v_member_id from public.profiles p join public.members m on m.id=p.member_id where p.user_id=v_user;
  select to_jsonb(o) into v_before from public.caleris_career_objectives o where o.id=p_objective_id and o.owner_member_id=v_member_id and o.status='active' for update;
  if v_before is null then raise exception 'Active objective not found.'; end if;
  update public.caleris_career_objectives set status='cancelled',updated_at=now() where id=p_objective_id;
  insert into public.caleris_career_management_audit(actor_user_id,actor_member_id,entity_type,entity_id,action,before_state)
  values(v_user,v_member_id,'career_objective',p_objective_id,'cancelled',v_before);
end;
$function$;

revoke all on function public.caleris_get_career_management_dashboard() from public,anon;
revoke all on function public.caleris_create_management_plan(text,text,text,text,timestamptz,jsonb) from public,anon;
revoke all on function public.caleris_cancel_management_plan(uuid) from public,anon;
revoke all on function public.caleris_select_career_objective(uuid,timestamptz) from public,anon;
revoke all on function public.caleris_cancel_career_objective(uuid) from public,anon;
grant execute on function public.caleris_get_career_management_dashboard() to authenticated;
grant execute on function public.caleris_create_management_plan(text,text,text,text,timestamptz,jsonb) to authenticated;
grant execute on function public.caleris_cancel_management_plan(uuid) to authenticated;
grant execute on function public.caleris_select_career_objective(uuid,timestamptz) to authenticated;
grant execute on function public.caleris_cancel_career_objective(uuid) to authenticated;
