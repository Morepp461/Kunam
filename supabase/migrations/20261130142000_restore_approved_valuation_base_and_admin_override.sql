begin;

create or replace function private.team_division_base_valuation(p_division_key text)
returns numeric(20,2)
language plpgsql
stable
security definer
set search_path=''
as $function$
declare v_key text:=lower(coalesce(p_division_key,'')); v_tier integer;
begin
  if v_key='premio' then return 120000000;
  elsif v_key='zwei' then return 45000000;
  end if;
  select 2+ranked.tier_offset into v_tier
  from (
    select division_key,row_number() over(order by first_created,division_key)::integer tier_offset
    from (
      select lower(division_key) division_key,min(created_at) first_created
      from public.license_season_divisions
      where lower(division_key) not in ('premio','zwei')
      group by lower(division_key)
    ) d
  ) ranked where ranked.division_key=v_key;
  if v_tier is null then
    select 3+count(distinct lower(division_key)) into v_tier
    from public.license_season_divisions
    where lower(division_key) not in ('premio','zwei');
  end if;
  return greatest(0,140000000-(20000000*greatest(v_tier,1)));
end
$function$;

-- Correct the current default base for Zwei. Existing valuation snapshots stay immutable.
update public.teams
set base_valuation=45000000
where lower(coalesce(division_key,''))='zwei'
  and base_valuation=100000000;

-- Recalculation respects an Admin's saved per-team base valuation instead of resetting it.
create or replace function public.admin_recalculate_team_valuation(p_team_id uuid,p_notes text default null)
returns jsonb
language plpgsql
security definer
set search_path='public','private'
as $function$
declare v_admin boolean;v_base numeric(20,2);v_key text;
begin
  select exists(select 1 from public.site_admins a where a.user_id=auth.uid()) into v_admin;
  if not v_admin then raise exception 'Admin access required';end if;
  select division_key,base_valuation into v_key,v_base
  from public.teams where id=p_team_id for update;
  if not found then raise exception 'Team not found';end if;
  v_base:=coalesce(v_base,private.team_division_base_valuation(v_key));
  update public.teams set base_valuation=v_base where id=p_team_id;
  return public.admin_assess_team_valuation(p_team_id,v_base,p_notes);
end
$function$;
revoke all on function public.admin_recalculate_team_valuation(uuid,text) from public,anon;
grant execute on function public.admin_recalculate_team_valuation(uuid,text) to authenticated;

commit;
