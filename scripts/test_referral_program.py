from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
migration_files = sorted((ROOT / "supabase" / "migrations").glob("*_caleris_referral_program.sql"))
assert len(migration_files) == 1, "Referral migration must exist exactly once"
sql = migration_files[0].read_text(encoding="utf-8")
app = (ROOT / "src" / "App.tsx").read_text(encoding="utf-8")
edge = (ROOT / "supabase" / "functions" / "complete-paddock-access" / "index.ts").read_text(encoding="utf-8")
page = (ROOT / "src" / "ReferralCenter.tsx").read_text(encoding="utf-8")
tier = (ROOT / "src" / "lib" / "referral.ts").read_text(encoding="utf-8")

for required in [
    "('Driver', 'Owner', 'FIA')",
    "2500000",
    "500000",
    "1000000",
    "1500000",
    "2000000",
    "v_order.amount_idr < 50000",
    "private.post_economy_transaction",
    "public.admin_reverse_economy_transaction",
    "caleris_referral_admin_reassign",
    "caleris_referral_admin_invalidate",
    "caleris_referral_admin_restore",
    "caleris_referral_admin_flag_review",
    "caleris_referral_admin_clear_review",
    "caleris_referral_qualification_member_sync",
    "caleris_referral_qualification_profile_sync",
    "caleris_referral_code_member_sync",
    "alter table public.caleris_referrals enable row level security",
    "revoke all on public.caleris_referrals from public, anon, authenticated",
]:
    assert required in sql, f"Missing referral migration contract: {required}"

assert "Agent" not in sql and "Principal" not in sql, "Referral eligibility must not include legacy roles"
assert "callbackUrl.searchParams.set(\"ref\",referralCode)" in app
assert 'navigate("/paddock-access"+(referralCode?' in app
assert 'referralCode,registrationPayload:' in app
assert 'authClient.rpc("caleris_referral_capture"' in edge
assert '"/admin/referrals"' in app and '"/referrals"' in app
assert "caleris_referral_admin_flag_review" in page
assert "caleris_referral_admin_clear_review" in page
assert 'getReferralRewardForNextSuccess(19)' not in tier  # boundary assertions live in Vitest

print("Referral program contracts: PASS")
