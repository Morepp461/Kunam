begin;
create or replace function private.ai_upgrade_development_reset_bonus(
 p_entity_kind text,p_entity_id uuid,p_attribute_key text,p_actor_id uuid,p_run_id uuid
) returns jsonb
language plpgsql security definer set search_path='' as $function$
declare
 v_member_id uuid;v_team_id uuid;v_asset_type text;v_old numeric(5,2);v_new numeric(5,2);
 v_delta numeric(5,2);v_cost numeric(20,2);v_discount numeric:=0;v_team_division text;
 v_bonus public.caleris_development_reset_bonus_accounts%rowtype;
 v_history_id uuid;v_idempotency text;
begin
 if p_actor_id is null or not exists(select 1 from public.site_admins a where a.user_id=p_actor_id) then
  raise exception 'Admin authorization required for AI reset bonus upgrade.';
 end if;
 if p_entity_kind='driver' then
  select m.id,m.team_id into v_member_id,v_team_id
  from public.caleris_ai_drivers ai join public.members m on m.id=ai.member_id and m.role='Driver'
  where ai.member_id=p_entity_id for update of m;
  if not found then raise exception 'AI Driver entity not found.'; end if;
  select current_value into v_old from public.caleris_driver_development_attributes
   where member_id=v_member_id and attribute_key=p_attribute_key for update;
  v_asset_type:='DDP';
  if v_team_id is not null then
   v_discount:=coalesce((private.team_hq_effects_for_team(v_team_id)->>'driver_development_efficiency_bonus_percent')::numeric,0);
  end if;
 elsif p_entity_kind='team' then
  select team_id into v_team_id from public.caleris_ai_teams
   where team_id=p_entity_id and population_state='active' for update;
  if not found then raise exception 'Active AI Team entity not found.'; end if;
  select lower(regexp_replace(coalesce(t.division_key,''),'[^a-z]','','g')) into v_team_division from public.teams t where t.id=v_team_id;
  if v_team_division is null or btrim(v_team_division)='' then raise exception 'AI Team must belong to a division before Development upgrade.'; end if;
  select current_value into v_old from public.caleris_team_development_parts
   where team_id=v_team_id and part_key=p_attribute_key for update;
  v_asset_type:='TDP';
  v_discount:=coalesce((private.team_hq_effects_for_team(v_team_id)->>'research_efficiency_bonus_percent')::numeric,0);
 else raise exception 'AI entity kind is invalid.'; end if;
 if v_old is null or v_old<50 or v_old>=100 then raise exception 'AI development attribute is not eligible for instant upgrade.'; end if;
 v_new:=least(100,v_old+1);
 v_delta:=v_new-v_old;
 v_cost:=greatest(0.01,round(v_delta*(1-least(50,greatest(0,v_discount))/100),2));
 if v_asset_type='DDP' then
  select * into v_bonus from public.caleris_development_reset_bonus_accounts where asset_type='DDP' and member_id=v_member_id for update;
 else
  select * into v_bonus from public.caleris_development_reset_bonus_accounts where asset_type='TDP' and team_id=v_team_id for update;
 end if;
 if v_bonus.id is null or v_bonus.balance<v_cost then raise exception 'AI Global Reset bonus balance is insufficient.'; end if;
 v_idempotency:='ai-reset-bonus-upgrade:'||p_run_id::text||':'||p_entity_kind||':'||p_entity_id::text||':'||p_attribute_key;
 if exists(select 1 from public.caleris_development_reset_bonus_ledger where idempotency_key=v_idempotency) then
  return jsonb_build_object('status','duplicate','attribute_key',p_attribute_key);
 end if;
 update public.caleris_development_reset_bonus_accounts set balance=balance-v_cost,updated_at=now() where id=v_bonus.id;
 insert into public.caleris_development_reset_bonus_ledger(account_id,delta,source_type,source_id,idempotency_key,description,created_by,metadata)
 values(v_bonus.id,-v_cost,'attribute_upgrade',p_run_id,v_idempotency,
  'AI '||initcap(p_entity_kind)||' Global Reset instant upgrade: '||p_attribute_key,p_actor_id,
  jsonb_build_object('entity_kind',p_entity_kind,'entity_id',p_entity_id,'attribute_key',p_attribute_key,'previous_value',v_old,'new_value',v_new,'point_cost',v_cost,'payment_method','reset_bonus','instant',true));
 if p_entity_kind='driver' then
  update public.caleris_driver_development_attributes set current_value=v_new,updated_at=now(),updated_by=p_actor_id
   where member_id=v_member_id and attribute_key=p_attribute_key;
  insert into public.caleris_driver_development_history(member_id,attribute_key,previous_value,new_value,ddp_spent,created_by,cash_eur_spent,payment_method)
   values(v_member_id,p_attribute_key,v_old,v_new,v_cost,p_actor_id,0,'reset_bonus') returning id into v_history_id;
 else
  update public.caleris_team_development_parts set current_value=v_new,updated_at=now(),updated_by=p_actor_id
   where team_id=v_team_id and part_key=p_attribute_key;
  insert into public.caleris_team_development_part_history(team_id,part_key,previous_value,new_value,tdp_spent,created_by,cash_eur_spent,payment_method)
   values(v_team_id,p_attribute_key,v_old,v_new,v_cost,p_actor_id,0,'reset_bonus') returning id into v_history_id;
 end if;
 return jsonb_build_object('status','completed','entity_kind',p_entity_kind,'entity_id',p_entity_id,
  'attribute_key',p_attribute_key,'previous_value',v_old,'new_value',v_new,'point_cost',v_cost,
  'history_id',v_history_id,'remaining_reset_bonus',v_bonus.balance-v_cost,'instant',true);
end;
$function$;
revoke all on function private.ai_upgrade_development_reset_bonus(text,uuid,text,uuid,uuid) from public,anon,authenticated;
grant execute on function private.ai_upgrade_development_reset_bonus(text,uuid,text,uuid,uuid) to service_role;
commit;
