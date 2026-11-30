create table if not exists public.caleris_race_input_sessions (
 id uuid primary key default gen_random_uuid(),
 division_id uuid not null references public.license_season_divisions(id) on delete cascade,
 season_id uuid not null references public.license_seasons(id) on delete cascade,
 round_number integer not null check (round_number > 0),
 session_type text not null check (session_type in ('qualification','sprint','race')),
 status text not null default 'draft' check (status in ('draft','submitted','confirmed')),
 entries jsonb not null default '[]'::jsonb check (jsonb_typeof(entries)='array'),
 metadata jsonb not null default '{}'::jsonb check (jsonb_typeof(metadata)='object'),
 created_by uuid references auth.users(id) on delete set null,
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now(),
 unique (division_id,season_id,round_number,session_type)
);
create index if not exists caleris_race_input_sessions_lookup_idx
 on public.caleris_race_input_sessions(division_id,season_id,round_number,session_type);
alter table public.caleris_race_input_sessions enable row level security;
drop policy if exists "FIA admins manage race input sessions" on public.caleris_race_input_sessions;
create policy "FIA admins manage race input sessions"
 on public.caleris_race_input_sessions for all to authenticated
 using (public.is_caleris_fia_or_admin())
 with check (public.is_caleris_fia_or_admin());
grant select,insert,update,delete on public.caleris_race_input_sessions to authenticated;
