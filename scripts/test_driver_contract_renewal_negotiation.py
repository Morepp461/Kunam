from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
migration = (ROOT / "supabase/migrations/20261222090000_bidirectional_driver_contract_renewal.sql").read_text()
history_migration = (ROOT / "supabase/migrations/20261222100000_log_driver_renewal_request_as_round.sql").read_text()
owner = (ROOT / "src/TeamContractRenewal.tsx").read_text()
driver = (ROOT / "src/CalerisIntelligence.tsx").read_text()

for token in [
    "caleris_driver_renewal_negotiation_rounds",
    "caleris_driver_renewal_offers_one_active_per_driver_idx",
    "caleris_driver_contract_requests_one_active_per_driver_idx",
    "private.apply_driver_renewal_contract_terms",

    "public.team_owner_accept_driver_contract_request",
    "public.member_respond_driver_renewal_offer",
    "p_action not in ('accept','reject','counter')",
    "proposed_by_member_id=v_actor.id",
    "salary band lisensi Driver",
    "response='pending'",
    "response='countered'",
    "status='negotiating'",
    "status='accepted'",
    "status='rejected'",
    "enable row level security",
]:
    assert token in migration, f"Missing renewal negotiation control: {token}"

for token in [
    "private.seed_driver_renewal_request_round",
    "caleris_seed_driver_renewal_request_round",
    "new.status<>'offer_sent'",
    "response,created_at",
]:
    assert token in history_migration, f"Missing initial Driver proposal history: {token}"

for token in [
    "team_owner_accept_driver_contract_request",
    "team_owner_decline_driver_contract_request",
    "member_respond_driver_renewal_offer",
    "ACC request",
    "Negotiate",
    "Kirim counter-offer",
    "latestRound",
]:
    assert token in owner, f"Missing Team Owner renewal UI: {token}"

for token in [
    "caleris_driver_renewal_negotiation_rounds",
    "member_respond_driver_renewal_offer",
    "team_owner_accept_driver_contract_request",
    "latestRenewalRound",
    "Terima",
    "Negosiasi",
    "Tolak",
    "Kirim counter-offer",
]:
    assert token in driver, f"Missing Driver renewal UI: {token}"

assert "decideRenewal(" not in driver, "Legacy one-way accept/reject UI must be replaced."
print("Bidirectional Driver/Owner contract renewal, counter-offers, proposal history, authorization and UI regression checks passed.")
