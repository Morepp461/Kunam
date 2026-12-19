from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

def source(path: str) -> str:
    return (ROOT / path).read_text(encoding="utf-8")

ENTITY = source("src/EntityProfileLink.tsx")
PANEL = source("src/PanelPages.tsx")
APP = source("src/App.tsx")
PUBLIC_TEAM = source("src/PublicTeamProfile.tsx")
DIRECTORY = source("supabase/functions/member-directory/index.ts")
MIGRATION = source("supabase/migrations/20261219020235_ai_public_directory_identity.sql")

assert "export function AIIdentityBadge()" in ENTITY
assert 'className="caleris-ai-identity-badge"' in ENTITY
assert "resolveAIIdentity" in ENTITY
assert 'from("caleris_team_directory").select("is_ai")' in ENTITY
assert 'from("caleris_member_directory").select("is_ai")' in ENTITY
assert "return identity(content,ai);" in ENTITY
JOB_SEARCH = source("src/JobSearch.tsx")
assert 'select("id,name,division_key,takeover_listed,latest_valuation,is_ai")' in JOB_SEARCH
assert "isAI={r.team_is_ai}" in JOB_SEARCH
assert 'from("caleris_driver_market_directory").select("id,character_name,role,team_id,license,public_member_id,is_ai")' in PANEL
assert 'from("caleris_team_directory").select("id,name,division_key,is_ai")' in PANEL
assert "isAI={Boolean(driver.is_ai)}" in PANEL
assert "isAI={Boolean(team.is_ai)}" in PANEL
assert "profile.is_ai&&<> <AIIdentityBadge/></>" in APP
assert "character.is_ai&&<> <AIIdentityBadge/></>" in APP
assert "team_is_ai" in APP
assert "team.is_ai&&<> <AIIdentityBadge/></>" in PUBLIC_TEAM
assert "isAI={Boolean(member.is_ai)}" in PUBLIC_TEAM
assert "caleris_ai_drivers" in DIRECTORY and "caleris_ai_teams" in DIRECTORY
assert "is_ai: true" in DIRECTORY
assert "members: allMembers" in DIRECTORY
assert "caleris_public_member_directory" in MIGRATION and "true AS is_ai" in MIGRATION
assert "caleris_public_race_participants" in MIGRATION and "AS is_ai" in MIGRATION
assert "caleris_public_team_profiles" in MIGRATION and "AS is_ai" in MIGRATION
assert "team_is_ai" in MIGRATION

# Every high-traffic roster, profile, market, history, and admin surface passes AI identity to the shared badge link.
SURFACES = {
    "src/DriverTransferMarket.tsx": ["isAI={Boolean(m?.is_ai)}", "isAI={Boolean(selectedFreeAgent?.is_ai)}"],
    "src/TeamSummary.tsx": ["isAI={Boolean(team.is_ai)}", "isAI={Boolean(driver.is_ai)}"],
    "src/TeamDriverContracts.tsx": ["isAI={Boolean(selectedTeam.is_ai)}", "isAI={Boolean(drivers.find(d=>d.id===c.member_id)?.is_ai)}"],
    "src/TeamDriverApplications.tsx": ["isAI={Boolean(team?.is_ai)}", "isAI={Boolean(directoryMembers.find(m=>m.id===id)?.is_ai)}"],
    "src/TeamTakeoverMarket.tsx": ["isAI={Boolean(ownTeam.is_ai)}", "isAI={Boolean(m?.is_ai)}"],
    "src/AdminTeamInactivity.tsx": ["isAI={Boolean(team.is_ai)}", "isAI={Boolean(memberMap.get(s.member_id)?.is_ai)}"],
    "src/AdminPrizepool.tsx": ["isAI={Boolean(teams.find(t=>t.id===s.team_id)?.is_ai)}"],
    "src/AdminOperations.tsx": ["isAI={Boolean(teams.find(t=>t.id===v.team_id)?.is_ai)}", "isAI={Boolean(t.is_ai)}"],
    "src/AdminAdjustmentCenter.tsx": ['public_member_id,is_ai', "isAI={Boolean(drivers.find(d=>d.id===a.member_id)?.is_ai)}"],
    "src/DriverExhibition.tsx": ["isAI={Boolean(selected.is_ai)}", "isAI={Boolean(selected.team?.is_ai)}"],
    "src/Stage5Panel.tsx": ["isAI={Boolean(memberOf(r.member_id)?.is_ai)}", "isAI={Boolean(teamOf(r.team_id_snapshot||r.team_id)?.is_ai)}"],
    "src/RoundProgressionChart.tsx": ["AIIdentityBadge", "item.isAI"],
    "src/lib/roundProgression.ts": ["isAI: Boolean(member.is_ai)", "isAI: Boolean(team.is_ai)"],
    "src/TeamEngineMarket.tsx": ["isAI={Boolean(team.is_ai)}"],
    "src/TeamHQ.tsx": ["isAI={Boolean(team.is_ai)}"],
    "src/TeamLivery.tsx": ['select("id,name,is_ai")', 't.is_ai?" · AI":""'],
    "src/TeamRoadmapSuggestions.tsx": ["isAI={Boolean(drivers.find(driver=>driver.id===item.member_id)?.is_ai)}"],
    "src/FIAOperations.tsx": ["isAI={Boolean(members.find(x=>x.id===m.driver_member_id)?.is_ai)}", "isAI={Boolean(teams.find(x=>x.id===m.buyer_team_id)?.is_ai)}"],
    "src/CommunityProgression.tsx": ['public_member_id,character_name,is_ai', "isAI={Boolean(row.is_ai)}"],
    "src/BrandEcosystem.tsx": ['public_member_id,is_ai', "isAI={Boolean(teams.find(t=>t.id===o.target_team_id)?.is_ai)}"],
    "src/CalerisEcosystem.tsx": ["isAI={Boolean(contract.is_ai)}", "isAI={Boolean(x.team_is_ai)}"],
}
for path, snippets in SURFACES.items():
    text = source(path)
    for snippet in snippets:
        assert snippet in text, f"{path}: missing AI identity contract: {snippet}"

print("AI-aware Team/Driver identity, public directory, roster, FIA, market, history, and profile-link regression checks passed.")
