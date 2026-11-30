begin;
grant select on public.caleris_user_reputation to service_role;
grant select on public.caleris_team_reputation to service_role;
grant select on public.caleris_fan_populations to service_role;
commit;