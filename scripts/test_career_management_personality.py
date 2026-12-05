from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MIGRATION = ROOT / "supabase/migrations/20261205192000_career_personality_scoring_and_mentality_effects.sql"
COMPONENT = ROOT / "src/CareerManagement.tsx"

sql = MIGRATION.read_text(encoding="utf-8").lower()
component = COMPONENT.read_text(encoding="utf-8")

traits = (
    "leadership", "teamwork", "ambition", "competitiveness",
    "discipline", "professionalism", "communication", "social_interaction",
)
archetypes = (
    "the leader", "the prodigy", "the perfectionist", "the challenger",
    "the diplomat", "the maverick", "the strategist", "the resilient",
)

for trait in traits:
    assert f"'{trait}'" in sql, f"Missing Personality trait: {trait}"
for archetype in archetypes:
    assert archetype in sql, f"Missing locked Personality archetype: {archetype}"

for token in (
    "personality-source-traits-v1",
    "personality-mentality-effect-v1",
    "v_rounds<5 and v_activities<10",
    "recency_rank<=5",
    "v_base-2",
    "v_base+2",
    "cardinality(active_traits) in (0,5)",
    "limit 5",
    "jsonb_each_text(a.weights)",
    "trg_caleris_00_driver_personality_history_event",
    "trg_caleris_driver_personality_mentality_effect",
    "private.caleris_apply_personality_mentality_effect",
    "revoke all on table public.caleris_driver_personality_profiles from public,anon,authenticated",
    "revoke all on table public.caleris_driver_personality_events from public,anon,authenticated",
    "grant execute on function public.caleris_get_personality_status() to authenticated",
):
    assert token in sql, f"Missing Personality contract: {token}"

assert "0.05" in sql, "Conservative Personality/Mentality coefficient is missing"
assert "greatest(0.95,least(1.05,v_factor))" in sql
assert "least(1.0,abs(v_delta)*v_factor)" in sql
assert "public.caleris_driver_attributes" not in sql
assert "market_value" not in sql
assert "drop table" not in sql and "drop column" not in sql
assert "personalitySummary(personalityStatus)" in component
assert "active_traits" in component
assert "Formula trait/archetype menunggu konfigurasi" not in component

print("Career Management Personality source scoring, archetypes, five active traits, seasonal cap, Mentality effect, ACL and UI regression: PASS")
