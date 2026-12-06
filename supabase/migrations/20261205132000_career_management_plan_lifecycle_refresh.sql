-- Refresh time-based Plan lifecycle on authenticated dashboard reads.
-- This makes At Risk/Failed state transitions observable without client-side authority.
CREATE OR REPLACE FUNCTION public.caleris_refresh_management_plan_lifecycle()
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path TO '' AS $function$
DECLARE
  v_user uuid := (select auth.uid());
  v_member_id uuid;
  v_updated integer := 0;
BEGIN
  IF v_user IS NULL THEN RAISE EXCEPTION 'Authentication required.'; END IF;
  SELECT m.id INTO v_member_id FROM public.profiles p
  JOIN public.members m ON m.id = p.member_id WHERE p.user_id = v_user;
  IF v_member_id IS NULL THEN RAISE EXCEPTION 'Member profile not found.'; END IF;

  WITH evaluated AS (
    SELECT p.id,p.status AS previous_status,p.progress_snapshot,p.created_at,p.deadline,
      coalesce(nullif(p.progress_snapshot->>'progress_pct','')::numeric,0) AS progress_pct,
      least(100::numeric,greatest(0::numeric,
        100 * extract(epoch FROM (now()-p.created_at))
          / nullif(extract(epoch FROM (p.deadline-p.created_at)),0)
      )) AS expected_pct
    FROM public.caleris_management_plans p
    WHERE p.owner_member_id=v_member_id AND p.status NOT IN ('completed','failed','cancelled')
  ),
  changed AS (
    UPDATE public.caleris_management_plans p
    SET status = CASE
      WHEN e.deadline + interval '7 days' < now() AND e.progress_pct < 100 THEN 'failed'
      WHEN e.expected_pct - e.progress_pct >= 20 THEN 'at_risk'
      WHEN e.progress_pct = 0 THEN 'not_started'
      WHEN e.previous_status = 'not_started' THEN 'on_track'
      ELSE e.previous_status
    END,
    progress_snapshot = coalesce(e.progress_snapshot,'{}'::jsonb)
      || jsonb_build_object('expected_progress_pct',round(e.expected_pct,2)),
    updated_at = now()
    FROM evaluated e
    WHERE p.id=e.id
      AND p.status IS DISTINCT FROM CASE
        WHEN e.deadline + interval '7 days' < now() AND e.progress_pct < 100 THEN 'failed'
        WHEN e.expected_pct - e.progress_pct >= 20 THEN 'at_risk'
        WHEN e.progress_pct = 0 THEN 'not_started'
        WHEN e.previous_status = 'not_started' THEN 'on_track'
        ELSE e.previous_status
      END
    RETURNING p.id,e.previous_status,p.status AS next_status,p.progress_snapshot
  ),
  audited AS (
    INSERT INTO public.caleris_career_management_audit(
      actor_user_id,actor_member_id,entity_type,entity_id,action,before_state,after_state
    )
    SELECT v_user,v_member_id,'management_plan',c.id,'lifecycle_status_refreshed',
      jsonb_build_object('status',c.previous_status),
      jsonb_build_object('status',c.next_status,'progress_snapshot',c.progress_snapshot)
    FROM changed c RETURNING id
  )
  SELECT count(*) INTO v_updated FROM audited;
  RETURN jsonb_build_object('updated_count',v_updated);
END;
$function$;
REVOKE ALL ON FUNCTION public.caleris_refresh_management_plan_lifecycle() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.caleris_refresh_management_plan_lifecycle() TO authenticated;
