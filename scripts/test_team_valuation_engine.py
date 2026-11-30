from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

def read(path: str) -> str:
    return (ROOT / path).read_text(encoding="utf-8")

base_migration = read("supabase/migrations/20261130142000_restore_approved_valuation_base_and_admin_override.sql")
penalty_migration = read("supabase/migrations/20261130133000_remove_debt_penalty_valuation_output.sql")
ui = read("src/AdminOperations.tsx")

assert "return 120000000" in base_migration
assert "return 45000000" in base_migration
assert "update public.teams" in base_migration and "base_valuation=45000000" in base_migration
assert "coalesce(v_base,private.team_division_base_valuation(v_key))" in base_migration
assert "public.admin_assess_team_valuation(p_team_id,v_base,p_notes)" in base_migration

# Admin can edit each team's base valuation and recalculation preserves the saved value.
assert "Base default Premio €120 juta dan Zwei €45 juta" in ui
assert "Admin dapat menetapkan Base Valuation per tim" in ui
assert "admin_assess_team_valuation" in ui
assert "Simpan Base Valuation" in ui
assert "Recalculate saved valuation" in ui

# Retired penalties are absent from new snapshots; no asset depreciation is introduced.
assert "new.debt_penalty:=0" in penalty_migration
assert "new.overdue_penalty:=0" in penalty_migration
assert "active_team_debt" in penalty_migration and "overdue_installments" in penalty_migration
assert "depreciation" not in base_migration.lower()
assert "debt_penalty" not in ui and "overdue_penalty" not in ui

print("Team Valuation regression checks passed.")
