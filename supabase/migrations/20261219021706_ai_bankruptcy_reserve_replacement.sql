CREATE TABLE IF NOT EXISTS public.caleris_ai_bankruptcy_replacement_events (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 bankrupt_team_id uuid NOT NULL UNIQUE REFERENCES public.teams(id),
 reserve_team_id uuid REFERENCES public.teams(id),
 division_key text NOT NULL,
 season_id uuid REFERENCES public.license_seasons(id),
 reason text NOT NULL,
 status text NOT NULL CHECK (status IN ('pending_admin_review','needs_reserve','approved','rejected')),
 created_at timestamptz NOT NULL DEFAULT now(),
 updated_at timestamptz NOT NULL DEFAULT now(),
 reviewed_at timestamptz,
 reviewed_by uuid REFERENCES auth.users(id),
 review_notes text
);

ALTER TABLE public.caleris_ai_bankruptcy_replacement_events ENABLE ROW LEVEL SECURITY;
GRANT SELECT ON public.caleris_ai_bankruptcy_replacement_events TO authenticated;
REVOKE INSERT,UPDATE,DELETE ON public.caleris_ai_bankruptcy_replacement_events FROM anon,authenticated;
GRANT ALL ON public.caleris_ai_bankruptcy_replacement_events TO service_role;
DROP POLICY IF EXISTS caleris_ai_bankruptcy_replacement_events_admin_read ON public.caleris_ai_bankruptcy_replacement_events;
CREATE POLICY caleris_ai_bankruptcy_replacement_events_admin_read
 ON public.caleris_ai_bankruptcy_replacement_events
 FOR SELECT TO authenticated
 USING (EXISTS (SELECT 1 FROM public.site_admins sa WHERE sa.user_id=auth.uid()));

CREATE OR REPLACE FUNCTION public.caleris_ai_fill_bankruptcy_vacancy(
 p_team_id uuid,
 p_reason text DEFAULT 'independent_bankruptcy'
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
declare
 v_team public.teams%rowtype;
 v_ai public.caleris_ai_teams%rowtype;
 v_reserve_id uuid;
 v_reserve_name text;
 v_season public.license_seasons%rowtype;
 v_division public.license_season_divisions%rowtype;
 v_event public.caleris_ai_bankruptcy_replacement_events%rowtype;
 v_status text;
 v_title text;
 v_body text;
begin
 if coalesce(current_setting('request.jwt.claim.role',true),'')<>'service_role'
   and current_user<>'service_role' then
  raise exception 'AI Team bankruptcy replacement is restricted to the server-side service.';
 end if;

 select * into v_team from public.teams where id=p_team_id for update;
 if not found then raise exception 'AI Team does not exist.'; end if;
 select * into v_ai from public.caleris_ai_teams where team_id=p_team_id for update;
 if not found then raise exception 'Team is not an AI Team.'; end if;
 if v_team.division_key is null then raise exception 'AI Team has no active division vacancy to replace.'; end if;

 select * into v_event from public.caleris_ai_bankruptcy_replacement_events
 where bankrupt_team_id=p_team_id for update;
 if found and v_event.status<>'needs_reserve' then
  return jsonb_build_object('ok',true,'idempotent',true,'event_id',v_event.id,
    'status',v_event.status,'bankrupt_team_id',p_team_id,'reserve_team_id',v_event.reserve_team_id);
 end if;
 if v_ai.population_state not in ('active','bankrupt') then
  raise exception 'Only an active or already-bankrupt AI Team can enter vacancy replacement.';
 end if;

 select * into v_season from public.license_seasons where status='active'
 order by starts_on desc,created_at desc limit 1;
 if v_season.id is not null then
  select * into v_division from public.license_season_divisions
  where season_id=v_season.id and lower(division_key)=lower(v_team.division_key) limit 1;
  if not found then raise exception 'Active season is missing the AI Team division mapping.'; end if;
 end if;

 update public.caleris_ai_teams
 set population_state='bankrupt',bankrupt_at=coalesce(bankrupt_at,now()),
     bankruptcy_reason=coalesce(nullif(trim(p_reason),''),'independent_bankruptcy')
 where team_id=p_team_id;
 update public.teams set takeover_listed=false where id=p_team_id;

 select ai.team_id,t.name into v_reserve_id,v_reserve_name
 from public.caleris_ai_teams ai
 join public.teams t on t.id=ai.team_id
 where ai.population_state='reserve'
   and t.division_key is null
   and not exists(select 1 from public.caleris_ai_fixture_archives fa where fa.team_id=t.id)
 order by ai.ai_code
 limit 1
 for update of ai,t skip locked;

 if v_reserve_id is not null then
  update public.teams
  set division_key=v_team.division_key,
      base_valuation=case lower(v_team.division_key) when 'premio' then 120000000 when 'zwei' then 100000000 else base_valuation end,
      takeover_listed=false
  where id=v_reserve_id;
  update public.caleris_ai_teams
  set population_state='active',bankrupt_at=null,bankruptcy_reason=null,last_activity_at=now()
  where team_id=v_reserve_id;
  v_status:='pending_admin_review';
 else
  v_status:='needs_reserve';
 end if;

 if v_event.id is null then
  insert into public.caleris_ai_bankruptcy_replacement_events(
   bankrupt_team_id,reserve_team_id,division_key,season_id,reason,status
  ) values(
   p_team_id,v_reserve_id,v_team.division_key,v_season.id,
   coalesce(nullif(trim(p_reason),''),'independent_bankruptcy'),v_status
  ) returning * into v_event;
 else
  update public.caleris_ai_bankruptcy_replacement_events
  set reserve_team_id=v_reserve_id,status=v_status,updated_at=now()
  where id=v_event.id returning * into v_event;
 end if;

 -- Preserve the bankrupt Team's existing season points; the reserve starts at zero.
 if v_reserve_id is not null and v_season.id is not null and v_division.status='active' then
  insert into public.license_season_team_snapshots(season_id,season_division_id,team_id,team_name_snapshot)
  values(v_season.id,v_division.id,v_reserve_id,v_reserve_name)
  on conflict(season_id,team_id) do nothing;
  insert into public.license_team_final_standings(season_division_id,team_id,final_points,final_position,team_name_snapshot)
  select v_division.id,v_reserve_id,0,
   coalesce((select max(fs.final_position)+1 from public.license_team_final_standings fs where fs.season_division_id=v_division.id),1),
   v_reserve_name
  on conflict(season_division_id,team_id) do nothing;
 end if;

 v_title:=case when v_status='needs_reserve' then 'AI Team vacancy needs Admin action' else 'AI Team reserve replacement awaiting Admin review' end;
 v_body:=case when v_status='needs_reserve'
  then format('AI Team %s in %s is bankrupt. No eligible reserve AI Team is available. The division roster sync is blocked until Admin resolves the vacancy.',v_team.name,v_team.division_key)
  else format('AI Team %s in %s is bankrupt. Reserve Team %s has filled the active slot with zero season points and is awaiting Admin review.',v_team.name,v_team.division_key,v_reserve_name)
 end;
 insert into public.caleris_notifications(member_id,category,title,body,href,metadata,idempotency_key)
 select p.member_id,'admin_alert',v_title,v_body,'/admin/operations',
   jsonb_build_object('event_id',v_event.id,'bankrupt_team_id',p_team_id,'reserve_team_id',v_reserve_id,
     'division_key',v_team.division_key,'status',v_status),
   'ai-bankruptcy:'||v_event.id::text||':'||v_status||':'||p.member_id::text
 from public.site_admins sa
 join public.profiles p on p.user_id=sa.user_id
 where p.member_id is not null
 on conflict(idempotency_key) do nothing;

 return jsonb_build_object('ok',true,'event_id',v_event.id,'status',v_status,
   'bankrupt_team_id',p_team_id,'reserve_team_id',v_reserve_id,
   'season_id',v_season.id,'division_key',v_team.division_key,
   'admin_alerted',true);
end;
$function$;

REVOKE ALL ON FUNCTION public.caleris_ai_fill_bankruptcy_vacancy(uuid,text) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.caleris_ai_fill_bankruptcy_vacancy(uuid,text) TO service_role;

CREATE OR REPLACE FUNCTION private.sync_season_roster(p_season_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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

  if exists(
    select 1 from public.caleris_ai_bankruptcy_replacement_events e
    join public.license_season_divisions d on d.season_id=p_season_id and lower(d.division_key)=lower(e.division_key)
    where e.status='needs_reserve'
  ) then
    return jsonb_build_object('ready',false,'reason','ai_bankruptcy_reserve_required');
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
      )
      and not exists(
        select 1 from public.caleris_ai_teams ai
        where ai.team_id=private.season_driver_effective_team(p_season_id,m.id)
          and ai.population_state='bankrupt'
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
        and not exists(
          select 1 from public.caleris_ai_teams ai
          where ai.team_id=private.season_driver_effective_team(p_season_id,m.id)
            and ai.population_state='bankrupt'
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
    and not exists(
      select 1 from public.caleris_ai_teams ai
      where ai.team_id=t.id and ai.population_state='bankrupt'
    )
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
    and not exists(
      select 1 from public.caleris_ai_teams ai
      where ai.team_id=t.id and ai.population_state='bankrupt'
    )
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
$function$
;
