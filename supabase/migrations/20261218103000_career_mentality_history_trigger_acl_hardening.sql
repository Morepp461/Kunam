-- Match the verified Testing ACL for the active Career Mentality trigger helper.
-- The trigger continues to invoke this function internally; API roles must not execute it directly.
begin;

revoke all on function private.caleris_driver_mentality_history_event_trigger()
  from public, anon, authenticated;

commit;
