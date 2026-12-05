-- Keep the observed-step Objective deadline resolver consistent for Driver and Owner identities.
-- Fix the Owner role variable used to resolve an active historical team tenure.
begin;

create or replace function private.caleris_career_objective_deadline(
  p_member_id uuid,
  p_team_id uuid,
  p_difficulty text,
  p_season_id uuid
)
returns timestamptz
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_team_id uuid:=p_team_id;
  v_division_key text;
  v_role text;
  v_season_id uuid:=p_season_id;
  v_deadline timestamptz;
  v_round_target integer;
begin
  if v_season_id is null then
    select s.id into v_season_id from public.license_seasons s
    where s.status='active' order by s.starts_on desc limit 1;
  end if;
  if v_season_id is null then return null; end if;

  if v_team_id is null and p_member_id is not null then
    select m.team_id,m.role into v_team_id,v_role
    from public.members m where m.id=p_member_id;
    if v_team_id is null and v_role='Owner' then
      select t.team_id into v_team_id
      from public.caleris_team_owner_tenures t
      where t.owner_member_id=p_member_id and t.ended_at is null
      order by t.started_at desc limit 1;
    end if;
  end if;

  select t.division_key into v_division_key from public.teams t where t.id=v_team_id;
  if v_division_key is null and p_member_id is not null then
    select d.division_key into v_division_key
    from public.caleris_race_result_entries e
    join public.license_rounds r on r.id=e.round_id
    join public.license_season_divisions d on d.id=r.season_division_id
    join public.caleris_race_results rr on rr.round_id=e.round_id and rr.published_at is not null
    where e.member_id=p_member_id and r.race_lifecycle_status='completed'
    order by r.race_starts_at desc,r.round_number desc limit 1;
  end if;
  if v_division_key is null then return null; end if;

  if p_difficulty='hard' then
    select ((s.ends_on+1)::timestamp at time zone 'Asia/Jakarta')-interval '1 second'
    into v_deadline
    from public.license_seasons s where s.id=v_season_id;
    return v_deadline;
  end if;

  v_round_target:=case p_difficulty when 'easy' then 3 when 'normal' then 6 else null end;
  if v_round_target is null then return null; end if;

  select q.race_starts_at+make_interval(mins=>coalesce(q.race_duration_minutes,90))
  into v_deadline
  from (
    select r.race_starts_at,r.race_duration_minutes,
      row_number() over(order by r.race_starts_at,r.round_number,r.id) as round_rank
    from public.license_rounds r
    join public.license_season_divisions d on d.id=r.season_division_id
    where d.season_id=v_season_id and d.division_key=v_division_key
      and r.race_starts_at>=now()
      and r.race_lifecycle_status not in ('completed','cancelled','voided')
  ) q
  where q.round_rank=v_round_target;
  return v_deadline;
end;
$function$;

commit;
