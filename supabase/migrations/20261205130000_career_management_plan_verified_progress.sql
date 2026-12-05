-- Enforce the approved manual-progress contract for Career Management Plans.
-- Manual updates are self-reported; users cannot complete or fail a plan themselves.
CREATE OR REPLACE FUNCTION public.caleris_update_management_plan_progress(
  p_plan_id uuid,
  p_status text,
  p_progress_snapshot jsonb,
  p_evaluation_note text DEFAULT NULL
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
  v_before jsonb;
  v_progress numeric;
  v_expected numeric;
  v_status text;
  v_snapshot jsonb;
BEGIN
  IF v_user IS NULL THEN RAISE EXCEPTION 'Authentication required.'; END IF;

  SELECT m.id INTO v_member_id
  FROM public.profiles p
  JOIN public.members m ON m.id = p.member_id
  WHERE p.user_id = v_user;
  IF v_member_id IS NULL THEN RAISE EXCEPTION 'Member profile not found.'; END IF;

  IF p_status IS NULL OR p_status NOT IN ('not_started', 'in_progress', 'on_track', 'at_risk') THEN
    RAISE EXCEPTION 'Plan completion and failure are system-verified states.';
  END IF;
  IF jsonb_typeof(coalesce(p_progress_snapshot, '{}'::jsonb)) <> 'object' THEN
    RAISE EXCEPTION 'Progress snapshot must be an object.';
  END IF;
  IF coalesce(p_progress_snapshot->>'progress_pct', '') !~ '^(100|[0-9]{1,2})(\\.[0-9]{1,3})?$' THEN
    RAISE EXCEPTION 'Progress must be a number from 0 to 100.';
  END IF;
  v_progress := (p_progress_snapshot->>'progress_pct')::numeric;
  IF v_progress < 0 OR v_progress > 100 THEN RAISE EXCEPTION 'Progress must be between 0 and 100.'; END IF;
  IF length(coalesce(p_evaluation_note, '')) > 1000 THEN RAISE EXCEPTION 'Evaluation note is too long.'; END IF;

  SELECT p.* INTO v_plan
  FROM public.caleris_management_plans p
  WHERE p.id = p_plan_id
    AND p.owner_member_id = v_member_id
    AND p.status NOT IN ('completed', 'failed', 'cancelled')
  FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Editable plan not found.'; END IF;

  v_expected := CASE
    WHEN v_plan.deadline <= v_plan.created_at THEN 100
    ELSE least(100::numeric, greatest(0::numeric,
      100 * extract(epoch FROM (now() - v_plan.created_at))
        / nullif(extract(epoch FROM (v_plan.deadline - v_plan.created_at)), 0)
    ))
  END;

  IF now() > v_plan.deadline + interval '7 days' AND v_progress < 100 THEN
    v_status := 'failed';
  ELSIF v_progress = 0 THEN
    v_status := 'not_started';
  ELSIF v_expected - v_progress >= 20 THEN
    v_status := 'at_risk';
  ELSIF p_status = 'in_progress' THEN
    v_status := 'in_progress';
  ELSE
    v_status := 'on_track';
  END IF;

  v_before := to_jsonb(v_plan);
  v_snapshot := coalesce(p_progress_snapshot, '{}'::jsonb)
    || jsonb_build_object(
      'progress_pct', v_progress,
      'expected_progress_pct', round(v_expected, 2),
      'source', 'self_reported',
      'self_reported', true,
      'verified', false,
      'updated_at', now()
    );

  UPDATE public.caleris_management_plans
  SET status = v_status,
      progress_snapshot = v_snapshot,
      evaluation_note = nullif(trim(coalesce(p_evaluation_note, '')), ''),
      updated_at = now(),
      completed_at = NULL
  WHERE id = p_plan_id;

  INSERT INTO public.caleris_career_management_audit(
    actor_user_id, actor_member_id, entity_type, entity_id, action, before_state, after_state
  )
  VALUES (
    v_user, v_member_id, 'management_plan', p_plan_id, 'self_reported_progress_updated',
    v_before,
    jsonb_build_object('status', v_status, 'progress_snapshot', v_snapshot, 'evaluation_note', p_evaluation_note)
  );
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
  IF v_user IS NULL THEN RAISE EXCEPTION 'Authentication required.'; END IF;
  IF p_completed IS NULL THEN RAISE EXCEPTION 'Milestone completion state is required.'; END IF;
  IF length(coalesce(p_note, '')) > 1000 THEN RAISE EXCEPTION 'Milestone note is too long.'; END IF;

  SELECT m.id INTO v_member_id
  FROM public.profiles p
  JOIN public.members m ON m.id = p.member_id
  WHERE p.user_id = v_user;
  IF v_member_id IS NULL THEN RAISE EXCEPTION 'Member profile not found.'; END IF;

  SELECT p.* INTO v_plan
  FROM public.caleris_management_plans p
  JOIN public.caleris_management_plan_milestones m ON m.plan_id = p.id
  WHERE m.id = p_milestone_id
    AND p.owner_member_id = v_member_id
    AND p.status NOT IN ('completed', 'failed', 'cancelled')
  FOR UPDATE OF p;
  IF NOT FOUND THEN RAISE EXCEPTION 'Active plan milestone not found.'; END IF;

  SELECT m.* INTO v_milestone
  FROM public.caleris_management_plan_milestones m
  WHERE m.id = p_milestone_id AND m.plan_id = v_plan.id
  FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Plan milestone not found.'; END IF;

  v_before := to_jsonb(v_milestone);
  UPDATE public.caleris_management_plan_milestones
  SET status = CASE WHEN p_completed THEN 'completed' ELSE 'not_started' END,
      completed_at = CASE WHEN p_completed THEN now() ELSE NULL END,
      progress_snapshot = coalesce(progress_snapshot, '{}'::jsonb)
        || jsonb_build_object(
          'source', 'self_reported',
          'self_reported', true,
          'verified', false,
          'manual_note', nullif(trim(coalesce(p_note, '')), ''),
          'updated_at', now()
        )
  WHERE id = p_milestone_id;

  SELECT to_jsonb(m) INTO v_after
  FROM public.caleris_management_plan_milestones m
  WHERE m.id = p_milestone_id;

  INSERT INTO public.caleris_career_management_audit(
    actor_user_id, actor_member_id, entity_type, entity_id, action, before_state, after_state
  )
  VALUES (
    v_user, v_member_id, 'management_plan_milestone', p_milestone_id,
    CASE WHEN p_completed THEN 'self_reported_completion' ELSE 'self_reported_reopened' END,
    v_before, v_after
  );
END;
$function$;

REVOKE ALL ON FUNCTION public.caleris_update_management_plan_progress(uuid, text, jsonb, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.caleris_update_management_plan_progress(uuid, text, jsonb, text) TO authenticated;
REVOKE ALL ON FUNCTION public.caleris_update_management_plan_milestone(uuid, boolean, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.caleris_update_management_plan_milestone(uuid, boolean, text) TO authenticated;
