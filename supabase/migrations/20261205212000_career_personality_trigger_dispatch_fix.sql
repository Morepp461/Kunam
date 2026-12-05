-- Safely dispatch multi-table source triggers without dereferencing fields from another table's NEW/OLD record.
begin;

create or replace function private.caleris_personality_refresh_member_trigger_v1()
returns trigger
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_member_id uuid;
  v_old_member_id uuid;
  v_is_relevant boolean:=true;
begin
  if tg_op<>'INSERT' then
    case tg_table_name
      when 'caleris_race_result_entries' then v_old_member_id:=old.member_id;
      when 'caleris_milestone_progress' then v_old_member_id:=old.member_id;
      when 'caleris_career_objectives' then v_old_member_id:=old.owner_member_id;
      when 'caleris_driver_move_negotiations' then v_old_member_id:=old.driver_member_id;
      when 'caleris_community_votes' then v_old_member_id:=old.voter_member_id;
      when 'caleris_fines' then v_old_member_id:=old.target_member_id;
    end case;
  end if;

  if tg_op<>'DELETE' then
    case tg_table_name
      when 'caleris_race_result_entries' then v_member_id:=new.member_id;
      when 'caleris_milestone_progress' then v_member_id:=new.member_id;
      when 'caleris_career_objectives' then v_member_id:=new.owner_member_id;
      when 'caleris_driver_move_negotiations' then v_member_id:=new.driver_member_id;
      when 'caleris_community_votes' then v_member_id:=new.voter_member_id;
      when 'caleris_fines' then v_member_id:=new.target_member_id;
    end case;
  end if;

  -- Each NEW record is accessed only inside its matching table branch.
  if tg_table_name='caleris_milestone_progress' then
    if tg_op<>'DELETE' and new.completed_at is null then
      v_is_relevant:=false;
    end if;
  elsif tg_table_name='caleris_career_objectives' then
    if tg_op<>'DELETE' and not (new.status='completed' and new.completed_at is not null) then
      v_is_relevant:=false;
    end if;
  elsif tg_table_name='caleris_driver_move_negotiations' then
    if tg_op<>'DELETE' and new.status not in ('executed','loan_returned') then
      v_is_relevant:=false;
    end if;
  elsif tg_table_name='caleris_race_result_entries' then
    if tg_op<>'DELETE' and not exists (
      select 1 from public.caleris_race_results r
      where r.round_id=new.round_id and r.published_at is not null
    ) then
      v_is_relevant:=false;
    end if;
  end if;

  if v_old_member_id is not null then
    perform private.caleris_refresh_driver_personality_v1(v_old_member_id,'source_correction_or_removal');
  end if;

  if v_is_relevant and v_member_id is not null
     and v_member_id is distinct from v_old_member_id then
    perform private.caleris_refresh_driver_personality_v1(v_member_id,'verified_source_update');
  elsif v_is_relevant and v_member_id is not null and tg_op='INSERT' then
    perform private.caleris_refresh_driver_personality_v1(v_member_id,'verified_source_update');
  end if;

  if tg_op='DELETE' then return old; else return new; end if;
end;
$function$;

revoke all on function private.caleris_personality_refresh_member_trigger_v1() from public,anon,authenticated;

commit;
