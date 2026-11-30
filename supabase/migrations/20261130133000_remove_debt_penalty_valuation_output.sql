begin;

-- Debt and overdue penalties are retired from all new valuation snapshots.
-- Existing snapshots remain immutable for historical audit.
create or replace function private.caleris_strip_retired_valuation_penalties()
returns trigger
language plpgsql
security definer
set search_path=''
as $function$
begin
  new.debt_penalty:=0;
  new.overdue_penalty:=0;
  if new.score_breakdown is not null then
    new.score_breakdown:=new.score_breakdown-'active_team_debt'-'overdue_installments';
  end if;
  return new;
end;
$function$;
revoke all on function private.caleris_strip_retired_valuation_penalties() from public,anon,authenticated,service_role;

drop trigger if exists trg_caleris_strip_retired_valuation_penalties on public.caleris_team_valuations;
create trigger trg_caleris_strip_retired_valuation_penalties
before insert on public.caleris_team_valuations
for each row execute function private.caleris_strip_retired_valuation_penalties();

commit;
