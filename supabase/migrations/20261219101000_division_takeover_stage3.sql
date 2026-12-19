-- Stage 3: division-level applications, capacity-aware Community Voting, and atomic AI-slot exchange.
alter table public.caleris_community_polls drop constraint if exists caleris_community_polls_poll_type_check;
alter table public.caleris_community_polls add constraint caleris_community_polls_poll_type_check
 check(poll_type in ('driver_of_period','team_of_period','driver_of_season','team_of_season','fia_nomination','division_takeover'));

create table if not exists public.caleris_division_takeover_applications(
 id uuid primary key default gen_random_uuid(),
 season_id uuid not null references public.license_seasons(id) on delete restrict,
 target_ai_team_id uuid references public.teams(id) on delete restrict,
 applicant_team_id uuid not null references public.teams(id) on delete restrict,
 applicant_owner_member_id uuid not null references public.members(id) on delete restrict,
 source_division_key text not null,target_division_key text not null,
 status text not null default 'pending' check(status in ('pending','selected','rejected','withdrawn','completed')),
 created_at timestamptz not null default now(),updated_at timestamptz not null default now(),
 reviewed_by uuid references auth.users(id),reviewed_at timestamptz,
 unique(season_id,applicant_team_id,target_division_key)
);
create table if not exists public.caleris_division_takeover_polls(
 id uuid primary key default gen_random_uuid(),
 season_id uuid not null references public.license_seasons(id) on delete restrict,
 target_division_key text not null,
 poll_id uuid not null unique references public.caleris_community_polls(id) on delete restrict,

 round_number smallint not null check(round_number in (1,2)),
 available_slots smallint not null check(available_slots>0),
 selected_team_ids uuid[] not null default '{}'::uuid[],
 status text not null default 'open' check(status in ('open','second_vote_required','resolved','admin_review_required')),
 created_at timestamptz not null default now(),resolved_at timestamptz,
 unique(season_id,target_division_key,round_number)
);
alter table public.caleris_division_takeover_applications enable row level security;
alter table public.caleris_division_takeover_polls enable row level security;
drop policy if exists "Admins read division takeover applications" on public.caleris_division_takeover_applications;
create policy "Admins read division takeover applications" on public.caleris_division_takeover_applications
 for select to authenticated using(public.is_caleris_fia_or_admin());
drop policy if exists "Admins read division takeover polls" on public.caleris_division_takeover_polls;
create policy "Admins read division takeover polls" on public.caleris_division_takeover_polls
 for select to authenticated using(public.is_caleris_fia_or_admin());

create or replace function private.caleris_division_takeover_window(p_season_id uuid)
returns boolean language sql stable security definer set search_path to ''
as $$
 select exists(
  select 1 from public.license_seasons s
  join public.season_calendar_periods ending on ending.season_id=s.id and ending.period_type='end_season'
  join public.license_seasons next_s on next_s.status='draft' and next_s.starts_on>s.ends_on

  join public.season_calendar_periods next_pre on next_pre.season_id=next_s.id and next_pre.period_type='pre_season'
  where s.id=p_season_id and s.status='completed'
   and (now() at time zone 'Asia/Jakarta')::date>=ending.starts_on
   and (now() at time zone 'Asia/Jakarta')::date<=next_pre.starts_on
 );
$$;

create or replace function private.caleris_division_takeover_application_window(p_season_id uuid)
returns boolean language sql stable security definer set search_path to ''
as $$
 select exists(
  select 1 from public.license_seasons s
  join public.season_calendar_periods ending on ending.season_id=s.id and ending.period_type='end_season'
  join public.license_seasons next_s on next_s.status='draft' and next_s.starts_on>s.ends_on
  join public.season_calendar_periods next_pre on next_pre.season_id=next_s.id and next_pre.period_type='pre_season'
  where s.id=p_season_id and s.status='completed'
   and (now() at time zone 'Asia/Jakarta')::date>=ending.starts_on
   and (now() at time zone 'Asia/Jakarta')::date<=next_pre.starts_on-2
 );
$$;

create or replace function public.member_get_available_division_takeover_targets()
returns jsonb language plpgsql security definer set search_path to ''
as $$
declare v_member uuid:=public.caleris_current_member_id(); v_team public.teams%rowtype; v_season uuid; v_result jsonb;
begin
 if v_member is null then raise exception 'member_profile_required'; end if;
 select t.* into v_team from public.teams t join public.members m on m.team_id=t.id
  where m.id=v_member and m.role='Owner' limit 1;
 if not found or not private.caleris_is_valid_human_team(v_team.id) then return '[]'::jsonb; end if;
 select s.id into v_season from public.license_seasons s
 where s.status='completed' and private.caleris_division_takeover_application_window(s.id)
 order by s.ends_on desc limit 1;
 if v_season is null then return '[]'::jsonb; end if;
 select coalesce(jsonb_agg(jsonb_build_object(
  'target_division_key',upper_t.division_key,'available_ai_slots',slots.slot_count,
  'application_status',a.status,'application_id',a.id
 ) order by upper_t.tier),'[]'::jsonb) into v_result
 from public.caleris_division_tier_catalog source_t
 join public.caleris_division_tier_catalog upper_t on upper_t.tier=source_t.tier-1 and upper_t.is_enabled
 join public.license_season_divisions active_d on active_d.season_id=v_season

  and lower(active_d.division_key)=lower(upper_t.division_key) and active_d.status='completed'
 cross join lateral(
  select count(*)::integer slot_count from public.teams t
  join public.caleris_ai_teams ai on ai.team_id=t.id and ai.population_state='active'
  where lower(t.division_key)=lower(upper_t.division_key)
 ) slots
 left join public.caleris_division_takeover_applications a
  on a.season_id=v_season and a.applicant_team_id=v_team.id and a.target_division_key=upper_t.division_key
 where source_t.division_key=v_team.division_key and source_t.is_enabled
  and slots.slot_count>0 and a.status is distinct from 'completed';
 return v_result;
end;
$$;

create or replace function public.member_apply_for_division_takeover(p_target_division_key text)
returns jsonb language plpgsql security definer set search_path to ''
as $$
declare
 v_member uuid:=public.caleris_current_member_id(); v_owner public.members%rowtype;
 v_team public.teams%rowtype; v_season uuid; v_source_tier integer; v_target_tier integer;
 v_slots integer; v_application uuid;
begin
 if v_member is null then raise exception 'member_profile_required'; end if;
 select * into v_owner from public.members where id=v_member for update;
 if v_owner.role is distinct from 'Owner' or v_owner.team_id is null then raise exception 'team_owner_required'; end if;
 select * into v_team from public.teams where id=v_owner.team_id for update;
 if not found or not private.caleris_is_valid_human_team(v_team.id) then raise exception 'human_team_not_active'; end if;

 select tier into v_source_tier from public.caleris_division_tier_catalog where division_key=v_team.division_key and is_enabled;
 select tier into v_target_tier from public.caleris_division_tier_catalog where division_key=p_target_division_key and is_enabled;
 if v_source_tier is null or v_target_tier<>v_source_tier-1 then raise exception 'division_must_be_adjacent'; end if;
 select s.id into v_season from public.license_seasons s
 where s.status='completed' and private.caleris_division_takeover_application_window(s.id)
 order by s.ends_on desc limit 1;
 if v_season is null then raise exception 'takeover_window_closed'; end if;
 if not exists(select 1 from public.license_season_divisions d
  where d.season_id=v_season and lower(d.division_key)=lower(p_target_division_key) and d.status='completed') then
  raise exception 'target_division_not_active';
 end if;
 select count(*) into v_slots from public.teams t join public.caleris_ai_teams ai
  on ai.team_id=t.id and ai.population_state='active'
 where lower(t.division_key)=lower(p_target_division_key);
 if v_slots<1 then raise exception 'no_available_ai_slots'; end if;
 insert into public.caleris_division_takeover_applications
  (season_id,applicant_team_id,applicant_owner_member_id,source_division_key,target_division_key)
 values(v_season,v_team.id,v_owner.id,v_team.division_key,p_target_division_key)
 on conflict(season_id,applicant_team_id,target_division_key) do update set updated_at=now()
 returning id into v_application;
 insert into public.caleris_notifications(member_id,category,title,body,href,metadata,idempotency_key)

 values(v_owner.id,'team','Division takeover application received',
  'Your application for an AI Team slot in '||p_target_division_key||' has been submitted.',
  '/main-event/division-takeover',jsonb_build_object('application_id',v_application,'target_division_key',p_target_division_key),
  'division-takeover:application:'||v_application::text||':'||v_owner.id::text)
 on conflict(idempotency_key) do nothing;
 perform private.caleris_notify_division_admins('division-takeover:new:'||v_application::text,
  'New Division Takeover application','A Human Team applied for an AI Team slot in '||p_target_division_key||'.',
  jsonb_build_object('application_id',v_application,'target_division_key',p_target_division_key,'applicant_team_id',v_team.id));
 return jsonb_build_object('status','submitted','application_id',v_application,
  'target_division_key',p_target_division_key,'available_ai_slots',v_slots);
end;
$$;

create or replace function public.admin_open_division_takeover_vote(p_target_division_key text)
returns jsonb language plpgsql security definer set search_path to ''
as $$
declare v_season uuid; v_count integer; v_slots integer; v_poll uuid; v_now timestamptz:=now();
begin
 if not public.is_caleris_fia_or_admin() then raise exception 'admin_required'; end if;
 select season_id into v_season from public.caleris_division_takeover_applications
  where target_division_key=p_target_division_key and status='pending' order by created_at desc limit 1;
 if v_season is null or not private.caleris_division_takeover_application_window(v_season) then raise exception 'takeover_window_closed'; end if;

 select count(*) into v_count from public.caleris_division_takeover_applications
  where season_id=v_season and target_division_key=p_target_division_key and status='pending'
   and private.caleris_is_valid_human_team(applicant_team_id);
 select count(*) into v_slots from public.teams t join public.caleris_ai_teams ai
  on ai.team_id=t.id and ai.population_state='active' where lower(t.division_key)=lower(p_target_division_key);
 if v_slots<1 then raise exception 'no_available_ai_slots'; end if;
 if v_count<=v_slots then raise exception 'voting_not_required'; end if;
 if not exists(select 1 from public.license_seasons ns
  join public.season_calendar_periods np on np.season_id=ns.id and np.period_type='pre_season'
  where ns.status='draft' and ns.starts_on>(select ends_on from public.license_seasons where id=v_season)
   and np.starts_on>=(now() at time zone 'Asia/Jakarta')::date+4) then
  raise exception 'insufficient_time_for_two_vote_rounds_use_admin_selection';
 end if;
 if exists(select 1 from public.caleris_division_takeover_polls where season_id=v_season and target_division_key=p_target_division_key) then
  raise exception 'takeover_vote_already_created';
 end if;
 insert into public.caleris_community_polls(title,description,poll_type,status,starts_at,ends_at,season_id,created_by)
 values('Division Takeover Selection','Choose up to '||v_slots||' Human Team applicants for the available AI Team slots. Voting closes after 48 hours.',
  'division_takeover','open',v_now,v_now+interval '48 hours',v_season,(select auth.uid())) returning id into v_poll;
 insert into public.caleris_community_poll_options(poll_id,team_id,label)
 select v_poll,t.id,t.name from public.caleris_division_takeover_applications a
 join public.teams t on t.id=a.applicant_team_id
 where a.season_id=v_season and a.target_division_key=p_target_division_key and a.status='pending'
  and private.caleris_is_valid_human_team(a.applicant_team_id);
 insert into public.caleris_division_takeover_polls(season_id,target_division_key,poll_id,round_number,available_slots,status)
 values(v_season,p_target_division_key,v_poll,1,v_slots,'open');

 return jsonb_build_object('status','vote_open','poll_id',v_poll,'round',1,'available_slots',v_slots,
  'ends_at',v_now+interval '48 hours','candidate_count',v_count);
end;
$$;

create or replace function public.admin_resolve_division_takeover_vote(p_target_division_key text)
returns jsonb language plpgsql security definer set search_path to ''
as $$
declare
 v_poll record; v_cutoff integer; v_above integer; v_tied integer; v_remaining integer;
 v_avg_cutoff numeric; v_avg_above integer; v_avg_tied integer; v_selected uuid[];
 v_option_ids uuid[]; v_new_poll uuid; v_now timestamptz:=now();
begin
 if not public.is_caleris_fia_or_admin() then raise exception 'admin_required'; end if;
 select tp.*,cp.ends_at,cp.status poll_status into v_poll
 from public.caleris_division_takeover_polls tp join public.caleris_community_polls cp on cp.id=tp.poll_id
 where tp.target_division_key=p_target_division_key order by tp.round_number desc limit 1 for update of tp,cp;
 if not found or v_poll.status<>'open' or v_poll.poll_status='cancelled' or v_poll.ends_at>now() or not private.caleris_division_takeover_window(v_poll.season_id) then

  raise exception 'vote_not_finished_or_already_resolved';
 end if;
 with totals as(
  select o.team_id,count(v.id)::integer votes from public.caleris_community_poll_options o
  left join public.caleris_community_votes v on v.option_id=o.id
  where o.poll_id=v_poll.poll_id group by o.team_id
 ), ranked as(select team_id,votes,row_number() over(order by votes desc,team_id) rn from totals)
 select votes into v_cutoff from ranked where rn=v_poll.available_slots;
 if v_cutoff is null then raise exception 'vote_candidate_count_below_available_slots'; end if;
 with totals as(
  select o.team_id,count(v.id)::integer votes from public.caleris_community_poll_options o
  left join public.caleris_community_votes v on v.option_id=o.id
  where o.poll_id=v_poll.poll_id group by o.team_id
 )
 select count(*) filter(where votes>v_cutoff),count(*) filter(where votes=v_cutoff)
 into v_above,v_tied from totals;
 v_remaining:=v_poll.available_slots-v_above;
 if v_tied>v_remaining and v_poll.round_number=1 then
  update public.caleris_community_polls set status='closed' where id=v_poll.poll_id;
  update public.caleris_division_takeover_polls set status='second_vote_required' where id=v_poll.id;
  insert into public.caleris_community_polls(title,description,poll_type,status,starts_at,ends_at,season_id,created_by)
  values('Division Takeover Selection · Final Vote','The first vote was tied at the selection cutoff. This automatic final vote lasts 48 hours; a second tie is resolved by average Team attributes.',
   'division_takeover','open',v_now,v_now+interval '48 hours',v_poll.season_id,(select auth.uid())) returning id into v_new_poll;
  insert into public.caleris_community_poll_options(poll_id,team_id,label)
  select v_new_poll,o.team_id,t.name from public.caleris_community_poll_options o
  join public.teams t on t.id=o.team_id where o.poll_id=v_poll.poll_id;
  insert into public.caleris_division_takeover_polls(season_id,target_division_key,poll_id,round_number,available_slots,status)
  values(v_poll.season_id,p_target_division_key,v_new_poll,2,v_poll.available_slots,'open');
  return jsonb_build_object('status','second_vote_open','round',2,'poll_id',v_new_poll,
   'available_slots',v_poll.available_slots,'ends_at',v_now+interval '48 hours');
 end if;
 if v_tied>v_remaining and v_poll.round_number=2 then
  with totals as(
   select o.team_id,count(v.id)::integer votes from public.caleris_community_poll_options o
   left join public.caleris_community_votes v on v.option_id=o.id
   where o.poll_id=v_poll.poll_id group by o.team_id

  ), tied as(select team_id from totals where votes=v_cutoff),
  averages as(
   select tied.team_id,coalesce(avg(dp.current_value),0) avg_attributes
   from tied left join public.caleris_team_development_parts dp on dp.team_id=tied.team_id group by tied.team_id
  ), ranked as(select *,row_number() over(order by avg_attributes desc,team_id) rn from averages)
  select avg_attributes into v_avg_cutoff from ranked where rn=v_remaining;
  with totals as(
   select o.team_id,count(v.id)::integer votes from public.caleris_community_poll_options o
   left join public.caleris_community_votes v on v.option_id=o.id
   where o.poll_id=v_poll.poll_id group by o.team_id
  ), tied as(select team_id from totals where votes=v_cutoff),
  averages as(
   select tied.team_id,coalesce(avg(dp.current_value),0) avg_attributes
   from tied left join public.caleris_team_development_parts dp on dp.team_id=tied.team_id group by tied.team_id
  )
  select count(*) filter(where avg_attributes>v_avg_cutoff),count(*) filter(where avg_attributes=v_avg_cutoff)
  into v_avg_above,v_avg_tied from averages;
  if v_avg_tied>v_remaining-v_avg_above then
   with totals as(
    select o.team_id,count(v.id)::integer votes from public.caleris_community_poll_options o
    left join public.caleris_community_votes v on v.option_id=o.id
    where o.poll_id=v_poll.poll_id group by o.team_id
   ), above_cutoff as(select team_id from totals where votes>v_cutoff)
   select coalesce(array_agg(team_id),'{}'::uuid[]) into v_selected from above_cutoff;
   with totals as(
    select o.team_id,count(v.id)::integer votes from public.caleris_community_poll_options o
    left join public.caleris_community_votes v on v.option_id=o.id
    where o.poll_id=v_poll.poll_id group by o.team_id
   ), tied as(select team_id from totals where votes=v_cutoff)
   update public.caleris_division_takeover_applications a set status=case
    when a.applicant_team_id=any(v_selected) then 'selected'
    when a.applicant_team_id in(select team_id from tied) then 'pending' else 'rejected' end,updated_at=now()
   where a.season_id=v_poll.season_id and a.target_division_key=p_target_division_key and a.status='pending';
   update public.caleris_community_polls set status='closed' where id=v_poll.poll_id;
   update public.caleris_division_takeover_polls set status='admin_review_required',
    selected_team_ids=v_selected where id=v_poll.id;
   return jsonb_build_object('status','admin_review_required','reason','team_attribute_average_also_tied',
    'already_selected',v_selected);
  end if;
 end if;
 if v_tied>v_remaining then
  with totals as(
   select o.team_id,count(v.id)::integer votes from public.caleris_community_poll_options o
   left join public.caleris_community_votes v on v.option_id=o.id
   where o.poll_id=v_poll.poll_id group by o.team_id
  ), above_cutoff as(select team_id from totals where votes>v_cutoff),
  tied as(select team_id from totals where votes=v_cutoff),
  averages as(
   select tied.team_id,coalesce(avg(dp.current_value),0) avg_attributes
   from tied left join public.caleris_team_development_parts dp on dp.team_id=tied.team_id group by tied.team_id
  ), chosen_tie as(
   select team_id from averages order by avg_attributes desc,team_id limit v_remaining
  )
  select array_agg(team_id) into v_selected from (
   select team_id from above_cutoff union all select team_id from chosen_tie
  ) chosen;
 else

  with totals as(
   select o.team_id,count(v.id)::integer votes from public.caleris_community_poll_options o
   left join public.caleris_community_votes v on v.option_id=o.id
   where o.poll_id=v_poll.poll_id group by o.team_id
  )
  select array_agg(team_id) into v_selected from (
   select team_id from totals order by votes desc,team_id limit v_poll.available_slots
  ) chosen;
 end if;
 if coalesce(cardinality(v_selected),0)<>v_poll.available_slots then raise exception 'selected_applicant_count_mismatch'; end if;
 select array_agg(id) into v_option_ids from public.caleris_community_poll_options
  where poll_id=v_poll.poll_id and team_id=any(v_selected);
 update public.caleris_community_polls set status='finalized',finalized_at=now(),finalized_by=(select auth.uid()),
  winner_option_ids=coalesce(v_option_ids,'{}'::uuid[]) where id=v_poll.poll_id;
 update public.caleris_division_takeover_polls set status='resolved',selected_team_ids=v_selected,resolved_at=now() where id=v_poll.id;
 update public.caleris_division_takeover_applications set
  status=case when applicant_team_id=any(v_selected) then 'selected' else 'rejected' end,updated_at=now()
 where season_id=v_poll.season_id and target_division_key=p_target_division_key and status='pending';
 return jsonb_build_object('status','resolved','selected_team_ids',v_selected,'round',v_poll.round_number,
  'tie_break_average_attributes',case when v_poll.round_number=2 and v_tied>v_remaining then v_avg_cutoff else null end);
end;
$$;

create or replace function public.admin_finalize_division_takeover(p_application_id uuid,p_approve boolean)

returns jsonb language plpgsql security definer set search_path to ''
as $$
declare
 v_app public.caleris_division_takeover_applications%rowtype; v_target public.teams%rowtype;
 v_applicant public.teams%rowtype; v_owner public.members%rowtype;
 v_source_tier integer; v_target_tier integer; v_pending integer; v_selected integer; v_slots integer;
begin
 if not public.is_caleris_fia_or_admin() then raise exception 'admin_required'; end if;
 select * into v_app from public.caleris_division_takeover_applications where id=p_application_id for update;
 if not found or v_app.status not in ('pending','selected') then raise exception 'application_not_reviewable'; end if;
 if not p_approve then
  update public.caleris_division_takeover_applications set status='rejected',reviewed_by=(select auth.uid()),reviewed_at=now(),updated_at=now() where id=v_app.id;
  return jsonb_build_object('status','rejected','application_id',v_app.id);
 end if;
 if not private.caleris_division_takeover_window(v_app.season_id) then raise exception 'takeover_window_closed'; end if;
 select * into v_applicant from public.teams where id=v_app.applicant_team_id for update;
 select * into v_owner from public.members where team_id=v_applicant.id and role='Owner' limit 1 for update;
 if v_owner.id is null or not private.caleris_is_valid_human_team(v_applicant.id)
  or lower(v_applicant.division_key)<>lower(v_app.source_division_key) then raise exception 'applicant_team_not_eligible'; end if;
 select tier into v_source_tier from public.caleris_division_tier_catalog where division_key=v_applicant.division_key and is_enabled;

 select tier into v_target_tier from public.caleris_division_tier_catalog where division_key=v_app.target_division_key and is_enabled;
 if v_target_tier<>v_source_tier-1 then raise exception 'division_must_be_adjacent'; end if;
 if not exists(select 1 from public.license_season_divisions d where d.season_id=v_app.season_id
  and lower(d.division_key)=lower(v_app.target_division_key) and d.status='completed') then raise exception 'target_division_not_active'; end if;
 select count(*) into v_slots from public.teams t join public.caleris_ai_teams ai on ai.team_id=t.id and ai.population_state='active'
  where lower(t.division_key)=lower(v_app.target_division_key);
 select count(*) into v_pending from public.caleris_division_takeover_applications
  where season_id=v_app.season_id and target_division_key=v_app.target_division_key and status='pending';
 select count(*) into v_selected from public.caleris_division_takeover_applications
  where season_id=v_app.season_id and target_division_key=v_app.target_division_key and status='selected';
 if v_app.status='pending' and (
  exists(select 1 from public.caleris_division_takeover_polls tp where tp.season_id=v_app.season_id
   and tp.target_division_key=v_app.target_division_key and tp.status in ('open','second_vote_required','admin_review_required'))
  or v_pending+v_selected>v_slots
 ) then raise exception 'voting_or_selection_required'; end if;
 select t.* into v_target from public.teams t
 join public.caleris_ai_teams ai on ai.team_id=t.id and ai.population_state='active'
 where lower(t.division_key)=lower(v_app.target_division_key)

 order by ai.created_at,ai.ai_code limit 1 for update of t,ai skip locked;
 if not found then raise exception 'no_available_ai_slots'; end if;
 update public.teams set division_key=v_target.division_key where id=v_applicant.id;
 update public.teams set division_key=v_app.source_division_key where id=v_target.id;
 update public.caleris_division_takeover_applications set target_ai_team_id=v_target.id,status='completed',
  reviewed_by=(select auth.uid()),reviewed_at=now(),updated_at=now() where id=v_app.id;
 insert into public.caleris_notifications(member_id,category,title,body,href,metadata,idempotency_key)
 values(v_owner.id,'team','Division takeover approved','Your Human Team has moved up to '||v_target.division_key||'.',
  '/main-event/division-takeover',jsonb_build_object('application_id',v_app.id,'team_id',v_applicant.id,'target_ai_team_id',v_target.id),
  'division-takeover:approved:'||v_app.id::text) on conflict(idempotency_key) do nothing;
 return jsonb_build_object('status','completed','application_id',v_app.id,'human_team_id',v_applicant.id,
  'human_division_key',v_target.division_key,'ai_team_id',v_target.id,'ai_division_key',v_app.source_division_key);
end;
$$;

grant execute on function public.member_get_available_division_takeover_targets() to authenticated;
grant execute on function public.member_apply_for_division_takeover(text) to authenticated;
grant execute on function public.admin_open_division_takeover_vote(text) to authenticated;

grant execute on function public.admin_resolve_division_takeover_vote(text) to authenticated;
grant execute on function public.admin_finalize_division_takeover(uuid,boolean) to authenticated;


