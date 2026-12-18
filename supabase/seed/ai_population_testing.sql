-- TESTING ONLY. Exact 13 TEST fixture gate; no production seed.
-- Existing fixture teams, members, contracts, completed results, snapshots and audit history are preserved.
begin;
do $seed$
declare
 v_seed_version text:='ai-population-v1-20261219';
 v_team_names text[]:=ARRAY['Ardent Racing','Blackridge Motorsport','Cinder Grand Prix','Dragonfly Racing','Emberline Motorsport','Falcon Crest GP','Glacier Racing','Helix Motorsport','Ironvale GP','Juniper Racing','Kestrel Motorsport','Lumina GP','Meridian Racing','Northwind Motorsport','Obsidian Grand Prix','Peregrine Racing','Quartz Motorsport','Redstone GP','Silverline Racing','Tempest Motorsport','Umbral Grand Prix','Vantage Racing','Wildcrest Motorsport','Zenith GP','Aether Racing','Bluehaven GP','Crestfall Motorsport','Driftwood Racing','Evercrest GP','Frostline Motorsport','Goldleaf Racing','Highpoint GP','Ion Racing','Keystone Motorsport','Larkspur GP','Moonstone Racing'];
 v_countries text[]:=ARRAY['United Kingdom','Germany','Italy','France','Spain','Netherlands','Switzerland','Sweden','Norway','Japan','Australia','Brazil','Indonesia','United States'];
 v_cities text[]:=ARRAY['Milton Keynes','Stuttgart','Milan','Lyon','Valencia','Eindhoven','Zurich','Gothenburg','Oslo','Yokohama','Melbourne','São Paulo','Bandung','Austin'];
 v_first text[]:=ARRAY['Adrian','Alessio','Arman','Bruno','Callum','Dario','Elias','Emil','Enzo','Felix','Gabriel','Hugo','Iker','Jannik'];
 v_last text[]:=ARRAY['Moretti','Sato','Novak','Pereira','Lindstrom','Beaumont'];
 v_team_archetypes text[]:=ARRAY['aggressive_growth','conservative_finance','youth_development','technical_precision','reliability_first','commercial_focus','scouting_led','adaptive_strategy'];
 v_driver_styles text[]:=ARRAY['qualifying_specialist','tyre_conservator','overtaking_artist','defensive_anchor','consistent_performer','high_risk_attacker','experience_led','wet_weather_expert'];
 v_team_parts text[]:=ARRAY['aero_power','car_tyre_wear','drs_efficiency','engine_power','ers_efficiency','high_speed_corners','low_speed_corners','mechanical_grip','pit_stop_efficiency','qualifying_pace','race_pace','reliability','strategy_quality','team_morale','team_tyre_management','traction'];
 v_driver_parts text[]:=ARRAY['qualifying_pace','tyre_management','overtake_skill','defensive_strength','race_pace','mistake_rate','experience','aggression'];
 v_main_colors text[]:=ARRAY['#7A263A','#19324D','#254E46','#49345D','#2D3A4A','#335C81','#4C4A3F','#5A2638','#264653','#3B4252','#374151','#3C4A3E'];
 v_secondary_colors text[]:=ARRAY['#C6A33A','#D5A84A','#D8C49A','#D5A7A7','#C96C45','#D6B56D','#A8B59A','#BFA16A','#E9C46A','#BF616A','#D4A373','#C2B280'];
 v_total_teams int;v_fixture_count int;v_ai_teams int;v_ai_drivers int;
 v_actor uuid;v_bank_wallet uuid;v_active_season_id uuid;v_team_id uuid;v_team_wallet uuid;v_engine_id uuid;
 v_member_id uuid;v_driver_wallet uuid;v_name text;v_code text;v_public_id text;v_division text;v_state text;
 v_country text;v_city text;v_archetype text;v_style text;v_capital numeric;v_founded int;v_i int;
 v_attr1 text;v_attr2 text;v_attr3 text;v_first_name text;v_last_name text;
 v_existing public.caleris_ai_population_seed_runs%rowtype;
begin
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('caleris-ai-population-seed-v1',0));
 select * into v_existing from public.caleris_ai_population_seed_runs where seed_version=v_seed_version;
 if found and v_existing.completed_at is not null then
  select count(*) into v_ai_teams from public.caleris_ai_teams;
  select count(*) into v_ai_drivers from public.caleris_ai_drivers;
  if v_existing.ai_team_count<>36 or v_existing.ai_driver_count<>84 or v_ai_teams<>36 or v_ai_drivers<>84 then
   raise exception 'Seed version exists but live population counts are inconsistent.';
  end if;
  return;
 end if;
 select count(*) into v_total_teams from public.teams;
 select count(*) into v_fixture_count from public.teams where name like 'TEST · %';
 select count(*) into v_ai_teams from public.caleris_ai_teams;
 select count(*) into v_ai_drivers from public.caleris_ai_drivers;
 if v_total_teams<>13 or v_fixture_count<>13 or v_ai_teams<>0 or v_ai_drivers<>0 then
  raise exception 'Testing seed safety gate failed: teams %, fixtures %, AI Teams %, AI Drivers %.',v_total_teams,v_fixture_count,v_ai_teams,v_ai_drivers;
 end if;
 select user_id into v_actor from public.site_admins order by user_id limit 1;
 select id into v_bank_wallet from public.economy_wallet_accounts where account_kind='vreeo_bank' and is_active order by created_at limit 1;
 select id into v_active_season_id from public.license_seasons where status='active' order by starts_on desc,created_at desc limit 1;
 if v_actor is null or v_bank_wallet is null or v_active_season_id is null then raise exception 'Admin actor, VreeoBank, or active season unavailable.'; end if;
 insert into public.caleris_ai_population_seed_runs(seed_version,started_at,metadata)
 values(v_seed_version,now(),jsonb_build_object('testing_only',true,'source','supabase/seed/ai_population_testing.sql'));
 insert into public.caleris_ai_fixture_archives(team_id,original_division_key,member_ids,seed_version,archive_reason)
 select t.id,t.division_key,coalesce(array_agg(m.id) filter(where m.id is not null),'{}'::uuid[]),v_seed_version,
  'Testing fixture replaced by AI population; canonical history and contracts retained.'
 from public.teams t left join public.members m on m.team_id=t.id
 where t.name like 'TEST · %' group by t.id,t.division_key;
 for v_i in 1..36 loop
  v_name:=v_team_names[v_i];v_code:='CM-AI-TM-'||lpad(v_i::text,3,'0');
  v_division:=case when v_i<=12 then 'premio' when v_i<=24 then 'zwei' else null end;
  v_state:=case when v_i<=24 then 'active' else 'reserve' end;
  v_country:=v_countries[((v_i-1)%14)+1];v_city:=v_cities[((v_i-1)%14)+1];
  v_archetype:=v_team_archetypes[((v_i-1)%8)+1];v_founded:=1997+((v_i*3)%28);
  insert into public.teams(name,division_key) values(v_name,v_division) returning id into v_team_id;
  insert into public.caleris_ai_teams(team_id,ai_code,population_state,personality_key,personality_traits,activity_profile,development_profile,decision_seed)
  values(v_team_id,v_code,v_state,v_archetype||'_'||lpad(v_i::text,3,'0'),
   jsonb_build_object('risk_tolerance',35+(v_i*7%61),'financial_discipline',35+(v_i*11%61),'growth_ambition',35+(v_i*13%61),
    'technical_focus',35+(v_i*17%61),'scouting_focus',35+(v_i*19%61),'commercial_focus',35+(v_i*23%61)),
   jsonb_build_object('recruitment_weight',15+(v_i*13%70),'development_weight',15+(v_i*17%70),'hq_weight',10+(v_i*19%70),
    'commercial_weight',10+(v_i*23%70),'risk_budget',10+(v_i*7%51),'idle_probability',5+(v_i*11%26)),
   jsonb_build_object('priority_order',jsonb_build_array(v_team_parts[((v_i-1)%16)+1],v_team_parts[((v_i+4)%16)+1],v_team_parts[((v_i+9)%16)+1]),
    'hq_focus',case when v_i%3=0 then 'engineering_department' when v_i%3=1 then 'rd_center' else 'driver_development_center' end,
    'focus_strength',40+(v_i*9%61)),abs(hashtextextended(v_code,0)));
  insert into public.caleris_team_profiles(team_id,logo_url,country_of_origin,base_location,founded_year,history,description,vision,long_term_target,main_color,secondary_color)
  values(v_team_id,'https://api.dicebear.com/9.x/identicon/svg?seed='||v_code,v_country,v_city,v_founded,
   v_name||' was founded in '||v_founded||' with a distinct '||replace(v_archetype,'_',' ')||' philosophy.',
   v_name||' is a fictional CALERIS Masters constructor based in '||v_city||', '||v_country||'.',
   'Build a durable competitive identity through its own strategic strengths and development priorities.',
   'Become a consistent contender while protecting long-term team sustainability.',
   v_main_colors[((v_i-1)%12)+1],v_secondary_colors[((v_i-1)%12)+1]);
  if v_state='active' then
   select id into v_team_wallet from public.economy_wallet_accounts where account_kind='team' and team_id=v_team_id and is_active for update;
   if v_team_wallet is null then raise exception 'AI Team wallet missing for %.',v_code; end if;
   v_capital:=case when v_division='premio' then 800000000 else 500000000 end;
   perform private.post_economy_transaction(v_bank_wallet,v_team_wallet,v_capital,'bank_reward','AI Team initial capital · '||v_name,
    'ai-team-opening-capital:'||v_code,v_actor,jsonb_build_object('ai_code',v_code,'division',v_division,'opening_capital',true),null,false);
   perform private.post_economy_transaction(v_team_wallet,v_bank_wallet,80000000,'admin_adjustment','AI Team engine manufacturing · '||v_name,
    'ai-team-engine-cost:'||v_code,v_actor,jsonb_build_object('ai_code',v_code,'engine_manufacturing',true),null,false);
   insert into public.caleris_engines(name,manufacturer,country_of_origin,description,is_active,owner_team_id)
   values(v_name||' Power Unit',v_name,v_country,'Power unit manufactured for AI constructor '||v_name,true,v_team_id) returning id into v_engine_id;
   insert into public.caleris_team_engines(season_id,team_id,engine_id,assigned_by)
   values(v_active_season_id,v_team_id,v_engine_id,v_actor)
   on conflict(season_id,team_id) do update set engine_id=excluded.engine_id,assigned_at=now(),assigned_by=excluded.assigned_by;
  end if;
 end loop;
 for v_i in 1..84 loop
  v_first_name:=v_first[((v_i-1)%14)+1];v_last_name:=v_last[(floor((v_i-1)/14)::int)+1];
  v_name:=v_first_name||' '||v_last_name;v_code:='CM-AI-DR-'||lpad(v_i::text,3,'0');v_public_id:='CM'||lpad(v_i::text,12,'0');
  v_country:=v_countries[((v_i-1)%14)+1];v_city:=v_cities[((v_i-1)%14)+1];v_style:=v_driver_styles[((v_i-1)%8)+1];
  v_attr1:=v_driver_parts[((v_i-1)%8)+1];v_attr2:=v_driver_parts[((v_i+2)%8)+1];v_attr3:=v_driver_parts[((v_i+5)%8)+1];
  insert into public.members(member_code,character_name,role,license,team_id,balance) values(v_public_id,v_name,null,null,null,0) returning id into v_member_id;
  insert into public.caleris_ai_drivers(member_id,ai_code,public_member_id,nationality,hometown,date_of_birth,biography,avatar_url,
   personality_key,personality_traits,activity_profile,development_profile,decision_seed)
  values(v_member_id,v_code,v_public_id,v_country,v_city,date '1993-01-01'+((v_i*47)%3650),
   v_name||' is a fictional racing driver from '||v_city||', '||v_country||'. Known for a '||replace(v_style,'_',' ')||
    ' approach, the driver combines a distinct racecraft profile with a personal training rhythm and long-term development plan.',
   'https://api.dicebear.com/9.x/avataaars/svg?seed='||v_public_id,v_style||'_'||lpad(v_i::text,3,'0'),
   jsonb_build_object('risk_tolerance',30+(v_i*7%71),'consistency',30+(v_i*11%71),'adaptability',30+(v_i*13%71),
    'focus',30+(v_i*17%71),'pressure_response',30+(v_i*19%71),'racecraft_aggression',30+(v_i*23%71)),
   jsonb_build_object('training_preference',v_style,'training_frequency',20+(v_i*9%76),'market_activity',10+(v_i*13%81),
    'feedback_frequency',15+(v_i*17%76),'race_weekend_focus',20+(v_i*19%76),'idle_probability',5+(v_i*7%31)),
   jsonb_build_object('priority_order',jsonb_build_array(v_attr1,v_attr2,v_attr3),'focus_weight',40+(v_i*7%61),
    'secondary_weight',20+(v_i*11%61),'adaptation_rate',30+(v_i*13%71)),abs(hashtextextended(v_code,0)));
  update public.members set role='Driver' where id=v_member_id;
  select id into v_driver_wallet from public.economy_wallet_accounts where account_kind='driver' and member_id=v_member_id and is_active for update;
  if v_driver_wallet is null then raise exception 'AI Driver wallet missing for %.',v_code; end if;
  perform private.post_economy_transaction(v_bank_wallet,v_driver_wallet,10000000,'bank_reward','AI Driver initial capital · '||v_name,
   'ai-driver-opening-capital:'||v_code,v_actor,jsonb_build_object('ai_code',v_code,'opening_capital',true),null,false);
 end loop;
 select count(*) into v_ai_teams from public.caleris_ai_teams;
 select count(*) into v_ai_drivers from public.caleris_ai_drivers;
 if v_ai_teams<>36 or v_ai_drivers<>84
  or (select count(*) from public.caleris_ai_teams where population_state='active')<>24
  or (select count(*) from public.caleris_ai_teams where population_state='reserve')<>12
  or (select count(*) from public.caleris_ai_teams ai join public.teams t on t.id=ai.team_id where ai.population_state='active' and t.division_key='premio')<>12
  or (select count(*) from public.caleris_ai_teams ai join public.teams t on t.id=ai.team_id where ai.population_state='active' and t.division_key='zwei')<>12
  or (select count(*) from public.caleris_ai_drivers ai join public.members m on m.id=ai.member_id where m.role='Driver' and m.team_id is null)<>84
  or (select count(*) from public.caleris_ai_fixture_archives where seed_version=v_seed_version)<>13 then
  raise exception 'AI population seed verification failed.';
 end if;
 update public.caleris_ai_population_seed_runs set completed_at=now(),ai_team_count=36,active_ai_team_count=24,reserve_ai_team_count=12,
  ai_driver_count=84,archived_fixture_team_count=13,
  metadata=metadata||jsonb_build_object('premio_active',12,'zwei_active',12,'free_agent_drivers',84)
 where seed_version=v_seed_version;
end;
$seed$;
commit;