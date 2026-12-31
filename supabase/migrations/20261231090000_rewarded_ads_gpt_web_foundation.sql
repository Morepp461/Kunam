begin;

create table if not exists public.caleris_rewarded_ads_ssv_inbox (
  id bigint generated always as identity primary key,
  received_at timestamptz not null default now(),
  query_string text not null,
  headers jsonb not null default '{}'::jsonb,
  processing_status text not null default 'unverified'
    check (processing_status in ('unverified','verified','rejected','processed')),
  processing_note text
);

alter table public.caleris_rewarded_ads_ssv_inbox enable row level security;
revoke all on public.caleris_rewarded_ads_ssv_inbox from public, anon, authenticated, service_role;
grant insert, select on public.caleris_rewarded_ads_ssv_inbox to service_role;
grant usage, select on sequence public.caleris_rewarded_ads_ssv_inbox_id_seq to service_role;

create or replace function public.member_get_rewarded_ads_board()
returns jsonb
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_user uuid:=(select auth.uid());
  v_member public.members%rowtype;
  v_role_scope text;
  v_today date:=(now() at time zone 'Asia/Jakarta')::date;
  v_count integer:=0;
  v_config public.caleris_rewarded_ads_config%rowtype;
  v_claims jsonb;
  v_rewards jsonb;
begin
  if v_user is null then raise exception 'Authentication required.'; end if;
  select m.* into v_member
  from public.profiles p join public.members m on m.id=p.member_id
  where p.user_id=v_user;
  if not found then raise exception 'Karakter member tidak ditemukan.'; end if;
  if v_member.role='Driver' then v_role_scope:='driver';
  elsif v_member.role in ('Owner','Principal') then v_role_scope:='team_owner';
  else raise exception 'Role karakter tidak memenuhi syarat Rewarded Ads.'; end if;

  select * into v_config from public.caleris_rewarded_ads_config where singleton=true;
  select count(*)::integer into v_count
  from public.caleris_rewarded_ads_events e
  where e.member_id=v_member.id and e.event_date=v_today and e.verification_status='verified';

  select coalesce(jsonb_agg(jsonb_build_object(
    'milestone_ads',c.milestone_ads,'reward_amount',c.reward_amount,'transaction_id',c.transaction_id
  ) order by c.milestone_ads),'[]'::jsonb)
  into v_claims
  from public.caleris_rewarded_ads_claims c
  where c.member_id=v_member.id and c.event_date=v_today;

  select coalesce(jsonb_agg(jsonb_build_object(
    'ads',(x->>'ads')::integer,'reward',(x->>'reward')::numeric,
    'claimed',exists(select 1 from public.caleris_rewarded_ads_claims c
      where c.member_id=v_member.id and c.event_date=v_today and c.milestone_ads=(x->>'ads')::integer)
  ) order by (x->>'ads')::integer),'[]'::jsonb)
  into v_rewards from jsonb_array_elements(v_config.milestones) x;

  return jsonb_build_object(
    'enabled',v_config.is_enabled,
    'provider',v_config.provider,
    'timezone',v_config.timezone,
    'daily_limit',v_config.daily_ad_limit,
    'ads_watched',least(v_count,v_config.daily_ad_limit),
    'milestones',v_rewards,
    'claims',v_claims,
    'date',v_today,
    'role_scope',v_role_scope,
    'ready_for_ads',v_config.is_enabled and v_config.gam_network_code is not null and v_config.gam_ad_unit_path is not null
      and v_config.server_verification_ready,
    'gam_ad_unit_path',v_config.gam_ad_unit_path
  );
end;
$function$;

commit;
