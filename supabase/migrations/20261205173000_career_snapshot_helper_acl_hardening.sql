-- Trigger-only historical identity helper must not be directly callable by API roles.
begin;
revoke all on function private.snapshot_season_standing_identity() from public,anon,authenticated;
commit;
