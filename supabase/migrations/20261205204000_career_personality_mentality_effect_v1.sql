-- CALERIS Personality-to-Mentality event modifier v1.0.0.
-- Adjusts only future verified event deltas. Baseline, weights, recovery, and overall formula remain unchanged.
begin;

create or replace function private.caleris_driver_personality_mentality_modifier_v1(
  p_member_id uuid,
  p_category_key text
)
returns numeric
language plpgsql
stable
security definer
set search_path=''
as $function$
declare
  v_active_traits text[];
  v_traits jsonb;
  v_mapped_traits text[];
  v_average numeric;
begin
  select p.active_traits,p.traits
  into v_active_traits,v_traits
  from public.caleris_driver_personality_profiles p
  where p.member_id=p_member_id
    and p.evaluation_version='personality-v1.0.0';

  if not found or coalesce(cardinality(v_active_traits),0)<>5 or v_traits is null then
    return 0;
  end if;

  v_mapped_traits:=case p_category_key
    when 'confidence' then array['competitiveness']
    when 'motivation' then array['ambition','competitiveness']
    when 'pressure_management' then array['discipline']
    when 'morale' then array['teamwork','social_interaction']
    when 'focus' then array['discipline','professionalism']
    when 'frustration' then array['discipline','professionalism']
    when 'team_satisfaction' then array['leadership','teamwork','communication','social_interaction','professionalism']
    when 'career_satisfaction' then array['ambition','professionalism']
    else array[]::text[]
  end;

  select avg((v_traits->>t.trait_key)::numeric)
  into v_average
  from unnest(v_mapped_traits) as t(trait_key)
  where t.trait_key=any(v_active_traits)
    and v_traits ? t.trait_key;

  if v_average is null then return 0; end if;

  return greatest(-0.10::numeric,least(0.10::numeric,((v_average-50)/50)*0.10));
end;
$function$;

create or replace function private.caleris_apply_driver_mentality_signal(
  p_member_id uuid,
  p_source_type text,
  p_source_ref uuid,
  p_reason text,
  p_deltas jsonb,
  p_context jsonb default '{}'::jsonb
)
returns boolean
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_state public.caleris_driver_mentality_states%rowtype;
  v_old jsonb;
  v_new jsonb;
  v_key text;
  v_delta numeric;
  v_personality_modifier numeric:=0;
  v_personality_modifiers jsonb:='{}'::jsonb;
  v_audit_context jsonb:='{}'::jsonb;
  v_previous numeric;
  v_next numeric;
  v_old_overall numeric;
  v_new_overall numeric;
  v_version constant text:='mentality-event-context-v1';
begin
  if p_member_id is null or p_deltas is null or jsonb_typeof(p_deltas)<>'object' then return false; end if;
  select * into v_state from public.caleris_driver_mentality_states
  where member_id=p_member_id for update;
  if not found then return false; end if;

  if p_source_ref is not null and exists(
    select 1 from public.caleris_driver_mentality_history h
    where h.member_id=p_member_id and h.source_type=p_source_type
      and h.source_ref=p_source_ref and h.evaluation_version=v_version
  ) then return false; end if;

  v_old:=coalesce(v_state.category_scores,'{}'::jsonb);
  v_new:=v_old;
  for v_key in select jsonb_object_keys(p_deltas) loop
    if v_key not in ('confidence','motivation','pressure_management','morale','focus','frustration','team_satisfaction','career_satisfaction') then
      continue;
    end if;
    v_delta:=coalesce(nullif(p_deltas->>v_key,'')::numeric,0);
    if v_delta=0 then continue; end if;

    v_personality_modifier:=private.caleris_driver_personality_mentality_modifier_v1(
      p_member_id,v_key
    );
    v_personality_modifiers:=jsonb_set(
      v_personality_modifiers,array[v_key],to_jsonb(v_personality_modifier),true
    );

    -- Stronger mapped traits amplify positive changes and soften negative changes.
    if v_delta>0 then
      v_delta:=v_delta*(1+v_personality_modifier);
    elsif v_delta<0 then
      v_delta:=v_delta*(1-v_personality_modifier);
    end if;
    -- Preserve the existing Mentality per-event category bound.
    v_delta:=greatest(-1::numeric,least(1::numeric,v_delta));

    v_previous:=coalesce(nullif(v_new->>v_key,'')::numeric,50);
    v_next:=greatest(0,least(100,v_previous+v_delta));
    if v_next<>v_previous then
      v_new:=jsonb_set(v_new,array[v_key],to_jsonb(v_next),true);
    end if;
  end loop;

  if v_new is not distinct from v_old then return false; end if;

  v_old_overall:=coalesce(v_state.overall_score,50);
  v_new_overall:=round(
    (v_new->>'confidence')::numeric*0.15+
    (v_new->>'motivation')::numeric*0.12+
    (v_new->>'pressure_management')::numeric*0.15+
    (v_new->>'morale')::numeric*0.12+
    (v_new->>'focus')::numeric*0.15+
    (v_new->>'frustration')::numeric*0.10+
    (v_new->>'team_satisfaction')::numeric*0.10+
    (v_new->>'career_satisfaction')::numeric*0.11,2
  );

  update public.caleris_driver_mentality_states
  set category_scores=v_new,overall_score=v_new_overall,evaluated_at=now(),
      evaluation_version=v_version,updated_at=now()
  where member_id=p_member_id;

  v_audit_context:=coalesce(p_context,'{}'::jsonb)||jsonb_build_object(
    'personality_formula_version','personality-v1.0.0',
    'personality_modifiers',v_personality_modifiers
  );

  insert into public.caleris_driver_mentality_history(
    member_id,previous_overall,new_overall,category_snapshot,
    source_type,source_ref,reason,evaluation_version
  ) values(
    p_member_id,v_old_overall,v_new_overall,v_new,p_source_type,p_source_ref,
    left(coalesce(p_reason,'Verified event signal')||
      case when v_audit_context='{}'::jsonb then '' else ' Context: '||v_audit_context::text end,2000),
    v_version
  );
  return true;
end;
$function$;

revoke all on function private.caleris_driver_personality_mentality_modifier_v1(uuid,text) from public,anon,authenticated;
grant execute on function private.caleris_driver_personality_mentality_modifier_v1(uuid,text) to service_role;
revoke all on function private.caleris_apply_driver_mentality_signal(uuid,text,uuid,text,jsonb,jsonb) from public,anon,authenticated;
grant execute on function private.caleris_apply_driver_mentality_signal(uuid,text,uuid,text,jsonb,jsonb) to service_role;

commit;
