-- Confirmed Testing fixture Teams are historical-only after AI population.
-- Keep canonical Teams, Drivers, contracts, and all historic competition rows intact.
-- Removing the current division assignment prevents them from entering future season rosters/capacity.
UPDATE public.teams t
SET division_key = NULL,
    takeover_listed = false
FROM public.caleris_ai_fixture_archives a
WHERE a.team_id = t.id
  AND (t.division_key IS NOT NULL OR t.takeover_listed IS DISTINCT FROM false);
