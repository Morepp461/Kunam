begin;
revoke all on function public.admin_run_ai_stage4_season_reset(uuid) from public,anon;
grant execute on function public.admin_run_ai_stage4_season_reset(uuid) to authenticated,service_role;
commit;
