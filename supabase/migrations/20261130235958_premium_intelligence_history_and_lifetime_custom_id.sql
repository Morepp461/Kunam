begin;

-- Historical snapshots are aggregate-only. Keep a bounded 90-day trend window.
create table if not exists public.caleris_premium_intelligence_history (
  id bigint generated always as identity primary key,
  module_key text not null check (module_key in ('economic','competition','team_market','predictive')),
  payload jsonb not null check (jsonb_typeof(payload) = 'object'),
  snapshot_at timestamptz not null default clock_timestamp()
);
create index if not exists caleris_premium_intelligence_history_lookup_idx
  on public.caleris_premium_intelligence_history(module_key, snapshot_at desc);
alter table public.caleris_premium_intelligence_history enable row level security;
revoke all on public.caleris_premium_intelligence_history from public, anon, authenticated;
grant all on public.caleris_premium_intelligence_history to service_role;

create or replace function public.caleris_record_intelligence_history()
returns trigger
language plpgsql
security definer
set search_path = ''
as $function$
begin
  insert into public.caleris_premium_intelligence_history(module_key, payload, snapshot_at)
  values (new.module_key, new.payload, clock_timestamp());
  delete from public.caleris_premium_intelligence_history
   where module_key = new.module_key
     and snapshot_at < now() - interval '90 days';
  return new;
end;
$function$;

drop trigger if exists caleris_premium_intelligence_history_capture
  on public.caleris_premium_intelligence_snapshots;
create trigger caleris_premium_intelligence_history_capture
after insert or update on public.caleris_premium_intelligence_snapshots
for each row execute function public.caleris_record_intelligence_history();

-- Preserve the latest already-computed aggregate as the first history point.
insert into public.caleris_premium_intelligence_history(module_key, payload, snapshot_at)
select module_key, payload, updated_at
from public.caleris_premium_intelligence_snapshots s
where not exists (
  select 1 from public.caleris_premium_intelligence_history h
  where h.module_key = s.module_key
);

-- Lifetime Admin Premium has no subscription row. Permit a single null subscription
-- request per member; normal paid Premium requests retain their subscription FK.
alter table public.caleris_premium_custom_id_requests
  alter column subscription_id drop not null;
create unique index if not exists caleris_premium_custom_id_lifetime_member_uidx
  on public.caleris_premium_custom_id_requests(member_id)
  where subscription_id is null;

create or replace function public.caleris_premium_my_status()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $function$
declare
  v_member_id uuid;
  v_sub public.caleris_premium_subscriptions%rowtype;
  v_is_admin boolean;
begin
  if auth.uid() is null then raise exception 'Login diperlukan.'; end if;
  select exists(select 1 from public.site_admins where user_id = auth.uid())
    into v_is_admin;
  select member_id into v_member_id
    from public.profiles where user_id = auth.uid();

  if v_is_admin then
    return jsonb_build_object(
      'is_active', true,
      'subscription_id', null,
      'starts_at', null,
      'ends_at', null,
      'billing_mode', 'lifetime',
      'custom_id_request_available',
        v_member_id is not null and not exists (
          select 1 from public.caleris_premium_custom_id_requests r
          where r.member_id = v_member_id
        ),
      'is_lifetime', true,
      'entitlement_source', 'site_admin'
    );
  end if;

  if v_member_id is null then raise exception 'Profil member tidak ditemukan.'; end if;
  select * into v_sub
    from public.caleris_premium_subscriptions
   where member_id = v_member_id and status = 'active' and ends_at > now()
   order by ends_at desc limit 1;
  return jsonb_build_object(
    'is_active', found,
    'subscription_id', case when found then v_sub.id else null end,
    'starts_at', case when found then v_sub.starts_at else null end,
    'ends_at', case when found then v_sub.ends_at else null end,
    'billing_mode', case when found then v_sub.billing_mode else null end,
    'custom_id_request_available', case when found then not v_sub.custom_id_request_used else false end,
    'is_lifetime', false,
    'entitlement_source', case when found then 'subscription' else null end
  );
end;
$function$;

create or replace function public.member_submit_premium_custom_id(p_requested_member_id text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_member_id uuid;
  v_sub public.caleris_premium_subscriptions%rowtype;
  v_request_id uuid;
  v_is_admin boolean;
  v_value text := trim(coalesce(p_requested_member_id, ''));
begin
  if auth.uid() is null then raise exception 'Login diperlukan.'; end if;
  select member_id into v_member_id
    from public.profiles where user_id = auth.uid() for update;
  if v_member_id is null then raise exception 'Profil member tidak ditemukan.'; end if;
  if v_value !~ '^[A-Za-z0-9_-]{3,24}$' then
    raise exception 'Custom Member ID harus 3–24 karakter, hanya huruf, angka, underscore, atau tanda hubung.';
  end if;
  if lower(v_value) ~ '(admin|administrator|moderator|system|official|fia|support|caleris)' then
    raise exception 'Custom Member ID menggunakan kata yang dilindungi.';
  end if;
  if exists(select 1 from public.members where lower(member_code) = lower(v_value)) then
    raise exception 'Custom Member ID sudah digunakan.';
  end if;

  select exists(select 1 from public.site_admins where user_id = auth.uid())
    into v_is_admin;
  if v_is_admin then
    if exists (
      select 1 from public.caleris_premium_custom_id_requests
       where member_id = v_member_id
    ) then
      raise exception 'Kesempatan Custom Member ID lifetime sudah digunakan atau sudah diajukan.';
    end if;
    insert into public.caleris_premium_custom_id_requests(
      subscription_id, member_id, requested_member_id
    ) values (null, v_member_id, v_value)
    returning id into v_request_id;
    return jsonb_build_object(
      'request_id', v_request_id,
      'status', 'pending',
      'entitlement_source', 'site_admin'
    );
  end if;

  select * into v_sub
    from public.caleris_premium_subscriptions
   where member_id = v_member_id
     and status = 'active'
     and ends_at > now()
   order by ends_at desc
   limit 1
   for update;
  if not found then raise exception 'Pengajuan Custom Member ID memerlukan Premium aktif.'; end if;
  if v_sub.custom_id_request_used then
    raise exception 'Kesempatan Custom Member ID untuk periode Premium ini sudah digunakan.';
  end if;
  insert into public.caleris_premium_custom_id_requests(
    subscription_id, member_id, requested_member_id
  ) values (v_sub.id, v_member_id, v_value)
  returning id into v_request_id;
  update public.caleris_premium_subscriptions
     set custom_id_request_used = true
   where id = v_sub.id;
  return jsonb_build_object('request_id', v_request_id, 'status', 'pending');
end;
$function$;

create or replace function public.caleris_premium_intelligence_overview()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $function$
declare
  v_member_id uuid;
  v_is_admin boolean;
  v_economic jsonb;
  v_competition jsonb;
  v_market jsonb;
  v_predictive jsonb;
begin
  if auth.uid() is null then raise exception 'Login diperlukan.'; end if;
  select exists(select 1 from public.site_admins where user_id = auth.uid())
    into v_is_admin;
  select member_id into v_member_id
    from public.profiles where user_id = auth.uid();
  if not v_is_admin and (
    v_member_id is null or not exists (
      select 1 from public.caleris_premium_subscriptions s
       where s.member_id = v_member_id and s.status = 'active' and s.ends_at > now()
    )
  ) then
    raise exception 'CALERIS Intelligence memerlukan Premium aktif.';
  end if;

  select payload into v_economic from public.caleris_premium_intelligence_snapshots where module_key = 'economic';
  select payload into v_competition from public.caleris_premium_intelligence_snapshots where module_key = 'competition';
  select payload into v_market from public.caleris_premium_intelligence_snapshots where module_key = 'team_market';
  select payload into v_predictive from public.caleris_premium_intelligence_snapshots where module_key = 'predictive';

  return jsonb_build_object(
    'generated_at', now(),
    'economic', v_economic,
    'competition', v_competition,
    'team_market', v_market,
    'predictive', v_predictive,
    'history', jsonb_build_object(
      'economic', coalesce((
        select jsonb_agg(jsonb_build_object('snapshot_at', snapshot_at, 'payload', payload) order by snapshot_at)
        from (select snapshot_at, payload from public.caleris_premium_intelligence_history
              where module_key = 'economic' order by snapshot_at desc limit 24) h
      ), '[]'::jsonb),
      'competition', coalesce((
        select jsonb_agg(jsonb_build_object('snapshot_at', snapshot_at, 'payload', payload) order by snapshot_at)
        from (select snapshot_at, payload from public.caleris_premium_intelligence_history
              where module_key = 'competition' order by snapshot_at desc limit 24) h
      ), '[]'::jsonb),
      'team_market', coalesce((
        select jsonb_agg(jsonb_build_object('snapshot_at', snapshot_at, 'payload', payload) order by snapshot_at)
        from (select snapshot_at, payload from public.caleris_premium_intelligence_history
              where module_key = 'team_market' order by snapshot_at desc limit 24) h
      ), '[]'::jsonb),
      'predictive', coalesce((
        select jsonb_agg(jsonb_build_object('snapshot_at', snapshot_at, 'payload', payload) order by snapshot_at)
        from (select snapshot_at, payload from public.caleris_premium_intelligence_history
              where module_key = 'predictive' order by snapshot_at desc limit 24) h
      ), '[]'::jsonb)
    )
  );
end;
$function$;

revoke all on function public.caleris_record_intelligence_history() from public, anon, authenticated;
revoke all on function public.caleris_premium_my_status() from public, anon;
revoke all on function public.member_submit_premium_custom_id(text) from public, anon;
revoke all on function public.caleris_premium_intelligence_overview() from public, anon;
grant execute on function public.caleris_premium_my_status() to authenticated;
grant execute on function public.member_submit_premium_custom_id(text) to authenticated;
grant execute on function public.caleris_premium_intelligence_overview() to authenticated;

commit;
