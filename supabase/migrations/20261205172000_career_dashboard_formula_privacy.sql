-- Expose only player-safe values from Mentality, Driver Rating, and Rivalry dashboard payloads.
-- Internal algorithm versions and component-level formula data remain server-side.
begin;

-- Fix the Owner dashboard payload so every field consumed by CareerManagement.tsx is present.
-- This is additive and does not change any existing table or source-of-truth workflow.
CREATE OR REPLACE FUNCTION public.caleris_get_career_management_dashboard()
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_user uuid := (select auth.uid());
  v_member public.members%rowtype;
  v_team_id uuid;
  v_result jsonb;
BEGIN
  IF v_user IS NULL THEN
    RAISE EXCEPTION 'Authentication required.';
  END IF;

  SELECT m.* INTO v_member
  FROM public.profiles p
  JOIN public.members m ON m.id = p.member_id
  WHERE p.user_id = v_user;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Member profile not found.';
  END IF;

  IF v_member.role = 'Owner' THEN
    SELECT t.team_id INTO v_team_id
    FROM public.caleris_team_owner_tenures t
    WHERE t.owner_member_id = v_member.id
      AND t.ended_at IS NULL
    ORDER BY t.started_at DESC
    LIMIT 1;
  ELSIF v_member.role = 'Driver' THEN
    v_team_id := v_member.team_id;
  END IF;

  SELECT jsonb_build_object(
    'identity', jsonb_build_object(
      'member_id', v_member.id,
      'role', v_member.role,
      'team_id', v_team_id,
      'character_name', v_member.character_name
    ),
    'mentality', (
      SELECT jsonb_build_object(
        'member_id',x.member_id,
        'category_scores',x.category_scores,
        'overall_score',x.overall_score,
        'evaluated_at',x.evaluated_at,
        'updated_at',x.updated_at
      )
      FROM public.caleris_driver_mentality_states x
      WHERE x.member_id = v_member.id
    ),
    'personality', (
      SELECT to_jsonb(x)
      FROM public.caleris_driver_personality_profiles x
      WHERE x.member_id = v_member.id
    ),
    'rating', (
      SELECT jsonb_build_object(
        'member_id',x.member_id,
        'overall_rating',x.overall_rating,
        'division_key',x.division_key,
        'sample_count',x.sample_count,
        'calculated_at',x.calculated_at
      )
      FROM public.caleris_driver_ratings x
      WHERE x.member_id = v_member.id
    ),
    'objectives', coalesce((
      SELECT jsonb_agg(to_jsonb(o) ORDER BY o.deadline)
      FROM public.caleris_career_objectives o
      WHERE o.owner_member_id = v_member.id
    ), '[]'::jsonb),
    'plans', coalesce((
      SELECT jsonb_agg(to_jsonb(p) ORDER BY p.deadline)
      FROM public.caleris_management_plans p
      WHERE p.owner_member_id = v_member.id
    ), '[]'::jsonb),
    'scouting', CASE
      WHEN v_member.role = 'Owner' AND v_team_id IS NOT NULL THEN coalesce((
        SELECT jsonb_agg(to_jsonb(s) ORDER BY s.requested_at DESC)
        FROM public.caleris_driver_scouting_reports s
        WHERE s.team_id = v_team_id
      ), '[]'::jsonb)
      ELSE '[]'::jsonb
    END,
    'rivalries', coalesce((
      SELECT jsonb_agg(
        jsonb_build_object(
          'id',r.id,
          'rivalry_type',r.rivalry_type,
          'season_id',r.season_id,
          'status',r.status,
          'intensity',r.intensity,
          'started_at',r.started_at,
          'ended_at',r.ended_at,
          'evaluated_at',r.evaluated_at,
          'statistics',jsonb_strip_nulls(jsonb_build_object(
            'score',r.statistics->'score',
            'source',r.statistics->'source',
            'encounters',r.statistics->'encounters',
            'division_key',r.statistics->'division_key',
            'rolling_window_rounds',r.statistics->'rolling_window_rounds'
          )),
          'created_at',r.created_at,
          'updated_at',r.updated_at
        ) ORDER BY r.created_at DESC
      )
      FROM public.caleris_rivalries r
      WHERE EXISTS (
        SELECT 1
        FROM public.caleris_rivalry_participants p
        WHERE p.rivalry_id = r.id
          AND (p.member_id = v_member.id OR (v_team_id IS NOT NULL AND p.team_id = v_team_id))
      )
    ), '[]'::jsonb),
    'rivalry_participants', coalesce((
      SELECT jsonb_agg(to_jsonb(p) ORDER BY p.created_at)
      FROM public.caleris_rivalry_participants p
      JOIN public.caleris_rivalries r ON r.id = p.rivalry_id
      WHERE EXISTS (
        SELECT 1
        FROM public.caleris_rivalry_participants mine
        WHERE mine.rivalry_id = r.id
          AND (mine.member_id = v_member.id OR (v_team_id IS NOT NULL AND mine.team_id = v_team_id))
      )
    ), '[]'::jsonb),
    'career_history', coalesce((
      SELECT jsonb_agg(to_jsonb(h) ORDER BY h.occurred_at DESC)
      FROM (
        SELECT *
        FROM public.caleris_career_history_events h
        WHERE h.member_id = v_member.id
        ORDER BY h.occurred_at DESC
        LIMIT 100
      ) h
    ), '[]'::jsonb),
    'team_history', CASE
      WHEN v_member.role = 'Owner' AND v_team_id IS NOT NULL THEN coalesce((
        SELECT jsonb_agg(to_jsonb(h) ORDER BY h.occurred_at DESC)
        FROM (
          SELECT *
          FROM public.caleris_team_history_events h
          WHERE h.team_id = v_team_id
            AND h.visibility IN ('team', 'public')
          ORDER BY h.occurred_at DESC
          LIMIT 100
        ) h
      ), '[]'::jsonb)
      ELSE '[]'::jsonb
    END,
    'livery_revisions', CASE
      WHEN v_member.role = 'Owner' AND v_team_id IS NOT NULL THEN coalesce((
        SELECT jsonb_agg(to_jsonb(l) ORDER BY l.revision_number DESC)
        FROM (
          SELECT id, team_id, revision_number, updated_by, source_updated_at, created_at
          FROM public.caleris_team_livery_revisions
          WHERE team_id = v_team_id
          ORDER BY revision_number DESC
          LIMIT 50
        ) l
      ), '[]'::jsonb)
      ELSE '[]'::jsonb
    END,
    'active_objective_count', (
      SELECT count(*)
      FROM public.caleris_career_objectives o
      WHERE o.owner_member_id = v_member.id
        AND o.status = 'active'
    ),
    'active_plan_count', (
      SELECT count(*)
      FROM public.caleris_management_plans p
      WHERE p.owner_member_id = v_member.id
        AND p.status NOT IN ('completed', 'failed', 'cancelled')
    ),
    'active_scouting_count', CASE
      WHEN v_member.role = 'Owner' AND v_team_id IS NOT NULL THEN (
        SELECT count(*)
        FROM public.caleris_driver_scouting_reports s
        WHERE s.team_id = v_team_id
          AND s.status IN ('pending', 'in_progress')
      )
      ELSE 0
    END
  ) INTO v_result;

  RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION public.caleris_get_career_management_dashboard() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.caleris_get_career_management_dashboard() TO authenticated;


commit;
