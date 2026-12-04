-- Paginated, cross-tenure career/team history API.
-- Reads only the authenticated member's career events and team events for teams
-- they demonstrably belonged to through current membership, owner tenures, or
-- member-linked career history. Does not expose private team events.
CREATE OR REPLACE FUNCTION public.caleris_get_career_history_page(
  p_before_at timestamptz DEFAULT NULL,
  p_before_id uuid DEFAULT NULL,
  p_limit integer DEFAULT 50
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_user uuid := (select auth.uid());
  v_member public.members%rowtype;
  v_limit integer := greatest(1, least(coalesce(p_limit, 50), 100));
  v_result jsonb;
BEGIN
  IF v_user IS NULL THEN
    RAISE EXCEPTION 'Authentication required.';
  END IF;
  IF (p_before_at IS NULL) <> (p_before_id IS NULL) THEN
    RAISE EXCEPTION 'Both history cursor fields must be supplied together.';
  END IF;

  SELECT m.* INTO v_member
  FROM public.profiles p
  JOIN public.members m ON m.id = p.member_id
  WHERE p.user_id = v_user;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Member profile not found.';
  END IF;

  WITH allowed_teams AS (
    SELECT v_member.team_id AS team_id WHERE v_member.team_id IS NOT NULL
    UNION
    SELECT t.team_id
    FROM public.caleris_team_owner_tenures t
    WHERE t.owner_member_id = v_member.id
    UNION
    SELECT h.team_id
    FROM public.caleris_career_history_events h
    WHERE h.member_id = v_member.id AND h.team_id IS NOT NULL
  ),
  events AS (
    SELECT
      h.id,
      'career'::text AS event_scope,
      h.event_type,
      h.source_table,
      h.source_id,
      h.visibility,
      h.summary,
      h.details,
      h.occurred_at,
      h.season_id,
      h.team_id,
      t.name AS team_name
    FROM public.caleris_career_history_events h
    LEFT JOIN public.teams t ON t.id = h.team_id
    WHERE h.member_id = v_member.id
      AND h.visibility IN ('private', 'team', 'public')

    UNION ALL

    SELECT
      h.id,
      'team'::text AS event_scope,
      h.event_type,
      h.source_table,
      h.source_id,
      h.visibility,
      h.summary,
      h.details,
      h.occurred_at,
      h.season_id,
      h.team_id,
      t.name AS team_name
    FROM public.caleris_team_history_events h
    JOIN allowed_teams a ON a.team_id = h.team_id
    LEFT JOIN public.teams t ON t.id = h.team_id
    WHERE h.visibility IN ('team', 'public')
  ),
  filtered AS (
    SELECT e.*
    FROM events e
    WHERE p_before_at IS NULL
       OR (e.occurred_at, e.id) < (p_before_at, p_before_id)
  ),
  ranked AS (
    SELECT f.*, row_number() OVER (ORDER BY f.occurred_at DESC, f.id DESC) AS rn
    FROM filtered f
  ),
  page AS (
    SELECT * FROM ranked WHERE rn <= v_limit
  ),
  last_item AS (
    SELECT occurred_at, id FROM page ORDER BY rn DESC LIMIT 1
  )
  SELECT jsonb_build_object(
    'events', coalesce((
      SELECT jsonb_agg(
        jsonb_build_object(
          'id', p.id,
          'event_scope', p.event_scope,
          'event_type', p.event_type,
          'source_table', p.source_table,
          'source_id', p.source_id,
          'visibility', p.visibility,
          'summary', p.summary,
          'details', p.details,
          'occurred_at', p.occurred_at,
          'season_id', p.season_id,
          'team_id', p.team_id,
          'team_name', p.team_name
        ) ORDER BY p.rn
      )
      FROM page p
    ), '[]'::jsonb),
    'has_more', EXISTS (SELECT 1 FROM ranked WHERE rn > v_limit),
    'next_cursor', (
      SELECT jsonb_build_object('occurred_at', l.occurred_at, 'id', l.id)
      FROM last_item l
    )
  )
  INTO v_result;

  RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION public.caleris_get_career_history_page(timestamptz, uuid, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.caleris_get_career_history_page(timestamptz, uuid, integer) TO authenticated;
