-- Complete Temporary Continuity Assignment when its contract expires or a Human Team recruits a replacement Driver.
CREATE OR REPLACE FUNCTION private.caleris_ai_bench_continuity_drivers()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
declare
 v_human_count integer;
 v_ai_count integer;
 v_excess integer;
 v_assignment public.caleris_ai_driver_continuity_assignments%rowtype;
begin
 -- AI Driver contract expiry releases the temporary roster slot and returns the Driver to the shared Free Agent pool.
 if exists(select 1 from public.caleris_ai_drivers ai where ai.member_id=new.member_id) then
  if new.status='ended' then
   for v_assignment in
    select * from public.caleris_ai_driver_continuity_assignments
    where economy_contract_id=new.id and status='active'
    for update
   loop
    update public.caleris_ai_driver_continuity_assignments
    set status='completed',completed_at=now(),completion_reason='ai_driver_contract_expired'
    where id=v_assignment.id and status='active';
    update public.members set team_id=null
    where id=v_assignment.driver_member_id and team_id=v_assignment.receiving_team_id;
    update public.license_season_members set is_hiatus=true
    where season_id=v_assignment.season_id and member_id=v_assignment.driver_member_id;
    if v_assignment.legacy_contract_id is not null then
     update public.contracts set status='ended'
     where id=v_assignment.legacy_contract_id and status='active';
    end if;
   end loop;
  end if;
  return new;
 end if;

 if new.status<>'active' then return new; end if;

 select count(*) into v_human_count
 from public.economy_driver_contracts c
 join public.members m on m.id=c.member_id
 where c.season_id=new.season_id and c.team_id=new.team_id and c.status='active'
  and m.role='Driver'
  and not exists(select 1 from public.caleris_ai_drivers ai where ai.member_id=m.id);

 select count(*) into v_ai_count
 from public.caleris_ai_driver_continuity_assignments a
 where a.season_id=new.season_id and a.receiving_team_id=new.team_id and a.status='active';

 v_excess:=greatest(v_human_count+v_ai_count-2,0);
 while v_excess>0 loop
  select * into v_assignment
  from public.caleris_ai_driver_continuity_assignments
  where season_id=new.season_id and receiving_team_id=new.team_id and status='active'
  order by created_at,id
  limit 1
  for update;
  exit when v_assignment.id is null;

  update public.caleris_ai_driver_continuity_assignments
  set status='completed',completed_at=now(),completion_reason='human_driver_recruited'
  where id=v_assignment.id and status='active';

  update public.members set team_id=null
  where id=v_assignment.driver_member_id and team_id=v_assignment.receiving_team_id;

  update public.license_season_members set is_hiatus=true
  where season_id=v_assignment.season_id and member_id=v_assignment.driver_member_id;

  if v_assignment.legacy_contract_id is not null then
   update public.contracts set status='ended'
   where id=v_assignment.legacy_contract_id and status='active';
  end if;

  update public.economy_driver_contracts set status='ended',updated_at=now()
  where id=v_assignment.economy_contract_id and status='active';

  v_excess:=v_excess-1;
  v_assignment:=null;
 end loop;
 return new;
end;
$function$;
