begin;

-- Match the canonical Admin sponsor-budget invariant: budget must cover all existing
-- unpaid schedule/bonus commitments plus the full proposed AI contract commitment.
do $migration$
declare
  v_definition text;
  v_declaration_old text := $old$
  v_duration integer;
  v_bonus numeric;
  v_tier text;
$old$;
  v_declaration_new text := $new$
  v_duration integer;
  v_bonus numeric;
  v_reserved numeric:=0;
  v_required numeric:=0;
  v_tier text;
$new$;
  v_guard_old text := $old$
  if v_sponsor.available_budget is null or v_sponsor.available_budget<v_revision.amount then
    return jsonb_build_object('status','skipped','reason','sponsor_budget_insufficient');
  end if;
$old$;
  v_guard_new text := $new$
  v_duration:=greatest(1,least(5,coalesce(
    nullif(v_revision.terms->>'duration_seasons','')::integer,
    v_sponsor.default_duration_seasons,1
  )));
  v_bonus:=round(
    v_revision.amount*coalesce((
      select (config_value->>'value')::numeric
      from public.caleris_brand_ecosystem_config
      where config_key='bonus_pool_percent'
    ),50)/100,2
  );
  select
    coalesce((
      select sum(ps.amount)
      from public.caleris_sponsorship_payment_schedule ps
      join public.caleris_sponsorship_contracts c on c.id=ps.contract_id
      where c.sponsor_id=v_sponsor.id and c.status='active' and ps.status='scheduled'
    ),0)
    + coalesce((
      select sum(bp.pool_total-bp.pool_paid)
      from public.caleris_sponsorship_season_bonus_pools bp
      join public.caleris_sponsorship_contracts c on c.id=bp.contract_id
      where c.sponsor_id=v_sponsor.id and c.status='active'
    ),0)
  into v_reserved;
  v_required:=(v_revision.amount+v_bonus)*v_duration;
  if v_sponsor.available_budget is null or v_sponsor.available_budget<v_reserved+v_required then
    return jsonb_build_object('status','skipped','reason','sponsor_budget_insufficient',
      'required_budget',v_reserved+v_required);
  end if;
$new$;
  v_duration_old text := $old$
  v_duration:=greatest(1,least(5,coalesce(
    nullif(v_revision.terms->>'duration_seasons','')::integer,
    v_sponsor.default_duration_seasons,1
  )));
  v_bonus:=round(
    v_revision.amount*coalesce((
      select (config_value->>'value')::numeric
      from public.caleris_brand_ecosystem_config
      where config_key='bonus_pool_percent'
    ),50)/100,2
  );
$old$;
begin
  select pg_get_functiondef(
    'private.ai_execute_team_commercial_activity(uuid,uuid,bigint,numeric)'::regprocedure
  ) into v_definition;

  if position('v_reserved numeric:=0;' in v_definition)>0 then
    return;
  end if;
  if position(v_declaration_old in v_definition)=0
     or position(v_guard_old in v_definition)=0
     or position(v_duration_old in v_definition)=0 then
    raise exception 'Stage 6 Batch 2 full commitment budget insertion points not found.';
  end if;

  v_definition:=replace(v_definition,v_declaration_old,v_declaration_new);
  v_definition:=replace(v_definition,v_duration_old,'');
  v_definition:=replace(v_definition,v_guard_old,v_guard_new);

  if position('v_reserved numeric:=0;' in v_definition)=0
     or position('v_required:=(v_revision.amount+v_bonus)*v_duration;' in v_definition)=0
     or position('v_sponsor.available_budget<v_reserved+v_required' in v_definition)=0
     or position('v_duration:=greatest(1,least(5,coalesce(' in v_definition)=0 then
    raise exception 'Stage 6 Batch 2 full commitment budget verification failed.';
  end if;

  execute v_definition;
end;
$migration$;

comment on function private.ai_execute_team_commercial_activity(uuid,uuid,bigint,numeric) is
'Stage 6 Batch 2 AI Team sponsorship decisions. Rejects are recorded without configured budget; acceptance requires the canonical sponsor budget to cover all existing unpaid commitments plus the full proposed contract and bonus pools.';

commit;
