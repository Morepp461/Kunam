create or replace function private.caleris_notify_takeover_opportunities(p_season_id uuid)
returns integer language plpgsql security definer set search_path to ''
as $$
declare v_count integer;
begin
 if not private.caleris_division_takeover_application_window(p_season_id) then return 0; end if;
 insert into public.caleris_notifications(member_id,category,title,body,href,metadata,idempotency_key)
 select owner.id,'team','Division takeover opportunity',
  available.available_slots::text||' AI Team slot(s) are available in '||upper_t.division_key||'.',
  '/main-event/division-takeover',
  jsonb_build_object('season_id',p_season_id,'target_division_key',upper_t.division_key,'available_ai_slots',available.available_slots),
  'division-takeover:opportunity:'||p_season_id::text||':'||upper_t.division_key||':'||owner.id::text||':'||available.available_slots::text
 from public.license_season_divisions lower_d
 join public.caleris_division_tier_catalog lower_t on lower_t.division_key=lower_d.division_key and lower_t.is_enabled
 join public.caleris_division_tier_catalog upper_t on upper_t.tier=lower_t.tier-1 and upper_t.is_enabled
 join public.license_season_divisions upper_d on upper_d.season_id=p_season_id
  and lower(upper_d.division_key)=lower(upper_t.division_key) and upper_d.status='completed'
 join public.teams applicant on lower(applicant.division_key)=lower(lower_d.division_key)
 join public.members owner on owner.team_id=applicant.id and owner.role='Owner'
 cross join lateral(
  select count(distinct target.id)::integer available_slots
  from public.teams target join public.caleris_ai_teams ai on ai.team_id=target.id and ai.population_state='active'
  where lower(target.division_key)=lower(upper_t.division_key)
 ) available
 where lower_d.season_id=p_season_id and lower_d.status='completed'
  and private.caleris_is_valid_human_team(applicant.id) and available.available_slots>0
 on conflict(idempotency_key) do nothing;
 get diagnostics v_count=row_count;
 return v_count;
end;
$$;

create or replace function public.admin_select_division_takeover_candidate(p_application_id uuid)
returns jsonb language plpgsql security definer set search_path to ''
as $$
declare v_app public.caleris_division_takeover_applications%rowtype; v_slots integer; v_selected integer;
begin
 if not public.is_caleris_fia_or_admin() then raise exception 'admin_required'; end if;
 select * into v_app from public.caleris_division_takeover_applications where id=p_application_id for update;
 if not found or v_app.status<>'pending' or not private.caleris_is_valid_human_team(v_app.applicant_team_id) or not private.caleris_division_takeover_window(v_app.season_id) then raise exception 'application_not_selectable'; end if;
 if exists(select 1 from public.caleris_division_takeover_polls tp
  where tp.season_id=v_app.season_id and tp.target_division_key=v_app.target_division_key
   and tp.status in ('open','second_vote_required')) then raise exception 'takeover_vote_must_be_resolved_first'; end if;
 select count(*) into v_slots from public.teams t join public.caleris_ai_teams ai
  on ai.team_id=t.id and ai.population_state='active'
 where lower(t.division_key)=lower(v_app.target_division_key);
 select count(*) into v_selected from public.caleris_division_takeover_applications
  where season_id=v_app.season_id and target_division_key=v_app.target_division_key and status='selected';
 if v_selected>=v_slots then raise exception 'no_unallocated_ai_slots'; end if;

 update public.caleris_division_takeover_applications set status='selected',updated_at=now(),
  reviewed_by=(select auth.uid()),reviewed_at=now() where id=p_application_id;
 if v_selected+1>=v_slots then
  update public.caleris_division_takeover_applications set status='rejected',updated_at=now(),
   reviewed_by=(select auth.uid()),reviewed_at=now()
  where season_id=v_app.season_id and target_division_key=v_app.target_division_key
   and status='pending' and id<>p_application_id;
 end if;
 return jsonb_build_object('status','selected','application_id',p_application_id,
  'selected_count',v_selected+1,'available_slots',v_slots);
end;
$$;

create or replace function public.admin_list_division_takeover_applications()
returns jsonb language plpgsql security definer set search_path to ''
as $$
declare v_result jsonb;
begin
 if not public.is_caleris_fia_or_admin() then raise exception 'admin_required'; end if;
 select coalesce(jsonb_agg(jsonb_build_object(
  'id',a.id,'season_id',a.season_id,'target_division_key',a.target_division_key,
  'available_ai_slots',slots.slot_count,'applicant_team_id',a.applicant_team_id,
  'applicant_team_name',applicant.name,'source_division_key',a.source_division_key,
  'status',a.status,'created_at',a.created_at,'poll_round',p.round_number,
  'poll_status',p.status,'poll_id',p.poll_id,'poll_ends_at',cp.ends_at,
  'selected_team_ids',p.selected_team_ids
 ) order by a.created_at desc),'[]'::jsonb) into v_result
 from public.caleris_division_takeover_applications a
 join public.teams applicant on applicant.id=a.applicant_team_id

 left join lateral(select tp.* from public.caleris_division_takeover_polls tp
  where tp.season_id=a.season_id and tp.target_division_key=a.target_division_key
  order by tp.round_number desc limit 1) p on true
 left join public.caleris_community_polls cp on cp.id=p.poll_id
 left join lateral(select count(*)::integer slot_count from public.teams t
  join public.caleris_ai_teams ai on ai.team_id=t.id and ai.population_state='active'
  where lower(t.division_key)=lower(a.target_division_key)) slots on true
 where a.status in ('pending','selected') and private.caleris_division_takeover_window(a.season_id);
 return v_result;
end;
$$;

create or replace function private.caleris_on_season_completed()
returns trigger language plpgsql security definer set search_path to ''
as $$
begin
 if old.status='active' and new.status='completed' then
  perform private.caleris_apply_division_transition(new.id);
  perform private.caleris_notify_takeover_opportunities(new.id);
 end if;
 return new;
end;
$$;

create or replace function private.caleris_on_division_takeover_completed()
returns trigger language plpgsql security definer set search_path to ''
as $$
begin
 if old.status is distinct from new.status and new.status='completed' then
  perform private.caleris_notify_takeover_opportunities(new.season_id);
 end if;
 return new;
end;
$$;
drop trigger if exists caleris_notify_after_division_takeover on public.caleris_division_takeover_applications;
create trigger caleris_notify_after_division_takeover
after update of status on public.caleris_division_takeover_applications
for each row execute function private.caleris_on_division_takeover_completed();


grant execute on function public.admin_select_division_takeover_candidate(uuid) to authenticated;
grant execute on function public.admin_list_division_takeover_applications() to authenticated;


