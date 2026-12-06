from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SCOUTING = ROOT / "supabase/migrations/20261205140000_career_management_scouting_workflow.sql"
CAPACITY = ROOT / "supabase/migrations/20261205141000_career_management_scouting_capacity.sql"
COMPONENT = ROOT / "src/CareerManagement.tsx"
STYLES = ROOT / "src/career-management.css"

migration = SCOUTING.read_text(encoding="utf-8")
capacity = CAPACITY.read_text(encoding="utf-8")
component = COMPONENT.read_text(encoding="utf-8")
styles = STYLES.read_text(encoding="utf-8")

for token in [
    "'driver_scouting'",
    "v_source.account_kind<>'team'",
    "v_destination.account_kind<>'vreeo_bank'",
    "p_metadata->>'purpose'<>'driver_scouting'",
    "when 'basic' then 250000",
    "when 'standard' then 750000",
    "when 'advanced' then 1500000",
    "when 'basic' then 12",
    "when 'standard' then 24",
    "when 'advanced' then 48",
    "when v_facility.level between 1 and 2 then 1",
    "when v_facility.level between 3 and 4 then 2",
    "when v_facility.level between 5 and 6 then 3",
    "when v_facility.level between 7 and 8 then 4",
    "s.status in ('pending','in_progress')",
    "completes_at<=now()",
    "v_completeness*0.5+v_sample_size*0.25+v_recency*0.25",
    "50*least(1,v_round_count::numeric/12)",
    "50*least(1,v_activity_count::numeric/10)",
    "h.visibility='public'",
    "Only Team Owner can request scouting.",
    "Only Team Owner can read scouting reports.",
    "revoke all on function public.caleris_request_driver_scouting",
    "grant execute on function public.caleris_request_driver_scouting",
    "revoke all on function public.caleris_get_driver_scouting_report",
    "grant execute on function public.caleris_get_driver_scouting_report",
    "private.build_driver_scouting_report",
    "report_payload=v_payload",
    "status='completed'",
]:
    assert token in migration, f"Missing scouting workflow contract: {token}"

for token in [
    "when v_facility_level between 1 and 2 then 1",
    "when v_facility_level between 3 and 4 then 2",
    "when v_facility_level between 5 and 6 then 3",
    "when v_facility_level between 7 and 8 then 4",
    "'available_slots',greatest(0,v_max_slots-v_active)",
    "revoke all on function public.caleris_get_driver_scouting_capacity",
    "grant execute on function public.caleris_get_driver_scouting_capacity",
]:
    assert token in capacity, f"Missing scouting capacity contract: {token}"

for token in [
    "caleris_request_driver_scouting",
    "caleris_list_scouting_candidates",
    "caleris_get_driver_scouting_capacity",
    "caleris_refresh_driver_scouting_reports",
    "Basic · €250.000 · 12 jam",
    "Standard · €750.000 · 24 jam",
    "Advanced · €1.500.000 · 48 jam",
    "confidence_level",
    "report_payload",
]:
    assert token in component, f"Missing scouting UI contract: {token}"

assert "panel-scouting-payload" in styles
assert "Scouting hanya untuk Team Owner. Biaya, durasi, kapasitas HQ" not in component

BACKGROUND = ROOT / "supabase/migrations/20261205171000_career_scouting_background_worker.sql"
background = BACKGROUND.read_text(encoding="utf-8").lower()

for token in (
    "private.process_due_driver_scouting_reports()",
    "status='in_progress'",
    "completes_at<=now()",
    "private.build_driver_scouting_report(v_report.id)",
    "caleris_scouting_report_completion_audit",
    "'scouting_report_completed'",
    "cron.schedule",
    "caleris-driver-scouting-report-worker",
    "'*/5 * * * *'",
):
    assert token in background, f"Missing server-side Scouting worker contract: {token}"

print("Career Management asynchronous scouting workflow, background worker, audit and Owner UI: PASS")
