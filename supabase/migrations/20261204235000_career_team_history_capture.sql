create table if not exists public.caleris_team_livery_revisions (
  id uuid primary key default gen_random_uuid(),
  team_id uuid not null references public.teams(id) on delete restrict,
  revision_number integer not null check (revision_number>0),
  livery_data jsonb not null,
  updated_by uuid references auth.users(id) on delete set null,
  source_updated_at timestamptz,
  created_at timestamptz not null default now(),
  unique(team_id,revision_number)
);
create index if not exists caleris_team_livery_revisions_team_date_idx
  on public.caleris_team_livery_revisions(team_id,created_at desc);

create table if not exists public.caleris_team_history_events (
  id uuid primary key default gen_random_uuid(),
  team_id uuid not null references public.teams(id) on delete restrict,
  season_id uuid references public.license_seasons(id) on delete set null,
  actor_member_id uuid references public.members(id) on delete set null,
  event_type text not null,
  source_table text,
  source_id uuid,
  visibility text not null default 'team' check (visibility in ('private','team','public')),
  summary text not null,
  details jsonb not null default '{}'::jsonb,
  occurred_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);
create index if not exists caleris_team_history_team_date_idx
  on public.caleris_team_history_events(team_id,occurred_at desc);

alter table public.caleris_team_livery_revisions enable row level security;
alter table public.caleris_team_history_events enable row level security;
revoke all on table public.caleris_team_livery_revisions from anon,authenticated;
revoke all on table public.caleris_team_history_events from anon,authenticated;

create or replace function public.caleris_capture_team_livery_revision()
returns trigger language plpgsql security definer set search_path='' as $function$
declare v_revision integer; v_actor_member_id uuid;
begin
  if TG_OP='UPDATE' and NEW.livery_data is not distinct from OLD.livery_data then return NEW; end if;
  perform pg_advisory_xact_lock(hashtextextended(NEW.team_id::text,0));
  select coalesce(max(revision_number),0)+1 into v_revision
  from public.caleris_team_livery_revisions where team_id=NEW.team_id;
  insert into public.caleris_team_livery_revisions(team_id,revision_number,livery_data,updated_by,source_updated_at)
  values(NEW.team_id,v_revision,NEW.livery_data,NEW.updated_by,NEW.updated_at);
  select p.member_id into v_actor_member_id from public.profiles p where p.user_id=NEW.updated_by;
  insert into public.caleris_team_history_events(team_id,actor_member_id,event_type,source_table,source_id,summary,details)
  values(NEW.team_id,v_actor_member_id,case when TG_OP='INSERT' then 'livery_created' else 'livery_updated' end,
    'caleris_team_liveries',NEW.team_id,case when TG_OP='INSERT' then 'Team livery created' else 'Team livery updated' end,
    jsonb_build_object('revision_number',v_revision));
  return NEW;
end; $function$;

drop trigger if exists caleris_team_livery_revision_capture on public.caleris_team_liveries;
create trigger caleris_team_livery_revision_capture
after insert or update on public.caleris_team_liveries
for each row execute function public.caleris_capture_team_livery_revision();

create or replace function public.caleris_capture_contract_history()
returns trigger language plpgsql security definer set search_path='' as $function$
declare v_event text; v_summary text;
begin
  if TG_OP='UPDATE' and NEW.status is not distinct from OLD.status
     and NEW.annual_salary is not distinct from OLD.annual_salary
     and NEW.team_id is not distinct from OLD.team_id then return NEW; end if;
  v_event:=case when TG_OP='INSERT' then 'contract_created' else 'contract_updated' end;
  v_summary:=case when TG_OP='INSERT' then 'Driver contract created' else 'Driver contract terms or status updated' end;
  insert into public.caleris_career_history_events(member_id,team_id,season_id,event_type,source_table,source_id,visibility,summary,details)
  values(NEW.member_id,NEW.team_id,NEW.season_id,v_event,'economy_driver_contracts',NEW.id,'team',v_summary,
    jsonb_build_object('annual_salary',NEW.annual_salary,'status',NEW.status));
  insert into public.caleris_team_history_events(team_id,season_id,event_type,source_table,source_id,summary,details)
  values(NEW.team_id,NEW.season_id,v_event,'economy_driver_contracts',NEW.id,v_summary,
    jsonb_build_object('member_id',NEW.member_id,'annual_salary',NEW.annual_salary,'status',NEW.status));
  return NEW;
end; $function$;

drop trigger if exists caleris_driver_contract_history_capture on public.economy_driver_contracts;
create trigger caleris_driver_contract_history_capture
after insert or update on public.economy_driver_contracts
for each row execute function public.caleris_capture_contract_history();

create or replace function public.caleris_capture_renewal_history()
returns trigger language plpgsql security definer set search_path='' as $function$
declare v_actor uuid;
begin
  if TG_OP='UPDATE' and NEW.status is not distinct from OLD.status
     and NEW.proposed_salary is not distinct from OLD.proposed_salary
     and NEW.duration_seasons is not distinct from OLD.duration_seasons then return NEW; end if;
  select p.member_id into v_actor from public.profiles p where p.user_id=coalesce(NEW.created_by,(select auth.uid()));
  insert into public.caleris_career_history_events(member_id,team_id,season_id,event_type,source_table,source_id,visibility,summary,details)
  values(NEW.member_id,NEW.team_id,NEW.renewal_season_id,case when TG_OP='INSERT' then 'renewal_offer_created' else 'renewal_offer_updated' end,
    'caleris_driver_renewal_offers',NEW.id,'team','Driver contract renewal offer updated',
    jsonb_build_object('proposed_salary',NEW.proposed_salary,'duration_seasons',NEW.duration_seasons,'status',NEW.status));
  insert into public.caleris_team_history_events(team_id,season_id,actor_member_id,event_type,source_table,source_id,summary,details)
  values(NEW.team_id,NEW.renewal_season_id,v_actor,case when TG_OP='INSERT' then 'renewal_offer_created' else 'renewal_offer_updated' end,
    'caleris_driver_renewal_offers',NEW.id,'Driver contract renewal offer updated',
    jsonb_build_object('member_id',NEW.member_id,'status',NEW.status));
  return NEW;
end; $function$;

drop trigger if exists caleris_driver_renewal_history_capture on public.caleris_driver_renewal_offers;
create trigger caleris_driver_renewal_history_capture
after insert or update on public.caleris_driver_renewal_offers
for each row execute function public.caleris_capture_renewal_history();

create or replace function public.caleris_capture_driver_move_history()
returns trigger language plpgsql security definer set search_path='' as $function$
declare v_season uuid; v_team uuid; v_event text; v_summary text;
begin
  if TG_OP='UPDATE' and NEW.status is not distinct from OLD.status then return NEW; end if;
  v_season:=NEW.loan_season_id;
  v_event:=case when TG_OP='INSERT' then 'driver_move_started' else 'driver_move_status_changed' end;
  v_summary:='Driver move negotiation status: '||NEW.status;
  insert into public.caleris_career_history_events(member_id,team_id,season_id,event_type,source_table,source_id,visibility,summary,details)
  values(NEW.driver_member_id,NEW.buyer_team_id,v_season,v_event,'caleris_driver_move_negotiations',NEW.id,'team',v_summary,
    jsonb_build_object('move_type',NEW.move_type,'status',NEW.status,'buyer_team_id',NEW.buyer_team_id,'seller_team_id',NEW.seller_team_id,'agreed_amount',NEW.agreed_amount));
  foreach v_team in array array[NEW.buyer_team_id,NEW.seller_team_id] loop
    insert into public.caleris_team_history_events(team_id,season_id,event_type,source_table,source_id,summary,details)
    values(v_team,v_season,v_event,'caleris_driver_move_negotiations',NEW.id,v_summary,
      jsonb_build_object('driver_member_id',NEW.driver_member_id,'move_type',NEW.move_type,'status',NEW.status));
  end loop;
  return NEW;
end; $function$;

drop trigger if exists caleris_driver_move_history_capture on public.caleris_driver_move_negotiations;
create trigger caleris_driver_move_history_capture
after insert or update on public.caleris_driver_move_negotiations
for each row execute function public.caleris_capture_driver_move_history();

create or replace function public.caleris_capture_precontract_history()
returns trigger language plpgsql security definer set search_path='' as $function$
declare v_event text; v_summary text;
begin
  if TG_OP='UPDATE' and NEW.status is not distinct from OLD.status then return NEW; end if;
  v_event:=case when TG_OP='INSERT' then 'precontract_started' else 'precontract_status_changed' end;
  v_summary:='Driver pre-contract status: '||NEW.status;
  insert into public.caleris_career_history_events(member_id,team_id,season_id,event_type,source_table,source_id,visibility,summary,details)
  values(NEW.driver_member_id,NEW.destination_team_id,NEW.season_id,v_event,'caleris_driver_precontract_negotiations',NEW.id,'team',v_summary,
    jsonb_build_object('origin_team_id',NEW.origin_team_id,'destination_team_id',NEW.destination_team_id,'annual_salary',NEW.annual_salary,'duration_seasons',NEW.duration_seasons,'status',NEW.status));
  insert into public.caleris_team_history_events(team_id,season_id,event_type,source_table,source_id,summary,details)
  values(NEW.destination_team_id,NEW.season_id,v_event,'caleris_driver_precontract_negotiations',NEW.id,v_summary,
    jsonb_build_object('driver_member_id',NEW.driver_member_id,'origin_team_id',NEW.origin_team_id,'status',NEW.status));
  return NEW;
end; $function$;

drop trigger if exists caleris_driver_precontract_history_capture on public.caleris_driver_precontract_negotiations;
create trigger caleris_driver_precontract_history_capture
after insert or update on public.caleris_driver_precontract_negotiations
for each row execute function public.caleris_capture_precontract_history();

create or replace function public.caleris_get_career_management_dashboard()
returns jsonb language plpgsql security definer set search_path='' as $function$
declare v_user uuid := (select auth.uid()); v_member public.members%rowtype; v_team_id uuid; v_result jsonb;
begin
  if v_user is null then raise exception 'Authentication required.'; end if;
  select m.* into v_member from public.profiles p join public.members m on m.id=p.member_id where p.user_id=v_user;
  if not found then raise exception 'Member profile not found.'; end if;
  if v_member.role='Owner' then
    select t.team_id into v_team_id from public.caleris_team_owner_tenures t
    where t.owner_member_id=v_member.id and t.ended_at is null order by t.started_at desc limit 1;
  elsif v_member.role='Driver' then v_team_id:=v_member.team_id; end if;
  select jsonb_build_object(
    'identity',jsonb_build_object('member_id',v_member.id,'role',v_member.role,'team_id',v_team_id,'character_name',v_member.character_name),
    'mentality',(select to_jsonb(x) from public.caleris_driver_mentality_states x where x.member_id=v_member.id),
    'personality',(select to_jsonb(x) from public.caleris_driver_personality_profiles x where x.member_id=v_member.id),
    'rating',(select to_jsonb(x) from public.caleris_driver_ratings x where x.member_id=v_member.id),
    'objectives',coalesce((select jsonb_agg(to_jsonb(o) order by o.deadline) from public.caleris_career_objectives o where o.owner_member_id=v_member.id),'[]'::jsonb),
    'plans',coalesce((select jsonb_agg(to_jsonb(p) order by p.deadline) from public.caleris_management_plans p where p.owner_member_id=v_member.id),'[]'::jsonb),
    'scouting',case when v_member.role='Owner' and v_team_id is not null then coalesce((select jsonb_agg(to_jsonb(s) order by s.requested_at desc) from public.caleris_driver_scouting_reports s where s.team_id=v_team_id),'[]'::jsonb) else '[]'::jsonb end,
    'rivalries',coalesce((select jsonb_agg(to_jsonb(r)) from public.caleris_rivalries r where exists(select 1 from public.caleris_rivalry_participants p where p.rivalry_id=r.id and (p.member_id=v_member.id or p.team_id=v_team_id))),'[]'::jsonb),
    'rivalry_participants',coalesce((select jsonb_agg(to_jsonb(p)) from public.caleris_rivalry_participants p join public.caleris_rivalries r on r.id=p.rivalry_id where exists(select 1 from public.caleris_rivalry_participants mine where mine.rivalry_id=r.id and (mine.member_id=v_member.id or mine.team_id=v_team_id))),'[]'::jsonb),
    'career_history',coalesce((select jsonb_agg(to_jsonb(h) order by h.occurred_at desc) from (select * from public.caleris_career_history_events h where h.member_id=v_member.id order by h.occurred_at desc limit 100) h),'[]'::jsonb),
    'team_history',case when v_member.role='Owner' and v_team_id is not null then coalesce((select jsonb_agg(to_jsonb(h) order by h.occurred_at desc) from (select * from public.caleris_team_history_events h where h.team_id=v_team_id order by h.occurred_at desc limit 100) h),'[]'::jsonb) else '[]'::jsonb end,
    'livery_revisions',case when v_member.role='Owner' and v_team_id is not null then coalesce((select jsonb_agg(jsonb_build_object('id',r.id,'revision_number',r.revision_number,'created_at',r.created_at) order by r.revision_number desc) from public.caleris_team_livery_revisions r where r.team_id=v_team_id),'[]'::jsonb) else '[]'::jsonb end,
    'active_objective_count',(select count(*) from public.caleris_career_objectives o where o.owner_member_id=v_member.id and o.status='active'),
    'active_plan_count',(select count(*) from public.caleris_management_plans p where p.owner_member_id=v_member.id and p.status not in ('completed','failed','cancelled')),
    'active_scouting_count',case when v_member.role='Owner' and v_team_id is not null then (select count(*) from public.caleris_driver_scouting_reports s where s.team_id=v_team_id and s.status in ('pending','in_progress')) else 0 end
  ) into v_result;
  return v_result;
end; $function$;

revoke all on function public.caleris_capture_team_livery_revision() from public,anon,authenticated;
revoke all on function public.caleris_capture_contract_history() from public,anon,authenticated;
revoke all on function public.caleris_capture_renewal_history() from public,anon,authenticated;
revoke all on function public.caleris_capture_driver_move_history() from public,anon,authenticated;
revoke all on function public.caleris_capture_precontract_history() from public,anon,authenticated;
