begin;

-- AI entities use canonical Team/Driver IDs so existing competition, contract,
-- payroll, development, and historical foreign keys remain valid. No auth.users
-- or Human profiles are created for AI identities.
create table if not exists public.caleris_ai_teams (
  team_id uuid primary key references public.teams(id) on delete restrict,
  ai_code text not null unique,
  population_state text not null default 'reserve'
    check (population_state in ('active','reserve','bankrupt')),
  personality_key text not null,
  personality_traits jsonb not null default '{}'::jsonb
    check (jsonb_typeof(personality_traits) = 'object'),
  activity_profile jsonb not null default '{}'::jsonb
    check (jsonb_typeof(activity_profile) = 'object'),
  development_profile jsonb not null default '{}'::jsonb
    check (jsonb_typeof(development_profile) = 'object'),
  decision_seed bigint not null unique,
  last_activity_at timestamptz,
  bankrupt_at timestamptz,
  bankrupt_reason text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint caleris_ai_teams_bankruptcy_state_check
    check ((population_state = 'bankrupt') = (bankrupt_at is not null))
);

create index if not exists caleris_ai_teams_population_state_idx
  on public.caleris_ai_teams(population_state, created_at, team_id);

create table if not exists public.caleris_ai_drivers (
  member_id uuid primary key references public.members(id) on delete restrict,
  ai_code text not null unique,
  public_member_id text not null unique
    check (
      public_member_id ~ '^[A-Z0-9]{12,16}$'
      and public_member_id ~ '[A-Z]'
      and public_member_id ~ '[0-9]'
    ),
  nationality text not null,
  hometown text not null,
  date_of_birth date,
  biography text not null,
  avatar_url text,
  personality_key text not null,
  personality_traits jsonb not null default '{}'::jsonb
    check (jsonb_typeof(personality_traits) = 'object'),
  activity_profile jsonb not null default '{}'::jsonb
    check (jsonb_typeof(activity_profile) = 'object'),
  development_profile jsonb not null default '{}'::jsonb
    check (jsonb_typeof(development_profile) = 'object'),
  decision_seed bigint not null unique,
  last_activity_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists caleris_ai_drivers_public_member_id_idx
  on public.caleris_ai_drivers(public_member_id);
create index if not exists caleris_ai_drivers_nationality_idx
  on public.caleris_ai_drivers(nationality);

alter table public.caleris_ai_teams enable row level security;
alter table public.caleris_ai_drivers enable row level security;

revoke all on public.caleris_ai_teams, public.caleris_ai_drivers
  from public, anon, authenticated;
grant select on public.caleris_ai_teams, public.caleris_ai_drivers
  to anon, authenticated;
grant all on public.caleris_ai_teams, public.caleris_ai_drivers
  to service_role;

drop policy if exists "Public read AI Team identities" on public.caleris_ai_teams;
create policy "Public read AI Team identities"
  on public.caleris_ai_teams for select to anon, authenticated
  using (true);

drop policy if exists "Public read AI Driver identities" on public.caleris_ai_drivers;
create policy "Public read AI Driver identities"
  on public.caleris_ai_drivers for select to anon, authenticated
  using (true);

comment on table public.caleris_ai_teams is
  'Persistent AI Team subtype metadata. The canonical Team identity remains public.teams.id.';
comment on table public.caleris_ai_drivers is
  'Persistent AI Driver subtype metadata. The canonical Driver identity remains public.members.id; no auth.users account is created.';
comment on column public.caleris_ai_teams.decision_seed is
  'Persistent per-Team seed for independently reproducible AI decisions and activity diversity.';
comment on column public.caleris_ai_drivers.decision_seed is
  'Persistent per-Driver seed for independently reproducible AI decisions and activity diversity.';

create or replace function private.caleris_ai_duration_multiplier(
  p_entity_kind text,
  p_entity_id uuid
)
returns numeric
language plpgsql
stable
security definer
set search_path = ''
as $function$
begin
  if p_entity_id is null then
    raise exception 'AI duration entity ID is required.';
  end if;

  if p_entity_kind = 'driver' then
    return case when exists (
      select 1 from public.caleris_ai_drivers d where d.member_id = p_entity_id
    ) then 1.10::numeric else 1.00::numeric end;
  elsif p_entity_kind = 'team' then
    return case when exists (
      select 1 from public.caleris_ai_teams t where t.team_id = p_entity_id
    ) then 1.10::numeric else 1.00::numeric end;
  end if;

  raise exception 'Unsupported AI duration entity kind: %.', p_entity_kind;
end;
$function$;

revoke all on function private.caleris_ai_duration_multiplier(text, uuid)
  from public, anon, authenticated;
grant execute on function private.caleris_ai_duration_multiplier(text, uuid)
  to service_role;

commit;
