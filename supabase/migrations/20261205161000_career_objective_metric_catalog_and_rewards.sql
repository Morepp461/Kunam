-- CALERIS Career Objectives: source-backed catalog, fail-closed target configuration, and one-time rewards.
begin;

alter table public.caleris_xp_ledger drop constraint if exists caleris_xp_ledger_source_type_check;
alter table public.caleris_xp_ledger add constraint caleris_xp_ledger_source_type_check
  check (source_type = any(array[
    'race_result','race_result_correction','checkin','quest','milestone',
    'shop_purchase','admin_adjustment','achievement','career_objective'
  ]::text[]));

insert into public.caleris_career_objective_catalog(
  objective_code,eligible_role,category,difficulty,title,description,source_metric,target_definition,reward_definition,is_active
)
select
  v.objective_code,v.eligible_role,v.category,v.difficulty,v.title,v.description,v.source_metric,
  jsonb_build_object(
    'metric_key',v.source_metric,
    'configuration_status','awaiting_target_formula',
    'deadline_strategy',case when v.difficulty='hard' then 'season_end' else 'race_rounds' end,
    'deadline_rounds',case when v.difficulty='easy' then 3 when v.difficulty='normal' then 6 else null end,
    'milestone_count',3,
    'source_version','career-metric-v1'
  ),
  jsonb_build_object(
    'xp',case v.difficulty when 'easy' then 5 when 'normal' then 10 else 15 end,
    'balance_eur',case v.difficulty when 'easy' then 100000 when 'normal' then 200000 else 400000 end,
    'currency','EUR',
    'claim_mode','one_time_after_verified_completion'
  ),
  true
from (values
 ('driver_race_performance_easy','Driver','Race Performance','easy','Race Performance · Easy','Tingkatkan performa balap berdasarkan rata-rata poin resmi.','driver_race_performance'),
 ('driver_race_performance_normal','Driver','Race Performance','normal','Race Performance · Normal','Tingkatkan performa balap berdasarkan rata-rata poin resmi.','driver_race_performance'),
 ('driver_race_performance_hard','Driver','Race Performance','hard','Race Performance · Hard','Tingkatkan performa balap berdasarkan rata-rata poin resmi.','driver_race_performance'),
 ('driver_championship_easy','Driver','Championship','easy','Championship · Easy','Tingkatkan posisi pada klasemen resmi divisi.','driver_championship'),
 ('driver_championship_normal','Driver','Championship','normal','Championship · Normal','Tingkatkan posisi pada klasemen resmi divisi.','driver_championship'),
 ('driver_championship_hard','Driver','Championship','hard','Championship · Hard','Tingkatkan posisi pada klasemen resmi divisi.','driver_championship'),
 ('driver_consistency_easy','Driver','Consistency','easy','Consistency · Easy','Tingkatkan tingkat penyelesaian balapan resmi.','driver_consistency'),
 ('driver_consistency_normal','Driver','Consistency','normal','Consistency · Normal','Tingkatkan tingkat penyelesaian balapan resmi.','driver_consistency'),
 ('driver_consistency_hard','Driver','Consistency','hard','Consistency · Hard','Tingkatkan tingkat penyelesaian balapan resmi.','driver_consistency'),
 ('driver_development_easy','Driver','Driver Development','easy','Driver Development · Easy','Kembangkan atribut melalui aktivitas pengembangan resmi.','driver_development'),
 ('driver_development_normal','Driver','Driver Development','normal','Driver Development · Normal','Kembangkan atribut melalui aktivitas pengembangan resmi.','driver_development'),
 ('driver_development_hard','Driver','Driver Development','hard','Driver Development · Hard','Kembangkan atribut melalui aktivitas pengembangan resmi.','driver_development'),
 ('driver_career_progression_easy','Driver','Career Progression','easy','Career Progression · Easy','Naikkan tier lisensi melalui progresi resmi.','driver_career_progression'),
 ('driver_career_progression_normal','Driver','Career Progression','normal','Career Progression · Normal','Naikkan tier lisensi melalui progresi resmi.','driver_career_progression'),
 ('driver_career_progression_hard','Driver','Career Progression','hard','Career Progression · Hard','Naikkan tier lisensi melalui progresi resmi.','driver_career_progression'),
 ('driver_team_contribution_easy','Driver','Team Contribution','easy','Team Contribution · Easy','Tingkatkan kontribusi poin terhadap tim berdasarkan snapshot resmi.','driver_team_contribution'),
 ('driver_team_contribution_normal','Driver','Team Contribution','normal','Team Contribution · Normal','Tingkatkan kontribusi poin terhadap tim berdasarkan snapshot resmi.','driver_team_contribution'),
 ('driver_team_contribution_hard','Driver','Team Contribution','hard','Team Contribution · Hard','Tingkatkan kontribusi poin terhadap tim berdasarkan snapshot resmi.','driver_team_contribution'),
 ('owner_team_performance_easy','Team Owner','Team Performance','easy','Team Performance · Easy','Tingkatkan rata-rata poin tim dari hasil resmi.','team_performance'),
 ('owner_team_performance_normal','Team Owner','Team Performance','normal','Team Performance · Normal','Tingkatkan rata-rata poin tim dari hasil resmi.','team_performance'),
 ('owner_team_performance_hard','Team Owner','Team Performance','hard','Team Performance · Hard','Tingkatkan rata-rata poin tim dari hasil resmi.','team_performance'),
 ('owner_championship_easy','Team Owner','Championship','easy','Championship · Easy','Tingkatkan posisi tim pada klasemen resmi divisi.','team_championship'),
 ('owner_championship_normal','Team Owner','Championship','normal','Championship · Normal','Tingkatkan posisi tim pada klasemen resmi divisi.','team_championship'),
 ('owner_championship_hard','Team Owner','Championship','hard','Championship · Hard','Tingkatkan posisi tim pada klasemen resmi divisi.','team_championship'),
 ('owner_recruitment_easy','Team Owner','Recruitment','easy','Recruitment · Easy','Kembangkan roster Driver melalui Contract Engine resmi.','team_recruitment'),
 ('owner_recruitment_normal','Team Owner','Recruitment','normal','Recruitment · Normal','Kembangkan roster Driver melalui Contract Engine resmi.','team_recruitment'),
 ('owner_recruitment_hard','Team Owner','Recruitment','hard','Recruitment · Hard','Kembangkan roster Driver melalui Contract Engine resmi.','team_recruitment'),
 ('owner_financial_management_easy','Team Owner','Financial Management','easy','Financial Management · Easy','Kelola arus kas berdasarkan ledger wallet tim.','team_financial_management'),
 ('owner_financial_management_normal','Team Owner','Financial Management','normal','Financial Management · Normal','Kelola arus kas berdasarkan ledger wallet tim.','team_financial_management'),
 ('owner_financial_management_hard','Team Owner','Financial Management','hard','Financial Management · Hard','Kelola arus kas berdasarkan ledger wallet tim.','team_financial_management'),
 ('owner_sponsorship_easy','Team Owner','Sponsorship','easy','Sponsorship · Easy','Tingkatkan kontrak sponsorship aktif tim.','team_sponsorship'),
 ('owner_sponsorship_normal','Team Owner','Sponsorship','normal','Sponsorship · Normal','Tingkatkan kontrak sponsorship aktif tim.','team_sponsorship'),
 ('owner_sponsorship_hard','Team Owner','Sponsorship','hard','Sponsorship · Hard','Tingkatkan kontrak sponsorship aktif tim.','team_sponsorship'),
 ('owner_infrastructure_easy','Team Owner','Infrastructure','easy','Infrastructure · Easy','Tingkatkan level fasilitas HQ yang aktif.','team_infrastructure'),
 ('owner_infrastructure_normal','Team Owner','Infrastructure','normal','Infrastructure · Normal','Tingkatkan level fasilitas HQ yang aktif.','team_infrastructure'),
 ('owner_infrastructure_hard','Team Owner','Infrastructure','hard','Infrastructure · Hard','Tingkatkan level fasilitas HQ yang aktif.','team_infrastructure')
) as v(objective_code,eligible_role,category,difficulty,title,description,source_metric)
on conflict(objective_code) do update
set eligible_role=excluded.eligible_role,category=excluded.category,difficulty=excluded.difficulty,
    title=excluded.title,description=excluded.description,source_metric=excluded.source_metric,
    target_definition=excluded.target_definition,reward_definition=excluded.reward_definition,
    is_active=true;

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
  v_result jsonb;
begin
  if v_user is null then raise exception 'Authentication required.'; end if;
  select m.* into v_member from public.profiles p
  join public.members m on m.id=p.member_id where p.user_id=v_user;
  if not found or v_member.role not in ('Driver','Owner') then
    raise exception 'Only Driver and Team Owner can list Career Objectives.';
  end if;
  if v_member.role='Owner' then
    select t.team_id into v_team_id from public.caleris_team_owner_tenures t
    where t.owner_member_id=v_member.id and t.ended_at is null
    order by t.started_at desc limit 1;
  else
    v_team_id:=v_member.team_id;
  end if;
  select s.id into v_season_id from public.license_seasons s
  where s.status='active' order by s.starts_on desc limit 1;

  select coalesce(jsonb_agg(
    to_jsonb(c)||jsonb_build_object(
      'metric_source_available',coalesce((metric.snapshot->>'available')::boolean,false),
      'available',false,
      'unavailable_reason',case
        when c.target_definition->>'configuration_status' is distinct from 'ready' then 'target_strategy_pending'
        when not coalesce((metric.snapshot->>'available')::boolean,false) then metric.snapshot->>'reason'
        else 'target_strategy_not_implemented'
      end,
      'deadline_label',case
        when c.difficulty='easy' then '3 race rounds'
        when c.difficulty='normal' then '6 race rounds'
        else 'End of active season'
      end
    ) order by c.category,case c.difficulty when 'easy' then 1 when 'normal' then 2 else 3 end
  ),'[]'::jsonb)
  into v_result
  from public.caleris_career_objective_catalog c
  cross join lateral (
    select private.caleris_read_career_metric(
      v_member.id,v_team_id,c.source_metric,v_season_id,now()
    ) as snapshot
  ) metric
  where c.is_active
    and c.eligible_role=case when v_member.role='Owner' then 'Team Owner' else 'Driver' end;
  return v_result;
end;
$function$;

revoke all on function public.caleris_list_career_objective_catalog() from public,anon;
grant execute on function public.caleris_list_career_objective_catalog() to authenticated;

create or replace function public.caleris_select_career_objective(p_catalog_id uuid,p_deadline timestamptz)
returns uuid
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_user uuid:=(select auth.uid());
  v_member public.members%rowtype;
  v_catalog public.caleris_career_objective_catalog%rowtype;
  v_active_count integer;
begin
  if v_user is null then raise exception 'Authentication required.'; end if;
  select m.* into v_member from public.profiles p
  join public.members m on m.id=p.member_id where p.user_id=v_user;
  if not found or v_member.role not in ('Driver','Owner') then
    raise exception 'Only Driver and Team Owner can select Career Objectives.';
  end if;
  select c.* into v_catalog from public.caleris_career_objective_catalog c
  where c.id=p_catalog_id and c.is_active;
  if not found then raise exception 'Career Objective catalog entry is unavailable.'; end if;
  if v_catalog.eligible_role<>(case when v_member.role='Owner' then 'Team Owner' else 'Driver' end) then
    raise exception 'Career Objective is not available for this role.';
  end if;
  if v_catalog.target_definition->>'configuration_status' is distinct from 'ready' then
    raise exception 'Career Objective target strategy has not been approved and configured. This objective remains unavailable.';
  end if;
  if v_catalog.target_definition->>'target_strategy' is null then
    raise exception 'Career Objective target strategy is not implemented.';
  end if;
  select count(*)::integer into v_active_count from public.caleris_career_objectives o
  where o.owner_member_id=v_member.id and o.status='active';
  if v_active_count>=3 then raise exception 'Maximum three active Career Objectives allowed.'; end if;
  raise exception 'Career Objective target resolver is not enabled for this catalog version.';
end;
$function$;

revoke all on function public.caleris_select_career_objective(uuid,timestamptz) from public,anon;
grant execute on function public.caleris_select_career_objective(uuid,timestamptz) to authenticated;

create or replace function public.caleris_refresh_career_objectives()
returns jsonb
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_user uuid:=(select auth.uid());
  v_member_id uuid;
  v_objective public.caleris_career_objectives%rowtype;
  v_catalog public.caleris_career_objective_catalog%rowtype;
  v_team_id uuid;
  v_metric jsonb;
  v_snapshot jsonb;
  v_evaluated integer:=0;
  v_updated integer:=0;
begin
  if v_user is null then raise exception 'Authentication required.'; end if;
  select m.id,m.team_id into v_member_id,v_team_id
  from public.profiles p join public.members m on m.id=p.member_id
  where p.user_id=v_user;
  if v_member_id is null then raise exception 'Member profile not found.'; end if;

  for v_objective in
    select o.* from public.caleris_career_objectives o
    where o.owner_member_id=v_member_id and o.status='active'
    order by o.selected_at,o.id for update
  loop
    v_evaluated:=v_evaluated+1;
    select c.* into v_catalog from public.caleris_career_objective_catalog c
    where c.id=v_objective.catalog_id;
    v_metric:=private.caleris_read_career_metric(
      v_member_id,v_team_id,v_catalog.source_metric,v_objective.season_id,v_objective.selected_at
    );
    v_snapshot:=coalesce(v_objective.progress_snapshot,'{}'::jsonb)||jsonb_build_object(
      'metric_key',v_catalog.source_metric,
      'metric_source_available',coalesce((v_metric->>'available')::boolean,false),
      'metric_source_reason',v_metric->>'reason',
      'target_configuration_status',v_catalog.target_definition->>'configuration_status',
      'verified',false,
      'source_version','career-metric-v1'
    );

    if v_objective.deadline<now() then
      update public.caleris_career_objectives
      set status='expired',progress_snapshot=v_snapshot,updated_at=now()
      where id=v_objective.id;
      insert into public.caleris_career_management_audit(
        actor_user_id,actor_member_id,entity_type,entity_id,action,before_state,after_state
      ) values(
        v_user,v_member_id,'career_objective',v_objective.id,'objective_expired',
        to_jsonb(v_objective),jsonb_build_object('status','expired','progress_snapshot',v_snapshot)
      );
      v_updated:=v_updated+1;
    elsif v_objective.progress_snapshot is distinct from v_snapshot then
      update public.caleris_career_objectives
      set progress_snapshot=v_snapshot,updated_at=now()
      where id=v_objective.id;
      v_updated:=v_updated+1;
    end if;
  end loop;
  return jsonb_build_object('evaluated_count',v_evaluated,'updated_count',v_updated);
end;
$function$;

revoke all on function public.caleris_refresh_career_objectives() from public,anon;
grant execute on function public.caleris_refresh_career_objectives() to authenticated;

create or replace function public.caleris_claim_career_objective_reward(p_objective_id uuid)
returns jsonb
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_user uuid:=(select auth.uid());
  v_member public.members%rowtype;
  v_objective public.caleris_career_objectives%rowtype;
  v_catalog public.caleris_career_objective_catalog%rowtype;
  v_bank_id uuid;
  v_wallet_id uuid;
  v_wallet_kind text;
  v_xp integer;
  v_balance numeric;
  v_transaction jsonb;
  v_before jsonb;
begin
  if v_user is null then raise exception 'Authentication required.'; end if;
  select m.* into v_member from public.profiles p
  join public.members m on m.id=p.member_id where p.user_id=v_user;
  if not found or v_member.role not in ('Driver','Owner') then
    raise exception 'Only Driver and Team Owner can claim Career Objective rewards.';
  end if;
  select o.* into v_objective from public.caleris_career_objectives o
  where o.id=p_objective_id and o.owner_member_id=v_member.id for update;
  if not found then raise exception 'Career Objective not found.'; end if;
  if v_objective.eligible_role<>(case when v_member.role='Owner' then 'Team Owner' else 'Driver' end) then raise exception 'Career Objective role does not match this account.'; end if;
  if v_objective.status<>'completed' then raise exception 'Only verified completed objectives can be claimed.'; end if;
  if v_objective.reward_claimed_at is not null then raise exception 'Career Objective reward has already been claimed.'; end if;
  select c.* into v_catalog from public.caleris_career_objective_catalog c where c.id=v_objective.catalog_id;
  if not found then raise exception 'Career Objective reward configuration is missing.'; end if;

  v_xp:=coalesce((v_catalog.reward_definition->>'xp')::integer,0);
  v_balance:=coalesce((v_catalog.reward_definition->>'balance_eur')::numeric,0);
  if v_xp<=0 and v_balance<=0 then raise exception 'Career Objective reward configuration is invalid.'; end if;

  v_wallet_kind:=case when v_member.role='Owner' then 'team_owner' else 'driver' end;
  select w.id into v_wallet_id from public.economy_wallet_accounts w
  where w.account_kind=v_wallet_kind and w.member_id=v_member.id and w.is_active
  order by w.updated_at desc limit 1;
  if v_wallet_id is null then raise exception 'Reward wallet is unavailable.'; end if;

  if v_balance>0 then
    select w.id into v_bank_id from public.economy_wallet_accounts w
    where w.account_kind='vreeo_bank' and w.is_active
    order by w.updated_at desc limit 1;
    if v_bank_id is null then raise exception 'VreeoBank source wallet is unavailable.'; end if;
    v_transaction:=private.post_economy_transaction(
      v_bank_id,v_wallet_id,v_balance,'bank_reward',
      'Career Objective reward: '||v_catalog.title,
      'career-objective:'||p_objective_id::text||':balance',
      v_user,
      jsonb_build_object('source','career_objective','objective_id',p_objective_id,'member_id',v_member.id,'reward_eur',v_balance),
      null,false
    );
  end if;

  if v_xp>0 then
    perform public.caleris_award_configured_xp(
      v_member.id,'career_objective',p_objective_id::text,
      'Career Objective completed: '||v_catalog.title
    );
  end if;

  v_before:=to_jsonb(v_objective);
  update public.caleris_career_objectives
  set reward_claimed_at=now(),updated_at=now()
  where id=p_objective_id;
  insert into public.caleris_career_management_audit(
    actor_user_id,actor_member_id,entity_type,entity_id,action,before_state,after_state
  ) values(
    v_user,v_member.id,'career_objective',p_objective_id,'objective_reward_claimed',
    v_before,jsonb_build_object('reward_claimed_at',now(),'xp',v_xp,'balance_eur',v_balance,'transaction',v_transaction)
  );
  return jsonb_build_object('objective_id',p_objective_id,'xp',v_xp,'balance_eur',v_balance,'currency','EUR','transaction',v_transaction);
end;
$function$;

revoke all on function public.caleris_claim_career_objective_reward(uuid) from public,anon;
grant execute on function public.caleris_claim_career_objective_reward(uuid) to authenticated;

create or replace function public.caleris_award_configured_xp(p_member uuid,p_source text,p_id text,p_description text)
returns void
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_reward integer:=0;
  v_difficulty text;
  v_assignment_id uuid;
  v_inserted integer;
begin
  if p_member is null or nullif(btrim(p_id),'') is null then return; end if;

  if p_source='checkin' then
    begin v_assignment_id:=p_id::uuid; exception when others then return; end;
    if not exists(
      select 1 from public.caleris_member_race_checkins c
      where c.id=v_assignment_id and c.member_id=p_member
    ) then return; end if;
    v_reward:=10;
  elsif p_source='quest' then
    begin v_assignment_id:=p_id::uuid; exception when others then return; end;
    select q.difficulty into v_difficulty
    from public.caleris_quest_assignments a
    join public.caleris_quest_catalog q on q.id=a.quest_id
    where a.id=v_assignment_id
      and a.member_id=p_member
      and a.status='completed'
      and a.reward_status='paid'
      and a.paid_at is not null;
    if not found then return; end if;
    v_reward:=case lower(v_difficulty)
      when 'easy' then 5
      when 'normal' then 10
      when 'hard' then 15
      else 0
    end;
  elsif p_source='career_objective' then
    begin v_assignment_id:=p_id::uuid; exception when others then return; end;
    select coalesce((c.reward_definition->>'xp')::integer,0)
    into v_reward
    from public.caleris_career_objectives o
    join public.caleris_career_objective_catalog c on c.id=o.catalog_id
    where o.id=v_assignment_id and o.owner_member_id=p_member
      and o.status='completed' and o.reward_claimed_at is null;
    if not found then return; end if;
  else
    -- Race XP is reconciled from official results; Shop XP is deliberately zero.
    return;
  end if;

  if v_reward<=0 then return; end if;
  insert into public.caleris_xp_ledger(member_id,amount,source_type,source_id,description,metadata)
  values(
    p_member,v_reward,p_source,p_id,left(coalesce(p_description,''),240),
    jsonb_build_object('source_type',p_source,'source_id',p_id,'reward_xp',v_reward)
  )
  on conflict(member_id,source_type,source_id) do nothing;
  get diagnostics v_inserted=row_count;
  if v_inserted=1 then
    perform public.caleris_log_activity(
      p_member,null,'xp_earned','XP diperoleh',
      '+'||v_reward||' XP · '||left(coalesce(p_description,''),160),
      jsonb_build_object('amount',v_reward,'source_type',p_source,'source_id',p_id)
    );
  end if;
end;
$function$;

commit;
