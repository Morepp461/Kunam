-- Keep Driver Rating readiness aligned with the exact current-division sample and every official result lifecycle mutation.
begin;

create or replace function public.caleris_get_driver_rating_status()
returns jsonb language plpgsql security definer set search_path=''
as $function$
declare
  v_user uuid:=(select auth.uid()); v_member uuid; v_role text; v_division text;
  v_rounds integer:=0; v_keys integer:=0; v_ready boolean:=false;
  v_rating public.caleris_driver_ratings%rowtype;
begin
  if v_user is null then raise exception 'Authentication required.'; end if;
  select m.id,m.role,t.division_key into v_member,v_role,v_division
  from public.profiles p join public.members m on m.id=p.member_id
  left join public.teams t on t.id=m.team_id where p.user_id=v_user;
  if v_member is null or v_role<>'Driver' then raise exception 'Driver Rating status is available to Driver accounts only.'; end if;
  select count(distinct e.round_id)::integer into v_rounds
  from public.caleris_race_result_entries e
  join public.caleris_race_results rr on rr.round_id=e.round_id and rr.published_at is not null
  join public.license_rounds r on r.id=e.round_id and r.race_lifecycle_status='completed'
  join public.license_season_divisions d on d.id=r.season_division_id and d.division_key=v_division
  where e.member_id=v_member;
  select coalesce(max((select count(*) from jsonb_object_keys(a.attributes))),0),
    coalesce(bool_and((select count(*) from jsonb_object_keys(a.attributes))=8
      and a.attributes ?& array['race_pace','qualifying_pace','experience','aggression','defensive_strength','overtake_skill','mistake_rate','tyre_management']
      and (select count(*) from jsonb_each(a.attributes) kv where jsonb_typeof(kv.value)='number' and (kv.value#>>'{}')::numeric between 0 and 100)=8),false)
  into v_keys,v_ready from public.caleris_driver_attributes a where a.member_id=v_member;
  select * into v_rating from public.caleris_driver_ratings where member_id=v_member;
  return jsonb_build_object(
    'eligible',v_rounds>=5,'verified_race_rounds',v_rounds,'minimum_race_rounds',5,
    'driver_attribute_key_count',v_keys,'expected_driver_attribute_key_count',8,
    'driver_attribute_source_available',v_ready,'rating_formula_ready',true,
    'available',v_rating.member_id is not null and v_rating.division_key=v_division and v_rounds>=5 and v_rating.sample_count>=5,
    'overall_rating',v_rating.overall_rating,'sample_count',v_rating.sample_count,
    'calculated_at',v_rating.calculated_at,
    'unavailable_reason',case when v_division is null then 'driver_division_unavailable'
      when v_rounds<5 then 'minimum_five_valid_race_rounds_not_met'
      when not v_ready then 'driver_attribute_source_incomplete'
      when v_rating.member_id is null or v_rating.division_key is distinct from v_division then 'rating_recalculation_pending_official_result' else null end
  );
end;
$function$;
revoke all on function public.caleris_get_driver_rating_status() from public,anon;
grant execute on function public.caleris_get_driver_rating_status() to authenticated;

create or replace function private.caleris_refresh_driver_ratings_after_round_completed()
returns trigger language plpgsql security definer set search_path=''
as $function$
declare v_member uuid;
begin
  if new.race_lifecycle_status='completed' and old.race_lifecycle_status is distinct from new.race_lifecycle_status
     and exists(select 1 from public.caleris_race_results rr where rr.round_id=new.id and rr.published_at is not null) then
    for v_member in select distinct e.member_id from public.caleris_race_result_entries e where e.round_id=new.id and e.member_id is not null loop
      perform private.caleris_refresh_driver_rating(v_member);
    end loop;
  end if;
  return new;
end;
$function$;
revoke all on function private.caleris_refresh_driver_ratings_after_round_completed() from public,anon,authenticated;
drop trigger if exists caleris_refresh_driver_ratings_after_round_completed on public.license_rounds;
create trigger caleris_refresh_driver_ratings_after_round_completed
after update of race_lifecycle_status on public.license_rounds
for each row execute function private.caleris_refresh_driver_ratings_after_round_completed();

create or replace function private.caleris_refresh_driver_rating_for_entry()
returns trigger language plpgsql security definer set search_path=''
as $function$
declare v_member uuid; v_round uuid; v_old_member uuid; v_old_round uuid;
begin
  if tg_op<>'INSERT' then v_old_member:=old.member_id; v_old_round:=old.round_id; end if;
  if tg_op<>'DELETE' then v_member:=new.member_id; v_round:=new.round_id; else v_member:=old.member_id; v_round:=old.round_id; end if;
  if v_member is not null and exists(
    select 1 from public.caleris_race_results rr join public.license_rounds r on r.id=rr.round_id
    where rr.round_id=v_round and rr.published_at is not null and r.race_lifecycle_status='completed'
  ) then perform private.caleris_refresh_driver_rating(v_member); end if;
  if v_old_member is not null and (v_old_member is distinct from v_member or v_old_round is distinct from v_round)
     and exists(select 1 from public.caleris_race_results rr join public.license_rounds r on r.id=rr.round_id
       where rr.round_id=v_old_round and rr.published_at is not null and r.race_lifecycle_status='completed') then
    perform private.caleris_refresh_driver_rating(v_old_member);
  end if;
  if tg_op='DELETE' then return old; else return new; end if;
end;
$function$;
revoke all on function private.caleris_refresh_driver_rating_for_entry() from public,anon,authenticated;
drop trigger if exists caleris_refresh_driver_rating_after_entry_change on public.caleris_race_result_entries;
create trigger caleris_refresh_driver_rating_after_entry_change
after insert or update or delete on public.caleris_race_result_entries
for each row execute function private.caleris_refresh_driver_rating_for_entry();

commit;