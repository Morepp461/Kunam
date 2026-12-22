-- Bidirectional Driver/Owner renewal negotiation with immutable proposal rounds.
alter table public.caleris_driver_renewal_offers
  drop constraint if exists caleris_driver_renewal_offers_status_check;
alter table public.caleris_driver_renewal_offers
  add constraint caleris_driver_renewal_offers_status_check
  check (status = any (array['offered','negotiating','accepted','rejected','withdrawn']));

alter table public.caleris_driver_contract_requests
  drop constraint if exists caleris_driver_contract_requests_status_check;
alter table public.caleris_driver_contract_requests
  add constraint caleris_driver_contract_requests_status_check
  check (status = any (array['pending','offer_sent','accepted','declined','withdrawn']));

create table if not exists public.caleris_driver_renewal_negotiation_rounds (
  id uuid primary key default gen_random_uuid(),
  renewal_offer_id uuid not null references public.caleris_driver_renewal_offers(id) on delete restrict,
  proposed_by_member_id uuid not null references public.members(id) on delete restrict,
  annual_salary numeric(18,2) not null check (annual_salary > 0),
  duration_seasons integer not null check (duration_seasons between 1 and 5),
  note text,
  response text not null default 'pending'
    check (response in ('pending','countered','accepted','rejected')),
  created_at timestamptz not null default now(),
  constraint caleris_driver_renewal_round_note_length check (note is null or length(note) <= 1000)
);
create index if not exists caleris_driver_renewal_rounds_offer_created_idx
  on public.caleris_driver_renewal_negotiation_rounds(renewal_offer_id,created_at,id);
create index if not exists caleris_driver_renewal_rounds_proposer_idx
  on public.caleris_driver_renewal_negotiation_rounds(proposed_by_member_id);
create unique index if not exists caleris_driver_renewal_rounds_one_pending_idx
  on public.caleris_driver_renewal_negotiation_rounds(renewal_offer_id)
  where response='pending';
create unique index if not exists caleris_driver_renewal_offers_one_active_per_driver_idx
  on public.caleris_driver_renewal_offers(member_id)
  where status in ('offered','negotiating');
create unique index if not exists caleris_driver_contract_requests_one_active_per_driver_idx
  on public.caleris_driver_contract_requests(member_id)
  where status in ('pending','offer_sent');

alter table public.caleris_driver_renewal_negotiation_rounds enable row level security;
revoke all on public.caleris_driver_renewal_negotiation_rounds from anon,authenticated;
grant select on public.caleris_driver_renewal_negotiation_rounds to authenticated;
drop policy if exists "Renewal negotiation parties read proposal rounds" on public.caleris_driver_renewal_negotiation_rounds;
create policy "Renewal negotiation parties read proposal rounds"
on public.caleris_driver_renewal_negotiation_rounds for select to authenticated
using (
  exists (
    select 1 from public.caleris_driver_renewal_offers o
    join public.profiles p on p.user_id=(select auth.uid())
    join public.members actor on actor.id=p.member_id
    where o.id=caleris_driver_renewal_negotiation_rounds.renewal_offer_id
      and (actor.id=o.member_id or (actor.role='Owner' and actor.team_id=o.team_id))
  )
  or exists(select 1 from public.site_admins a where a.user_id=(select auth.uid()))
);

create or replace function private.seed_driver_renewal_negotiation_round()
returns trigger
language plpgsql
security definer
set search_path=''
as $function$
declare v_proposer uuid;
begin
  select p.member_id into v_proposer
  from public.profiles p
  where p.user_id=new.created_by;
  if v_proposer is null then
    raise exception 'Pembuat penawaran renewal tidak terhubung ke member CALERIS.';
  end if;
  insert into public.caleris_driver_renewal_negotiation_rounds(
    renewal_offer_id,proposed_by_member_id,annual_salary,duration_seasons,note,response
  ) values (
    new.id,v_proposer,round(new.proposed_salary,2),new.duration_seasons,
    nullif(trim(new.offer_note),''),case when new.status='accepted' then 'accepted'
      when new.status='rejected' then 'rejected' else 'pending' end
  );
  return new;
end;
$function$;
drop trigger if exists caleris_seed_driver_renewal_round on public.caleris_driver_renewal_offers;
create trigger caleris_seed_driver_renewal_round
after insert on public.caleris_driver_renewal_offers
for each row execute function private.seed_driver_renewal_negotiation_round();

-- Preserve the original offer as round one for existing negotiations.
insert into public.caleris_driver_renewal_negotiation_rounds(
  renewal_offer_id,proposed_by_member_id,annual_salary,duration_seasons,note,response,created_at
)
select o.id,p.member_id,round(o.proposed_salary,2),o.duration_seasons,
  nullif(trim(o.offer_note),''),case when o.status='accepted' then 'accepted'
    when o.status in ('rejected','withdrawn') then 'rejected' else 'pending' end,o.created_at
from public.caleris_driver_renewal_offers o
join public.profiles p on p.user_id=o.created_by
where not exists(
  select 1 from public.caleris_driver_renewal_negotiation_rounds r where r.renewal_offer_id=o.id
);

create or replace function private.apply_driver_renewal_contract_terms(
  p_member_id uuid,
  p_team_id uuid,
  p_first_season_id uuid,
  p_annual_salary numeric,
  p_duration_seasons integer,
  p_created_by uuid
) returns jsonb
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_driver public.members%rowtype;
  v_first public.license_seasons%rowtype;
  v_min numeric;
  v_max numeric;
  v_season record;
  v_count integer:=0;
  v_contract_id uuid;
  v_term_id uuid;
  v_rows integer;
begin
  if p_duration_seasons is null or p_duration_seasons not between 1 and 5 then
    raise exception 'Durasi kontrak harus 1 sampai 5 season.';
  end if;
  if p_annual_salary is null or p_annual_salary<=0 or p_annual_salary<>round(p_annual_salary,2) then
    raise exception 'Gaji tahunan tidak valid.';
  end if;
  select * into v_driver from public.members
  where id=p_member_id and role='Driver' and team_id=p_team_id;
  if not found then raise exception 'Driver tidak lagi terdaftar pada tim yang mengajukan renewal.'; end if;
  select salary_min_eur,salary_max_eur into v_min,v_max
  from public.caleris_driver_salary_bands
  where lower(license_label)=lower(case when upper(v_driver.license)='A' then 'Super License' else v_driver.license end);
  if v_min is null or p_annual_salary<v_min or p_annual_salary>v_max then
    raise exception 'Gaji harus berada dalam salary band lisensi Driver.';
  end if;
  select * into v_first from public.license_seasons
  where id=p_first_season_id and status in ('draft','active');
  if not found then raise exception 'Season pertama renewal tidak tersedia.'; end if;
  if (select count(*) from (
    select id from public.license_seasons
    where starts_on>=v_first.starts_on and status in ('draft','active')
    order by starts_on limit p_duration_seasons
  ) available)<p_duration_seasons then
    raise exception 'Season belum tersedia untuk memenuhi seluruh durasi kontrak.';
  end if;
  if exists(
    select 1 from public.economy_driver_contracts c
    join public.license_seasons s on s.id=c.season_id
    where c.member_id=p_member_id and c.status in ('active','pending_registration','suspended')
      and s.starts_on>=v_first.starts_on
      and s.id in (select id from public.license_seasons
        where starts_on>=v_first.starts_on and status in ('draft','active')
        order by starts_on limit p_duration_seasons)
  ) then
    raise exception 'Driver sudah memiliki kontrak pada salah satu season renewal.';
  end if;

  insert into public.caleris_driver_contract_terms(
    first_season_id,team_id,member_id,annual_salary,duration_seasons,created_by
  ) values (
    p_first_season_id,p_team_id,p_member_id,p_annual_salary,p_duration_seasons,p_created_by
  ) returning id into v_term_id;

  for v_season in
    select id from public.license_seasons
    where starts_on>=v_first.starts_on and status in ('draft','active')
    order by starts_on limit p_duration_seasons
  loop
    insert into public.economy_driver_contracts(
      season_id,team_id,member_id,annual_salary,status,created_by
    ) values (
      v_season.id,p_team_id,p_member_id,p_annual_salary,'active',p_created_by
    ) on conflict(season_id,member_id) do nothing
    returning id into v_contract_id;
    get diagnostics v_rows=row_count;
    if v_rows=0 then
      raise exception 'Kontrak season sudah tercatat. Renewal dibatalkan agar data lama tidak tertimpa.';
    end if;
    v_count:=v_count+1;
  end loop;
  return jsonb_build_object('term_id',v_term_id,'first_season_id',p_first_season_id,
    'duration_seasons',v_count,'annual_salary',p_annual_salary);
end;
$function$;

create or replace function public.team_owner_accept_driver_contract_request(
  p_request_id uuid,
  p_response_note text default null
) returns jsonb
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_actor public.members%rowtype;
  v_request public.caleris_driver_contract_requests%rowtype;
  v_active public.license_seasons%rowtype;
  v_first_season_id uuid;
  v_result jsonb;
begin
  if (select auth.uid()) is null then raise exception 'Authentication required.'; end if;
  if length(coalesce(p_response_note,''))>1000 then raise exception 'Catatan maksimal 1000 karakter.'; end if;
  select m.* into v_actor from public.profiles p join public.members m on m.id=p.member_id
  where p.user_id=(select auth.uid());
  if not found or v_actor.role<>'Owner' or v_actor.team_id is null then
    raise exception 'Hanya Team Owner yang dapat menyetujui pengajuan renewal.';
  end if;
  select * into v_request from public.caleris_driver_contract_requests
  where id=p_request_id and team_id=v_actor.team_id and status='pending'
  for update;
  if not found then raise exception 'Pengajuan tidak tersedia atau sudah diproses.'; end if;
  select * into v_active from public.license_seasons
  where status='active' order by starts_on desc limit 1;
  if not found then raise exception 'Tidak ada season aktif untuk menyetujui renewal.'; end if;
  select id into v_first_season_id from public.license_seasons
  where starts_on>v_active.starts_on and status in ('draft','active')
  order by starts_on limit 1;
  if v_first_season_id is null then raise exception 'Season berikutnya belum tersedia.'; end if;
  v_result:=private.apply_driver_renewal_contract_terms(
    v_request.member_id,v_request.team_id,v_first_season_id,
    v_request.requested_salary,v_request.requested_duration_seasons,(select auth.uid())
  );
  update public.caleris_driver_contract_requests
  set status='accepted',owner_response_note=nullif(trim(p_response_note),''),
    reviewed_by=(select auth.uid()),reviewed_at=now(),updated_at=now()
  where id=v_request.id;
  return jsonb_build_object('status','accepted','request_id',v_request.id)||v_result;
end;
$function$;

create or replace function public.member_respond_driver_renewal_offer(
  p_offer_id uuid,
  p_action text,
  p_proposed_salary numeric default null,
  p_duration_seasons integer default null,
  p_note text default null
) returns jsonb
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_actor public.members%rowtype;
  v_offer public.caleris_driver_renewal_offers%rowtype;
  v_last public.caleris_driver_renewal_negotiation_rounds%rowtype;
  v_new_round uuid;
  v_agreement jsonb;
begin
  if (select auth.uid()) is null then raise exception 'Authentication required.'; end if;
  if p_action is null or p_action not in ('accept','reject','counter') then raise exception 'Aksi negosiasi tidak valid.'; end if;
  if length(coalesce(p_note,''))>1000 then raise exception 'Catatan maksimal 1000 karakter.'; end if;
  select m.* into v_actor from public.profiles p join public.members m on m.id=p.member_id
  where p.user_id=(select auth.uid());
  if not found or v_actor.role not in ('Driver','Owner') then
    raise exception 'Akun bukan pihak yang dapat merespons renewal.';
  end if;
  select * into v_offer from public.caleris_driver_renewal_offers
  where id=p_offer_id for update;
  if not found or v_offer.status not in ('offered','negotiating') then
    raise exception 'Negosiasi renewal tidak lagi aktif.';
  end if;
  if not (
    (v_actor.role='Driver' and v_actor.id=v_offer.member_id and v_actor.team_id=v_offer.team_id)
    or (v_actor.role='Owner' and v_actor.team_id=v_offer.team_id)
  ) then
    raise exception 'Akun kamu bukan pihak dalam negosiasi renewal ini.';
  end if;
  select * into v_last from public.caleris_driver_renewal_negotiation_rounds
  where renewal_offer_id=v_offer.id and response='pending'
  order by created_at desc,id desc limit 1 for update;
  if not found then raise exception 'Tidak ada proposal aktif untuk direspons.'; end if;
  if v_last.proposed_by_member_id=v_actor.id then
    raise exception 'Tunggu pihak lain merespons proposal terakhir.';
  end if;

  if p_action='counter' then
    if p_duration_seasons not between 1 and 5 then raise exception 'Durasi kontrak harus 1 sampai 5 season.'; end if;
    if p_proposed_salary is null or p_proposed_salary<=0 or p_proposed_salary<>round(p_proposed_salary,2) then
      raise exception 'Gaji counter-offer tidak valid.';
    end if;
    if length(coalesce(p_note,''))>1000 then raise exception 'Catatan maksimal 1000 karakter.'; end if;
    if not exists(
      select 1 from public.members m join public.caleris_driver_salary_bands b
        on lower(b.license_label)=lower(case when upper(m.license)='A' then 'Super License' else m.license end)
      where m.id=v_offer.member_id and p_proposed_salary between b.salary_min_eur and b.salary_max_eur
    ) then raise exception 'Gaji counter-offer harus berada dalam salary band lisensi Driver.'; end if;
    update public.caleris_driver_renewal_negotiation_rounds
    set response='countered' where id=v_last.id;
    insert into public.caleris_driver_renewal_negotiation_rounds(
      renewal_offer_id,proposed_by_member_id,annual_salary,duration_seasons,note
    ) values (
      v_offer.id,v_actor.id,round(p_proposed_salary,2),p_duration_seasons,nullif(trim(p_note),'')
    ) returning id into v_new_round;
    update public.caleris_driver_renewal_offers
    set status='negotiating',updated_at=now() where id=v_offer.id;
    return jsonb_build_object('status','negotiating','round_id',v_new_round,
      'annual_salary',round(p_proposed_salary,2),'duration_seasons',p_duration_seasons);
  end if;

  if p_action='accept' then
    v_agreement:=private.apply_driver_renewal_contract_terms(
      v_offer.member_id,v_offer.team_id,v_offer.renewal_season_id,
      v_last.annual_salary,v_last.duration_seasons,(select auth.uid())
    );
  end if;
  update public.caleris_driver_renewal_negotiation_rounds
  set response=case when p_action='accept' then 'accepted' else 'rejected' end
  where id=v_last.id;
  update public.caleris_driver_renewal_offers
  set status=case when p_action='accept' then 'accepted' else 'rejected' end,
      driver_note=case when v_actor.role='Driver' then nullif(trim(p_note),'') else driver_note end,
      decided_at=now(),updated_at=now()
  where id=v_offer.id;
  update public.caleris_driver_contract_requests
  set status=case when p_action='accept' then 'accepted' else 'declined' end,
      owner_response_note=case when v_actor.role='Owner' then nullif(trim(p_note),'') else owner_response_note end,
      reviewed_by=case when v_actor.role='Owner' then (select auth.uid()) else reviewed_by end,
      reviewed_at=case when v_actor.role='Owner' then now() else reviewed_at end,
      updated_at=now()
  where renewal_offer_id=v_offer.id and status='offer_sent';
  return jsonb_build_object('offer_id',v_offer.id,'status',case when p_action='accept' then 'accepted' else 'rejected' end)
    ||coalesce(v_agreement,'{}'::jsonb);
end;
$function$;

create or replace function public.member_decide_driver_renewal(
  p_offer_id uuid,
  p_accept boolean,
  p_driver_note text default null
) returns jsonb
language plpgsql
security definer
set search_path=''
as $function$
begin
  return public.member_respond_driver_renewal_offer(
    p_offer_id,case when p_accept then 'accept' else 'reject' end,null,null,p_driver_note
  );
end;
$function$;

revoke all on function private.seed_driver_renewal_negotiation_round() from public,anon,authenticated;
revoke all on function private.apply_driver_renewal_contract_terms(uuid,uuid,uuid,numeric,integer,uuid) from public,anon,authenticated;
revoke all on function public.team_owner_accept_driver_contract_request(uuid,text) from public,anon;
revoke all on function public.member_respond_driver_renewal_offer(uuid,text,numeric,integer,text) from public,anon;
revoke all on function public.member_decide_driver_renewal(uuid,boolean,text) from public,anon;
grant execute on function public.team_owner_accept_driver_contract_request(uuid,text) to authenticated;
grant execute on function public.member_respond_driver_renewal_offer(uuid,text,numeric,integer,text) to authenticated;
grant execute on function public.member_decide_driver_renewal(uuid,boolean,text) to authenticated;
