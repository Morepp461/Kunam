-- Preserve Human durations exactly; only AI entities receive the 1.10x rounded-minute multiplier.
create or replace function private.caleris_ai_adjust_duration_seconds(
 p_entity_kind text,p_entity_id uuid,p_human_duration_seconds numeric
) returns integer
language plpgsql stable security definer set search_path=''
as $function$
declare v_multiplier numeric;
begin
 if p_human_duration_seconds is null or p_human_duration_seconds<=0 then
  raise exception 'Durasi dasar AI tidak valid.';
 end if;
 v_multiplier:=private.caleris_ai_duration_multiplier(p_entity_kind,p_entity_id);
 if v_multiplier=1 then return p_human_duration_seconds::integer; end if;
 return (ceil((p_human_duration_seconds*v_multiplier)/60.0)*60)::integer;
end;
$function$;
revoke all on function private.caleris_ai_adjust_duration_seconds(text,uuid,numeric) from public,anon,authenticated;
grant execute on function private.caleris_ai_adjust_duration_seconds(text,uuid,numeric) to service_role;
