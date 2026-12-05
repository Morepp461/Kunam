from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PROVISIONAL = ROOT / "supabase/migrations/20261205192000_career_personality_scoring_and_mentality_effects.sql"
RESTORE = ROOT / "supabase/migrations/20261205194000_career_personality_restore_fail_closed.sql"
ENGINE = ROOT / "supabase/migrations/20261205202000_career_personality_formula_engine_v1.sql"
STATE = ROOT / "supabase/migrations/20261205203000_career_personality_state_evolution_v1.sql"
MENTALITY = ROOT / "supabase/migrations/20261205204000_career_personality_mentality_effect_v1.sql"
EVIDENCE_AUDIT = ROOT / "supabase/migrations/20261205205000_career_personality_evidence_audit_v1.sql"
ADMIN = ROOT / "supabase/migrations/20261205206000_career_personality_admin_audit_controls_v1.sql"
ADMIN_CANDIDATE = ROOT / "supabase/migrations/20261205209000_career_personality_admin_candidate_evidence_v1.sql"
RESTORE_LEDGER = ROOT / "supabase/migrations/20261205207000_career_personality_restore_ledger_v1.sql"
AUDIT_SEQUENCE = ROOT / "supabase/migrations/20261205208000_career_personality_audit_sequence_v1.sql"
SNAPSHOT_DEDUPE = ROOT / "supabase/migrations/20261205210000_career_personality_snapshot_deduplication_v1.sql"
TEAMWORK = ROOT / "supabase/migrations/20261205211000_career_personality_teamwork_source_v1.sql"
TRIGGER_FIX = ROOT / "supabase/migrations/20261205212000_career_personality_trigger_dispatch_fix.sql"
TEAMWORK_GROUP_FIX = ROOT / "supabase/migrations/20261205213000_career_personality_teamwork_source_group_fix.sql"
CHAMPIONSHIP_DEDUP = ROOT / "supabase/migrations/20261205214000_career_personality_championship_and_event_dedup_v1.sql"
ACTIVE_SELF_VIEW = ROOT / "supabase/migrations/20261205215000_career_personality_active_traits_self_view.sql"
COMPONENT = ROOT / "src/CareerManagement.tsx"
ADMIN_COMPONENT = ROOT / "src/AdminOperations.tsx"

provisional = PROVISIONAL.read_text(encoding="utf-8").lower()
restore = RESTORE.read_text(encoding="utf-8").lower()
engine = ENGINE.read_text(encoding="utf-8").lower()
state = STATE.read_text(encoding="utf-8").lower()
mentality = MENTALITY.read_text(encoding="utf-8").lower()
evidence_audit = EVIDENCE_AUDIT.read_text(encoding="utf-8").lower()
admin = ADMIN.read_text(encoding="utf-8").lower()
admin_candidate = ADMIN_CANDIDATE.read_text(encoding="utf-8").lower()
restore_ledger = RESTORE_LEDGER.read_text(encoding="utf-8").lower()
audit_sequence = AUDIT_SEQUENCE.read_text(encoding="utf-8").lower()
snapshot_dedupe = SNAPSHOT_DEDUPE.read_text(encoding="utf-8").lower()
teamwork = TEAMWORK.read_text(encoding="utf-8").lower()
trigger_fix = TRIGGER_FIX.read_text(encoding="utf-8").lower()
teamwork_group_fix = TEAMWORK_GROUP_FIX.read_text(encoding="utf-8").lower()
championship_dedup = CHAMPIONSHIP_DEDUP.read_text(encoding="utf-8").lower()
active_self_view = ACTIVE_SELF_VIEW.read_text(encoding="utf-8").lower()
component = COMPONENT.read_text(encoding="utf-8")
admin_component = ADMIN_COMPONENT.read_text(encoding="utf-8")

# The previously rejected prototype must remain a no-op and its cleanup stays intact.
assert "intentional no-op" in provisional
assert "create table" not in provisional
assert "create trigger" not in provisional
assert "0.05" not in provisional
assert "the perfectionist" not in provisional
assert "jsonb_build_object" not in provisional

for token in (
    "trg_caleris_driver_personality_mentality_effect",
    "trg_caleris_00_driver_personality_history_event",
    "personality-source-traits-v1",
    "drop function if exists private.caleris_apply_personality_mentality_effect()",
    "drop function if exists private.caleris_refresh_driver_personality_from_history()",
    "drop function if exists private.caleris_refresh_driver_personality(uuid,uuid)",
    "drop table if exists private.caleris_driver_personality_state",
    "drop column if exists active_traits",
    "drop column if exists evaluation_version",
    "trait_formula_ready',false",
    "archetype_formula_ready',false",
    "'available',false",
    "v_rounds>=5 or v_activities>=10",
    "trait_and_archetype_scoring_configuration_pending",
):
    assert token in restore, f"Missing fail-closed restoration: {token}"

# Locked formula implementation: private source rules, all 64 archetype weights,
# deterministic scoring, confidence/coverage gates, and safe public status output.
for token in (
    "personality-v1.0.0",
    "race_performance",
    "race_attendance",
    "official_fine",
    "driver_milestone",
    "career_objective",
    "completed_driver_move",
    "community_poll_vote",
    "source_trust",
    "relevance_weight",
    "recency_weight",
    "0.40*(c.trait_coverage::numeric/8)",
    "0.35*least(1::numeric,s.evidence_count::numeric/20)",
    "0.25*least(1::numeric,s.recency_weighted_evidence/10)",
    "c.trait_coverage>=5",
    "es.source_group_count>=2",
    "cf.confidence_score>=0.55",
    "ar.archetype_score-ar.second_score<2.5",
    "vr.round_count>=5 or vh.activity_count>=10",
    "r.published_at is not null",
    "r.id=h.source_id",
    "m.status in ('executed','loan_returned')",
    "p.status in ('closed','finalized','published')",
    "revoke all on function private.caleris_evaluate_driver_personality_v1(uuid) from public,anon,authenticated",
    "grant execute on function public.caleris_get_personality_status() to authenticated",
):
    assert token in engine, f"Missing Personality formula contract: {token}"

assert engine.count("('the leader'") == 8
assert engine.count("('the prodigy'") == 8
assert engine.count("('the perfectionist'") == 8
assert engine.count("('the challenger'") == 8
assert engine.count("('the diplomat'") == 8
assert engine.count("('the maverick'") == 8
assert engine.count("('the strategist'") == 8
assert engine.count("('the resilient'") == 8
assert "insert into public.caleris_driver_personality_profiles" not in engine
assert "insert into public.caleris_driver_personality_events" not in engine
assert "race_engine" not in engine

for token in (
    "personality-v1.0.0",
    "caleris_driver_personality_state_v1",
    "caleris_driver_personality_evidence_ledger_v1",
    "caleris_driver_personality_evaluation_snapshots_v1",
    "cardinality(active_traits)=5",
    "e.occurred_at<v_state.initialized_at",
    "e.season_id is distinct from v_current_season_id",
    "greatest(-2::numeric,least(2::numeric",
    "source_correction_or_removal",
    "trg_caleris_personality_milestone_refresh_v1",
    "trg_caleris_personality_objective_refresh_v1",
    "trg_caleris_personality_move_refresh_v1",
    "trg_caleris_personality_vote_refresh_v1",
    "trg_caleris_personality_fine_refresh_v1",
    "trg_caleris_personality_result_entry_refresh_v1",
    "trg_caleris_personality_result_publish_refresh_v1",
    "personality_evaluation",
    "revoke all on function private.caleris_refresh_driver_personality_v1(uuid,text) from public,anon,authenticated",
    "delete from public.caleris_driver_personality_profiles where member_id=p_member_id",
):
    assert token in state, f"Missing Personality state/evolution contract: {token}"

for token in (
    "caleris_driver_personality_mentality_modifier_v1",
    "when 'confidence' then array['competitiveness']",
    "when 'motivation' then array['ambition','competitiveness']",
    "when 'pressure_management' then array['discipline']",
    "when 'team_satisfaction' then array['leadership','teamwork','communication','social_interaction','professionalism']",
    "greatest(-0.10::numeric,least(0.10::numeric",
    "if v_delta>0 then",
    "v_delta:=v_delta*(1+v_personality_modifier)",
    "v_delta:=v_delta*(1-v_personality_modifier)",
    "v_delta:=greatest(-1::numeric,least(1::numeric,v_delta))",
    "personality_formula_version",
    "personality-v1.0.0",
):
    assert token in mentality, f"Missing bounded Mentality effect: {token}"

for token in (
    "caleris_driver_personality_evidence_audit_v1",
    "trg_caleris_personality_evidence_audit_v1",
    "previous_evidence",
    "new_evidence",
    "'inserted'",
    "'corrected'",
    "'deactivated'",
    "'deleted'",
):
    assert token in evidence_audit, f"Missing append-only evidence audit: {token}"

for token in (
    "admin_get_personality_audit",
    "admin_recalculate_personality",
    "admin_restore_personality_snapshot",
    "public.site_admins",
    "a.user_id=v_user",
    "a restore reason is required",
    "caleris_restore_driver_personality_state_v1",
):
    assert token in admin, f"Missing Admin Personality control: {token}"

for token in (
    "'readiness',private.caleris_evaluate_driver_personality_v1(p_member_id)",
    "'candidate_evidence'",
    "limit 300",
):
    assert token in admin_candidate, f"Missing Admin candidate evidence view: {token}"

assert "evidence_audit_sequence" in restore_ledger
assert "a.audit_sequence<=v_evidence_audit_sequence" in audit_sequence
assert "order by a.trait_key,a.source_type,a.source_ref,a.audit_sequence desc" in audit_sequence
for token in (
    "to_jsonb(old)-'updated_at'",
    "to_jsonb(new)-'updated_at'",
    "caleris_personality_dedupe_evaluation_snapshot_v1",
    "s.evaluation_payload=new.evaluation_payload",
    "return null",
):
    assert token in snapshot_dedupe, f"Missing Personality snapshot deduplication: {token}"

for token in (
    "team_contribution_objective",
    "career_objective_team_contribution",
    "c.category='team contribution'",
    "c.source_metric='driver_team_contribution'",
    "'career_progression'",
):
    assert token in teamwork, f"Missing verified Teamwork evidence source: {token}"

for token in (
    "if tg_table_name='caleris_milestone_progress' then",
    "if tg_table_name='caleris_career_objectives' then",
    "if tg_table_name='caleris_driver_move_negotiations' then",
    "if tg_table_name='caleris_race_result_entries' then",
    "where r.round_id=new.round_id",
):
    assert token in trigger_fix, f"Missing safe Personality trigger dispatch: {token}"
assert "tg_table_name='caleris_race_result_entries' and tg_op<>'delete' and not exists" not in trigger_fix

assert "set source_group='career_progression'" in teamwork_group_fix
assert "source_group='official_team_performance'" not in teamwork_group_fix

for token in (
    "championship_objective",
    "career_objective_championship",
    "c.category='championship'",
    "c.source_metric='driver_championship'",
    "count(*)::integer as evidence_count",
    "group by source_table,source_ref",
    "distinct on (e.trait_key,e.source_table,e.source_ref)",
):
    assert token in championship_dedup, f"Missing Championship evidence or source-event deduplication: {token}"

for token in (
    "'active_traits'",
    "'archetype'",
    "to_jsonb(v_active_traits)",
    "v_profile_exists:=found",
):
    assert token in active_self_view, f"Missing Driver-owned Personality self-view: {token}"

assert "active_traits" in component.lower()
assert "kepemimpinan (leadership)" in component.lower()
assert "personalityStatusNote(personalityStatus)" in component
for token in (
    '"personality"',
    'supabase.rpc("admin_get_personality_audit"',
    'supabase.rpc("admin_recalculate_personality"',
    'supabase.rpc("admin_restore_personality_snapshot"',
    "Snapshot state untuk dipulihkan",
    "Skor/archetype tidak dapat diedit manual",
    "personalityReadiness?.confidence_score",
    "personalityCandidateEvidence",
    "personalityReadinessReason",
    "verified_career_activities",
    "Skor kandidat internal, belum dipublikasikan.",
):
    assert token in admin_component, f"Missing Admin Personality UI control: {token}"
assert "Formula trait/archetype menunggu konfigurasi" not in component
assert "profil baru tersedia setelah minimal lima trait memiliki bukti yang cukup" in component

print("Career Management Personality formula, evidence gates, privacy boundary, and UI regression: PASS")
