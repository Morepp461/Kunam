-- Keep the Driver's initiating request as the first immutable proposal in the same thread.
create or replace function private.seed_driver_renewal_request_round()
returns trigger
language plpgsql
security definer
set search_path=''
as $function$
begin
  if old.renewal_offer_id is not null or new.renewal_offer_id is null or new.status<>'offer_sent' then
    return new;
  end if;
  insert into public.caleris_driver_renewal_negotiation_rounds(
    renewal_offer_id,proposed_by_member_id,annual_salary,duration_seasons,note,response,created_at
  )
  select new.renewal_offer_id,new.member_id,round(new.requested_salary,2),
    new.requested_duration_seasons,nullif(trim(new.request_note),''),'countered',new.created_at
  where not exists(
    select 1 from public.caleris_driver_renewal_negotiation_rounds r
    where r.renewal_offer_id=new.renewal_offer_id and r.proposed_by_member_id=new.member_id
      and r.created_at=new.created_at
  );
  return new;
end;
$function$;
drop trigger if exists caleris_seed_driver_renewal_request_round on public.caleris_driver_contract_requests;
create trigger caleris_seed_driver_renewal_request_round
after update of renewal_offer_id on public.caleris_driver_contract_requests
for each row
when (old.renewal_offer_id is distinct from new.renewal_offer_id and new.renewal_offer_id is not null)
execute function private.seed_driver_renewal_request_round();

insert into public.caleris_driver_renewal_negotiation_rounds(
  renewal_offer_id,proposed_by_member_id,annual_salary,duration_seasons,note,response,created_at
)
select r.renewal_offer_id,r.member_id,round(r.requested_salary,2),r.requested_duration_seasons,
  nullif(trim(r.request_note),''),'countered',r.created_at
from public.caleris_driver_contract_requests r
where r.status='offer_sent' and r.renewal_offer_id is not null
  and not exists(
    select 1 from public.caleris_driver_renewal_negotiation_rounds n
    where n.renewal_offer_id=r.renewal_offer_id and n.proposed_by_member_id=r.member_id
      and n.created_at=r.created_at
  );
revoke all on function private.seed_driver_renewal_request_round() from public,anon,authenticated;
