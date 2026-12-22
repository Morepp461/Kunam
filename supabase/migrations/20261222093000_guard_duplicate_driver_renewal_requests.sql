-- Prevent a Driver from opening a second renewal request while an Owner offer is still active.
create or replace function private.guard_driver_contract_request_conflicts()
returns trigger
language plpgsql
set search_path=''
as $function$
begin
  if exists(
    select 1 from public.caleris_driver_renewal_offers o
    where o.member_id=new.member_id and o.status in ('offered','negotiating')
  ) then
    raise exception 'Masih ada penawaran renewal yang menunggu keputusan.';
  end if;
  if exists(
    select 1 from public.caleris_driver_contract_requests r
    where r.member_id=new.member_id and r.status in ('pending','offer_sent')
  ) then
    raise exception 'Masih ada pengajuan renewal yang belum selesai.';
  end if;
  return new;
end;
$function$;
drop trigger if exists caleris_guard_driver_contract_request_conflicts on public.caleris_driver_contract_requests;
create trigger caleris_guard_driver_contract_request_conflicts
before insert on public.caleris_driver_contract_requests
for each row execute function private.guard_driver_contract_request_conflicts();
revoke all on function private.guard_driver_contract_request_conflicts() from public,anon,authenticated;
