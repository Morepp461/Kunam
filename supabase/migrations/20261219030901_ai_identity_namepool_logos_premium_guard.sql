begin;

-- Align the initial 84 AI Driver identities to the nationality -> naming-culture
-- rules in Pool_Nama_v2.docx. Names are selected only from the matching culture.
with driver_order as (
  select d.member_id,d.ai_code,d.nationality,
    row_number() over(partition by d.nationality order by d.ai_code) as country_seq
  from public.caleris_ai_drivers d
),
mapped as (
  select member_id,ai_code,nationality,
    case
      when nationality='United Kingdom' then 'english'
      when nationality='Germany' then 'german'
      when nationality='Italy' then 'italian'
      when nationality='France' then 'french'
      when nationality='Spain' then 'spanish'
      when nationality='Netherlands' then 'dutch'
      when nationality='Switzerland' and country_seq<=4 then 'german'
      when nationality='Switzerland' and country_seq=5 then 'french'
      when nationality='Switzerland' then 'italian'
      when nationality in ('Sweden','Norway') then 'nordic'
      when nationality='Japan' then 'japanese'
      when nationality in ('Australia','United States') then 'anglo'
      when nationality='Brazil' then 'brazil'
      when nationality='Indonesia' then 'indonesia'
      else null
    end as culture
  from driver_order
),
ranked as (
  select *,row_number() over(partition by culture order by ai_code) as culture_seq
  from mapped where culture is not null
),
pools(culture,first_names,last_names) as (
  values
  ('english',array['Oliver','Harry','Jack','Charlie','Thomas','George']::text[],array['Ashworth','Blackwood','Carrington','Dalton','Ellery','Fairbanks']::text[]),
  ('german',array['Lukas','Felix','Jonas','Leon','Niklas','Tobias','Florian','Matthias','Maximilian','Jannik']::text[],array['Keller','Vogel','Brandt','Hartmann','Lindner','Fischer','Neumann','Schroder','Wagner','Zimmer']::text[]),
  ('italian',array['Luca','Matteo','Andrea','Paolo','Enzo','Marco','Lorenzo']::text[],array['Bianchi','Romano','Greco','Conti','Marino','Costa','Ricci']::text[]),
  ('french',array['Lucas','Hugo','Louis','Theo','Mathis','Nathan','Clement']::text[],array['Dubois','Lefevre','Moreau','Fournier','Girard','Bonnet','Lambert']::text[]),
  ('spanish',array['Mateo','Diego','Santiago','Javier','Alejandro','Pablo']::text[],array['Navarro','Herrera','Castillo','Vargas','Morales','Ortega']::text[]),
  ('dutch',array['Daan','Bram','Sander','Sven','Joris','Thijs']::text[],array['De Vries','Janssen','Bakker','Visser','Smit','Mertens']::text[]),
  ('nordic',array['Erik','Lars','Anders','Nils','Mikael','Henrik','Oskar','Emil','Viktor','Kasper','Magnus','Jonas']::text[],array['Lindqvist','Bergstrom','Andersen','Larsen','Pedersen','Holm','Strand','Nyberg','Hansen','Olsen','Jensen','Nielsen']::text[]),
  ('japanese',array['Haruto','Ren','Sota','Yuto','Kaito','Daiki']::text[],array['Tanaka','Suzuki','Takahashi','Watanabe','Ito','Yamamoto']::text[]),
  ('anglo',array['Ethan','Mason','Logan','Jackson','Caleb','Wyatt','Hunter','Tyler','Cooper','Riley','Blake','Austin']::text[],array['Anderson','Carter','Coleman','Dawson','Ellis','Foster','Gibson','Harrison','Jenkins','Kendrick','Mitchell','Morgan']::text[]),
  ('brazil',array['Thiago','Gabriel','Matheus','Lucas','Rafael','Guilherme']::text[],array['Silva','Souza','Oliveira','Santos','Lima','Pereira']::text[]),
  ('indonesia',array['Aditya','Agus','Andika','Arif','Bagas','Bayu']::text[],array['Pratama','Wijaya','Santoso','Hidayat','Nugraha','Saputra']::text[])
)
update public.members m
set character_name = p.first_names[r.culture_seq] || ' ' || p.last_names[r.culture_seq]
from ranked r join pools p on p.culture=r.culture
where m.id=r.member_id
  and r.culture_seq<=cardinality(p.first_names)
  and r.culture_seq<=cardinality(p.last_names);

-- Persist a unique asset key per AI Team and point the public Team profile at
-- its own original vector crest. The unique index prevents asset reuse.
alter table public.caleris_ai_teams
  add column if not exists logo_asset_key text;

create unique index if not exists caleris_ai_teams_logo_asset_key_unique
  on public.caleris_ai_teams(logo_asset_key)
  where logo_asset_key is not null;

update public.caleris_ai_teams
set logo_asset_key='/assets/ai-team-logos/'||ai_code||'.svg',
    updated_at=now()
where ai_code ~ '^CM-AI-TM-(00[1-9]|0[1-2][0-9]|03[0-6])$';

update public.caleris_team_profiles tp
set logo_url=ai.logo_asset_key,updated_at=now()
from public.caleris_ai_teams ai
where tp.team_id=ai.team_id and ai.logo_asset_key is not null;

-- AI Drivers are non-account entities. Prevent direct or indirect Premium
-- entitlements/cosmetics from being attached to their member identities.
create or replace function private.guard_ai_premium_entitlement()
returns trigger
language plpgsql
security definer
set search_path=''
as $function$
begin
  if new.member_id is not null and exists(
    select 1 from public.caleris_ai_drivers ai where ai.member_id=new.member_id
  ) then
    raise exception 'AI Driver identities cannot receive Premium subscriptions or cosmetics.';
  end if;
  return new;
end;
$function$;

drop trigger if exists caleris_ai_premium_subscription_guard on public.caleris_premium_subscriptions;
create trigger caleris_ai_premium_subscription_guard
before insert or update of member_id on public.caleris_premium_subscriptions
for each row execute function private.guard_ai_premium_entitlement();

drop trigger if exists caleris_ai_premium_cosmetics_guard on public.caleris_premium_profile_cosmetics;
create trigger caleris_ai_premium_cosmetics_guard
before insert or update of member_id on public.caleris_premium_profile_cosmetics
for each row execute function private.guard_ai_premium_entitlement();

delete from public.caleris_premium_profile_cosmetics c
where exists(select 1 from public.caleris_ai_drivers ai where ai.member_id=c.member_id);

delete from public.caleris_premium_subscriptions s
where exists(select 1 from public.caleris_ai_drivers ai where ai.member_id=s.member_id);

revoke all on function private.guard_ai_premium_entitlement() from public,anon,authenticated;
grant execute on function private.guard_ai_premium_entitlement() to service_role;

commit;
