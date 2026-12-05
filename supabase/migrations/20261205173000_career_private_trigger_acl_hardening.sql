-- Trigger-only identity snapshot function must never be directly executable by API roles.
begin;

revoke all on function private.snapshot_season_standing_identity() from public,anon,authenticated;
revoke all on function private.caleris_rivalry_round_completed_trigger() from public,anon,authenticated;
revoke all on function private.caleris_rivalry_season_finalization_trigger() from public,anon,authenticated;
revoke all on function private.caleris_rivalry_team_inactive_trigger() from public,anon,authenticated;
revoke all on function private.caleris_initialize_driver_mentality() from public,anon,authenticated;

commit;
