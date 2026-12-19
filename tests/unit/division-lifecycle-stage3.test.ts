import { describe, expect, it } from "vitest";
import { readFileSync } from "node:fs";
import { resolve } from "node:path";

const read = (path: string) => readFileSync(resolve(process.cwd(), path), "utf8");
const core = read("supabase/migrations/20261219045331_division_lifecycle_stage3_core.sql");
const takeover = read("supabase/migrations/20261219045336_division_takeover_stage3.sql");
const takeoverCutoff = read("supabase/migrations/20261219051158_takeover_h2_cutoff.sql");
const notices = read("supabase/migrations/20261219045340_division_takeover_notifications.sql");
const roster = read("supabase/migrations/20261219045344_ai_only_division_roster_sync.sql");
const divisionCopy = read("supabase/migrations/20261219045538_clone_prior_divisions_into_next_season.sql");
const panels = read("src/PanelPages.tsx");
const layout = read("src/MainLayout.tsx");
const community = read("src/CommunityProgression.tsx");
const takeoverUi = read("src/DivisionTakeover.tsx");

describe("Stage 3 division lifecycle", () => {
  it("defines the five configured divisions with exact 12-team and 24-driver capacities", () => {
    for (const [key, name] of [
      ["premio", "Caleris Premio"], ["zwei", "Caleris Zwei"], ["tres", "Caleris Tres"],
      ["rookies", "Caleris Rookies"], ["development", "Caleris Development"]
    ]) {
      expect(core).toContain("('" + key + "'");
      expect(core).toContain(name);
    }
    expect(core).toMatch(/team_capacity\s+smallint[^,]*default 12/i);
    expect(core).toMatch(/driver_capacity\s+smallint[^,]*default 24/i);
  });

  it("uses completed season standings and balanced adjacent promotion/relegation rules", () => {
    expect(core).toMatch(/after update of status on public\.license_seasons/i);
    expect(core).toMatch(/old\.status='active' and new\.status='completed'/i);
    expect(core).toMatch(/automatic_promotion/);
    expect(core).toMatch(/automatic_relegation/);
    expect(core).toMatch(/v_promote<>v_relegate/);

    expect(core).toMatch(/bottom_division_ai_reserve_rotation/);
    expect(core).toMatch(/status in \('frozen','awaiting_compensation'\)/i);
    expect(core).toMatch(/unique\(season_id,team_id,event_type\)/i);
  });

  it("protects Human Teams in the lowest active division and replaces only bottom AI slots", () => {
    expect(core).toMatch(/where ranked\.rn<=2/);
    expect(core).toMatch(/join public\.caleris_ai_teams ai on ai\.team_id=ranked\.team_id and ai\.population_state='active'/i);
    expect(core).toMatch(/population_state='reserve'/i);
    expect(core).toMatch(/No promotion\/relegation changes were applied/i);
  });

  it("copies every prior active division into the next draft season before evaluating expansion", () => {
    expect(divisionCopy).toMatch(/select p_next_season_id,d\.division_key,d\.division_name,'draft'/);
    expect(divisionCopy).toMatch(/where d\.season_id=v_prior\.id and d\.status='completed'/);
    expect(divisionCopy).toMatch(/on conflict\(season_id,division_key\) do nothing/);
  });

  it("opens the next division only after all current slots are valid Human Teams and only up to D5", () => {
    expect(core).toMatch(/v_tier>=5/);
    expect(core).toMatch(/v_active<>12 or v_ais<>0 or v_humans<>12/);
    expect(core).toMatch(/limit 12/);
    expect(core).toMatch(/activated_ai_teams',12,'driver_capacity',24/);
    expect(core).toMatch(/caleris_prepare_next_division\(v_candidate\)/);
    expect(core).toMatch(/division_activation_needs_admin/);
  });

  it("returns replaced AI Teams to reserve without deleting continuity history", () => {
    expect(core).toMatch(/p_division_key not in \('premio','zwei','tres','rookies','development'\)/);
    expect(core).toMatch(/population_state='reserve',bankrupt_at=null,bankrupt_reason=null/);
    expect(core).toMatch(/update public\.teams set division_key=null where id=v_ai_team_id/);
    expect(core).toMatch(/caleris_ai_driver_continuity_assignments/);
  });
});

describe("Stage 3 takeover workflow", () => {

  it("restricts applications to adjacent divisions and the End Season through H-2 window", () => {
    expect(takeover).toMatch(/next_pre\.starts_on-2/);
    expect(takeover).toMatch(/caleris_division_takeover_application_window/);
    expect(takeoverCutoff).toMatch(/<=next_pre\.starts_on-2/);
    expect(takeover).toMatch(/upper_t\.tier=source_t\.tier-1/);
    expect(takeover).toMatch(/target_division_key/);
    expect(takeover).toMatch(/if v_count<=v_slots then raise exception 'voting_not_required'/);
    expect(takeover).toMatch(/v_poll\.available_slots/);
    expect(takeover).toMatch(/v_tied>v_remaining/);
    expect(takeover).toMatch(/limit v_poll\.available_slots/);
    expect(takeover).toMatch(/status='admin_review_required'/);
    expect(takeover).toMatch(/takeover_window_closed/);
  });

  it("uses two 48-hour voting rounds and resolves a second tie by candidate average attributes", () => {
    expect(takeover).toMatch(/v_now\+interval '48 hours'/i);
    expect(takeover).toMatch(/round_number=1/);
    expect(takeover).toMatch(/round_number=2/);
    expect(takeover).toMatch(/second_vote_required/);
    expect(takeover).toMatch(/second_vote_open/);
    expect(takeoverCutoff).toMatch(/np\.starts_on-2/);
    expect(takeoverCutoff).toMatch(/insufficient_time_for_two_vote_rounds_use_admin_selection/);
    expect(takeover).toMatch(/avg\(dp\.current_value\)/i);
    expect(takeover).toMatch(/team_attribute_average_also_tied/);
    expect(takeover).not.toMatch(/round_number=3/);
  });

  it("keeps final approval server-side and exchanges both division keys atomically", () => {
    expect(takeover).toMatch(/public\.is_caleris_fia_or_admin\(\)/);
    expect(takeover).toMatch(/update public\.teams set division_key=v_target\.division_key where id=v_applicant\.id/);
    expect(takeover).toMatch(/update public\.teams set division_key=v_app\.source_division_key where id=v_target\.id/);
    expect(takeover).toMatch(/status='completed'/);
    expect(takeover).toMatch(/target_ai_team_id=v_target\.id/);
  });

  it("sends opportunity notifications and cascades new slots to the next lower division", () => {
    expect(notices).toMatch(/caleris_notify_takeover_opportunities/);
    expect(notices).toMatch(/division-takeover:opportunity:/);
    expect(notices).toMatch(/after update of status on public\.caleris_division_takeover_applications/i);
  });
});


describe("Stage 3 pages and roster compatibility", () => {
  it("adds all three division pages and scopes team/driver directories by division", () => {
    for (const path of ["caleris-tres", "caleris-rookies", "caleris-development"]) expect(panels).toContain(path);
    expect(panels).toMatch(/LiveEntityDirectory kind="drivers" divisionKey=\{divisionKey\}/);
    expect(panels).toMatch(/LiveEntityDirectory kind="teams" divisionKey=\{divisionKey\}/);
    expect(panels).toMatch(/divisionGate\.allowed/);
    expect(panels).toMatch(/in\("status",\["active","completed"\]\)/);
    expect(takeoverUi).toMatch(/pending\.length > slots/);
    expect(takeoverUi).toMatch(/target_division_key/);
    expect(takeoverUi).toMatch(/memberResult\.data\?\.role === "FIA"/);
    expect(takeoverUi).toMatch(/H-6 sebelum Pre Season/);
    expect(takeoverUi).not.toContain("Buka voting kedua");
  });

  it("hides inactive divisions from members and retains Admin access", () => {
    expect(layout).toMatch(/hiddenUntilActive/);
    expect(layout).toMatch(/isAdmin\|\|activeDivisionKeys\.includes/);
    expect(layout).toMatch(/in\("status",\["active","completed"\]\)/);
    expect(community).toMatch(/poll\.poll_type !== "division_takeover"/);
  });

  it("allows zero Drivers only in a fully AI-occupied 12-team division", () => {
    expect(roster).toMatch(/v_driver_count=0 and not \(/);
    expect(roster).toMatch(/ai\.population_state='active'/);
    expect(roster).toMatch(/\)=12/);
    expect(roster).toMatch(/private\.caleris_is_valid_human_team/);
    expect(roster).toMatch(/division_has_no_active_contracted_drivers/);
  });
});


