# CALERIS MASTERS — AI Population & Division Lifecycle Scope

> **Document type:** Living scope and implementation tracker  
> **Status:** Stage 1–2 complete; merged to main, CI green, Vercel Production deployed and verified  
> **Last updated:** 2026-12-19  
> **Repository:** `Morepp461/Kunam`  
> **Implementation branch:** `feat/ai-population-stage-1-2`  
> **Implementation status:** Stage 1–2 code, population, recruitment, replacement, continuity, badge/profile integration, and integration QA are complete. Testing has 36 AI Teams (24 active, 12 reserve), 84 AI Drivers, and 13 archived dummy fixtures. Production remains schema-only. Both databases share all 17 Stage 1–2 migrations; `member-directory` Edge Function source hashes match (Testing v22 / Production v26). Current CI run `50431868126` passed and Vercel Preview `dpl_EwsTVy1c9ra1RRdYCjSZECCRGFVe` is READY with HTTP 200 smoke verification. Final verification: PRs #497 and #498 merged; main CI #7779 passed; Vercel Production deployment for main commit `974ea5ddf90e68ded7a50d2cfa656baa782b0820` is READY and the live root and division routes return HTTP 200.

## 1. Purpose

Define the complete scope for temporary AI population, AI Team and AI Driver identities, human-team replacement, division lifecycle, promotion/relegation, takeover applications, dynamic division creation, season attribute resets, and the Admin AI Simulation control.

AI entities exist to fill competition population gaps during early release and remain distinct from human-owned entities. They can compete and transact in the same Caleris Masters ecosystem under the same gameplay and economy rules, with only the explicitly defined development-speed differences.

This document is a living tracker. Every implementation milestone must update the **Progress Log**, **Implementation Checklist**, and **Outstanding Decisions** sections. Do not mark an item complete until code, data migration (if any), security, QA, and relevant deployment verification are complete.

## 2. Binding project constraints

- `point.md` remains the authoritative project specification. This document expands the requested scope; it does not silently replace or amend formulas in `point.md`.
- Inspect the existing implementation and dependencies before changing code. Reuse existing season lifecycle, voting, standings, contract, team, driver, and division structures where safe.
- Create implementation work on a dedicated branch from `main`. Merge only after QA and CI pass.
- Supabase schema changes must be versioned migrations and synchronized with the intended project. Do not seed dummy data into Production.
- Do not change the current Vercel environment/database connection as part of this scope.
- Do not alter or remove legacy Race Engine schema or OCR/race-engine workflows. Touch them only if an audited dependency makes a change strictly necessary, and stop for review if that risk is found.
- Existing race results, standings, historical snapshots, contracts, career records, and season history must not be deleted or rewritten by population replacement or season resets.
- This scope document is not implementation approval for unresolved formulas. Record unresolved choices and obtain confirmation before implementing them.

## 3. Core entity model and population

### 3.1 AI Team population

- Initial AI Team pool: **36 AI Teams**.
- Initial active divisions:
  - Caleris Premio (Division 1): 12 active team slots.
  - Caleris Zwei (Division 2): 12 active team slots.
- Initial active allocation: 24 AI Teams, 12 per division.
- Initial reserve/waiting allocation: 12 AI Teams not assigned to an active division.
- Every active division must have exactly 12 active team slots. Never leave a division with fewer or more than 12 active teams after a committed operation.
- AI Teams displaced by a new Human Team are not deleted. They enter the defined bankrupt/inactive state and retain identity, records, history, and assets.
- AI Teams can be assigned to a newly activated division or used as waiting-list replacements according to the division lifecycle rules.
- AI Team records must remain distinct from Human Team records and must never be converted into a human-owned team/account.

### 3.2 AI Driver population

- Initial AI Driver population: **84 AI Drivers total**.
- AI Drivers are persistent entities. An AI Driver with no active team contract is available as a Free Agent and can be recruited by either an AI Team or a Human Team through the same ordinary recruitment/contract rules.
- AI Drivers who have been recruited/registered to a team are not simultaneously listed as unassigned Free Agents.
- AI Drivers are not deleted when an AI Team is displaced, becomes bankrupt, changes division, or leaves an active slot.
- AI Drivers displaced with a replaced AI Team receive the temporary continuity placement described in Section 5 until the relevant contract ends or a valid replacement roster is completed.
- AI Driver and Human Driver records are separate entity types/ownership identities, but both participate in the same competition ecosystem.
- At initial release, **all 84 AI Drivers enter the shared Free Agent pool** and are eligible for recruitment by either AI Teams or Human Teams.
- AI Teams recruit from the same shared pool as Human Teams; there is no separate AI-only driver pool.
- Once an AI Driver signs a valid contract, that Driver's status changes from Free Agent to contracted/rostered and the Driver is no longer shown as an available Free Agent. On valid contract expiry/release, the Driver returns to the shared Free Agent pool.

### 3.3 Complete identity and AI badge

Every AI Team and AI Driver must have a complete profile equivalent in required fields and presentation depth to the corresponding Human entity, including identity, nationality/base, image or visual identity where supported, attributes, roster/contract information, history, and relevant profile metadata.

- AI names may be fictional parodies inspired by naming conventions from F1–F4 teams and drivers.
- Do not use official protected logos, artwork, or imply affiliation with real teams/drivers.
- Display a small, consistent **AI** badge immediately to the right of every AI Team or AI Driver name wherever that name appears.
- This includes, but is not limited to: profiles, team/driver lists, division pages, standings, charts/tooltips, Transfer Market, Free Agent lists, contracts, search results, notifications, history, and admin views.
- Badge rendering must be based on the entity type/source, not manually added page by page in a way that can be missed.

### 3.4 Shared gameplay rules and AI progression differences

AI and Human entities use the same:
- Competition rules and scoring.
- Team and Driver attributes and attribute bounds.
- Contracts, recruitment, transfers, loans, and Free Agent rules, except the explicit temporary continuity assignment.
- Economy, payroll, sponsorship, and other gameplay systems.
- Division entry, standings, promotion/relegation, and historical record rules.

The only intended baseline differences are:
- AI Team and AI Driver attribute development progresses slightly slower than Human development.
- AI Team HQ upgrades progress slightly slower than Human HQ upgrades.

**Approved speed rule (2026-12-19):** AI Driver Development, AI Team Development, and AI Team HQ Upgrade each use **1.10× the corresponding Human duration**. For example, a 3-hour Human task takes 3 hours 18 minutes for AI. The AI incurs the same cost and receives the same result/value increase as a Human. Only the duration is multiplied; do not change cost, attribute gain, upgrade quality, or any other formula. Calculate from the existing Human duration and round upward to the next whole minute.


### 3.5 Distinct AI identity, behavior, activity, and development

Every AI Team and AI Driver must have its own persistent, independently configured identity and behavior profile. No two entities may be initialized from one shared generic profile or receive identical batch decisions by default.

- Each AI entity has a unique personality/archetype, trait weights, biography/profile details, activity preferences, strategic priorities, development preferences, and persistent decision seed.
- Team behavior must differ across entities: examples include aggressive growth, conservative finance, youth/scouting focus, technical development, reliability-first, sponsorship/commercial focus, or short-term competitive risk. These are profile dimensions, not fixed universal scripts.
- Driver behavior must differ across entities: examples include qualifying-focused, tyre-conscious, overtaking-oriented, defensive, consistent, high-risk/high-reward, or experience-led. These are profile dimensions, not fixed universal scripts.
- The Admin AI Simulation run must evaluate each entity independently using its own profile, current state, contract/finance/roster situation, current season phase, and prior activity. Do not broadcast one action or one attribute target to every AI entity.
- Development selection must be entity-specific. AI Drivers may prioritize different Driver attributes; AI Teams may prioritize different car parts and HQ facilities. Each action must respect existing caps, prices, timers, eligibility, and the approved 1.10× duration multiplier.
- Random variation must be server-side, bounded, reproducible/auditable per entity, and never replace gameplay validation. A persistent per-entity seed plus current state must prevent identical behavior caused by one shared random draw.
- A simulation run should naturally produce a mix of actions and no-ops; an AI entity may do nothing when no action is eligible or its profile/state does not justify action.
- AI identities, histories, and profile seeds persist across simulation runs, seasons, bankruptcy, and division changes. Re-running the same run must be idempotent and must not repeat transactions or development.

The implementation must test diversity across the population (not only that a single AI action succeeds): profile uniqueness, varied activity categories, varied attribute/facility priorities, and deterministic retry behavior.

## 4. Human Team registration and AI Team replacement

When a new user registers as a Team Owner, creates a Human Team, and selects an active division:

1. Validate the selected division, current season phase, owner eligibility, pending applications, and exact 12-team capacity.
2. Identify the AI Team with the lowest official Team standings points in that selected division.
3. Replace that AI Team's active slot with the new Human Team as one atomic server-side operation.
4. Set the displaced AI Team to the bankrupt/inactive state. Do not delete the entity or any historical record.
5. Apply the temporary AI Driver continuity placement in Section 5 for the displaced team's AI Drivers.
6. Preserve all standings and historical participation records for the displaced AI Team and its Drivers.
7. Initialize the incoming Human Team's current-season standings points at zero. It does not inherit the displaced AI Team's points, wins, race entries, or historical record.
8. Keep the active division at exactly 12 active teams and the active driver roster capacity at 24.

### 4.1 Standings are not the active-slot roster

The 12-team and 24-driver limits apply to the active competition roster/slot validation, not to the number of historical/current-season rows shown in standings.

Example:
- Round 1 starts with 12 AI Teams and their 24 AI Drivers.
- Before Round 2, five new Human Teams replace five AI Teams.
- The season standings continue to show all 12 AI Teams that participated in Round 1, plus the five incoming Human Teams.
- The incoming Human Teams begin with zero points and only accrue points from valid participation after entry.
- Replaced AI Teams retain all points already earned and remain in the season standings through the season's final classification.
- The same historical participation principle applies to Driver standings.

The implementation must distinguish:
- Active division slots and current active roster.
- Season participation/entry records.
- Per-round and cumulative standings.
- Immutable historical snapshots.

Do not derive standings visibility solely from the current active team/driver roster.

### 4.2 AI Team bankruptcy and slot continuity

If an active AI Team becomes bankrupt and its slot is not being filled by the Human Team replacement transaction above:
- Assign an eligible AI Team from the unassigned waiting list to the vacant active slot automatically.
- Keep the replacement operation atomic so the division never commits with 11 or 13 active teams.
- If no eligible waiting AI Team exists, fail closed and raise an actionable Admin alert; do not silently leave the division underfilled.
- Admin may later approve a Human Team replacement or promote/assign an eligible team from the division below using the authorized workflow.
- Preserve the bankrupt team's history and entity record.

The implementation must distinguish a Human Team directly replacing an AI Team (one-for-one) from an independent bankruptcy vacancy (filled by a waiting AI Team).

## 5. Temporary AI Driver continuity assignment — approved

When an AI Team is displaced by a newly registered Human Team, its AI Drivers must temporarily fill the new Human Team's Driver roster so the team has an interim roster while its owner recruits Drivers.

**Approved rule: Temporary Continuity Assignment (approved 2026-12-19)**
- Assign **all AI Drivers displaced with the replaced AI Team** to the incoming Human Team through a system-managed temporary assignment, as the interim roster.
- Preserve the AI Driver's identity and complete history. Do not convert the AI Driver into a Human Driver.
- Preserve the existing contract's remaining duration and agreed terms.
- No transfer fee or fresh recruitment negotiation is charged for this emergency placement.
- The receiving Human Team assumes the contract's salary obligation during the temporary assignment, using the existing agreed salary and payroll rules. This is confirmed.
- The temporary assignment cannot be sold, loaned onward, or extended automatically.
- The Human Team Owner may recruit/register permanent replacement Drivers through the ordinary Driver market and registration flow.
- When the temporary contract expires, release the AI Driver to the Free Agent pool unless a new valid contract has been completed through the normal workflow.
- If the owner recruits/registers permanent replacement Drivers before the temporary AI contracts expire, transition the temporary AI Drivers out of the active roster only through a contract-safe process. Do not terminate, shorten, or rewrite their existing contracts silently.
- The temporary assignment does not make the AI Drivers Human entities and does not transfer their identity or career history.
- The temporary assignment ends according to the existing contract expiry or a valid, explicitly supported contract-safe roster transition; no automatic extension is allowed.

## 6. Division capacity, promotion, and relegation

### 6.1 Capacity

- Every active division has exactly 12 active team slots.
- Every active division has a maximum/target active Driver roster capacity of 24 (two Drivers per team).
- A replacement, promotion, relegation, takeover, bankruptcy recovery, or division activation must preserve these limits.
- Existing quota logic must be audited. Current project documentation records different legacy limits for Premio and Zwei; this scope changes the target to 12 for every active division. Update all relevant server validation, pending-application counting, UI validation, and tests together.

### 6.2 Division names in scope

| Division | Official name | Tier |
|---|---|---:|
| Division 1 | Caleris Premio | 1 |
| Division 2 | Caleris Zwei | 2 |
| Division 3 | Caleris Tres | 3 |
| Division 4 | Caleris Rookies | 4 |
| Division 5 | Caleris Development | 5 |

The architecture should not hardcode a maximum of two divisions. This delivery explicitly covers up to five named divisions; future divisions must be supportable through configuration rather than requiring a new hardcoded tier model.

### 6.3 Automatic promotion/relegation rules

Promotion/relegation is evaluated from the completed season's official final Team standings and applied through the season lifecycle, not during an active race period.

| Division | Automatic promotion | Automatic relegation |
|---|---|---|
| Caleris Premio (D1) | None | 1 bottom team to D2 |
| Caleris Zwei (D2) | 1 top team to D1 | 2 bottom teams to D3, only if D3 is active |
| Caleris Tres (D3) | 2 top teams to D2 | 2 bottom teams to D4, only if D4 is active |
| Caleris Rookies (D4) | 2 top teams to D3 | 2 bottom teams to D5, only if D5 is active |
| Caleris Development (D5) | 2 top teams to D4 | Bottom-division protection rule |

For any future intermediate division, use the same pattern as D3/D4: two top teams promoted to the division above and two bottom teams relegated to the division below when that lower division is active.

### 6.4 Bottom active division protection

The lowest currently active division has no lower division to relegate into.

- The two bottom Human Teams in the lowest active division are protected from relegation.
- If one or both bottom positions are occupied by AI Teams, those AI Team slots are replaced by eligible AI Teams from the unassigned waiting list.
- The displaced AI Teams retain their records and are not deleted.
- If no eligible AI Team is available, fail closed and alert Admin rather than reducing the division below 12 teams.
- This rule applies to whichever division is currently the lowest active division, not only Division 5.

### 6.5 End-of-season execution and safety

- Promotion/relegation must execute only after all divisions' season results are finalized.
- Process all affected divisions as one coordinated season transition so paired promotions/relegations do not create temporary or committed slot-count violations.
- Preserve completed-season standings and immutable team/driver snapshots.
- Do not promote/relegate a team twice through overlapping automatic and takeover workflows.
- If a division is not active, its promotion/relegation rules do not execute.
- The existing season lifecycle worker and its finalization/activation safeguards must be reused or extended; do not create a competing season clock.

## 7. Human Team takeover of AI slots in the division above

### 7.1 Eligibility and notifications

During the configured takeover window:
- A Human Team Owner may receive a special notification when an AI Team slot is available for takeover in the division immediately above their current division.
- Only teams in the immediately lower adjacent division are eligible to apply.
- Teams two or more divisions below cannot see or apply for that slot.
- Eligibility is not limited by the AI Team's final championship position. Any AI Team slot in the division above can be a takeover target if it is designated available.
- The notification must identify the target division/available AI slot and provide an application action.
- A team that finishes outside the automatic promotion places may still apply through this separate takeover mechanism.
- Takeover does not consume, replace, or alter automatic promotion places earned through the final standings.

### 7.2 Application, voting, and Admin approval

- Human Team Owners submit an application for the takeover opportunity.
- Only teams that have submitted a valid application may appear as candidates in a public vote.
- Any eligible community member may participate in a voting event opened by Admin, using the existing Community Voting system.
- If the number of applicants does not exceed the number of available AI slots, no vote is needed; applications proceed to Admin review/approval.
- **Approved voting tie rule (2026-12-19):** the first vote runs for 48 hours. If the selection result is tied, Admin opens one second vote for 48 hours. If the second vote is also tied, the system selects the candidate Team with the highest average attributes among the candidate Teams participating in that tied vote. There is no third vote. Admin retains final approval/finalization authority.
- If there are more applicants than available slots, Admin may open a public vote to determine which applicant teams are selected for the available slots.
- Voting is not automatic: Admin controls whether and when to open it, and Admin retains the final approval/finalization authority.
- The number of selected teams cannot exceed the number of available AI slots.
- If no team applies, the AI slots remain unchanged.
- Reuse the existing voting lifecycle, one-vote-per-member, privacy, scheduling, and finalization controls. Add a specific voting context/type for division takeover rather than duplicating the voting engine.

### 7.3 Final takeover transaction and cascading eligibility

After the application/voting process is finalized and Admin approves:
1. The selected Human Team moves up exactly one division.
2. The targeted AI Team moves down into the Human Team's former division.
3. The two teams exchange division assignments in one atomic operation.
4. The AI Team remains an AI entity and retains its identity, roster, contracts, history, and records.
5. The Human Team retains its identity, roster, contracts, history, and records.
6. No championship points or automatic promotion results are transferred.
7. The next lower division may then receive its own takeover notifications for newly available AI slots, subject to the same adjacency rule and remaining window.

Example: Human Team Mercy in Zwei applies to take over AI Team Ferrari in Premio. After final approval, Mercy moves to Premio and Ferrari moves to Zwei. Only then can eligible Human Teams in Division 3 be notified about an available AI slot in Zwei.

### 7.4 Takeover time window

- Takeover applications, notifications, voting, approval, and final slot exchange are allowed only from End Season through **H-2 before the next Pre Season begins**.
- Use the authoritative server-side season calendar to calculate this window.
- Do not hardcode a separate duration or use client-device time as the authority.
- Requests outside the window must be rejected server-side.
- Automatic promotion/relegation remains a separate process and must not be blocked by takeover.

## 8. Dynamic division creation and division pages

### 8.1 Automatic creation condition

- New division creation is allowed only during the End Season–Off Season transition window.
- Check only during the End Season/Off Season transition after the current season is finalized. If every active slot across all currently active divisions is occupied by a valid Human Team, schedule the next sequential division for activation at the start of the following season. Never activate a division mid-season.
- Create only the next sequential division; do not skip tiers, and stop at D5 for this delivery.
- A Human Team counts only when its canonical Team is active, valid, and still assigned to an active division at the transition check.
- The 36 persistent AI Teams are never deleted. When a Human Team replaces an AI Team, that AI Team returns to the reserve/unassigned pool. The next division is populated with exactly 12 eligible reserve AI Teams before it becomes active.
- The baseline population guarantees enough reserve AI Teams for sequential D3–D5 activation when all existing active slots have been filled by Human Teams. If an integrity failure leaves fewer than 12 eligible reserve Teams, fail closed, do not activate a partial division, and create an Admin recovery alert.
- Activation is idempotent and creates exactly 12 Team slots and 24 Driver capacity. The new AI-filled division makes the all-Human condition false until its slots are later replaced by valid Human Teams.

### 8.2 Names and delivery limit

- D3: Caleris Tres.
- D4: Caleris Rookies.
- D5: Caleris Development.
- This delivery prepares and supports these five named divisions. Do not invent names for D6+; future tiers should be configurable.

### 8.3 Division pages

- Build the Division 3, Division 4, and Division 5 pages now.
- Each page must reuse the same page structure, navigation conventions, responsive behavior, and component patterns as the existing Premio and Zwei division pages.
- Each page must scope all content to its own division: Team List, Driver List, standings, calendar, results, rankings, stats, and other division-specific data.
- Do not leak or mix teams/drivers/standings from another division.
- Before a division is activated, its page is visible to Admin only.
- Once activated, its page becomes publicly visible according to the existing access model.
- Access control must be enforced server-side/data-side where applicable, not only by hiding navigation links.
- Admin must be able to inspect/configure the inactive division page before activation.

## 9. Season attribute reset system

There are two mutually exclusive reset modes determined by the season number. All resets occur during Off Season.

### 9.1 Seasonal reset

Applies to Seasons 1–4, 6–9, 11–14, and so on: every Off Season except each fifth season.

- Applies to every Team and Driver attribute for both Human and AI entities.
- Each eligible attribute receives an independently randomized reduction from 5 to 10 points, independently per entity and attribute.
- Attribute values may never fall below the minimum of 50.
- An attribute with fewer than 5 points of headroom above 50 is not eligible for reduction. Example: an attribute at 54 remains unchanged.
- For an eligible attribute with less than 10 points of headroom, cap the random reduction at the available headroom so the final value remains at least 50.
- Attributes already at 50 remain 50.
- Random outcomes must be generated server-side and recorded for audit/replay; client-side randomization is not authoritative.
- After all eligible entities and attributes have been successfully processed, publish one global notification confirming the Seasonal Reset completed.
- Do not publish a success notification for a partial or failed reset.

### 9.2 Global reset

Applies every fifth season: Seasons 5, 10, 15, 20, and so on, during Off Season. It replaces the Seasonal Reset for that season; both reset modes must never run in the same season.

- Applies to every Team and Driver attribute for both Human and AI entities.
- Set every attribute to the baseline value **50**.
- Grant **20 Development Points** as a reset bonus, available for instant attribute upgrades without the normal development duration.
- The reset bonus must be recorded separately from ordinary purchased/earned Development Points.
- After all eligible entities and attributes have been successfully processed, publish one global notification confirming the Global Reset completed.
- Do not publish a success notification for a partial or failed reset.

**Approved allocation (2026-12-19):** grant 20 Development Points to every individual Team entity and every individual Driver entity, including both Human and AI entities. The bonus is entity-scoped, separately ledgered, and usable for instant attribute upgrades without normal development duration. Do not grant it once per owner/account.

### 9.3 Reset safety and audit

- Reset selection is based on the authoritative season number, not a manually selected UI label.
- The reset must be idempotent and execute at most once per season.
- Use a durable reset-run record and per-entity outcome/audit details.
- A retry after partial failure must resume/reconcile safely without applying reductions twice or granting duplicate Development Points.
- Preserve contracts, team/driver identity, standings, race results, career history, reputation, financial records, and other non-attribute data.
- Notify globally only after the reset run is fully successful.
- Reset execution must be server-authoritative and inaccessible to ordinary users.

## 10. Admin Manual AI Simulation

### 10.1 Initial execution model

- Initial delivery uses one Admin-only **Run AI Simulation** control; a separate scheduled worker is not required for the first version.
- One authorized action processes all due AI activities that are eligible for the current season phase and configured simulation cycle.
- AI simulation must be server-side. The browser button is only a trigger and must not contain trusted game logic.
- The implementation must remain compatible with adding a scheduled worker later without redesigning AI decision logic.

### 10.2 Simulation safety

- Enforce Admin authorization server-side.
- Use a run ID, database lock/lease, and idempotency keys to prevent overlapping or duplicate runs.
- Persist run status, start/end time, initiating Admin, processed activity categories, counts, failures, and actionable error details.
- Make processing resumable/reconcilable after timeout or interruption. Retrying a run must not duplicate transfers, contracts, payroll, development, purchases, or other side effects.
- Validate current season phase and each activity's eligibility before applying it.
- Show a clear completion/partial-failure result to Admin.
- Keep an audit history of AI Simulation runs.
- Do not expose internal AI simulation controls to Team Owners, Drivers, or public users.

### 10.3 AI activity categories

The exact AI behavior rules must reuse the corresponding Human rules and be separately specified where decisions are needed. Expected categories include:
- AI Team management and roster maintenance.
- AI Driver development.
- Team/Driver scouting and recruitment.
- Contract negotiation, renewal, expiry, and Free Agent activity.
- Transfer Market activity where permitted.
- Team economy/payroll/sponsorship activity where supported by existing rules.
- HQ upgrades and other permitted development.
- Phase-specific end-season/off-season and season preparation actions.

The button must not bypass existing contract windows, season transitions, FIA approval, registration, or economy validation.

## 11. Required UI and notification surfaces

- Admin AI Simulation control and run history.
- AI Team/Driver badges on all name renderings.
- Division 3–5 pages, with Admin-only visibility before activation and public visibility after activation.
- Human Team Owner takeover notifications and application flow.
- Admin takeover application review and optional public voting flow, reusing existing Community Voting.
- Global success notification after a fully completed Seasonal or Global Reset.
- Admin alerts for failed slot replacement, insufficient waiting-list teams, incomplete division population, or interrupted AI Simulation/reset operations.

## 12. Data integrity, authorization, and non-goals

### Required integrity guarantees

- Every active division has exactly 12 active Team slots after every committed operation.
- Active division roster capacity is 24 Drivers.
- Standings and historical season participation can contain more than 12 Teams / 24 Drivers because replaced entities remain in the season classification.
- AI and Human identities remain distinguishable and immutable.
- Slot replacement, promotion/relegation, takeover exchange, division activation, and reset operations are server-authoritative, transactional, auditable, and idempotent.
- All relevant permissions are enforced by database/RPC/Edge Function authorization and existing RLS patterns.
- No operation may delete historical standings or race-result snapshots.

### Explicit non-goals

- No conversion of AI entities into Human accounts or vice versa.
- No deletion of bankrupt/replaced AI entities or AI Drivers.
- No separate AI-only competition or AI-only economy.
- No worker/scheduler requirement for the initial AI Simulation delivery.
- No changes to race scoring, qualifying/sprint/race input, OCR, or legacy Race Engine behavior unless a verified dependency makes a narrowly scoped change unavoidable.
- No arbitrary changes to existing attribute formulas or development costs.
- No activation of a partially populated division.
- No hardcoded D6+ names or division count ceiling in the data model.

## 13. Existing project behavior requiring audit before implementation

The current project documentation records:
- A fixed 12-period season lifecycle: Pre Season, five Race Periods with four Break Balancing Periods between them, End Season, and Off Season. The permanent global calendar uses exactly five days and five unique circuits per Race Period, for 25 global race days/circuits per season. Every active division receives a matching round on each global day using the same circuit/date; new D3–D5 divisions inherit the same schedule.
- Pre Season: 7 days.
- Each Break Balancing Period: 2 days.
- End Season: 5 days.
- Off Season: 7 days.
- Every Race Period is exactly five days; Pre Season remains 7 days, each Break Balancing Period 2 days, End Season 5 days, and Off Season 7 days. Only Season 1 has a manually selected start date; later starts derive from the previous Off Season end. The server validates 25 globally unique circuits, matching round/date/circuit mappings across all divisions, and the maximum 1–3 circuit changes offered by FIA AI Schedule Assistant per later season.
- The existing lifecycle worker finalizes a season and activates a complete next-season draft.
- Existing voting supports scheduled/immediate opening, one vote per member, Admin finalize/cancel, and aggregate results after closure.
- Existing Driver recruitment, contracts, loans, transfers, and season roster activation have server-side validation and immutable season snapshots.
- Existing project documentation records legacy team quotas of 12 for Premio and 14 for Zwei. This scope requires 12 for every active division, so all quota sources must be found and reconciled.
- Existing Driver and Team development attributes use a 50–100 range.

These are audit starting points, not permission to assume every listed feature is fully data-backed or production-ready. Verify actual code, migrations, RPCs, and tests before implementation.



### 13.1 Stage 1 implementation audit findings — 2026-12-19

- **Active registration path:** Paddock Access uses submit_main_event_registration_v2 and Admin Registered Member approval uses admin_review_main_event_registration_v2. The older admin_review_member_registration function is called internally to create the canonical Team/Member records.
- **Existing quota mismatch:** both active registration RPCs currently enforce 12 Premio slots and 14 Zwei slots. The approved AI scope requires exactly 12 for every active division. Both submission-time and approval-time checks must be updated together, including pending applications and AI replacement reservations.
- **Initial capital/engine flow:** the existing Human Owner approval flow funds Driver wallet at €10m, Team wallet at €800m in Premio or €500m in Zwei, and charges €80m for a newly manufactured engine. AI Team initialization must use the same configured Human Team economics and the same engine lifecycle, not invent a separate economy.
- **Season snapshots:** private.sync_season_roster reads canonical members, effective Driver team contracts, and teams.division_key. It creates immutable season Driver/Team snapshots and zero-point standings. AI Drivers should use canonical members IDs and valid economy_driver_contracts; AI Teams should use canonical teams IDs. Reserve AI Teams must not be assigned an active division key.
- **AI interaction boundary:** the existing Driver Training, Team Development, and Team HQ start RPCs require a Human auth profile/Owner identity. AI entities have no auth.users account by design, so AI actions must use narrowly scoped server-side/service-role routines with the same underlying validations and ledgers. Do not create fake Human profiles to bypass this.
- **Development durations audited:** Driver Training uses the configured mode duration_seconds; Team Development uses 3 hours per requested attribute point; Team HQ uses the configured construction_days_by_level. The approved 1.10× multiplier must be applied only to AI task duration, with ceiling-to-minute rounding where the task uses minutes/seconds; all costs and outcomes stay unchanged.
- **Registration/season interaction:** a Human Owner selects initial_division in Paddock Access; Admin approval creates the Team and assigns its division. admin_set_team_division remains Off Season-only and must not be weakened globally. The AI replacement must be a dedicated atomic path in the registration approval flow, not a broad change to the existing division-assignment guard.
- **Database environment differences:** Testing intentionally contains Race Engine test tables/functions and circuit geometry revision schema not present in Production. Do not remove or copy those objects. The AI foundation migration is the same version in both migration ledgers; the legacy ledger histories remain environment-specific.

- **Insert-trigger dependency map:** Team inserts automatically seed HQ facilities, Team Wallet, Team Development parts, merchandise products, and base valuation. AI Team seeding should reuse these canonical triggers and then fund the Team Wallet through the existing economy ledger. Driver role activation triggers Driver wallet, Bronze license default, Driver attributes, Driver Development attributes, mentality baseline, market-value refresh, referral sync, role achievement, and Team milestone refresh. AI Driver creation must ensure AI subtype metadata exists before role activation, and referral-code/role-achievement triggers must explicitly skip AI entities; do not disable all triggers or bypass wallet/development seeding.



## 14. Remaining decisions and verified implementation blockers

The following are not blockers for the AI identity schema, but must be resolved before their corresponding later stages begin:

1. **Resolved — existing Testing roster are dummy fixtures (confirmed 2026-12-19):** The user confirmed that all 13 existing TEST-prefixed Teams and their associated Driver records are temporary testing data and must be replaced by the AI population. They are not eligible for the next competition season. Preserve all existing completed-round results, season standings, snapshots, contracts, and audit history; do not hard-delete canonical records or historical data. Stage 2 must transition the fixture roster out of active competition through a versioned, auditable, idempotent migration/process, then seed exactly 24 active AI Teams (12 Premio, 12 Zwei), 12 reserve AI Teams, and 84 AI Drivers in the shared Free Agent pool. Testing is the live Vercel-connected database, so fixture deactivation and replacement must be coordinated with complete application support and verified atomically; do not run an intermediate destructive data update before the replacement flow is ready. Production currently has no Team/Driver fixture records and must receive schema only, not Testing seed data.

2. **Resolved — simulation cadence and order (Stage 4, 2026-12-19):** One Admin action processes all currently due activities eligible for the active season phase and never advances the calendar. Each entity/activity has an independent 12–168-hour interval calculated from its numeric activity weight and matching personality affinity; idle probability is a separate deterministic gate. The decision seed and schedule are persisted before side effects. Unsupported actions are audited as skipped.
3. **Resolved — takeover voting tie (2026-12-19):** first vote 48 hours; if tied, one second vote for 48 hours; if still tied, select the candidate with the highest average Team attributes among candidates participating in the tied vote. No third vote. Withdrawal/Admin validation edge handling remains fail-closed and must be tested.
4. **Resolved from the existing fail-closed scope rule (2026-12-19):** if fewer than 12 eligible reserve AI Teams are available, do not activate a partial division; create an Admin recovery alert and leave the previous active division set unchanged.
5. **Resolved — Reset bonus representation and spending (Stage 4, 2026-12-19):** Global Reset awards 20 DP per individual Team and Driver entity, Human and AI, into a separate reset-bonus account and ledger. Human and AI instant upgrades use the same attribute bounds, cost/efficiency rules, history records, and reset-bonus spend ledger. Ordinary DDP/TDP balances remain separate; award-cycle idempotency prevents duplicate spending across later Global Resets.

**Resolved by approved rules/source audit:** AI development/HQ speed is 1.10× Human duration; all 84 AI Drivers start in the shared Free Agent pool; Temporary Continuity Assignment is approved with all displaced AI Drivers moving temporarily and salary obligation assumed by the receiving Human Team; Global Reset DP is granted per individual Team and Driver entity; Team replacement tie selection reuses the last eligible AI Team in the authoritative official standings order when points tie; every AI entity has a distinct persistent profile and independently evaluated behavior/development.

The Testing AI Team active/reserve seed allocation may proceed after the replacement implementation and its atomic fixture-transition path are ready. Do not alter the existing 13 Teams or their associated Driver/contract state in isolation.

## 15. Delivery workflow — five mandatory stages

The implementation is divided into **five stages**. Each stage must be completed end-to-end in one focused work session before starting the next stage. Do not stop a stage merely to send progress chatter. Continue through implementation, required migrations, QA/CI, and stage documentation updates until that stage is complete or a genuine blocker requiring user approval is discovered. A stage is not complete while its required tests fail or its database migration is unsynchronized.

### Stage 1 — Repository audit, decisions, architecture, and database foundation
- Re-audit `point.md`, repository code, dependencies, existing schemas, RLS, RPCs, Edge Functions, and season lifecycle.
- Resolve or explicitly isolate remaining formulas and tie-break decisions before implementation.
- Design AI/Human entity identity, shared Driver Free Agent pool, AI badge, division configuration, active roster vs standings history, reset ledger, and AI simulation run model.
- Prepare versioned Supabase migrations and seed strategy.
- Apply and verify schema migrations in **Testing Supabase first**, then synchronize the same compatible schema migrations to **Production Supabase** after validation.
- Keep production free of dummy/test seed records. Seed operational AI population only through a reviewed, idempotent, production-safe seed migration/process.
- Update `point.md` for approved gameplay rules and formulas before implementing them.
- **Exit gate:** architecture/dependency audit documented; migrations applied and verified in both databases; no legacy Race Engine/OCR regression; technical design approved.

### Stage 2 — AI entities, shared Driver pool, replacement, and temporary continuity
- Implement 36 AI Teams and 84 persistent AI Drivers with complete profiles and reusable AI badges.
- Make all 84 AI Drivers initially available in one shared Free Agent pool; AI and Human Teams recruit from the same pool.
- Implement AI progression and HQ pace only after exact approved values are documented.
- Implement Human Team registration replacement, lowest-points AI selection, bankruptcy state, waiting-list fill, standings-history preservation, and zero-point entry.
- Implement the approved Temporary Continuity Assignment: all displaced AI Drivers move temporarily to the new Human Team; the Human Team assumes existing salary obligations; original contracts and AI identities remain intact.
- **Exit gate:** AI/Human identity and recruitment flows pass tests; active slots remain exactly 12 teams/24 driver capacity; historical standings remain intact; migrations remain synchronized to both databases.

### Stage 3 — Division lifecycle, promotion/relegation, takeover, and division pages
- Implement configurable D1–D5 definitions and exact 12-team slot rules.
- Implement automatic promotion/relegation and lowest-active-division protection.
- Implement End Season takeover notification, adjacent-division applications, optional reuse of Community Voting, Admin approval, atomic team exchange, and cascading eligibility.
- Build Division 3 Caleris Tres, Division 4 Caleris Rookies, and Division 5 Caleris Development pages, with Admin-only inactive visibility and public visibility after activation.
- Implement End Season/Off Season dynamic division activation with 12 reserve AI Teams, idempotency, and Admin recovery alerts.
- **Exit gate:** promotion, relegation, takeover, voting, division creation, access control, and history tests pass; all active divisions have exactly 12 teams and no cross-division data leakage.

### Stage 4 — Season resets and Admin AI Simulation
- Implement Seasonal Reset and every-fifth-season Global Reset.
- Global Reset sets all Team/Driver attributes to 50 and grants 20 entity-scoped Development Points to every Team and every Driver (Human and AI).
- Implement server-side random seasonal reductions, minimum attribute 50, auditability, idempotency, and success-only global notifications.
- Implement one Admin-only Run AI Simulation button, server-side orchestration, phase-aware activities, run locks, idempotency, resumability, and audit history. No scheduled worker is required for initial release.
- **Exit gate:** reset boundary, bonus-ledger, duplicate-prevention, simulation concurrency/recovery, authorization, and notification tests pass; migrations are synchronized to both databases.

### Stage 5 — Full QA, security, dual-database verification, deployment, and merge
- Run all relevant unit, integration, regression, authorization/RLS, build, and full CI checks.
- Verify both Supabase databases have the intended migration versions and compatible schema; verify production has no dummy/test seed data.
- Verify Vercel Preview and production deployment behavior without changing the existing Vercel-to-database connection configuration.
- Verify legacy Race Engine/OCR and unrelated Caleris systems remain unaffected.
- Update this scope document and `point.md` with final implementation evidence and remaining limitations.
- Merge the implementation branch to `main` only after QA and CI pass; verify the post-merge deployment and database state.
- **Exit gate:** QA/CI green, both databases synchronized, deployment verified, documentation current, and merge completed.

**One-session rule:** Each of the five stages is a complete work unit. Finish all feasible work and fix QA/CI failures within that stage before moving on. If a true dependency, security, data-integrity, or scope ambiguity blocks safe completion, stop that stage and report the exact blocker and required decision rather than shipping a partial or unsafe implementation.

## 16. Implementation checklist

All items begin as **Not started**. Update status and evidence as work progresses.

### Phase A — Audit and technical design
- [x] Audit existing Team/Driver identity schemas and ownership/source markers. Existing canonical teams and members tables have no AI subtype/source marker. Profiles are auth-user-bound and must not be fabricated for AI.
- [x] Audit Team/Driver name rendering surfaces for centralized AI badge support. Audited shared read models and high-traffic roster, market, FIA, admin, history, ecosystem, chart, livery, and public profile surfaces; `scripts/test_profile_directory_links.py` enforces the AI identity contract across these surfaces.
- [x] Audit active division/team/driver slot constraints and legacy 12/14 quota logic. Current Testing has 7 Premio and 6 Zwei Teams.
- [x] Audit season standings and immutable per-round/historical snapshots. The existing season roster sync snapshots season Drivers/Teams and seeds zero-point standings without deleting prior season rows.
- [x] Audit contract, salary, payroll, Free Agent, registration, transfer, and loan lifecycles. Reviewed salary-band validation and immutable contract terms, Owner/Principal negotiation authorization, AI service-role recruitment, FIA registration, End Season/Off Season Free Agent transitions, transfer/loan windows, loan-season salary splits, payroll claims, and immutable season snapshots. Stage 2 adds contract-safe continuity paths without bypassing existing lifecycle guards.
- [x] Audit current season lifecycle worker and documented End Season/Off Season/Pre Season boundaries. Reuse the existing season clock.
- [x] Audit existing Community Voting schema and lifecycle for takeover voting reuse. Existing poll scheduling, season/period context, candidate options, authenticated vote casting, admin finalization/cancellation, and shared-winner tie policy are documented. Stage 3 can reuse this system; takeover-specific eligibility and exchange remain separate.
- [x] Audit Division 1/2 page components/routes and access control. `src/App.tsx` routes Global/Premio/Zwei to `PanelPage`; `src/PanelPages.tsx` defines the current two division tabs. Existing public main-event routes and authenticated panel/admin gates were reviewed. D3–D5 activation/access behavior remains Stage 3 scope.
- [x] Audit attribute development and HQ upgrade timing formulas before applying the approved 1.10× multiplier. Human duration sources remain the existing Development/HQ configuration and server workflows. The shared private AI duration helper applies 1.10× with ceiling to whole minutes only for AI; Human duration, costs, gains, and upgrade quality remain unchanged.
- [x] Produce and approve the technical design and migration plan. Identity separation, shared Free Agent model, roster/standings distinction, transaction boundaries, migration order, dual-database deployment, and fail-closed replacement behavior are recorded in this scope and implemented through the 17 versioned migrations.

### Phase B — AI identity and population foundation
- [x] Implement distinct AI Team identity/source model.
- [x] Implement distinct AI Driver identity/source model.
- [x] Prepare/seed 36 complete AI Team records (24 initial active, 12 initial reserve).
- [x] Prepare/seed 84 complete AI Driver records.
- [x] Implement reusable AI badge rendering for every Team/Driver name surface.
- [x] Implement AI profile/list/detail visibility and filters.
- [x] Implement AI-vs-Human shared gameplay validation.
- [x] Implement approved AI development and HQ speed differences.
- [x] Reconcile the existing 84 AI Driver names against the supplied Pool_Nama_v2 nationality-to-culture rules; verify 84/84 names are unique.
- [x] Assign 36 distinct, persistent AI Team crest asset keys and unique SVG assets; enforce unique logo asset keys in the AI Team subtype table.
- [x] Add database guards preventing AI Driver identities from receiving Premium subscriptions or profile cosmetics.
- [x] Resolve AI identity badges centrally from canonical Team/Member directory read models, including Job Search listings.


### Phase C — Slot replacement and temporary roster continuity
- [x] Implement 12-team/24-driver active division capacity across all active divisions.
- [x] Implement lowest-points AI Team replacement on eligible Human Team registration.
- [x] Preserve replaced AI Team/Driver season standings and historical snapshots.
- [x] Initialize incoming Human Team standings at zero.
- [x] Implement bankrupt/inactive AI Team state without deletion.
- [x] Implement AI waiting-list replacement for independent bankruptcy vacancies.
- [x] Implement approved Temporary Continuity Assignment contract/roster workflow.
- [x] Add transaction, concurrency, retry, and audit tests.

### Phase D — Promotion/relegation
- [ ] Implement D1–D5 configurable tier relationships.
- [ ] Implement final-standings automatic promotion/relegation rules.
- [ ] Implement lowest-active-division Human protection and AI waiting-list replacement.
- [ ] Integrate with completed-season finalization and next-season roster snapshots.
- [ ] Preserve exactly 12 active Team slots and 24 Driver capacity through the transition.
- [ ] Add multi-division, edge-case, and historical standings tests.

### Phase E — Takeover system
- [ ] Implement adjacency-based Human Team eligibility.
- [ ] Implement takeover notifications and application UI.
- [ ] Implement Admin review and available-slot calculation.
- [ ] Reuse Community Voting for optional public takeover voting.
- [ ] Implement tie/withdrawal handling after decisions are approved.
- [ ] Implement atomic Human Team ↔ AI Team division exchange.
- [ ] Implement cascading notifications to the next lower division.
- [ ] Enforce End Season through H-2 Pre Season server-side.
- [ ] Test that takeover never changes automatic promotion places or championship points.

### Phase F — Dynamic divisions and pages
- [ ] Build Division 3 (Caleris Tres) page with Division 1/2 structure.
- [ ] Build Division 4 (Caleris Rookies) page with Division 1/2 structure.
- [ ] Build Division 5 (Caleris Development) page with Division 1/2 structure.
- [ ] Scope each page's Team/Driver lists, standings, calendar, results, and stats to its own division.
- [ ] Enforce Admin-only access while inactive and public access after activation.
- [ ] Implement idempotent End Season/Off Season auto-creation when all active division slots are Human-occupied.
- [ ] Populate each new division with 12 eligible reserve AI Teams before activation.
- [ ] Add Admin alert/recovery flow for insufficient reserve population.

### Phase G — Attribute resets
- [x] Implement fifth-season Global Reset selection.
- [x] Implement other-season Seasonal Reset selection.
- [x] Implement independent server-side random reductions with minimum 50.
- [x] Implement Global Reset baseline 50 and approved 20 Development Point allocation.
- [x] Implement durable reset-run and per-entity audit records.
- [x] Implement safe retry/reconciliation without duplicate reduction or bonus.
- [x] Publish global success notification only after full completion.
- [x] Test Seasons 1–10 and boundary values 50–60.

### Phase H — Admin AI Simulation
- [x] Implement Admin-only Run AI Simulation button.
- [x] Implement server-side run orchestration and phase-aware activity eligibility.
- [x] Implement run lock, idempotency, durable status, and audit history.
- [x] Implement safe interruption recovery and partial-failure reporting.
- [x] Implement AI activity scheduling, per-entity cadence, phase-aware eligibility, deterministic decisions, persistence, locking, retry, and audit orchestration.
- [x] Implement AI Driver market offer-response executor (Stage 6 Batch 1): active-season/latest-pending Human Team Owner offers only, configured license salary-band validation, deterministic accept/reject/counter through the existing server-only canonical negotiation RPC; no outbound AI applications/offers.
- [ ] AI Driver feedback remains explicitly blocked: audit found no supported Driver-feedback workflow/table/RPC; simulation records `no_supported_driver_feedback_workflow` and does not substitute support tickets or invent data contracts.
- [x] Implement regular AI Team Development cash-funded project executor beyond the existing Global Reset TDP bonus path, using canonical pricing, per-part capacity, wallet transaction, idempotency, job, completion, and history records; AI duration is 1.10× rounded up to a whole minute.
- [x] Implement AI Team HQ project selection/start/completion and condition-below-50 maintenance using canonical facility config, maintenance pricing/audit, advisory lock, project capacity, Team Wallet/VreeoBank transaction, idempotency, project records, and operational-effect refresh path; due projects finish even after AI Team bankruptcy/replacement; AI duration is 1.10× rounded up to a whole minute.
- [x] Implement AI Team commercial/sponsorship executor (Stage 6 Batch 2) using existing Sponsor Pool offers, deterministic accept/reject, canonical contract/schedule/bonus/target records, full commitment budget guard, and AI actor audit.
- [x] Complete AI Race Weekend pre-race dependency audit (Stage 6 Batch 2). No supported AI pre-race write contract exists; keep the action phase-gated and skipped with no_supported_race_weekend_preparation_contract. Do not mutate FIA sessions, OCR, snapshots, official results/scoring, standings, or Race Engine systems.
- [ ] Define and implement the approved bounded AI risk-action whitelist and executor (Stage 6 Batch 3).
- [x] Verify no contract, payroll, transfer, development, or economy side effects can duplicate.
- [x] Keep orchestration compatible with a future scheduled worker.

### Phase I — QA, security, and release
- [x] Unit tests for AI identity, attributes, badges, and reset formulas.
- [ ] Integration tests for registration replacement, bankruptcy replacement, and driver continuity.
- [ ] Integration tests for standings history after mid-season replacement.
- [ ] Integration tests for promotion/relegation and bottom-division protection.
- [ ] Integration tests for takeover eligibility, voting, approval, and atomic exchange.
- [ ] Integration tests for dynamic division creation and access visibility.
- [x] Integration tests for reset idempotency, notifications, and retries.
- [x] Integration tests for AI Simulation concurrency, recovery, and authorization. Non-Admin reset/simulation RPC calls were rejected; concurrent simulation calls serialized on the season advisory lock; immediate retry processed zero duplicate decisions; per-entity bonus failures were isolated.
- [x] Verify RLS/RPC/Edge Function authorization and Admin-only controls.
- [x] Run project validation, TypeScript/application checks, production build, and full Caleris CI.
- [x] Verify Vercel Preview deployment and relevant database migration state.
- [x] Merge PR #503 to `main` after QA/CI approval (`652fde44923ae814c6df67192ab0a3eba81e9671`).
- [x] Verify Production deployment and migration state after merge: Vercel deployment `dpl_CpEsg1Vwcq6bk89c3ghqVfCj9PWP` is READY with `calerismasters.com` and `www.calerismasters.com` aliases; main Caleris CI run `50467838483` passed all 67 steps; Stage 4 Testing/Production migration ledgers and schema/function fingerprints match; Production AI/reset/simulation/bonus data remains zero.

## 16. Progress Log

### 2026-12-19 — Stage 2 population and identity integration

- **Applied in Testing only:** idempotent seed `supabase/seed/ai_population_testing.sql` created 36 complete canonical AI Team records (12 active Premio, 12 active Zwei, 12 reserve) and 84 canonical AI Driver records in the shared Free Agent pool. AI Teams have team wallets, canonical Team profiles, HQ/development parts, and assigned engines; AI Drivers have canonical Driver attributes, development attributes, and wallets. No AI Driver was given an invented opening cash grant.
- **Fixture handling:** 13 confirmed TEST fixture Teams are recorded in `caleris_ai_fixture_archives`; their canonical Teams, Members, contracts, and historical rows were not hard-deleted. Active directory read models exclude archived fixtures. The seed is versioned and idempotent; a second execution completed as a no-op.
- **Production:** schema migrations only; AI Team/Driver/archive row counts remain zero.
- **Migration parity:** Testing and Production both record `20261218171521_ai_population_identity_foundation`, `20261218175902_ai_population_stage2_core`, and `20261218180017_ai_duration_human_preserve`.
- **Implemented on branch:** AI Team/Driver subtype metadata, registration capacity calculation, lowest-points AI replacement, bankrupt state without deletion, zero-point Human entry, temporary continuity assignment and contract-preserving transfer, continuity bench-on-human-recruitment hook, fixture-aware season read models, AI duration multiplier helper, public AI profile/search support, reusable AI badge component, and badge integrations in Driver Market, Team Summary, public Team/Member profiles, global search, takeover market, Driver Contracts, Driver Registration, directory pages, chart labels, and Driver Exhibition.
- **QA evidence:** Testing population checks passed (36/24/12 Teams, 84 free-agent Drivers, 24 active Team engines, 84 Driver attribute rows, 672 Driver development rows, 576 Team development parts, 13 archived fixtures). AI duration helper checks passed (AI 1.10× rounded to minute; Human duration unchanged). A rollback-only integration test passed for replacement, contract transfer, AI bankruptcy, and Temporary Continuity Assignment; all test rows were rolled back.
- **CI:** First PR check exposed a Deno type mismatch in AI Team search results; corrected in the branch. Latest CI run is pending. Full app/browser/regression checks have not yet passed on the current head.
- **Vercel:** No Preview deployment is available yet for this branch. Production DB binding was not changed. No merge to `main` has occurred.
- **Remaining Stage 2 work:** Complete the badge-surface audit, complete AI/Human recruitment and AI response/AI Team recruitment integration, run full regression and browser QA, deploy the updated `member-directory` Edge Function to the intended environment(s), verify Preview, then pass CI and Stage 2 exit gate. Stage 2 remains open; do not begin Stage 3 yet.


### 2026-12-19 — AI speed, diversity, and implementation audit

- **Approved:** AI Driver Development, AI Team Development, and AI Team HQ Upgrade use 1.10× Human duration. Cost and result remain identical to Human; only duration changes and rounds upward to the next minute.
- **Approved:** Every AI Team and AI Driver has a unique persistent personality, profile details, activity preferences, development priorities, and per-entity decision seed. Simulation must evaluate entities independently and must not give the whole AI population the same activity or development target.
- **Confirmed:** All 84 AI Drivers start in one shared Free Agent pool; AI and Human Teams recruit from the same pool.
- **Confirmed:** Temporary Continuity Assignment is approved: all AI Drivers displaced with the replaced AI Team move temporarily to the incoming Human Team, which assumes their existing salary obligations. Existing contracts/identity/history remain intact; no transfer fee or automatic extension.
- **Confirmed:** Global Reset grants 20 Development Points to every individual Team entity and every individual Driver entity, Human and AI.
- **Repository audit:** Main has no existing AI Team/Driver implementation. Canonical teams and members tables already feed contract, payroll, standings, Driver/Team development, HQ, and market read models. profiles.user_id is FK-bound to auth.users; AI must not receive fabricated auth users/profiles. Technical design will use separate AI subtype metadata linked to canonical Team/Driver entity IDs so existing FKs remain valid.
- **Database audit:** Testing contains 13 Teams (7 Premio, 6 Zwei), 41 Members, 24 contracts, and 25 completed rounds per division; Production contains no Team/Member/season rows. Testing-only Race Engine test tables/functions and circuit revision schema are intentional and must remain untouched. Core Team/Driver/season functions audited so far have matching definitions between environments. Migration ledgers differ historically (Testing 490, Production 469); do not normalize by dropping environment-specific Race Engine entries.
- **Blocker:** The existing 13 Testing Teams have no explicit test-fixture flag. Seeding 24 AI Teams as active on top of them would violate the 12-team-per-division rule. The exact treatment of those 13 TEST-prefixed Teams must be confirmed before active AI Team seeding. No existing data has been changed.
- **Branch:** feat/ai-population-stage-1-2, created from current main.
- **Completed:** Added migration `20261218171521_ai_population_identity_foundation.sql` with separate AI Team/Driver subtype metadata, public read-only identity policies, service-role-only writes, persistent per-entity decision seeds, and the 1.10× AI duration helper. Applied to Testing and Production; both migration ledgers now record the same version `20261218171521`.
- **Completed:** Audited the active Paddock Access registration path, division quota checks, initial Team/Driver capital and engine costs, season snapshot sync, and current Driver Training/Team Development/Team HQ duration sources. Detailed findings are in Section 13.1.
- **Verified:** Both databases expose the two AI subtype tables with RLS enabled; anon/authenticated can read but cannot insert; AI subtype row counts remain zero in both environments. No Human records, wallets, season standings, or Race Engine tables were changed.
- **Checkpoint note (superseded):** At this historical checkpoint, AI population seed, application code, QA/CI, deployment, and merge were still pending. Later progress logs below supersede this status.

### 2026-12-19 — User decisions confirmed and five-stage workflow added

- **Approved:** Temporary Continuity Assignment. All AI Drivers displaced with the replaced AI Team move to the incoming Human Team temporarily; the Human Team assumes their existing contract salary obligations; original AI identities/contracts are preserved; no transfer fee or automatic contract extension; expiry/release and replacement roster transitions must remain contract-safe.
- **Approved:** All 84 AI Drivers start in one shared Free Agent pool and can be recruited by either AI Teams or Human Teams. A signed Driver is no longer an available Free Agent until valid release/contract expiry.
- **Approved:** Global Reset grants 20 Development Points to every individual Team entity and every individual Driver entity, Human and AI, not once per owner/account.
- **Completed:** Added five mandatory delivery stages, each required to finish in one focused work session with implementation, migrations, QA/CI, and documentation updates before proceeding.
- **Completed:** Explicitly required Supabase migrations to be applied and verified in Testing first and then synchronized to Production; no dummy/test seed data in Production.
- **Not started:** Application implementation, database migrations, seed data, UI, AI simulation, resets, QA, and deployment.

### 2026-12-18 — Scope documentation created

- **Completed:** Reviewed current `point.md` and README season lifecycle, contract, voting, quota, and development notes.
- **Completed:** Recorded the user-provided AI population, replacement, division, takeover, reset, and Admin simulation scope.
- **Clarified:** The 84 AI Drivers are the total persistent AI Driver population and all start in the shared Free Agent pool; AI and Human Teams recruit from the same pool.
- **Completed:** Confirmed permanent global season durations: Pre Season 7 days; each Break Balancing Period 2 days; every Race Period exactly 5 days; End Season 5 days; Off Season 7 days. Each Race Period contains five global race days with five unique circuits, for 25 global race days/circuits per season; every active division receives a matching round on each date and circuit.
- **Completed:** Created this dedicated living scope document on a new documentation branch.
- **Not started:** All application code, UI, database schema/migrations, seed data, AI simulation, reset, and deployment work.
- **Open:** Remaining items are listed in Section 14, including AI development/HQ speed values and tie-break/cadence edge cases.
- **Next:** Complete Stage 1 audit/design and dual-database migration planning before feature implementation.

### Update template for every future work session

Append a dated entry with:
- Work completed and exact files/migrations/routes changed.
- Work attempted but not completed, including reason.
- QA/CI results and run links/identifiers.
- Preview/production deployment state when relevant.
- Database migration state for **both Testing and Production Supabase** without exposing secrets; record migration identifiers and verification results separately.
- Remaining checklist items and the next concrete step.
- Any newly discovered risks or decisions requiring user approval.

## 17. Change control

- Keep this file updated after every implementation progress session.
- Update the checklist immediately when work starts, completes, is blocked, or is deferred.
- Record decisions in Sections 5 and 14 and in the relevant scope section; do not rely on chat history alone.
- When a previously unresolved decision is approved, mark it as approved with the date and update the implementation requirements before coding.
- Keep `point.md` synchronized with approved gameplay formulas and contracts. Do not change unrelated project documentation or systems.
- Every schema migration in this scope must be versioned, tested against Testing Supabase first, then applied and verified against Production Supabase. Keep both databases synchronized with the same intended schema version. Never seed dummy/test records into Production.
- Do not alter the existing Vercel database connection as part of migration work.


### 2026-12-19 — Testing fixture status confirmed

- **Resolved:** User confirmed the 13 existing TEST-prefixed Teams and their associated Driver records are dummy testing fixtures and must be replaced by the AI population.
- **Required preservation:** Completed race results, historical standings/snapshots, contracts, and audit history must remain intact. Fixture canonical records must not be hard-deleted.
- **Target allocation confirmed:** 24 active AI Teams (12 Premio + 12 Zwei), 12 reserve AI Teams, and 84 AI Drivers in the shared Free Agent pool.
- **Safety constraint:** Testing is connected to the current live Vercel app. Do not deactivate or detach fixture records in isolation; Stage 2 must deploy the complete replacement flow and perform the transition atomically. Production receives schema only and no test seed.
- **Next:** Implement Stage 2 against the audited canonical Team/Driver, contract, wallet, development, and season-snapshot lifecycles; then run QA/CI and deploy Preview before any live roster transition.


### 2026-12-19 — Stage 1 verification follow-up

- GitHub Actions run `50347840998` completed successfully: dependency/security gates, Deno type checks, application check/build, unit/schema validation, Playwright browser smoke tests, Python validation, regression suites, and Supabase schema parity guard all passed.
- The AI identity foundation migration remains applied and verified in both Testing and Production from the previous execution log.
- Confirmed Testing fixtures explicitly: 13 Teams named `TEST · …`, with 25 active Driver contract rows across those teams. These canonical records and completed history are preserved pending atomic replacement.
- Vercel has not produced a Preview deployment for `feat/ai-population-stage-1-2` yet. No Production promotion or merge has been attempted.
- **Stage 1:** schema foundation and audit complete; final deployment gate pending a real Preview build.
- **Historical checkpoint (superseded):** Stage 2 was incomplete at this point. Subsequent logs record the canonical population, fixture retirement, profile badges, recruitment paths, and integration QA.


### 2026-12-19 — Migration parity and CI repair

- **Migration parity verified:** Testing and Production both contain the seventeen Stage 1–2 migration versions `20261218171521`, `20261218175902`, `20261218180017`, `20261218180219`, `20261219014641`, `20261219014955`, `20261219015956`, `20261219020235`, `20261219020610`, `20261219020935`, `20261219021012`, `20261219021100`, `20261219021146`, `20261219021254`, `20261219021706`, `20261219021750`, and `20261219021858` with matching names. Production AI population remains zero.
- **Ledger reconciliation:** Removed duplicate auto-generated ledger entries for the already-applied engine-manufacturing route migration, retaining the original shared version `20261218180219`; the migration file now uses the same version.
- **Testing population reverified:** 36 AI Teams (12 Premio active, 12 Zwei active, 12 reserve), 84 AI Drivers all Free Agents, 24 active Team wallets, 84 Driver wallets, 84 Driver attribute rows, 672 Driver development rows, 576 Team development parts, and 13 archived fixture Teams.
- **CI repair:** Updated `scripts/validate.py` to assert the AI-aware team/member directory contract rather than the old direct `teams` query. The previous CI run failed only at that stale source assertion after TypeScript, 263 unit tests, browser smoke, and build steps had passed. The corrected head is running full CI again.
- **Historical checkpoint (superseded):** Preview build and remaining implementation items from this commit were replaced by the later Phase B/C completion and release-gate logs below.


### 2026-12-19 — Continuity lifecycle and public AI directory

- **Temporary Continuity Assignment fixed:** `private.caleris_ai_bench_continuity_drivers` now completes the assignment and ends the temporary economy/legacy contract when a Human Team signs a replacement Driver, or when the AI Driver's temporary contract expires. It returns the AI Driver to the shared Free Agent pool and marks the season snapshot as hiatus. This closes the prior bench-only behavior that could leave the AI Driver attached to the Human Team indefinitely.
- **Rollback integration QA passed:** both termination paths passed in a single transaction with no persistent QA rows. Human replacement ended the oldest continuity assignment and its contract; AI contract expiry independently completed the assignment and released the Driver.
- **Human recruitment QA passed:** a rollback-only test created a temporary Human Team, submitted a €5m offer to an AI Free Agent through the existing Human recruitment RPC, and verified the pending negotiation/offer. The transaction was rolled back; no QA Team or offer persisted.
- **Public identity read models extended additively:** public member directory now includes all 84 AI Drivers and `is_ai`; public race participants, team profiles, and final standings expose AI identity flags. Anonymous read verification returned 84 AI public member records and 36 AI public Team profile records.
- **Migration parity:** Testing and Production both now carry matching Stage 1–2 versions through `20261219020235`. Production remains schema-only with zero AI population; Vercel's existing Testing DB binding is unchanged.
- **Badge coverage expanded:** FIA Operations, Community Hub predictions, Brand Ecosystem, public Team/Driver history, progression charts, livery/admin selection, and the existing roster/market/profile surfaces now pass AI identity into the shared badge component.
- **Historical checkpoint (superseded):** At this point, AI Team recruitment and duration integration were still open. Later entries record both server-side recruitment paths and the duration helper as implemented and tested.


### 2026-12-19 — Testing fixture roster deactivation

- **Critical roster leak fixed:** archive rows existed for all 13 confirmed Testing fixtures, but their canonical `teams.division_key` values were still populated. `private.sync_season_roster` uses canonical division assignments for Driver eligibility, so leaving those values set could have reintroduced dummy fixtures into the next season.
- **Versioned idempotent fix applied to both Supabase projects:** migration `20261219020610_ai_fixture_roster_deactivation.sql` clears `division_key` and `takeover_listed` only for Team IDs in `caleris_ai_fixture_archives`. It does not delete Teams, Drivers, contracts, standings, snapshots, results, or audit history.
- **Post-migration verification:** exactly 12 active AI Teams remain in Premio and 12 in Zwei; all 13 fixture Teams have no active division; all 25 fixture Drivers and 27 economy contracts remain preserved; 50 completed rounds, 600 historical round-standing rows, and 24 historical final-standing rows remain intact.
- **Production remains schema-only:** no AI population, fixture archive rows, or Testing fixture records were copied into Production. Migration history now matches across both projects through `20261219020610`.
- **Historical checkpoint (superseded):** The remaining release gate at this point has been narrowed to current-head CI, Edge Function deployment/smoke, Vercel Preview QA, merge, and production deployment.


### 2026-12-19 — Stage 1–2 implementation and integration QA

- **Phase B complete:** canonical AI identity tables, 36 AI Teams (24 active / 12 reserve), 84 unique AI Drivers, complete seeded profile/personality/activity/development records, shared Free Agent directory, public profile/search support, and shared AI badges across the audited roster, market, FIA, admin, history, ecosystem, and public profile surfaces.
- **Phase C complete:** active Premio/Zwei roster is exactly 12 AI Teams each; AI Team recruitment is service-role-only and uses canonical members, existing license salary bands, two-Driver cap, economy contracts, and FIA season registration. Human Team offers to AI Drivers use the existing negotiation tables; AI response executor supports accept/reject/counter and accepted offers continue through existing FIA registration.
- **Replacement/continuity verified:** lowest-points AI Team is selected for Human Team replacement; displaced Team points/history remain intact; incoming Human Team starts at zero; bankrupt Team is retained and removed from takeover listings; Temporary Continuity Assignment transfers salary/contract obligations and releases Drivers on replacement/expiry.
- **Independent bankruptcy verified:** eligible reserve AI Team fills the division slot with zero points and pending Admin review; Admin notifications are created. No-reserve path records a blocker and notification, and draft season roster sync fails closed until Admin resolves it.
- **Duration verified:** AI Driver/Team duration helper returns 1.10× rounded up to the next whole minute; Human duration remains unchanged. Stage 4 AI Simulation consumes this helper when it schedules activities.
- **Fixture integrity verified:** all 13 Testing fixtures are archived and removed from active division assignments; 25 Driver records and 27 economy contracts remain preserved. Completed rounds, historical standings, season snapshots, and audit history remain intact.
- **Profile uniqueness verified in Testing:** 36/36 AI Teams have unique decision seeds, personality traits, activity profiles, and development profiles. 84/84 AI Drivers have unique decision seeds, personality keys, activity profiles, and development profiles.
- **QA evidence:** rollback integration tests passed for AI Team recruitment, AI Driver accept/counter and Human FIA registration, Human Team replacement, both continuity completion paths, reserve bankruptcy replacement, no-reserve fail-closed behavior, and zero-point reserve insertion. Retry and row-lock/unique-constraint regression checks were added to CI.
- **Database parity:** Testing and Production share all Stage 1–2 migrations through `20261219021858`; Production remains schema-only with zero AI population. Vercel's live Testing DB binding is unchanged.
- **Testing QA artifact:** one completed season `ARCHIVED_QA_AI_CONCURRENCY_20261219` and one ended AI Driver contract remain as an audit artifact from the recruitment serialization check. The Driver is back in the Free Agent pool, has no Team assignment or active contract, and the QA season is completed with no race/calendar data. The contract audit trigger intentionally prevents hard deletion; no trigger bypass was used.
- **Remaining release gate:** latest CI, updated Edge Function deployment/smoke, latest Vercel Preview QA, merge, and production Vercel deployment.


### 2026-12-19 — Stage 1–2 release closeout verification

- **Phase A audit closed:** completed the outstanding badge-surface, contract/salary/payroll/Free Agent/registration/transfer/loan, Community Voting reuse, D1/D2 route/access, and Human Development/HQ timing audits. Technical design and migration plan are recorded above; no Stage 3 behavior was implemented.
- **Stage 1–2 scope remains limited:** Phase B and Phase C are complete. Promotion/relegation, takeover voting/approval/exchange, D3–D5 page activation, attribute resets, and Admin AI Simulation remain untouched for Stage 3–4.
- **GitHub CI:** Caleris CI run `50431868126` (run #7773) completed successfully; build job passed. The previously stale profile-directory assertion was aligned with the current historical Team identity contract in the preceding commit.
- **Vercel Preview:** deployment `dpl_EwsTVy1c9ra1RRdYCjSZECCRGFVe` for commit `07a182f2e81f9ac9ae57af394797e76cb9d1820f` reached READY. Preview root returned HTTP 200 and served the expected CALERIS MASTERS HTML shell.
- **Supabase Edge Functions:** `member-directory` is ACTIVE in Testing v22 and Production v26 with matching source hash `a02c16200ee131c13fb55e760406b7955b2df48317be49e3d528140c843121da`.
- **Database:** all 17 Stage 1–2 migration versions remain aligned across Testing and Production. Testing retains 36 AI Teams (24 active / 12 reserve), 84 AI Drivers, and 13 archived fixture Teams; Production remains schema-only with zero AI population. Vercel's existing Testing DB binding is unchanged.
- **Remaining release gate:** validate the closeout branch's CI and Preview, merge only after both pass, then verify Vercel Production deployment and post-merge database/Edge Function state.


### 2026-12-19 — Final Stage 1–2 Production deployment verified

- **Merge:** PR #497 (implementation) merged as `bd4f172cf7eaecf723a86749eda1e40cf0df5651`; PR #498 (audit/closeout evidence) merged as `974ea5ddf90e68ded7a50d2cfa656baa782b0820`. Both are closed/merged.
- **CI:** Caleris CI run #7779 for the final `main` commit completed successfully. The complete workflow, including AI population regression, browser smoke, schema parity, security, and integration checks, passed.
- **Vercel Production:** deployment `dpl_GcLmnZBBufeQqqQw5ckMCaTCQEC7` for `main` commit `974ea5d` reached **READY**. `https://calerismasters.com/`, `/main-event/caleris-premio`, and `/main-event/caleris-zwei` returned HTTP 200. Preview deployment `dpl_2jPPbdUeqvuL813WgFBEH9siCak8` also reached READY.
- **Supabase final read-only verification:** Testing has 36 AI Teams (24 active: 12 Premio + 12 Zwei; 12 reserve), 84 AI Drivers (84 free agents), and 13 archived fixture Teams. Production has zero AI Team, AI Driver, and fixture archive rows.
- **Migration parity:** all 17 Stage 1–2 migration versions match exactly between Testing and Production. Other historical migrations remain environment-specific; no unrelated migrations were forced across.
- **Edge Function parity:** `member-directory` ACTIVE in Testing v22 and Production v26 with identical source hash `a02c16200ee131c13fb55e760406b7955b2df48317be49e3d528140c843121da`.
- **Environment safety:** Vercel's existing live database binding remains pointed at Testing; no environment variables or Supabase project bindings were changed.
- **Stage 3 readiness:** COMPLETE. PR #502 is merged to main; five migrations are applied to both Supabase projects with matching versions; Vercel Production is READY on the merged commit. Stage 4 may begin.


### 2026-12-19 — Stage 3 execution baseline

- Created branch `feat/ai-division-lifecycle-stage-3` from `main` commit `3c2b523963222633a5cf95829c804c75fae70f10`.
- Recorded the approved takeover tie and D3–D5 activation rules in this scope and `point.md` before implementation.
- Audited the existing season lifecycle entry point (`private.process_season_lifecycle`), season division catalog, final Team standings, existing takeover RPCs, Community Voting tables, and the D1/D2 `PanelPage` architecture.
- Confirmed both Supabase projects are `ACTIVE_HEALTHY` and currently share the 17 Stage 1–2 migrations through `20261219030901_ai_identity_namepool_logos_premium_guard`. Testing retains 36 AI Teams and 84 AI Drivers; Production remains schema-only with zero AI population. No database writes or Vercel environment changes were made in this audit.
- The current `main` Production deployment is READY on commit `3c2b523963222633a5cf95829c804c75fae70f10`; it does not contain Stage 3 implementation. No Preview deployment exists yet for this branch.
- Documentation-only commit `106afbdfc55ded6b222dd9ea5d7c6ef99f0768cb` has Caleris CI run `50441005120` queued. Stage 3 implementation, database migrations, functional QA, PR merge, and Stage 3 deployment remain incomplete.
- **Safety finding:** Supabase's schema inspection reported 14 tables in the `private` schema with RLS disabled. This pre-existing security issue is outside the Stage 3 scope and was not modified. It must be reviewed separately; enabling RLS without matching policies could break legitimate service workflows.

### 2026-12-19 — Stage 3 release verification

- PR #502 merged to `main` as commit `2d7cc324c1f0120c9b5b1c50c2703d787419cbdd`.
- Vercel Production deployment `dpl_AqDfs2qeHZmmiPcfEEoqWZEYpLhv` completed READY on main commit `ba7016cd7a2ff87b7c25abc1d09be072e58e738b` and retains both production domain aliases.
- Supabase Testing and Production each have the same six Stage 3 migration versions applied. Production remains schema-only; no Team, AI Team, AI Driver, takeover application, or takeover poll fixtures were inserted.
- **Runtime precondition:** the current Testing active season has no final-standing rows yet. Promotion/relegation is intentionally fail-closed until official final standings contain 12 valid Team rows for each active division. The system will alert Admin rather than invent standings or move teams.
- Stage 3 exit gates are closed. Stage 4 may proceed.

### 2026-12-19 — Stage 3 implementation and database QA

- Implemented adjacent promotion/relegation, bottom-division AI reserve rotation, fail-closed transition alerts, and idempotent D3–D5 activation at the following season start.
- Preserved prior active divisions in the next draft season before evaluating division expansion, preventing a missing D2 row in a pre-created draft season.
- Implemented division-level Human Team takeover applications, slot-capacity voting, 48-hour first vote plus automatic 48-hour second vote after a cutoff tie, average-attribute tie-break, FIA/Admin final approval, and atomic AI Team exchange.
- Added Caleris Tres, Rookies, Development pages, active/completed division visibility, member/Admin access gating, and AI-only roster sync compatibility.
- Applied six Stage 3 migrations to Testing and Production with matching migration versions: `20261219045331`, `20261219045336`, `20261219045340`, `20261219045344`, `20261219045538`, `20261219051158`.
- Testing remains at 36 AI Teams (24 active, 12 reserve) and 84 AI Drivers. Production remains schema-only with 0 Teams, 0 AI Teams, 0 AI Drivers, 0 takeover applications, and 0 takeover polls; no Testing population was copied to Production.
- Local TypeScript check and production build passed; unit suite passed 49 files / 276 tests. GitHub Actions Caleris CI run #7848 passed.
- No Vercel environment variables or database bindings were changed. The Preview environment uses Testing; the existing Production binding remains unchanged. Vercel Production deployment `dpl_6GHzvjBDBtY5jKPsMqgULDWHNYjB` is READY on merged commit `2d7cc324c1f0120c9b5b1c50c2703d787419cbdd`, with `calerismasters.com` and `www.calerismasters.com` aliases.

### 2026-12-19 — Stage 3 decision approval

- **Takeover voting tie:** first vote lasts 48 hours. A tied result opens exactly one second 48-hour vote. If the second vote is also tied, select the candidate Team with the highest average attributes among candidate Teams participating in that tied vote. No third vote; Admin retains final approval. Applications are grouped by target division and compared with the active AI slot count. If valid applicants do not exceed available slots, no vote is opened; otherwise a public vote selects up to the available slot count. A tie at the selection cutoff automatically opens the second 48-hour vote after the first result is resolved. The second tie is broken by average Team attributes among candidates tied at the cutoff; if those averages also tie, FIA/Admin manually selects from that tied group. All takeover operations, including applications, notifications, voting, approval, and final slot exchange, must finish no later than H-2 before the next Pre Season. A first vote opens only when at least 96 hours remain before H-2 (H-6 before Pre Season), so both 48-hour rounds can finish before the cutoff; otherwise FIA/Admin use manual selection.
- **Dynamic division activation:** evaluate at the End Season/Off Season transition after finalization. If all slots across all active divisions are occupied by valid Human Teams, activate only the next sequential division at the following season start. Never activate mid-season; D3, D4, then D5 only. Replaced AI Teams return to reserve and are not deleted. Require 12 reserve AI Teams before activation; otherwise fail closed and alert Admin.

### 2026-12-19 — Pre-Stage 3 AI identity hardening

- **Name pool:** migration `20261219030901_ai_identity_namepool_logos_premium_guard.sql` reconciles all 84 existing AI Driver names using the supplied `Pool_Nama_v2.docx` cultural name materials for the current AI nationality set. Nationality is resolved before the naming culture; first and last names come from the same culture. Testing verifies 84/84 unique full names and no mismatches in Indonesian, Japanese, and Brazilian sample checks.
- **Team branding:** added 36 original vector crest assets at `public/assets/ai-team-logos/CM-AI-TM-001.svg` through `CM-AI-TM-036.svg`. Each AI Team has its own persistent `logo_asset_key`; a unique index prevents reuse, and all 36 Testing Team profiles point to their matching crest asset.
- **AI badges:** the shared `TeamProfileLink` and `MemberProfileLink` now resolve AI identity from `caleris_team_directory.is_ai` and `caleris_member_directory.is_ai` when a caller does not provide a positive AI flag. Job Search also selects and forwards the Team's `is_ai` value explicitly.
- **Premium exclusion:** the migration adds subscription and cosmetics triggers that reject Premium entitlements for AI Driver member IDs. Testing rollback-free guard probes confirmed both writes are rejected; current AI Premium subscription and cosmetics counts are zero.
- **Dual database:** migration applied to Testing and Production. Production remains schema-only with zero AI Team/Driver rows. The Vercel database binding was not changed.
- **Scope boundary:** AI Drivers remain unable to submit applications to teams. No recruitment/application behavior was changed. Stage 3 division lifecycle, takeover, promotion/relegation, and dynamic division activation were not implemented.
- **Release gate:** passed. PR #500 merged to main as `70633c7b9c903c1029acb2bba5dc0809be63a49f`; GitHub CI passed on both push and PR events. Vercel Preview deployment `dpl_AmR6E3Xfu5GZUpZtMfwH8cSLqsqf` reached READY; Preview root, AI crest asset, and Team route returned HTTP 200. Vercel Production deployment `dpl_6dv4gcMK4jmj2MXRKgrEcj7TRDtY` reached READY; `calerismasters.com` root, AI crest asset, and Team route returned HTTP 200. Testing and Production both record migration version `20261219030901`. Vercel's existing Testing database binding was not changed.


### 2026-12-19 — Stage 4 simulation cadence decision

- **Approved by user:** AI activity intervals differ by each entity's personality and activity weights. There is no single fixed 12/24/48-hour interval for the entire AI population.
- **Execution model:** one Admin click processes all currently due activities without advancing the game calendar. Due eligibility is activity-specific and phase-aware; idle probability remains a separate decision gate.
- **Profile mapping:** Driver training uses `training_frequency`; Driver market activity uses `market_activity`; feedback/contract activity uses `feedback_frequency` only where an existing supported workflow is available; race-weekend focus is phase-gated. Team development uses `development_weight`; HQ uses `hq_weight`; recruitment/scouting uses `recruitment_weight` and `scouting_focus`; commercial actions use `commercial_weight` and `commercial_focus`; risk-gated actions use `risk_budget` and `risk_tolerance`.
- **Safety:** persist entity/activity decisions before side effects, use stable per-entity seeds, and resume the same decision after interruption rather than rerolling. Unsupported actions are recorded as skipped; they must not bypass existing Human workflows.
- **Status:** implemented and verified. Stage 4 reset/simulation behavior, Admin controls, rollback-only integration QA, Testing/Production migration parity, full CI, Vercel Preview, and Vercel Production release are complete. See the Stage 4 implementation update and Phase I release evidence.


### 2026-12-19 — Stage 4 implementation update

- Added schema-only reset and simulation migrations: `ai_population_stage4_season_reset`, `ai_population_stage4_simulation`, `ai_population_stage4_simulation_cadence_cast_fix`, `ai_population_stage4_reset_function_parity`, `ai_population_stage4_decision_persistence`, `ai_population_stage4_attribute_floor_fix`, `ai_population_stage4_reset_floor_function_fix`, `ai_population_stage4_team_recruitment_executor`, `ai_population_stage4_reset_bonus_and_global_announcement`, `ai_population_stage4_bonus_spend_reporting`, `ai_population_stage4_bonus_award_acl`, `ai_population_stage4_ai_bonus_upgrade`, `ai_population_stage4_activity_result_counters`, `ai_population_stage4_team_activity_timestamp`, `ai_population_stage4_bonus_cycle_idempotency`, `ai_population_stage4_retry_stable_decisions`, `ai_population_stage4_ai_team_division_validation`, `ai_population_stage4_dynamic_division_bonus_upgrade`, and `ai_population_stage4_per_entity_failure_isolation`, `ai_population_stage4_approved_salary_floor`, `ai_population_stage4_financial_discipline_salary_position`, `ai_population_stage4_salary_band_minimum_final`, and `ai_population_stage4_salary_position_point_alignment`. The final simulation RPC restores the `point.md` financial-discipline salary positioning within the candidate's license band after the intermediate salary-floor migration. Applied to Testing and Production without seeding or modifying production AI population data. Stage 4 migration ledgers and function fingerprints match exactly between Testing and Production. Production received schema/function changes only; no AI population, reset, simulation, bonus-ledger, or test-announcement rows were seeded.
- Reset engine is Admin-only, Off Season-only, locked and idempotent per season. It records per-attribute reset events, applies Seasonal Reset or fifth-season Global Reset, awards +20 entity-scoped bonus points through a separate reset-bonus account and ledger, supports instant attribute upgrades without the normal Team Development timer, and publishes one global announcement only after the full reset succeeds.
- AI Simulation uses per-entity activity weight and matching personality affinity. Cadence is `clamp(12,168,168 - 1.2×weight - 0.3×affinity)` hours. Idle probability is a separate deterministic gate. AI Driver training uses the existing training catalog/mode data and AI duration helper when no reset bonus is available; otherwise the AI spends its separate DDP bonus on an instant priority-attribute upgrade. AI Team development spends separate TDP bonus on an instant priority-part upgrade. Both use the same instant-upgrade validation, bonus ledger, and history path as Human bonus upgrades.
- Activities without an AI-safe execution path are persisted as skipped, including Driver market/feedback/race-weekend and AI Team HQ/commercial/risk. AI Team recruitment uses the existing server-only AI registration workflow and is skipped when that workflow rejects the current season state (for example, finalized WDC standings). No Human identity is fabricated or impersonated. The Admin UI has Season Reset and AI Simulation controls.
- **Rollback-only integration QA (Testing):** Seasonal Reset (Season 1) and Global Reset (Season 5) both completed and returned idempotent results on retry. Global Reset awarded 20 points per Team/Driver entity through 160 separate bonus accounts and 160 ledger entries, then published exactly one global announcement. A combined Global Reset + AI Simulation test processed 456 decisions, including 21 Team and 65 Driver instant bonus upgrades; a subsequent simulation run processed zero already-scheduled decisions. A no-bonus simulation test started 57 AI Driver training attempts. Non-admin reset/simulation calls were rejected. Every QA transaction was rolled back; final Testing state remains 36 AI Teams / 84 AI Drivers with zero reset runs, reset events, simulation runs, decisions, schedules, bonus accounts, bonus ledger rows, or QA fixtures. Production remains zero AI population and zero Stage 4 operational data.
- **Security:** Stage 4 run/reset history is readable only by Admin RLS policies; bonus accounts/ledger and activity schedule have no authenticated/anon table grants. Admin RPCs enforce `site_admins` checks server-side.
- **CI/Preview/Production:** Final PR-head Caleris CI run `50467601090` passed all 67 steps. Vercel Preview for the final PR head reached READY (`dpl_5knoh4Z74sfGXx4Dp8kUK17vdRuJ`). PR #503 was merged to `main` as `652fde44923ae814c6df67192ab0a3eba81e9671`; main Caleris CI run `50467838483` passed all 67 steps. Vercel Production deployment `dpl_CpEsg1Vwcq6bk89c3ghqVfCj9PWP` is READY and aliases both `calerismasters.com` and `www.calerismasters.com`. Existing Supabase environment binding was preserved. Post-deploy DB audit confirms 36 AI Teams / 84 AI Drivers in Testing and zero AI population/reset/simulation/bonus operational rows in Production. Stage 4 is complete and ready for the next stage.


## Stage 6 — AI Behavior Executor Completion (APPROVED 2026-12-19)

### Objective and delivery contract

Stage 6 completes the AI activity executors intentionally left unsupported by Stage 4. Delivery is divided into **exactly three sequential batches**. Stage 4 remains complete for the reset/simulation foundation; its unsupported executor categories are not to be described as implemented until their corresponding Stage 6 batch passes QA. This stage is limited to AI behavior and its direct dependencies. Preserve existing Human workflows, identity boundaries, authoritative race systems, economy constraints, and all unrelated features.

### Binding AI Driver contract and Human Team offers

- An AI Driver who is a Free Agent may receive an offer from a Human Team and may have the AI Simulation respond through the existing negotiation response workflow: accept, reject, or counter.
- An AI Driver with no Team must **not initiate** an application, offer, or contract request to a Human Team. AI Drivers must not submit Job Search applications. This prohibition does not block incoming Human Team offers to AI Free Agents.
- Accepted Human Team offers continue through the existing Human FIA registration path. Do not fabricate an Owner/auth user, bypass FIA registration, or introduce a parallel contract/negotiation system.
- AI Team recruitment from the shared AI Free Agent pool remains a separate existing server-only workflow and must not be conflated with AI Driver-initiated applications.

### Three implementation batches

#### Batch 1 — Driver & Team Core Executors

**Scope**
- Integrate AI Driver market decisions with the existing Human Team → AI Free Agent negotiation/offer flow and existing server-only accept/reject/counter RPC.
- Define and implement AI Driver feedback only after identifying the exact existing supported Driver feedback workflow and its data contract. The generic Human support-ticket system (`support_create_ticket`) is not AI Driver feedback.
- Complete regular AI Team Development projects/upgrades; preserve the already implemented Global Reset TDP bonus path.
- Add AI-safe HQ project selection/start/completion using canonical Team HQ facilities, configs, projects, operational effects, maintenance, and audit records.

**Dependencies / guardrails**
- AI Free Agents may receive and respond to valid incoming Human Team offers. An AI Driver with no Team must not initiate an application, offer, or contract request to a Human Team, and AI Drivers must not submit Job Search applications. Enforce this at UI, Simulation eligibility, and server/RPC boundaries.
- Reuse `caleris_free_agent_contract_negotiations`, `caleris_free_agent_contract_offers`, `economy_driver_contracts`, and `public.caleris_ai_respond_free_agent_contract_negotiation` where applicable. Preserve salary bands, negotiation state, active-contract uniqueness, Free Agent status, pending FIA registration, and audit history.
- If feedback cannot be grounded in an existing supported workflow, document it as blocked rather than inventing semantics or tables. Do not substitute the support-ticket system.
- Reuse existing Human Development catalog, cost, eligibility, wallet, project capacity, completion, and history rules. Reuse Team HQ facilities/configs/projects and operational-effect refresh paths.
- Do not call Owner-bound Human RPCs with a fabricated identity. Use narrowly scoped server-only AI execution with equivalent validations and canonical records.
- AI Development and HQ durations use the approved 1.10× Human duration, rounded upward to the next whole minute. Preserve existing costs, gains, quality, maintenance/condition, and project limits.

**Exit checks**
- Incoming Human Team offers remain available to AI Free Agents; accept/reject/counter is deterministic, authorized, auditable, and retry-safe.
- Unteamed AI Drivers cannot initiate applications/offers/contract requests through UI, RPC, or Simulation.
- Regular AI Team Development and HQ projects use canonical records/effects; Global Reset TDP bonus behavior remains unchanged.
- Human Driver application, AI Team recruitment, contract/FIA registration, Development, HQ, wallet, maintenance, project-capacity, and operational-bonus regressions pass.

#### Batch 2 — Team Commercial & Race Weekend Executors

**Scope**
- Enable AI Team commercial decisions using the existing sponsor pool, offers, negotiation/response, contracts, targets, progress, payout, budget, and audit workflows.
- Add phase-aware AI pre-race preparation/strategy decisions using only existing supported Race Weekend inputs and preparation contracts.

**Dependencies / guardrails**
- Inspect and reuse `caleris_sponsors`, `caleris_sponsorship_offers`, `caleris_sponsorship_contracts`, `caleris_sponsorship_targets`, `caleris_sponsorship_progress`, `caleris_sponsorship_payouts`, and current RPC/automation contracts.
- Human/Owner/Admin-bound RPCs must not be invoked by impersonating those roles. Implement service-only AI execution enforcing equivalent sponsor availability, Team eligibility, budget, offer, contract, target, progress, payout, and audit invariants.
- Do not invent sponsors, sponsor funds, offer values, target values, contract durations, or payout amounts. Do not bypass revision or payment audit records.
- Inspect existing Race Weekend input/session tables, immutable snapshots, division context, and FIA draft/confirm workflow before implementation.
- AI Race Weekend is pre-race preparation/strategy only. Official scoring, standings, race results, FIA authority, OCR, immutable snapshots, legacy race engine, and future Race Engine schema remain authoritative and unchanged by AI execution.
- Do not fabricate telemetry, race outcomes, driver inputs, or official result rows. If no safe pre-race write contract exists, keep the action skipped and document the blocker.

**Exit checks**
- AI sponsorship uses canonical sponsor/contract records, is idempotent, budget-safe, and auditable; Human sponsorship and economy regressions pass.
- AI preparation is phase-gated, uses supported fields only, and cannot mutate official result/scoring/FIA-confirmation paths.
- Existing Human race input, FIA draft/confirm, OCR, standings, and snapshot regressions pass.

#### Batch 3 — Risk Intelligence, Integration QA & Release

**Scope**
- Establish and implement a bounded whitelist of AI risk actions grounded in existing product workflows and existing AI risk profile fields.
- Complete end-to-end regression across all executor batches and Stage 4 simulation/reset foundations. Verify interactions among Driver contracts, AI Team roster/recruitment, Development/HQ, Sponsorship, Race Weekend preparation, and Risk actions.
- Reconcile documentation and executor status so no unsupported activity is marked complete prematurely.

**Dependencies / guardrails**
- The risk-action whitelist, eligibility rules, thresholds, exposure/loss caps, cooldowns, and failure behavior must be written into `point.md` and this scope document before any risk side effect is implemented.
- Audit existing risk-related entities, economy constraints, and transaction/audit paths first. Personality `risk_budget` and `risk_tolerance` are decision inputs, not authorization to create arbitrary actions.
- No cash loans, cash advances, fabricated financial instruments, unbounded spend, or direct balance mutation outside canonical economy workflows.
- Persist deterministic decisions before side effects; use locks, idempotency keys, per-entity failure isolation, and explicit exposure limits.

**Approved whitelist and policy (21 December 2026)**
- **Driver recruitment:** only the existing AI Team → canonical AI Driver registration/contract workflow; exposure is one season of the canonical salary commitment.
- **HQ investment:** only existing configured facility upgrades and condition-below-50 maintenance; exposure is the canonical project/maintenance cost.
- **Sponsorship acceptance:** only existing Sponsor Pool offers and latest Admin revisions; exposure is the complete proposed contract plus bonus-pool commitment across its configured duration. Existing sponsor budget reservation checks remain mandatory.
- **Development investment:** only the existing cash-funded Team Development job; exposure is the canonical cash cost.
- `risk_budget` and `risk_tolerance` are 0–100 profile scores. Missing/out-of-range values fail closed; risk_budget must be above zero and risk_tolerance must be at least 25.
- Single-action cap = locked Team Wallet balance snapshot × (1% + 4% × risk_budget/100), capped in the 1%–5% band. Cumulative approved exposure per AI Team per season = locked Team Wallet balance snapshot × (5% + 15% × risk_budget/100), capped in the 5%–20% band.
- Existing per-entity activity cadence remains the cooldown authority (12–168 hours). Deterministic seed and persisted simulation decision are mandatory. Any cap breach rolls back the canonical action within its savepoint. No cash loans, advances, invented financial instruments, direct wallet writes, or new sponsor offers.

**Release gates**
- Every risk action belongs to the approved whitelist and is bounded, authorized, reversible where appropriate, and auditable. Negative tests prove disallowed actions and over-cap exposures fail closed.
- Deterministic per-entity decisions, persisted-before-side-effect behavior, retry stability, idempotency, transaction/row locking, concurrency, and per-entity failure isolation pass.
- Role/RPC authorization, RLS/grants, no Human identity impersonation, no AI Driver-initiated application/offer while unteamed, and continued receipt/response of Human Team offers by AI Free Agents pass.
- Existing Human feature regression suite, TypeScript/build/unit/browser tests, migration/schema parity checks, and full Caleris CI all pass.
- Apply only in-scope migrations to Testing and Production with verified migration parity. Keep Production free of AI/test population rows. Preserve Vercel's existing Testing DB binding.
- Verify Vercel Preview, merge only after QA/CI pass, then verify Vercel Production deployment is READY on the merged commit.

### Stage 4 checklist reconciliation requirement

The Stage 4 foundation is complete, but its implementation notes explicitly record Driver market/feedback/race-weekend and Team HQ/commercial/risk as skipped. Team Development currently includes the Global Reset TDP bonus path only; ordinary project/upgrade execution is still a Stage 6 gap. Any Phase H checklist that marks these executor behaviors complete must be corrected to distinguish **simulation scheduling/foundation complete** from **activity executor not yet implemented**. Do not rewrite historical Stage 4 release evidence; append corrections and maintain accurate per-batch status here.

### Stage 6 status at approval

- [ ] Batch 1 — Driver & Team Core Executors.
- [ ] Batch 2 — Team Commercial & Race Weekend Executors.
- [ ] Batch 3 — Risk Intelligence, Integration QA & Release.
- Documentation approved and recorded; implementation has not started as part of this documentation change.

**Scope boundary at approval:** no executor code, database migration, Supabase data, Vercel configuration, Race Engine schema, or production/test population was changed by the documentation approval.


### 2026-12-20 — Stage 6 Batch 1 implementation checkpoint

- Added the AI Driver incoming Human Team offer-response executor. It only processes active offers initiated by a valid Human Team Owner, only while the AI Driver remains a Free Agent, and only when the latest offer is still pending. Accept/reject/counter is routed through `public.caleris_ai_respond_free_agent_contract_negotiation`; salary decisions are bounded by the Driver's configured license band and the canonical negotiation counter limits.
- AI Drivers never initiate applications, offers, or contract requests. The executor has no outbound negotiation creation path. Human Job Search remains unchanged.
- Added regular AI Team Development project start and due-completion paths using configured per-division cash pricing, Team Wallet → Development Treasury transactions, canonical Development job/history records, and the existing AI duration helper.
- Added AI Team HQ project start and due-completion paths using configured facility focus, existing facility configs, level caps, maintenance/condition checks, project-capacity checks, Team Wallet → VreeoBank transactions, canonical HQ project rows, and existing facility-effect refresh behavior.
- No Human Owner/Principal identity is fabricated. AI Development jobs permit a NULL `requested_by` for service-owned AI work; human-created jobs still retain their real requester. The originating AI simulation decision remains the audit source.
- Feedback workflow audit found no dedicated supported Driver feedback contract. Feedback remains fail-closed with an explicit skip reason; no support-ticket substitution or new feedback table was introduced.
- Testing DB migration smoke checks passed for market accept, Development start, HQ start, and due project completion. All mutation tests ran inside explicit transactions and were rolled back; no durable test contracts, wallet changes, or AI projects were left behind.
- Pending before Batch 1 release: branch CI, broader integration/regression tests, Testing/Production migration parity, Preview/Production deployment checks, and merge approval.


### Stage 6 current implementation status — 2026-12-20

- [x] Batch 1 — Driver & Team Core Executors, with Driver Feedback explicitly blocked under the approved fail-closed rule because no supported workflow/data contract exists.
- [ ] Batch 2 — Team Commercial & Race Weekend Executors.
- [ ] Batch 3 — Risk Intelligence, Integration QA & Release.

**Batch 1 release evidence**
- Active-season Human Team offer response, salary-band boundaries, counter-limit fallback, Owner-only outbound boundary, and authenticated/service-role grants verified.
- Development per-part capacity, idempotency, canonical wallet/job/history, 1.10× duration, and Global Reset TDP bonus preservation verified.
- HQ maintenance below 50 condition, canonical maintenance audit/payment, project capacity, advisory locking, idempotency, completion/effect refresh, and in-flight completion after AI Team bankruptcy verified.
- Completion failures are isolated per entity. Driver Feedback remains skipped with `no_supported_driver_feedback_workflow`; no support-ticket substitute or new feedback schema was introduced.
- Rollback-only Testing QA left no durable test transactions, projects, contracts, or wallet mutations. The Stage 6 CI regression script is part of the full Caleris CI.
- Twelve Stage 6 migrations are applied to Testing and Production. Migration names match; normalized simulation and executor function definitions match. Production AI Driver/Team counts remain zero.
- Full push CI and PR CI pass. Latest Vercel Preview deployment is READY. Merge and Vercel Production deployment remain pending.


### 2026-12-20 — Stage 6 Batch 2 implementation checkpoint

- Added private.ai_execute_team_commercial_activity, invoked by the existing Admin-triggered deterministic AI Simulation for the Team commercial activity. It processes only existing sponsor-generated offers for the active AI Team and active season, chooses deterministically from the entity seed, and uses the existing commercial_focus personality input to accept or reject the latest Sponsor revision. It does not create offers or counter with invented amounts.
- Extended sponsorship offer revision audit with actor_kind='ai' and actor_team_id, preserving separate Admin, Human member, and AI actor identity. The private executor locks the AI Team, offer, and sponsor; checks active sponsor/season, current offer state, latest Admin revision, and configured available budget; and uses the canonical contract creation workflow. Accepted contracts receive the existing season payment schedule, bonus pool, and target records. Sponsor payouts remain on the existing budget-checked Sponsor Source workflow.
- Human Owner/Principal/Admin sponsorship workflows, Sponsor Pool generation, sponsor configuration, Human negotiation behavior, and payout processing are not replaced or bypassed. No sponsor names, values, funds, terms, durations, targets, or payout amounts are fabricated.
- Race Weekend audit confirms caleris_race_input_sessions stores FIA qualification/sprint/race input sessions and their draft/submitted/confirmed states. Race result OCR drafts and FIA confirmation are separate authoritative workflows. The repository/database has no safe AI pre-race preparation contract or strategy data model. The AI Driver race-weekend activity therefore remains phase-gated and explicitly skipped as no_supported_race_weekend_preparation_contract. No Race Weekend table, fabricated telemetry/setup, session entry, OCR draft, immutable snapshot, FIA confirmation, official result, scoring, standings, legacy Race Engine, or future Race Engine schema is modified.
- Stage 6 Batch 2 release complete within approved scope: rollback-only Testing QA, branch and merge-commit CI, Vercel Preview READY, PR #507 merge, and Vercel Production READY all passed. Race Weekend preparation remains fail-closed because no safe pre-race write contract exists.


### 2026-12-20 — Stage 6 Batch 2 sponsorship budget hardening and dual-DB QA

- The AI Team Commercial executor evaluates deterministic reject/accept first. Rejection is recorded even when sponsor budget is null. Acceptance requires the configured sponsor budget to cover all outstanding unpaid seasonal schedules and remaining bonus pools plus the complete proposed contract's seasonal amounts and bonus pools. This mirrors the existing Admin sponsor-budget reservation invariant and runs while the sponsor row is locked.
- Existing Human Owner/Principal/Admin sponsorship response, target progress, and payout workflows remain authoritative and unchanged. The AI executor only responds to existing offers and creates canonical contract/schedule/bonus/target records; it does not pay or reserve money itself.
- Rollback-only Testing QA passed: funded acceptance created the canonical contract, AI actor revision, seasonal payment schedule, bonus pool, and target; rejection succeeded with an unconfigured sponsor budget; acceptance with an unconfigured budget returned the expected safe skip. All QA rows and temporary budget values were rolled back.
- Sponsor budget readiness audit: Testing has 103 active sponsors and 0 configured budgets; Production has 100 active sponsors and 0 configured budgets. No sponsor budget was modified. AI acceptance remains safely skipped until an Admin configures enough budget for the full contract commitment; AI rejection remains available.
- New Batch 2 migration names are applied in both Supabase projects: ai_stage6_batch2_commercial_race_weekend (no-op ledger marker), ai_stage6_batch2_commercial_race_weekend_impl, ai_stage6_batch2_commercial_decision_before_budget, ai_stage6_batch2_contract_creator_linebreak, and ai_stage6_batch2_full_sponsor_commitment_budget. Normalized commercial executor and simulation function hashes match between Testing and Production. Production AI Team/Driver row counts remain zero.
- Full Caleris CI, Preview validation, PR merge, and Vercel Production READY remain release gates.


### 2026-12-20 — Stage 6 Batch 2 release verification

- PR #507 merged to main at 7f0fb5338a700cfe7b4b2845825c14aa9753a929. Caleris CI run 8296 (branch) and 8298 (merge commit) passed, including the new Stage 6 Batch 2 regression checks, application check/build, unit/schema tests, Playwright browser smoke, and existing regressions.
- Vercel Preview deployment dpl_51yxqhV5j24TXCMYa5BexsXanmS8 is READY. Vercel Production deployment dpl_24Ma9owxLQN6Xdv6m11Fh7L8B5xo is READY on the merge commit with calerismasters.com and www.calerismasters.com aliases.
- Vercel Production and Preview VITE_SUPABASE_URL remain pointed at Testing project vxwvhyyvoipjwucbrvlu. No environment binding was changed.
- Testing retains 24 active AI Teams and 84 AI Drivers; Production remains without AI Team/Driver population. No AI sponsor offers/contracts, sponsor budget changes, or Race Input Sessions were left behind by QA.
- Neither Testing nor Production has sponsor available_budget configured. The AI executor records deterministic rejections without a budget, and only accepts when the configured budget covers existing unpaid schedules/bonus pools plus the complete proposed contract/bonus commitment.
- Testing migration versions: 20261220052145, 20261220052215, 20261220052421, 20261220052503, 20261220052912. Production migration versions: 20261220052540, 20261220052543, 20261220052545, 20261220052547, 20261220052950, 20261220053019. The last Production entry is a repeated idempotent application of the full-budget migration. Batch 2 commercial helper and simulation function hashes match between both databases.
- The remote Supabase parity CI step skipped its database comparison because GitHub Actions DB URL secrets are absent. Manual checks confirm Batch 2 objects match. Historical Testing/Production differences were left untouched, including Testing-only Race Engine columns pit_stops and penalty_ms on caleris_race_result_entries and existing differences in caleris_get_career_history_page and fia_submit_race_classification_v2.
- Race Weekend pre-race preparation remains phase-gated and explicitly skipped with no_supported_race_weekend_preparation_contract because there is no safe supported pre-race write contract. No FIA session, OCR, immutable snapshot, official result/scoring, standings, or Race Engine data was modified.
- Stage 6 Batch 2 is complete within approved scope and ready for Stage 6 Batch 3 — Risk Intelligence, Integration QA & Release.


**Stage 6 Batch 3 verification checkpoint (21 December 2026)**
- [x] Both risk migrations applied to Testing; migration functions and policy objects verified.
- [x] Rollback-only risk helper QA: allow, single-action cap denial, cumulative season cap denial, non-whitelist denial, and low risk-tolerance denial.
- [x] Full AI simulation rollback QA across 24 active AI Teams and 84 AI Drivers; all QA changes rolled back.
- [x] RLS/privilege verification: no anon read, Admin-only authenticated read, no direct service_role write, private helper execution revoked for client roles.
- [x] Full Caleris CI run 50782989129 passed, including the new Batch 3 regression.
- [x] Vercel Preview dpl_8XS1bJPYRW5S2BdKvmctR3UWMqPi READY; Preview and Production Supabase URL bindings remain Testing.
- [ ] Apply both Batch 3 migrations to Production and verify function parity without adding AI/test rows.
- [ ] Merge PR #509 only after release checks; verify merge-commit CI.
- [ ] Verify Vercel Production deployment READY and production aliases; keep the existing Testing Supabase binding unchanged.


**Dual-database migration verification (21 December 2026)**
- [x] Applied the two Batch 3 migrations to Production after Testing QA and full CI passed.
- [x] Verified Testing/Production risk helper hashes and Commercial executor hash match; the Team executor section matches exactly.
- [x] Preserved unrelated historical Driver-section function formatting drift without modification.
- [x] Production has zero AI Team rows, zero AI Driver rows, zero risk ledger rows, and zero simulation runs.
- [x] Production risk ledger RLS and role privileges verified.
- [ ] Final Preview for the latest docs commit, PR checks, merge, merge-commit CI, and Vercel Production deployment remain.


## FINAL RELEASE STATUS — STAGE 6 BATCH 3 COMPLETE (21 DECEMBER 2026)

- [x] Approved Risk Intelligence whitelist implemented through existing canonical Team workflows only.
- [x] Deterministic profile validation, 1%–5% single-action cap, 5%–20% cumulative season cap, per-entity cooldown, locking, idempotency, and fail-closed rollback implemented.
- [x] Admin-auditable exposure ledger secured with RLS and private-only write helpers.
- [x] Rollback-only helper QA passed for valid, invalid, unapproved, low-tolerance, single-action-cap, and cumulative-season-cap cases.
- [x] Full rollback simulation QA passed across 24 AI Teams and 84 AI Drivers; all temporary state rolled back.
- [x] Testing and Production migrations applied and verified; no Production AI/test rows created.
- [x] Caleris CI on merge commit `476479abf31907ea81b8056596ba10de8ba3ad5f` passed (run `50784118508`).
- [x] PR #509 merged to `main`.
- [x] Vercel Production deployment `dpl_GjPvyb4dUhz9ZLTkj4kdHVrohyb1` READY; apex and www domain mapping verified.
- [x] Vercel Preview and Production Supabase URL bindings remain on Testing project `vxwvhyyvoipjwucbrvlu`.
- **Stage 6 Batch 3: COMPLETE. Ready for the next stage.**
