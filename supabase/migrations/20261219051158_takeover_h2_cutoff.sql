-- Enforce the approved H-2 cutoff for every takeover action and reserve 96 hours for both 48-hour vote rounds.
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
   and (now() at time zone 'Asia/Jakarta')::date<=next_pre.starts_on-2
 );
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
   and np.starts_on-2>=(now() at time zone 'Asia/Jakarta')::date+4) then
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
