-- Preserve every previously active division in the next draft season before evaluating D3-D5 activation.
create or replace function private.caleris_prepare_next_division(p_next_season_id uuid)
returns jsonb language plpgsql security definer set search_path to ''
as $$
declare
 v_next public.license_seasons%rowtype; v_prior public.license_seasons%rowtype; v_division record;
 v_tier integer; v_key text; v_name text; v_ids uuid[]; v_reserves integer; v_humans integer; v_ais integer; v_active integer;
 v_run public.caleris_division_activation_runs%rowtype; v_transition public.caleris_division_transition_runs%rowtype;
begin
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('division-activation:'||p_next_season_id::text,0));
 select * into v_next from public.license_seasons where id=p_next_season_id for update;
 if not found or v_next.status<>'draft' then return jsonb_build_object('status','skipped','reason','next_season_not_draft'); end if;
 select * into v_prior from public.license_seasons s where s.status='completed' and s.ends_on<v_next.starts_on
  and exists(select 1 from public.license_season_divisions d where d.season_id=s.id)
  and not exists(select 1 from public.license_season_divisions d where d.season_id=s.id and d.status<>'completed')
  order by s.ends_on desc,s.created_at desc limit 1;
 if not found then return jsonb_build_object('status','skipped','reason','no_completed_prior_season'); end if;
 select * into v_transition from public.caleris_division_transition_runs where season_id=v_prior.id;
 if found and v_transition.status<>'completed' then
  return jsonb_build_object('status','needs_admin','reason','prior_division_transition_not_completed');
 end if;
 insert into public.license_season_divisions(season_id,division_key,division_name,status)
 select p_next_season_id,d.division_key,d.division_name,'draft'
 from public.license_season_divisions d
 where d.season_id=v_prior.id and d.status='completed'
 on conflict(season_id,division_key) do nothing;
 select max(c.tier) into v_tier from public.license_season_divisions d
  join public.caleris_division_tier_catalog c on c.division_key=d.division_key and c.is_enabled where d.season_id=v_prior.id;
 if v_tier is null or v_tier>=5 then return jsonb_build_object('status','skipped','reason','division_limit_reached'); end if;
 for v_division in select d.division_key,c.tier from public.license_season_divisions d
  join public.caleris_division_tier_catalog c on c.division_key=d.division_key and c.is_enabled
  where d.season_id=v_prior.id order by c.tier loop
  select count(*) into v_active from public.teams t where lower(t.division_key)=lower(v_division.division_key) and private.caleris_is_active_division_team(t.id);
  select count(*) into v_ais from public.teams t join public.caleris_ai_teams ai on ai.team_id=t.id and ai.population_state='active'
   where lower(t.division_key)=lower(v_division.division_key);
  select count(*) into v_humans from public.teams t where lower(t.division_key)=lower(v_division.division_key) and private.caleris_is_valid_human_team(t.id);
  if v_active<>12 or v_ais<>0 or v_humans<>12 then
   return jsonb_build_object('status','skipped','reason','active_divisions_not_fully_human','division_key',v_division.division_key);
  end if;
 end loop;
 select division_key,division_name into v_key,v_name from public.caleris_division_tier_catalog where tier=v_tier+1 and is_enabled;
 if v_key is null then return jsonb_build_object('status','skipped','reason','next_tier_not_configured'); end if;
 insert into public.caleris_division_activation_runs(season_id,division_key,status) values(p_next_season_id,v_key,'processing')
  on conflict(season_id,division_key) do nothing;
 select * into v_run from public.caleris_division_activation_runs where season_id=p_next_season_id and division_key=v_key for update;
 if v_run.status='completed' then return coalesce(v_run.result,jsonb_build_object('status','completed','idempotent',true)); end if;
 select count(*) into v_reserves from public.caleris_ai_teams where population_state='reserve';
 if v_reserves<12 then
  update public.caleris_division_activation_runs set status='needs_admin',error_message='Fewer than 12 reserve AI Teams are available.',updated_at=now() where id=v_run.id;
  perform private.caleris_notify_division_admins('division-activation:'||p_next_season_id||':'||v_key||':reserve-shortage',
   'New division activation blocked','The next division '||v_name||' needs 12 reserve AI Teams; only '||v_reserves||' are available. No partial division was activated.',
   jsonb_build_object('season_id',p_next_season_id,'division_key',v_key,'reserve_available',v_reserves,'reserve_required',12));
  return jsonb_build_object('status','needs_admin','reason','reserve_ai_pool_insufficient');
 end if;
 select array_agg(team_id order by created_at,ai_code) into v_ids from
  (select team_id,created_at,ai_code from public.caleris_ai_teams where population_state='reserve' order by created_at,ai_code limit 12) q;
 if coalesce(cardinality(v_ids),0)<>12 then
  update public.caleris_division_activation_runs set status='needs_admin',error_message='Reserve selection did not return 12 records.',updated_at=now() where id=v_run.id;
  perform private.caleris_notify_division_admins('division-activation:'||p_next_season_id||':'||v_key||':integrity',
   'New division activation needs Admin recovery','Reserve selection failed integrity validation. No division was activated.',
   jsonb_build_object('season_id',p_next_season_id,'division_key',v_key));
  return jsonb_build_object('status','needs_admin','reason','reserve_selection_integrity_failure');
 end if;
 insert into public.license_season_divisions(season_id,division_key,division_name,status)
  values(p_next_season_id,v_key,v_name,'draft') on conflict(season_id,division_key) do nothing;
 update public.caleris_ai_teams set population_state='active',bankrupt_at=null,bankrupt_reason=null,last_activity_at=now(),updated_at=now()
  where team_id=any(v_ids) and population_state='reserve';
 if (select count(*) from public.caleris_ai_teams where team_id=any(v_ids) and population_state='active')<>12 then
  raise exception 'Reserve AI Team activation did not update exactly 12 entities.';
 end if;
 update public.teams set division_key=v_key where id=any(v_ids);
 update public.caleris_division_activation_runs set status='completed',
  result=jsonb_build_object('status','completed','division_key',v_key,'division_name',v_name,'activated_ai_teams',12,'driver_capacity',24),
  error_message=null,updated_at=now() where id=v_run.id;
 return jsonb_build_object('status','completed','division_key',v_key,'division_name',v_name,'activated_ai_teams',12,'driver_capacity',24);
end;
$$;
