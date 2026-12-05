-- Align Career Objective catalog availability with the actual season calendar.
begin;

create or replace function public.caleris_list_career_objective_catalog()
returns jsonb
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_user uuid:=(select auth.uid());
  v_member public.members%rowtype;
  v_team_id uuid;
  v_season_id uuid;
  v_since timestamptz;
  v_season_end timestamptz;
  v_division_key text;
  v_division_id uuid;
  v_easy_deadline_available boolean:=false;
  v_normal_deadline_available boolean:=false;
  v_catalog public.caleris_career_objective_catalog%rowtype;
  v_target jsonb;
  v_result jsonb:='[]'::jsonb;
  v_metric jsonb;
  v_deadline_rounds integer;
begin
  if v_user is null then raise exception 'Authentication required.'; end if;
  select m.* into v_member
  from public.profiles p join public.members m on m.id=p.member_id
  where p.user_id=v_user;
  if not found or v_member.role not in ('Driver','Owner') then
    raise exception 'Only Driver and Team Owner can list Career Objectives.';
  end if;

  if v_member.role='Owner' then
    select t.team_id into v_team_id
    from public.caleris_team_owner_tenures t
    where t.owner_member_id=v_member.id and t.ended_at is null
    order by t.started_at desc limit 1;
  else
    v_team_id:=v_member.team_id;
  end if;

  select s.id,s.starts_on::timestamptz,
         (s.ends_on::timestamptz+interval '1 day'-interval '1 second')
  into v_season_id,v_since,v_season_end
  from public.license_seasons s
  where s.status='active'
  order by s.starts_on desc limit 1;

  select t.division_key into v_division_key from public.teams t where t.id=v_team_id;
  if v_division_key is null and v_member.role='Driver' then
    select d.division_key into v_division_key
    from public.caleris_race_result_entries e
    join public.license_rounds r on r.id=e.round_id
    join public.license_season_divisions d on d.id=r.season_division_id
    join public.caleris_race_results rr on rr.round_id=e.round_id and rr.published_at is not null
    where e.member_id=v_member.id
    order by r.race_starts_at desc,r.round_number desc limit 1;
  end if;
  select d.id into v_division_id
  from public.license_season_divisions d
  where d.season_id=v_season_id and d.division_key=v_division_key
  limit 1;

  if v_division_id is not null then
    select exists(
      select 1 from (
        select row_number() over(order by r.race_starts_at,r.round_number) rn
        from public.license_rounds r
        where r.season_division_id=v_division_id
          and r.race_starts_at>=now()
          and r.race_lifecycle_status is distinct from 'completed'
      ) upcoming where rn=3
    ) into v_easy_deadline_available;
    select exists(
      select 1 from (
        select row_number() over(order by r.race_starts_at,r.round_number) rn
        from public.license_rounds r
        where r.season_division_id=v_division_id
          and r.race_starts_at>=now()
          and r.race_lifecycle_status is distinct from 'completed'
      ) upcoming where rn=6
    ) into v_normal_deadline_available;
  end if;

  for v_catalog in
    select c.* from public.caleris_career_objective_catalog c
    where c.is_active
      and c.eligible_role=case when v_member.role='Owner' then 'Team Owner' else 'Driver' end
    order by c.category,case c.difficulty when 'easy' then 1 when 'normal' then 2 else 3 end
  loop
    v_target:=private.caleris_resolve_career_objective_target(
      v_member.id,v_team_id,v_catalog.source_metric,v_catalog.difficulty,v_season_id,v_since
    );
    v_metric:=private.caleris_read_career_metric(
      v_member.id,v_team_id,v_catalog.source_metric,v_season_id,v_since
    );

    if v_season_id is null then
      v_target:=jsonb_build_object('available',false,'reason','active_season_unavailable');
    elsif v_catalog.difficulty='easy' and not v_easy_deadline_available then
      v_target:=jsonb_build_object('available',false,'reason','objective_deadline_calendar_unavailable');
    elsif v_catalog.difficulty='normal' and not v_normal_deadline_available then
      v_target:=jsonb_build_object('available',false,'reason','objective_deadline_calendar_unavailable');
    elsif v_catalog.difficulty='hard' and (v_season_end is null or v_season_end<=now()) then
      v_target:=jsonb_build_object('available',false,'reason','season_deadline_unavailable');
    end if;

    v_result:=v_result||jsonb_build_array(
      to_jsonb(v_catalog)||jsonb_build_object(
        'metric_source_available',coalesce((v_metric->>'available')::boolean,false),
        'available',coalesce((v_target->>'available')::boolean,false),
        'unavailable_reason',case
          when coalesce((v_target->>'available')::boolean,false) then null
          else coalesce(v_target->>'reason',v_metric->>'reason','target_strategy_unavailable')
        end,
        'target_preview',case when coalesce((v_target->>'available')::boolean,false)
          then v_target else null end,
        'deadline_label',case
          when v_catalog.difficulty='easy' then '3 race rounds'
          when v_catalog.difficulty='normal' then '6 race rounds'
          else 'End of active season'
        end
      )
    );
  end loop;
  return v_result;
end;
$function$;

revoke all on function public.caleris_list_career_objective_catalog() from public,anon;
grant execute on function public.caleris_list_career_objective_catalog() to authenticated;

commit;
