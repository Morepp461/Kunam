-- Sprint results are independent of Qualification. Only a Race result requires
-- a confirmed Qualification for the same season division and round.
create or replace function public.fia_confirm_race_result_draft(
 p_draft_id uuid,p_round_id uuid,p_draft_payload jsonb,p_entries jsonb,
 p_driver_of_day_member_id uuid,p_pole_time_ms integer,p_circuit_name text,p_circuit_country_code text
) returns jsonb language plpgsql security definer set search_path='' as $$
declare v_draft public.caleris_race_result_drafts%rowtype; v_round public.license_rounds%rowtype; v_season_id uuid; v_result jsonb;
begin
 if (select auth.uid()) is null or not public.is_caleris_fia_or_admin() then raise exception 'Hanya FIA atau Admin yang dapat mengonfirmasi hasil race.'; end if;
 if jsonb_typeof(p_draft_payload) is distinct from 'object' then raise exception 'Payload revisi hasil race tidak valid.'; end if;
 select * into v_draft from public.caleris_race_result_drafts where id=p_draft_id and round_id=p_round_id and status='draft' for update;
 if not found then raise exception 'Draft tidak ditemukan atau sudah dikonfirmasi.'; end if;
 select * into v_round from public.license_rounds where id=p_round_id for update;
 if not found then raise exception 'Round tidak ditemukan.'; end if;
 if v_round.session_type='race' then
   select season_id into v_season_id from public.license_season_divisions where id=v_round.season_division_id;
   if not exists(
     select 1 from public.caleris_race_input_sessions q
     where q.division_id=v_round.season_division_id and q.season_id=v_season_id
       and q.round_number=v_round.round_number and q.session_type='qualification' and q.status='confirmed'
   ) then raise exception 'Qualification wajib dikonfirmasi sebelum hasil Race.'; end if;
 end if;
 v_result:=public.fia_submit_race_classification_v2(
  p_round_id,p_entries,p_driver_of_day_member_id,p_pole_time_ms,p_circuit_name,p_circuit_country_code
 );
 update public.caleris_race_result_drafts set status='confirmed',draft_payload=p_draft_payload,
  reviewed_by=(select auth.uid()),updated_by=(select auth.uid()),confirmed_at=now(),updated_at=now()
 where id=p_draft_id;
 return coalesce(v_result,'{}'::jsonb)||jsonb_build_object('draft_id',p_draft_id,'draft_status','confirmed','reviewed_by',(select auth.uid()));
end; $$;
revoke all on function public.fia_confirm_race_result_draft(uuid,uuid,jsonb,jsonb,uuid,integer,text,text) from public,anon,service_role;
grant execute on function public.fia_confirm_race_result_draft(uuid,uuid,jsonb,jsonb,uuid,integer,text,text) to authenticated;
