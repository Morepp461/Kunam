begin;

-- Cash Loan is retired. Driver Loan remains a separate engine and is not touched.
-- Keep empty legacy tables for audit compatibility; block every API-facing entry point.
revoke all on function public.member_cash_loan_preview(uuid) from public,anon,authenticated,service_role;
revoke all on function public.member_team_cash_loan_preview(uuid) from public,anon,authenticated,service_role;
revoke all on function public.member_apply_cash_loan(uuid,numeric,integer) from public,anon,authenticated,service_role;
revoke all on function public.member_apply_team_cash_loan(uuid,numeric,integer) from public,anon,authenticated,service_role;

-- Retire internal cash-loan settlement entry point. The wrapper remains callable by
-- existing round/payroll orchestration but can no longer post repayments.
create or replace function private.process_cash_loan_repayments(p_period_id uuid,p_actor_id uuid)
returns jsonb
language sql
security definer
set search_path=''
as $function$
  select jsonb_build_object('paid',0,'overdue',0,'status','retired','period_id',p_period_id);
$function$;
revoke all on function private.process_cash_loan_repayments(uuid,uuid) from public,anon,authenticated,service_role;

-- Owner reputation must not depend on the retired Cash Loan balance/debt tables.
-- Keep the historical metric neutral until unified User Reputation replaces this signal.
create or replace function private.caleris_owner_financial_health_score(p_team_id uuid)
returns integer
language sql
stable
security definer
set search_path=''
as $function$
  select 50;
$function$;
revoke all on function private.caleris_owner_financial_health_score(uuid) from public,anon,authenticated,service_role;

-- Legacy Cash Loan records are retained for audit only; no client/API role may access them.
revoke all on public.economy_cash_loans,
  public.economy_cash_loan_installments,
  public.economy_cash_loan_interest_rates
from public,anon,authenticated,service_role;

commit;
