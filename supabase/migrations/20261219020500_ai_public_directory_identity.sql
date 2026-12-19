-- Extend existing public read models with an explicit AI identity flag.
-- All additions are trailing columns; existing columns, grants, and view consumers remain compatible.
CREATE OR REPLACE VIEW public.caleris_public_member_directory AS
 SELECT m.id, p.public_member_id, false AS is_ai
 FROM public.members m
 JOIN public.profiles p ON p.member_id=m.id
 WHERE p.public_member_id IS NOT NULL
   AND (
     EXISTS (SELECT 1 FROM public.license_final_standings s WHERE s.member_id=m.id AND s.final_position=1)
     OR EXISTS (
       SELECT 1 FROM public.caleris_race_result_entries e
       JOIN public.caleris_race_results r ON r.round_id=e.round_id
       WHERE e.member_id=m.id AND r.published_at IS NOT NULL
     )
   )
 UNION ALL
 SELECT ai.member_id, ai.public_member_id, true AS is_ai
 FROM public.caleris_ai_drivers ai
 JOIN public.members m ON m.id=ai.member_id
 WHERE m.role='Driver';

CREATE OR REPLACE VIEW public.caleris_public_race_participants AS
 SELECT m.id, m.character_name, m.team_id, (ai.member_id IS NOT NULL) AS is_ai
 FROM public.members m
 LEFT JOIN public.caleris_ai_drivers ai ON ai.member_id=m.id
 WHERE m.id IN (
   SELECT r.winner_member_id FROM public.caleris_race_results r
   WHERE r.published_at IS NOT NULL AND r.winner_member_id IS NOT NULL
   UNION
   SELECT r.pole_member_id FROM public.caleris_race_results r
   WHERE r.published_at IS NOT NULL AND r.pole_member_id IS NOT NULL
   UNION
   SELECT e.member_id FROM public.caleris_race_result_entries e
   JOIN public.caleris_race_results r ON r.round_id=e.round_id
   WHERE r.published_at IS NOT NULL AND e.member_id IS NOT NULL
 );

CREATE OR REPLACE VIEW public.caleris_public_team_profiles AS
 SELECT p.team_id, p.logo_url, p.history, p.founded_year, (ai.team_id IS NOT NULL) AS is_ai
 FROM public.caleris_team_profiles p
 LEFT JOIN public.caleris_ai_teams ai ON ai.team_id=p.team_id;

CREATE OR REPLACE VIEW public.caleris_public_final_standings AS
 SELECT s.id, s.season_division_id, s.member_id, s.final_points, s.final_position, s.updated_at,
        s.driver_name_snapshot, s.team_id_snapshot, s.team_name_snapshot,
        EXISTS (SELECT 1 FROM public.caleris_ai_drivers ai WHERE ai.member_id=s.member_id) AS is_ai,
        EXISTS (SELECT 1 FROM public.caleris_ai_teams ai WHERE ai.team_id=s.team_id_snapshot) AS team_is_ai
 FROM public.license_final_standings s
 WHERE s.final_position=1;

CREATE OR REPLACE VIEW public.caleris_public_team_final_standings AS
 SELECT s.id, s.season_division_id, s.team_id, s.final_points, s.final_position, s.updated_at, s.team_name_snapshot,
        EXISTS (SELECT 1 FROM public.caleris_ai_teams ai WHERE ai.team_id=s.team_id) AS is_ai
 FROM public.license_team_final_standings s
 WHERE s.final_position=1;
