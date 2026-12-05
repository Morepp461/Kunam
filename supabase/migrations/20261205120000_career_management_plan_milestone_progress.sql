-- Expose existing plan/objective milestones in the authenticated dashboard and
-- provide an owner-scoped manual completion toggle for management-plan milestones.
-- Additive only: no existing columns or source-of-truth workflows are replaced.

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
      SELECT to_jsonb(x)
      FROM public.caleris_driver_mentality_states x
      WHERE x.member_id = v_member.id
    ),
    'personality', (
      SELECT to_jsonb(x)
      FROM public.caleris_driver_personality_profiles x
      WHERE x.member_id = v_member.id
    ),
    'rating', (
      SELECT to_jsonb(x)
      FROM public.caleris_driver_ratings x
      WHERE x.member_id = v_member.id
    ),
    'objectives', coalesce((
      SELECT jsonb_agg(
        to_jsonb(o) || jsonb_build_object(
          'milestones', coalesce((
            SELECT jsonb_agg(to_jsonb(m) ORDER BY m.created_at)
            FROM public.caleris_career_objective_milestones m
            WHERE m.objective_id = o.id
          ), '[]'::jsonb)
        )
        ORDER BY o.deadline
      )
      FROM public.caleris_career_objectives o
      WHERE o.owner_member_id = v_member.id
    ), '[]'::jsonb),
    'plans', coalesce((
      SELECT jsonb_agg(
        to_jsonb(p) || jsonb_build_object(
          'milestones', coalesce((
            SELECT jsonb_agg(to_jsonb(m) ORDER BY m.created_at)
            FROM public.caleris_management_plan_milestones m
            WHERE m.plan_id = p.id
          ), '[]'::jsonb)
        )
        ORDER BY p.deadline
      )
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
      SELECT jsonb_agg(to_jsonb(r) ORDER BY r.created_at DESC)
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

CREATE OR REPLACE FUNCTION public.caleris_update_management_plan_milestone(
  p_milestone_id uuid,
  p_completed boolean,
  p_note text DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_user uuid := (select auth.uid());
  v_member_id uuid;
  v_plan public.caleris_management_plans%rowtype;
  v_milestone public.caleris_management_plan_milestones%rowtype;
  v_before jsonb;
  v_after jsonb;
BEGIN
  IF v_user IS NULL THEN
    RAISE EXCEPTION 'Authentication required.';
  END IF;
  IF p_completed IS NULL THEN
    RAISE EXCEPTION 'Milestone completion state is required.';
  END IF;
  IF length(coalesce(p_note, '')) > 1000 THEN
    RAISE EXCEPTION 'Milestone note is too long.';
  END IF;

  SELECT m.id INTO v_member_id
  FROM public.profiles p
  JOIN public.members m ON m.id = p.member_id
  WHERE p.user_id = v_user;

  IF v_member_id IS NULL THEN
    RAISE EXCEPTION 'Member profile not found.';
  END IF;

  SELECT p.* INTO v_plan
  FROM public.caleris_management_plans p
  JOIN public.caleris_management_plan_milestones m ON m.plan_id = p.id
  WHERE m.id = p_milestone_id
    AND p.owner_member_id = v_member_id
    AND p.status NOT IN ('completed', 'failed', 'cancelled')
  FOR UPDATE OF p;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Active plan milestone not found.';
  END IF;

  SELECT m.* INTO v_milestone
  FROM public.caleris_management_plan_milestones m
  WHERE m.id = p_milestone_id
    AND m.plan_id = v_plan.id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Plan milestone not found.';
  END IF;

  v_before := to_jsonb(v_milestone);

  UPDATE public.caleris_management_plan_milestones
  SET status = CASE WHEN p_completed THEN 'completed' ELSE 'not_started' END,
      completed_at = CASE WHEN p_completed THEN now() ELSE NULL END,
      progress_snapshot = coalesce(progress_snapshot, '{}'::jsonb)
        || jsonb_strip_nulls(jsonb_build_object(
          'manual_note', nullif(trim(coalesce(p_note, '')), ''),
          'updated_at', now()
        ))
  WHERE id = p_milestone_id;

  SELECT to_jsonb(m) INTO v_after
  FROM public.caleris_management_plan_milestones m
  WHERE m.id = p_milestone_id;

  INSERT INTO public.caleris_career_management_audit(
    actor_user_id, actor_member_id, entity_type, entity_id, action, before_state, after_state
  )
  VALUES (
    v_user,
    v_member_id,
    'management_plan_milestone',
    p_milestone_id,
    CASE WHEN p_completed THEN 'completed' ELSE 'reopened' END,
    v_before,
    v_after
  );
END;
$function$;

REVOKE ALL ON FUNCTION public.caleris_get_career_management_dashboard() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.caleris_get_career_management_dashboard() TO authenticated;
REVOKE ALL ON FUNCTION public.caleris_update_management_plan_milestone(uuid, boolean, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.caleris_update_management_plan_milestone(uuid, boolean, text) TO authenticated;
