-- Remove an unreferenced Testing-only Mentality trigger function left by an earlier manual experiment.
-- It is not attached to a trigger, has no dependent objects, and is absent from Production.
-- Mentality updates remain driven by the canonical Career History event trigger.
begin;

drop function if exists private.caleris_driver_mentality_final_standing_trigger();

commit;
