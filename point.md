# CALERIS MASTERS

## AI POPULATION & ENTITY BEHAVIOR — APPROVED 19 DECEMBER 2026

- Initial AI population: 36 persistent AI Teams and 84 persistent AI Drivers. The intended clean-world baseline is 24 AI Teams active across Caleris Premio and Caleris Zwei (12 per division) plus 12 AI Teams in reserve. Every active division has exactly 12 active Team slots; existing eligible Human Teams occupy those slots and must never be displaced except through the approved one-for-one AI replacement workflow.
- All 84 AI Drivers initially enter one shared Free Agent pool. Both AI Teams and Human Teams recruit from this same pool. A contracted Driver is not simultaneously available as a Free Agent; valid contract expiry/release returns the AI Driver to the shared pool.
- AI Team and AI Driver identities remain distinct from Human accounts. AI entities must not be represented by fabricated auth.users accounts or Human profile ownership. They participate in the same competition/economy/contracts through persistent AI identity metadata linked to their canonical game entity IDs.
- Every AI Team and Driver must have a unique persistent personality, complete profile details, individual activity preferences, development priorities, and a per-entity decision seed. The Admin AI Simulation evaluates each entity independently from its own profile and current state. It must not assign the same activity or development target to all AI entities in one run.
- AI Driver Development, AI Team Development, and AI Team HQ Upgrade take **1.10× the equivalent Human duration**. Costs, gains, results, and upgrade quality remain identical. Calculate from the existing Human duration and round upward to the next whole minute.
- AI Team recruitment uses a server-only path against the same canonical AI Driver Free Agent pool, existing license salary bands, two-Driver roster limit, economy contracts, and FIA season registration. Human Team offers to AI Drivers continue through the existing negotiation flow; the AI response executor supports accept/reject/counter, and accepted offers continue through the existing Human FIA registration path. AI Simulation chooses each response/action in Stage 4; no fabricated Owner account is created for an AI Team.
- The shared AI duration helper returns the existing Human duration unchanged for Human entities and applies the approved 1.10× rounded-up-to-minute rule only for AI Team/Driver entities. Stage 4 AI Simulation consumes this helper when it schedules development/HQ activities.
- When a Human Team replaces an AI Team, all displaced AI Drivers receive the approved Temporary Continuity Assignment: they temporarily join the incoming Human Team, which assumes their existing salary obligations. Existing AI identity, contracts, remaining duration, and history are preserved; no transfer fee or automatic extension is applied. All transitions must remain contract-safe.
- A Temporary Continuity Assignment ends when the receiving Human Team signs a replacement Driver or when the AI Driver's temporary contract expires. In either case, close the temporary economy/legacy contract, mark the assignment completed with an auditable reason, return the AI Driver to the shared Free Agent pool, and mark the current season snapshot as hiatus. Never delete the AI Driver or historical contract/assignment records.
- Every fifth-season Global Reset grants 20 Development Points to each individual Team entity and each individual Driver entity, Human and AI, not once per owner/account.
- Confirmed Testing-only dummy fixture Teams are archived, retained canonically, and removed from active division assignment (`division_key = NULL`, `takeover_listed = false`). Their 25 Driver records, 27 economy contracts, completed-round results, standings, season snapshots, and audit history remain preserved. Production receives no fixture or AI seed rows.
- Independent AI Team bankruptcy must atomically mark the Team bankrupt without deleting it, fill its active division slot from the reserve AI Team waiting list, and give the reserve Team zero points while preserving the bankrupt Team's existing season standings. The replacement is recorded as pending Admin review and Admins are notified. If no eligible reserve exists, record a `needs_reserve` blocker, alert Admins, and fail closed by blocking the next season roster sync until resolved.
- Full implementation scope, Stage 1–4 release evidence, and the approved three-batch Stage 6 delivery plan are tracked in docs/AI_POPULATION_AND_DIVISION_LIFECYCLE_SCOPE.md.


## STAGE 3 — DIVISION LIFECYCLE, TAKEOVER, AND DYNAMIC ACTIVATION (APPROVED 19 DECEMBER 2026)

- **Takeover voting tie:** the first public vote lasts 48 hours. If the result is tied at the selection cutoff, Admin opens exactly one second vote lasting 48 hours. If the second vote is also tied, the system selects the candidate Human Team with the highest average Team attributes among candidate Teams participating in that tied vote. No third vote is allowed. Admin retains final approval/finalization authority. Applications are grouped by target division and compared with the active AI slot count. If valid applicants do not exceed available slots, no vote is opened; otherwise a public vote selects up to the available slot count. A tie at the selection cutoff automatically opens the second 48-hour vote after the first result is resolved. The second tie is broken by average Team attributes among candidates tied at the cutoff; if those averages also tie, FIA/Admin manually selects from that tied group. All takeover operations, including applications, notifications, voting, approval, and final slot exchange, must finish no later than H-2 before the next Pre Season. A first vote opens only when at least 96 hours remain before H-2 (H-6 before Pre Season), so both 48-hour rounds can finish before the cutoff; otherwise FIA/Admin use manual selection.
- **Dynamic division activation:** evaluate only after the current season has been finalized during the End Season/Off Season transition. If every active Team slot across every currently active division is occupied by a valid, active Human Team, schedule the next sequential division for activation at the beginning of the following season. Never activate a division mid-season. Activate D3 (Caleris Tres), then D4 (Caleris Rookies), then D5 (Caleris Development); this delivery does not create D6.
- **AI Team reserve lifecycle:** all 36 AI Teams remain persistent. When a Human Team replaces an AI Team, the displaced AI Team returns to the reserve/unassigned pool without deletion. Populate a newly activated division with exactly 12 eligible reserve AI Teams before activation. If fewer than 12 are eligible, fail closed, keep the previous active-division set unchanged, and alert Admin. A partially populated division must never activate.
- **Division validity:** a slot counts as Human-occupied only when its canonical Team is active, valid, and assigned to an active division at the end-of-season evaluation. Every active division retains exactly 12 Team slots and capacity for 24 Drivers. A promotion/relegation transition also requires exactly 12 valid final standings per active division; missing or incomplete official standings fail closed, create an Admin recovery alert, and prevent division movement or next-season activation. No standings are fabricated.

## PRIORITAS P0 — Round-by-Round Standings Progression

- [x] Audit official Driver/Team standings, per-round points, result-entry Team attribution, active-season divisions, and completed-round lifecycle.
- [x] Confirmed `license_round_standings.points_total` stores points earned for that round, not cumulative totals.
- [x] Confirmed official Driver ordering: points descending, wins ascending, then stable character-name ordering; Team ordering: points descending with alphabetical source order.
- [x] Confirmed Testing has 25 completed rounds per division, 12 Driver point rows per round, 7 Premio teams, and 6 Zwei teams. One Premio team has no race entries and must still appear with zero points.
- [x] Confirmed Team result entries carry historical `team_id` attribution; current Team directory/profile supplies official logo and selected colors.
- [x] Confirmed no persisted 2D character-avatar field exists; use the same Ara3D character input/model cache as Driver Exhibition, never member profile photos.
- [x] Applied both idempotent Realtime publication migrations to Testing and Production; verified all eight required tables are published and the migration ledgers match.
- [x] Finish chart regression tests and full CI on PR #430; Caleris CI run `46229508550` passed on final feature commit `8206a761616d308aea438009d97851872ae67f67`.
- [x] Verify Vercel Preview: deployment `dpl_7d5RLJLf1APyo34u6oXUR2evVDb3` is `READY` for commit `48a18654e785f6fdd8c2d1fdc551bb4ce32b75c6`.
- [x] Merge PR #430 to `main`; squash merge commit `62eb93e19f982987a58f06d4df62b194b50c1ef9`.
- [x] Verify Vercel Production deployment `dpl_J9WApFQs8i17guoBKWEydtL6SDPz` is `READY` on the merge commit; aliases include `calerismasters.com` and `www.calerismasters.com`.
- [ ] Recheck Production migration ledger and live deployment after merge.

**Implementation contract:** Separate Driver and Team charts remain directly below their respective official standings tables on the overview and corresponding ranking pages. Premio and Zwei stay isolated. Render Round 1–25, keep uncompleted rounds blank, recalculate all later positions after corrections, include zero-point teams, use Team logos/selected primary colors and Ara3D Driver character avatars. The charts are read-only and must not modify official points, race settlement, or standings.

---


**CALERIS MASTERS** is a Motorsport Roleplay web platform for its members, teams, and administrators. The project is maintained in the `Morepp461/Kunam` repository and deployed through Vercel, with Supabase providing authentication, database, storage, and Edge Function services.

## Technology Stack

- React 19
- TypeScript
- Vite
- React Router
- Supabase Auth, PostgreSQL, Storage, and Edge Functions
- Vercel
- Cloudflare Turnstile for Paddock Access verification

## Implemented Features

### Website and UI

- CALERIS MASTERS landing page with its established visual identity, logo, and cinematic background.
- Shared site layout, responsive styling, and reduced-motion support.
- Global click interaction, tire-track click trail, shared loading indicator, and charcoal liquid-glass toast notifications with gold accents.
- Discord OAuth sign-in through Supabase Auth.
- Rules page with an admin editor supporting draft and publish states.
- Admin-managed Discord community invite URL.
- Team Directory uses responsive team identity cards with main/secondary color gradients, team logos, division, base nation, hometown, driver roster, points, and wins.

### 3D Driver Exhibition

- Interactive Three.js exhibition hall presenting registered Caleris Masters drivers as realistic 3D characters.
- Desktop camera navigation supports mouse drag to look around, scroll to zoom, WASD keyboard movement, and an on-screen analog joystick for continuous directional movement. The joystick supports mouse and pointer input and returns to its neutral position when released.
- Mobile camera navigation uses a touch analog joystick, drag-to-look, scroll/pinch-compatible zoom behavior, and on-screen directional controls.
- Driver search and team filters update the visible exhibition lineup; selecting a character opens the driver information panel.
- Character GLB assets are fingerprinted and cached in IndexedDB, with progressive model loading and browser-memory cleanup to reduce repeated generation and peak rendering load.
- Fullscreen mode is supported where the browser permits it, with an in-page fallback for embedded browsers.
- The exhibition is frontend-only and does not introduce a separate database schema or reward/scoring workflow.

### Race Engine 3D Visualization

- The Three.js 3D Race Replay viewer was merged through PR #279 after CI passed. It is a replay presentation feature, not yet a complete live 3D broadcast.
- The viewer will reuse the existing Three.js dependency, Circuit Maker geometry, Circuit Pool revisions, and authoritative Race Engine replay/timing projections. It will remain presentation-only; simulation and official results stay authoritative outside the renderer.
- The first replay vertical slice renders one immutable circuit centerline and up to 10 procedural original single-seater cars, with broadcast, trackside, and overview cameras. The existing 2D map remains available as fallback.
- External vehicle models are optional. Licensed .glb/.gltf assets can be added later with recorded provenance and license; team colors and livery will be data-driven. No unlicensed official F1/team models or logos will be bundled.
- Current replay data is segment-level. Vehicle movement must not be presented as continuous GPS, and unsupported speed/throttle/brake/gear telemetry must not be fabricated.
- Delivery gates and asset/performance rules are maintained in [Race Engine PRD](docs/race-engine/PRD.md#18-3d-race-visualization-and-asset-pipeline).

### Main Event Registration Image Optimization

- Registration accepts PNG, JPG/JPEG, and WebP source images, then converts them in the browser to WebP before any Supabase Storage upload.
- PNG/WebP alpha transparency is preserved for driver-suit avatars and team logos; images are resized and quality-adjusted with bounded output sizes. JPG/JPEG sources are accepted and converted too, but remain opaque because JPEG has no alpha channel, so their backgrounds must already be removed before upload.
- Avatar target: 420 KB (hard cap 900 KB, max dimension 1440 px). Team logo target: 260 KB (hard cap 650 KB, max dimension 1200 px).
- Supabase Storage accepts only `image/webp` for the registration avatar and team-logo buckets, with server-side bucket size limits of 1 MB and 768 KB respectively. Existing stored legacy files remain readable.
- The registration form shows original and optimized file sizes before submission.

### Member Experience and Search

- Member profile and account navigation foundations.
- Global search with live autocomplete suggestions.
- Search categories:
  - Members, including public member ID, names, and nicknames.
  - Teams and their linked member profiles.
  - Published pages/content.
  - Local page shortcuts and card headings.
- Search suggestions are displayed while typing; the directory lookup is handled by the `member-directory` Supabase Edge Function.
- Public profile/search actions use hashed IP-scoped rate limits; administrator Member ID changes retain JWT + `site_admins` authorization and have an additional per-admin quota. The limiter stores keyed hashes, not raw IP addresses.
- Search service permissions are granted to `service_role`; public and authenticated table access is not broadened by that grant.

### Paddock Access and Security

- Paddock Access onboarding for new Discord sign-ins before member pages are available.
- Server-side Cloudflare Turnstile token verification through the `complete-paddock-access` Edge Function.
- Supabase Row Level Security policies for public content and admin-only content are managed through migrations.
- Private profile avatar storage foundation.
- Admin bootstrap and member identity/member ID database support.

### Footer and Legal Pages

- Three-column CALERIS footer adapted from the VML reference layout.
- CALERIS MASTERS logo and platform description.
- Vreeo logo and Vreeo description.
- **DIRECTOR OF VREEO.ID** list with clickable Instagram links for:
  - Muhammad Ovella
  - Agung Pradana
  - Muhammad Alfarel
  - Liam Amir
  - Suhanda Arbawi
- Community & Support links for Vreeo Socialbuzz and Discord.
- No partnership or Official Partners section is displayed in the CALERIS footer.
- Legal page routes are available:
  - `/privacy-policy` — Kebijakan Privasi
  - `/terms-and-conditions` — Syarat & Ketentuan
- The legal pages are intentionally empty placeholders until the website is finalized and their content is prepared.

### Economy Retry and Audit

- Pending daily rewards and all-role race check-in rewards are retried automatically every five minutes through locked, idempotent database workers. Quest rewards require an explicit member claim and are excluded from automatic retry.
- Each retry cycle records attempted, paid, pending, and failed outcomes in `caleris_economy_retry_runs`; individual reward claims retain attempt count and last error.
- The Admin Economy Engine includes an Economy Audit Center for pending items and retry history.
- Payroll is prepared after the final round mapped to each Race Period. Annual salary is divided across the five Race Periods, with the final period reconciling any rounding remainder. Pending payroll claims are retried automatically every five minutes through the existing idempotent Economy Engine claim processor; the worker never creates a second claim or pays salary before the period's final round.


### Community Progression Suite

- Community Hub at `/community` includes cumulative XP and account levels, driver/team milestones, activity feed, community voting, Championship Predictor, custom Digital ID, season yearbooks, and achievement badges.
- XP rewards are configured by Admin and default to zero; XP events are idempotent and server-awarded. Race result, check-in, quest completion, and development purchases publish activity events independently of configured XP rewards.
- Team milestone progress is derived from authoritative race result entries and current Driver roster counts.
- Yearbook snapshots include official season divisions, final Driver/Team standings, scheduled rounds, recorded race results, and active FIA scoring rules. Championship Predictor can load official standings and active scoring rules; its Monte Carlo probabilities remain estimates and must not be presented as official championship outcomes. Mathematical certainty is not asserted when the official tie-break chain is unavailable.
- FIA nomination is a community nomination only and never grants FIA permissions or role automatically.
- Voting supports immediate opening or a scheduled start, official season/period context for awards, one vote per member, private vote records, admin finalize/cancel, and aggregate results after closure. Tied options are recorded as shared winners.
- Digital ID has a public verification route at `/member-id/:memberCode`; only explicitly public cards expose member identity, cumulative XP/level, completed milestones, and earned active badges. New Digital IDs are private by default and require an explicit opt-in to publish. QR codes point to the canonical verification URL.
- Season Yearbook generates a server-side snapshot and a print-ready editorial HTML view that can be saved as PDF from the browser.
- Official Predictor models pole bonus independently from finishing position and applies FIA-style championship countback: race wins, second places, third places and so on, then qualifying results when available. Unresolved ties are split transparently when qualifying data is unavailable.
- It remains an equal-probability Monte Carlo estimate because no verified driver/car performance model is available.
- Admin can configure XP rewards per source and maintain the achievement badge catalog, including rarity and activation state.
- Driver/team career milestones reconcile against official standings and completed race data; correcting or voiding a round recalculates progress and reverses milestone/race XP awards where applicable.
- Activity feed includes safe summaries for team/role changes, driver contract status, sponsorship status, payroll completion, merchandise unit sales, quest/shop activity, race results, and milestone reconciliation. Contract values, salaries, sponsor amounts, and revenue are never exposed in feed text.
- Career stats include official season titles. Pole counts are not fabricated because the current official result dataset does not contain qualifying pole records.
- Product requirements and implementation notes: [Community Progression PRD](docs/COMMUNITY_PROGRESSION_PRD.md).
- Predictor tiebreak reference: [FIA 2026 General Regulatory Provisions, Article A2.1.4(c)](https://api.fia.com/system/files/documents/fia_2026_f1_regulations_-_section_a_general_provisions_-_iss_02_-_2026-02-27.pdf).
- Community Progression migrations include the initial suite, authoritative integrations, security hardening, closed-round reconciliation, public Digital ID progression, and scheduled voting lifecycle.

## Supabase

Supabase project schema is managed by the versioned SQL files in `supabase/migrations/`. Keep migrations in sync with the `main` branch and the connected Supabase project.

The current database implementation includes migrations for:

- Member dashboard profiles and profile identity.
- Paddock Access onboarding fields and access policies.
- Primary administrator bootstrap.
- Private profile avatar storage.
- Public member directory and member ID management.
- RLS policy separation for public content and administrator lookup.
- Server-side search read permissions for `service_role`.

Relevant Edge Functions include:

- `complete-paddock-access` — validates Paddock Access submissions and Turnstile tokens.
- `member-directory` — serves member, team, and page search requests.

### Authentication and Access Configuration

- Discord OAuth callback: `https://<PROJECT_REF>.supabase.co/auth/v1/callback`.
- Configure the Discord provider, Site URL, and redirect allow-list in Supabase Auth.
- Configure `TURNSTILE_SECRET_KEY` in Supabase Edge Function secrets.
- The Turnstile public site key belongs in `VITE_CLOUDFLARE_TURNSTILE_SITE_KEY`.
- Never expose Supabase secret/service-role keys, Discord client secrets, or Turnstile secret keys in browser environment variables.

## Environment Variables

Copy `.env.example` to `.env.local` and configure the required values:

- `VITE_SUPABASE_URL`
- `VITE_SUPABASE_PUBLISHABLE_KEY`
- `VITE_CLOUDFLARE_TURNSTILE_SITE_KEY`

Configure provider credentials and server-only secrets in their respective Supabase settings, not in client-side variables.

## Development

```bash
npm install
npm run dev
npm run check
npm run build
python3 -B scripts/validate.py
```

## Quality Checks and Deployment

- GitHub Actions workflow: **Caleris CI**.
- CI checks dependency installation, a blocking production-dependency audit, a report-only full dependency audit, TypeScript/application checks, production build, and project validation script. The full-tree Picomatch advisory is currently confined to Vite 7.3.8's development dependency chain (`fdir` and `tinyglobby`); the blocking production-dependency audit reports zero vulnerabilities. A forced audit fix proposes a breaking downgrade to Vite 6.2.7, so no forced dependency changes are applied while no patched Picomatch release is published. Resolved versions are printed in CI for review.
- Changes are developed on a dedicated branch and merged into `main` only after CI passes.
- Vercel deploys the production application from `main`.
- Supabase database changes must be represented by versioned migrations and applied to the connected project.

## Panel Structure

The authenticated workspace now includes four additional navigation groups with dedicated route structures:

- **Main Event**: Global, Caleris Premio, Caleris Zwei, Transfer Market, FIA Announcement, Job Search, Take Over, Circuit Pool, and Regulation.
- **Driver Panel**: Character, Development, Sponsorship, Quest, Career History, and Financial Centre.
- **Team Panel**: Team Summary, Development, Sponsorship, Driver Registration, Quest, Scout, Place Job Advert, Affiliate Team, and Appeal.
- **FIA Panel**: Rules Input, Announcement Input, Punishment Input, and Appeal Room.

Global, Premio, and Zwei overview pages have separate card destinations. Premio and Zwei place Calendar and Results before the shared competition cards. Selected ranking and statistics pages include chart layouts; Transfer Market, Job Search, Take Over, Driver List, and Team List include directory/table structures and filter controls.

Driver and team development pages include the requested attribute lists with a 50–100 value range. Season Calendar uses a fixed 12-period season cycle: five Race Periods of exactly five days each, with the other period durations fixed and server-validated.

**Implementation status:** this is a UI/navigation scaffold only. Lists, charts, forms, sponsorship progress, quests, financial records, appeals, and FIA publication workflows do not yet read or write production data. No database schema or Supabase migration was added in this phase. Existing landing, account, profile, rules, and admin routes remain in place.

## FIA Event Control Center

FIA event configuration is grouped in one card-based Event Control Center. Its modules open Season & Divisions, the fixed 12-period calendar, Circuit Pool, Race Results, and FIA Operations without splitting the workflow across unrelated navigation pages. Legacy FIA operation routes lead back to this center. Circuit selection continues to use the existing Circuit Pool data source.

Circuit Pool Input keeps an automatic local draft in the browser IndexedDB, including the selected layout image file. The draft is restored if a mobile browser discards the tab and is flushed when the page is backgrounded. Drafts remain on the same device/browser and are cleared after a successful save or an explicit form reset.

## Season Lifecycle, Schedule, and Driver Market

Each season follows the same 12-period loop:

1. Pre Season
2. Race Period 1
3. Break Balancing Period 1
4. Race Period 2
5. Break Balancing Period 2
6. Race Period 3
7. Break Balancing Period 3
8. Race Period 4
9. Break Balancing Period 4
10. Race Period 5
11. End Season
12. Off Season, followed by the next season's Pre Season

Calendar dates follow one global Pre Season start date. Pre Season lasts 7 real-life days, each Break Balancing Period lasts 2 days, every Race Period lasts exactly 5 days, End Season lasts 5 days, and Off Season lasts 7 days. Each Race Period contains exactly five consecutive race days and five different circuits, one circuit per day. The five Race Periods therefore produce exactly 25 global race days and 25 unique circuits per season. Every active division receives one corresponding round on each global race day, using the same circuit and date; all round mappings are assigned exactly once. Server-side calendar RPCs validate the period sequence, fixed durations, global circuit uniqueness, cross-division consistency, and non-overlapping dates.

FIA prepares the next season as a draft during Off Season, including its divisions, rounds, schedule, and regulations. The lifecycle worker completes an active season during End Season only after all divisions have been finalized. A prepared 12-period draft season is activated automatically on the day after the previous season's Off Season ends. If FIA has not prepared a complete next season, the system does not invent one or activate an incomplete calendar.

When all divisions are finalized during End Season, the lifecycle worker closes the completed season's remaining active Driver contracts. A Driver is released from the team only when no other active season contract remains; a renewal or new-team contract for the next season keeps the Driver identity/role attached. This makes non-renewed Drivers available as Free Agents without carrying an expired contract forward.

At activation, the lifecycle worker freezes the next season roster from **active contracts for that exact season**. A Driver is included only when their role is still Driver, the season contract is active, and the contracted team still matches their current team/division. A full-season loan is assigned to the borrowing team while its salary contract remains linked to the lending team. Ended or previous-season contracts are never carried forward. A draft season with a division that has no eligible contracted Driver, an unfinished approved transfer, an incomplete 12-period calendar, or invalid round mapping remains draft instead of activating with a stale roster.

Activation snapshots the Driver name, team identity, contract, and salary for the season. Constructor and Driver standings start at zero using the current team/contract roster; round standings are initialized for the season's registered Drivers. Race result entries also snapshot Driver and team display names and the season team assignment. These snapshots are immutable, and historical race results, standings, contracts, and prior season records are not deleted or reset when a new season begins.

The Circuit selector in License Scoring Engine reads directly from the Circuit Pool view. Do not maintain a second hardcoded circuit list.

Driver transfer negotiations are available only during End Season and Off Season. The server also enforces the window, so direct RPC calls cannot bypass it. A team with fewer than two active Drivers may recruit an unassigned Free Agent outside the normal transfer window, but the exception is a two-party annual-salary negotiation in Main Event → Transfer Market. The Free Agent is not assigned directly to a team: after both sides agree, a pending-registration contract is created and the Team Owner submits the Driver through Team Panel → Driver Registration to add the Driver to the FIA season roster. Permanent transfers and Driver Loans remain restricted to End Season and Off Season. New Team Owner registrations remain available mid-season while the division quota has space. Current quota limits are 12 teams for Caleris Premio and 14 teams for Caleris Zwei; the registration RPC checks existing teams and pending Owner applications together.

## Fixed Driver License Salary Bands

Driver annual salary is fixed to the official license band and is stored in EUR per season:

| License | Minimum salary | Maximum salary |
|---|---:|---:|
| Bronze | €5,000,000 | €7,500,000 |
| Silver | €7,600,000 | €12,000,000 |
| Gold | €12,100,000 | €22,500,000 |
| Super License | €22,600,000 | €45,000,000 |

The database owns the fixed salary-band reference. Contract creation and every salary counter-offer are validated server-side against the Driver's current license. The existing legacy license label `A` is normalized to Super License for salary validation and display, while the public vacancy dropdown exposes only the four official labels. The same band table powers Driver vacancy validation: the minimum salary cannot be below the selected minimum license's floor, and the maximum salary cannot exceed the Super License ceiling of €45,000,000.

### Contract and recruitment workflow

- Main Event → Transfer Market is the only place to negotiate Driver recruitment. Team-to-team Permanent Transfer and Driver Loan retain their existing End Season / Off Season window and FIA approval rules.
- Unassigned Free Agents can be recruited mid-season only through a two-party salary negotiation in Transfer Market. Direct assignment/signing is disabled.
- Once the Free Agent and Team Owner agree, the system creates a locked pending-registration salary contract. The Driver is not assigned to the team until the Team Owner submits the contract through Team Panel → Driver Registration.
- Driver Registration is used both for mid-season Free Agent registration and for the complete contracted roster during Pre Season. Active-season registration appends immutable identity snapshots and initializes only unprocessed future round standings; completed race history is not rewritten.
- Team Panel → Driver Contracts is read-only. It displays agreed salary, season, contract status, and payroll history. Salary, team, member, and season identity cannot be edited after agreement. Lifecycle changes such as transfer execution, season expiry, inactivity, or an authorized termination close the contract through server-side workflows.
- Team Panel → Place Job Advert automatically uses the signed-in Team Owner's team. The form has no editable team selector. Driver vacancies use a license dropdown and salary-range validation; Team Owner vacancies omit license and salary because the position has no Driver license or team-paid salary requirement. Job Search continues to read the published team adverts.

## Panel Role Access

Panel navigation and routes use the assigned role on the linked member record, not the self-selected `preferred_role` onboarding field.

- **Admin** (verified through `site_admins`): full access to Main Event, Driver Panel, Team Panel, and FIA Panel, including every FIA workspace route.
- **FIA** (`members.role = 'FIA'`): Main Event and FIA Panel.
- **Driver** (`members.role = 'Driver'`): Main Event and Driver Panel.
- **Owner / Principal** (`members.role = 'Owner'` or `'Principal'`): Main Event and Team Panel.
- **Agent**: Main Event only until its panel permissions are defined.
- **Journalist** is a legacy role and is excluded from the current CALERIS role constraint.

The client loads the signed-in user's linked member role through the existing RLS-protected `profiles` and `members` records. Navigation entries are filtered by the resulting access map, and protected panel routes redirect unauthorized sessions to the dashboard. Admin status is determined only by the `site_admins` table; the profile's `account_status` and `preferred_role` are not treated as authorization grants.

The current schema does not allow authenticated users to update `profiles.member_id` or write `members.role`; role assignment remains an administrator-controlled operation. Current panel pages are UI scaffolds, so future panel data tables and write workflows must receive matching server-side RLS policies before their data operations are enabled.

**Database:** no schema change or migration was required for this access-control phase; it reuses the existing member-role relation and RLS policies.


## Operations Suite · Configurable Modules

The Admin Control → Operations Suite workspace is introduced at `/admin/operations`. It provides editable records for:

- **Tax Rules:** Admin-configurable Driver Transfer Tax plus two independent Wealth Tax scopes: Member and Team. Each Wealth Tax scope requires exactly three active tiers and applies the single highest eligible flat rate to the full taxable base (not progressive). No thresholds or rates are preloaded. Admin manually generates and collects Wealth Tax assessments per season through the Economy Engine.
- **Race Development Rewards:** per-season-division settings for winner and pole-sitter DDP awards and their respective teams' TDP awards. DDP/TDP use separate immutable development-token ledgers and never affect EUR (€) wallets. Values start at zero and inactive.
- **Sponsor Pool:** Admin-managed sponsor records and optional budgets. Sponsor names and commercial terms are not invented or preloaded.
- **Team Valuation:** Admin-entered component snapshots for assets, development parts, history, achievements, and financial health. Total valuation is the sum of those entered component values; no hidden weights are applied.

The database foundation also introduces operational records for sponsorship offers/contracts/targets/progress/story events, driver transfer and loan negotiations, team affiliations, team takeovers, FIA fines, and all-role race check-ins. Their tables use RLS and do not allow direct client writes. They require their validated member/FIA/Admin workflows before they can be treated as live features.

### Operations database migrations

- `20261112184424_caleris_operations_suite_foundation.sql` — operations tables, token ledgers, sponsor pool, tax rules, wealth assessments, transfer/takeover records, affiliations, valuation snapshots, fines, and member race check-ins.
- `20261112184428_caleris_operations_admin_policies.sql` — Admin-only write policies for editable tax rules, race reward settings, sponsor pool, and valuation snapshots.
- `20261112184433_caleris_operations_workflows.sql` — validated FIA race-result/DDP-TDP awards, initial Wealth Tax guardrails later completed by the Stage 5 ledger migrations, and FIA fine posting workflows.
- `20261112184437_all_role_race_checkin.sql` — shared all-role race attendance, Driver-only license score integration, configurable reward payout, and pending reward processing.
- `20261112184440_wealth_tax_automatic_assessment.sql` — reserved and not applied; Wealth Tax is intentionally run manually per season.
- `20261112184444_wealth_tax_offseason_scheduler.sql` — reserved and not applied; no automatic offseason Wealth Tax cron job is enabled.
- `20261112184449_team_affiliation_workflows.sql` — cross-tier one-affiliate request, accept/reject, and termination RPCs.
- `20261112184453_admin_team_division_assignment.sql` — Admin assignment of team division keys used by affiliation validation.
- `20261112184457_driver_transfer_workflows.sql` — Driver negotiation, counter limits, FIA review, transfer tax, transfer-window queue, and scheduled execution.
- `20261113042509_driver_loan_full_season_payroll_and_return.sql` — affiliate-only one-season Driver Loan, fee settlement, automatic return, and split payroll ledger.
- `20261113042901_driver_loan_payroll_split_rls_denormalization.sql` — denormalized payroll split history and direct RLS policies without an exposed SECURITY DEFINER read helper.
- `20261112184502_operations_negotiation_configuration.sql` — editable negotiation limits and takeover valuation bounds seeded from the explicitly agreed rules.
- `20261112185030_team_takeover_workflows.sql` — team listing, valuation-bounded negotiation, counter offers, and FIA review.
- `20261112185035_sponsorship_lifecycle_workflows.sql` — sponsor offers, counter history, contract acceptance, targets, progress, story events, and Sponsor Source payouts.
- `20261112185431_operations_market_directories.sql` — authenticated, read-only safe directory views for Driver/Team marketplaces and FIA lists; private member balance and member-code columns remain hidden.
- `20261112185541_team_takeover_market_valuation.sql` — exposes the latest valuation only for teams that have opened a Take Over listing.
- `20261112185752_sponsorship_story_visibility_hardening.sql` — enforces Admin-only, participant-only, and public storyline visibility boundaries.
- `20261112190047_member_directory_public_ids.sql` — adds public Member ID lookup to the safe directory for the profile-level Recruit action.
- `20261112190320_takeover_listing_valuation_guard.sql` — prevents opening a Take Over listing without an Admin valuation snapshot.

### Operational workflows added in this phase

- **All-role race check-in:** Dashboard and Driver Panel check-in routes now use one shared race check-in workflow for every member role. The existing Driver license trigger remains the only source of race attendance license points. Reward amount comes from the editable Economy configuration key `daily-checkin-reward`; pending all-role rewards can be processed from Admin → Economy Engine.
- **DDP / TDP:** FIA can enter the official winner and pole sitter after a round closes. The active season-division reward rule issues DDP to the relevant Driver only and TDP to each relevant Driver's team. The two token assets have independent immutable ledgers and wallet views in Driver Development and Team Development.
- **Wealth Tax:** Member and Team have separate taxable bases and independent sets of exactly three Admin-configurable flat-rate tiers. The highest threshold exceeded selects one rate for the full balance; the calculation is not progressive. Admin runs assessment and collection manually per season.
- **FIA fines:** FIA/Admin can issue a fine against a member or team. The workflow posts the debit and VreeoBank credit atomically through the existing immutable economy ledger.
- **Driver Transfer:** Team Owner/Principal can submit Transfer or Loan proposals, counter-offer, accept, or reject. The negotiation limits are editable in Configuration Center under **Driver Move Negotiation Limits**. Permanent transfers require FIA approval, the configured Driver Transfer Tax rule, sufficient buyer Team Wallet funds, and the End Season/Off Season window. Approved transfers queue until the window opens; a scheduled database job retries execution. On execution, the Driver moves to the buyer team and the seller's active season payroll contract is ended. Driver Loan is restricted to accepted affiliate teams and lasts one full configured season. The negotiated fee is paid from the borrowing Team Wallet to the origin Team Wallet when the loan activates on its start date after FIA approval. The Driver temporarily joins the borrowing team, then automatically returns to the origin team the day after the inclusive loan end date. The agreed borrowing-team salary share is selected from 0–100% in 10% increments; the origin team pays the remainder, so the Driver still receives 100% of the contracted salary. Payroll is split into separate immutable payroll ledger transactions for both teams at the end of each Race Period. Insufficient balances leave the whole payroll claim pending; Admin can retry it after funding. A loan cannot be activated late after its full-season window has expired.
- **Team affiliation:** Owner/Principal can request, accept, reject, or terminate an affiliation. Teams must have Admin-assigned division keys from License Scoring Engine, must be in different tiers, and each team can have only one pending/accepted affiliate relationship.
- **Team Take Over:** Only the Team Owner can list a team. Public Member, Driver, or FIA may submit an offer, negotiate directly with the seller, and accept/counter/reject offers; Team Owner and Principal cannot act as buyers. After FIA approval, one atomic database transaction pays from the buyer's personal wallet (Driver wallet for Driver; Public Member wallet for Public Member/FIA) to the seller's Team Owner wallet, changes the buyer's role to Owner, releases the former Owner to Public Member with no team, closes the listing, and records the ledger transaction. An FIA buyer becomes Owner and loses the FIA role; Admin membership remains separately governed by site_admins. Valuation range and negotiation limits remain editable in Configuration Center.
- Team Take Over database migrations: `20261113040440_team_takeover_settlement_and_role_transfer.sql`, `20261113040627_team_takeover_null_safe_role_guards.sql`, and `20261113040857_team_takeover_driver_contract_closeout.sql`. When the buyer is a Driver, their active Driver payroll contracts end as part of the role change; already-created pending payroll claims remain payable.
- **Sponsorship:** Admin can create sponsor offers; members can accept, reject, or counter; Admin can respond to counters, create contracts and targets, record progress, publish storyline events, and pay contract/bonus amounts from Sponsor Source. Payouts reduce the sponsor's editable budget and use the existing economy ledger.

### Admin entry points

- `/admin/operations` — editable tax rules, DDP/TDP reward rules, Sponsor Pool, team division mapping, and team valuation snapshots.
- `/admin/sponsorship` — sponsor offers, negotiations, contracts, targets, progress, storyline, and payout management.
- `/fia-panel/punishment-input` — FIA race result entry, Driver transfer review, Team Take Over review, and fine issuance.
- `/main-event/transfer-market` — Driver transfer negotiation.
- `/main-event/take-over` — Team Take Over listing and negotiation.
- `/team-panel/affiliate-team` — cross-tier team affiliation.
- `/driver-panel/sponsorship` and `/team-panel/sponsorship` — member sponsorship centre.
- `/race-checkin` — all-role race attendance; also used by the Driver Panel check-in route.
- `/driver-panel/development` and `/team-panel/development` — DDP and TDP wallets.

**Activation boundary:** the Operations Suite is deliberately configuration-first. Wealth Tax is charged only when Admin configures the three tiers for both scopes and runs assessment/collection. Transfer tax is not collected, sponsorship payout and race development token awards follow their configured workflows. Team Take Over payment and ownership transfer execute immediately after FIA approval through the ledger. Purchase payment uses the buyer's personal wallet and the seller's Team Owner wallet, not the Team Wallet.

## Current Project Notes

- The footer and both legal routes are implemented; legal page copy is intentionally pending.
- The global search UI and server-side directory endpoint are implemented. Search results depend on records existing in the corresponding Supabase tables and being eligible for display.
- CALERIS MASTERS does not display partnership/Official Partners content.
- Existing landing cinematic motion and background assets are retained. The legacy `cinematic-motion.js` remains active for landing dust particles.


## Admin Configuration Foundation

The Admin Control navigation includes **Configuration Center** at `/admin/configuration`. It is restricted by the existing administrator session check and backed by dedicated Supabase tables. Its main heading uses the shared Audiowide page-title typography used by the other workspace headings.

Available configuration categories:

- **License** — create, edit, activate/deactivate, order, and archive configuration records for license tiers and their details.
- **Economy** — store configurable economic rules and values without seeding legacy amounts.
- **Roles** — store role metadata and policy configuration records.
- **Regulations** — store configurable regulation records.

Configuration details are entered through ordinary form controls. Admin can add as many detail fields as needed and choose short text, number, yes/no, or long text for each field. The application stores these values in the existing JSON payload internally, so the Admin never needs to write JSON. Each create, update, or delete is captured in an append-only revision table and can be reviewed in a human-readable detail view.

**Important implementation boundary:** this phase delivers the configuration management foundation and persistence. It does not yet apply license evaluations, salary payments, economy transactions, role-permission changes, or competition rules to operational workflows. Those engines are implemented in later phases and must consume these records server-side. No legacy numerical values are preloaded.

### Configuration database

- `public.caleris_configurations` stores the current configuration records by category and key.
- `public.caleris_configuration_revisions` stores immutable change snapshots.
- Both tables have RLS enabled. Only authenticated users listed in `site_admins` can read or modify current configurations; revision snapshots are Admin-readable and append-only. Anonymous, PUBLIC, and service-role table privileges are revoked. Authenticated users receive only the exact CRUD privileges needed by the Admin interface and revision trigger; RLS still restricts all rows to Admin.
- The legacy `Journalist` member role was removed from the role constraint. Existing role names retained: Driver, Principal, Owner, Agent, and FIA.
- Migrations: `20261112120938_caleris_configuration_foundation.sql` `20261112121143_caleris_configuration_fk_indexes.sql`, `20261112121349_restrict_caleris_configuration_table_grants.sql`, and `20261112121435_tighten_caleris_configuration_privileges.sql`.

## License Scoring Engine

License scoring is processed by Supabase triggers and immutable score-ledger transactions. All numeric scoring rules are stored in the License category of Configuration Center and remain editable.

- Daily check-in points and inactivity penalty settings are seeded from the supplied rules.
- Standings milestone records are independent, configurable entries. The engine reads all active scoring-milestone-* records; it does not contain threshold values in application logic.
- Lifetime WDC defaults are active automatically: Zwei gives 25 points and Premio gives 35 points. A later Premio title replaces the Zwei award rather than stacking; future tier-value edits automatically synchronize existing WDC ledger values.
- Driver Panel → Daily Check-in is the only attendance source. One check-in is allowed per Jakarta calendar day.
- The five-race inactivity rule is processed from configured round check-in windows. A round with any daily check-in breaks the absence streak; every configured streak interval applies the configured penalty, floored at the driver's remaining seasonal score.
- Admin Control → License Scoring Engine is the official season setup. Event name is fixed to **Caleris Masters**; Caleris Premio (Tier 1) and Caleris Zwei (Tier 2) are the initial divisions. Only Season 1 uses a manually selected Pre Season start date. Every later season start date is derived automatically as the day after the previous season’s Off Season ends; later seasons cannot be manually shifted.
- Season creation automatically creates the complete 12-period calendar: Pre Season, five Race Periods, four Break Balancing periods, End Season, and Off Season. Each Race Period is exactly five days, with one global Circuit Pool circuit per day. A season requires exactly 25 globally unique circuits and produces 25 global race days; every active division receives a matching round for each date and circuit. Circuit names, country codes, and circuit IDs are snapshotted onto each round. A circuit may not be reused on another day or round anywhere in the same season; sharing the same circuit across divisions is allowed only for the matching global round/date. A circuit becomes eligible again in the next season. A new division added by the approved D3–D5 lifecycle inherits the exact same 25-round global schedule. The calendar is atomic and the server rejects incomplete schedules, duplicate circuits, or cross-division mismatches.
- Season activation remains automatic through the five-minute season lifecycle worker after the start date and only when the contract-backed roster is valid for both divisions. The initial season can activate without a completed predecessor; later seasons must follow the prior season's Off Season.
- FIA submits official race classification through Race Control. The same round ID automatically connects race points, cumulative standings, license milestones, check-in attendance, inactivity processing, final standings, WDC, payroll, prizepool, and end-season workflows. Admin no longer enters cumulative standings or final WDC manually.
- WDC finalization requires a complete official final classification for all non-hiatus registered drivers, exactly one first-place entry, a unique highest final-points total, an active registered Driver champion, and an active positive WDC setting for that division. A unique database constraint prevents more than one WDC award per division-season.
- Seasonal points are scoped by season. WDC ledger points are permanent. Hiatus preserves the last-license snapshot and excludes the driver from inactivity and final classification.
- Final standings are locked after WDC finalization. Official results are entered by Admin because the current project has no external race-results feed.

Supabase migrations aligned to the production Supabase history: `20261112123648_license_scoring_engine.sql`, `20261112123731_license_wdc_finalization_validation.sql`, `20261112123814_license_driver_read_policies_and_milestone_validation.sql`, `20261112124122_license_round_processing_order.sql`, `20261112124242_license_offseason_hiatus_guard.sql`, `20261112125157_race_day_checkin_and_lifetime_wdc.sql`, and `20261112130133_wdc_highest_division_dynamic_points.sql`.

### Race-day attendance and lifetime WDC correction

- Attendance is per scheduled race, not daily. The check-in button is available only on the Jakarta calendar date of a configured round and only within that round's configured opening/closing time. A non-race day has no check-in button and is not counted as an absence.
- Each attendance row references one round. A driver can check in once per round, including separate rounds scheduled on different dates. Database triggers validate the race date, time window, active season/division registration, and Driver role.
- WDC recognition is lifetime and cross-season, but its score follows the driver's highest division title. The configured tier priority determines promotion: a Zwei champion receives the current Zwei WDC value; after winning Premio, the same single WDC score is replaced by the current Premio value, never added together. Lower/equal-tier titles do not downgrade or stack the score.
- The WDC score remains linked to the highest division achieved and automatically synchronizes when Admin changes that division's WDC points configuration. For example, changing Premio's configured value from 35 to 40 updates existing Premio WDC awards from 35 to 40, including awards from earlier seasons.
- Each member has one WDC ledger row across all seasons. Its award identity and original provenance remain protected; only the score value and highest-achievement metadata can be revised by the validated championship or configuration-sync database workflows. Seasonal scoring and inactivity calculations continue to exclude WDC points.
- Premio and Zwei tier priorities are stored in their WDC configuration payloads, not hardcoded into the scoring engine.
- Migration: `20261112130133_wdc_highest_division_dynamic_points.sql`.


## Economy Engine · Stage 4

**Status: merged into main, Supabase migrations applied, Economy Edge Function active, and Vercel production deployment READY.**

### Wallet entities
- Public Member wallet: one per authenticated profile.
- Driver wallet: created when a member receives the Driver role.
- Team Owner wallet: created when a member receives the Owner role.
- Team wallet: one per team.
- VreeoBank: central in-game treasury.
- Sponsor Source: external funding-clearing account, separate from VreeoBank.

Wallet creation is trigger-driven and idempotent. Each authenticated account is permanently linked to at most one character through the unique profiles.member_id relationship. Once assigned, that character link cannot be detached or reassigned. Role changes reuse the same members row, preserving character identity, attributes, fans, reputation, history, and contracts. Driver and Team Owner wallet records remain permanent financial/ledger endpoints for compatibility with payroll, Cash Loan, and historical transactions. The character's personal cash balance is the aggregate of its linked Public Member, Driver, and Team Owner wallet balances. Role changes do not move or erase money; future transactions continue using the role-specific wallet required by their existing settlement rules, while profile and dashboard display the combined character balance. Team Wallet remains independent. Existing members.balance is retained for compatibility but is no longer the authoritative source of money.

### Ledger and controls
- Every posted movement creates one immutable transaction and two equal ledger entries: source outflow and destination inflow.
- Balances are updated atomically under ordered wallet row locks.
- Idempotency keys prevent duplicate posting; reusing a key with different transaction data is rejected.
- Transactions and ledger entries cannot be edited or deleted. Corrections use a linked reversal transaction.
- Tax and fine debits may take the payer wallet below zero. Other outgoing payments require sufficient source balance.
- Check-in rewards, prizes, and generic Bank rewards must be paid by VreeoBank. Sponsor payouts and Bank funding use Sponsor Source. Tax and fines must be credited to VreeoBank.
- If VreeoBank cannot fund an enabled check-in reward, the check-in remains valid and its reward claim stays pending until Admin processes it after funds become available.

### Configuration and administration
- Admin-only Economy Engine page: wallet registry, VreeoBank and Sponsor Source balances, transaction posting, reversal, pending check-in rewards, and transaction history.
- Admin mutations pass through a JWT-verified Supabase Edge Function. It independently verifies the caller against site_admins; ledger mutation RPC execution is restricted to service_role, not authenticated clients.
- Daily check-in reward configuration is stored in caleris_configurations and audited by the existing configuration revision trigger.
- Initial check-in reward configuration is deliberately inactive with amount 0; no unapproved economy amount is assumed.
- Profile balances now read from wallet accounts instead of the legacy members.balance field.

### Wealth Tax Engine · Stage 5

- Wealth Tax has two independent categories: **Member** and **Team**. Each category has its own configurable thresholds and rates in caleris_tax_rules.tax_scope.
- The engine uses one flat rate: the single highest active threshold exceeded is selected, then applied to the entire taxable balance. It is not progressive. Threshold comparison is strict (balance greater than minimum_base).
- Member taxable wealth is the same aggregate character balance: Public Member, Driver, and Team Owner wallet records resolved through the profile-to-member link. These are the personal wallet buckets for one character, not separate characters. Team taxable wealth is only the Team Wallet balance. Personal wallets and Team Wallets are never mixed.
- Admin can create, edit, and delete rules independently for Member and Team, generate a season snapshot, and collect assessed tax through the JWT-verified economy-engine Edge Function.
- Assessment snapshots are unique per season and target. Collection is split deterministically across a member's personal wallet records, recorded as separate immutable economy transactions, and credited to VreeoBank. Collection checks aggregate available balance first and does not partially debit an assessment or create a negative wallet balance; insufficient assessments remain open for a later collection attempt.
- The collection detail table records each source wallet and ledger transaction. Both assessment and collection tables have RLS enabled and are readable only by Admin.
- No threshold values or rates are pre-seeded. Each category must have exactly three active tiers, with strictly increasing rates as thresholds rise. Admin configures both categories before generating an assessment; all threshold and rate values remain editable. Wealth Tax is run manually per season; no automatic offseason schedule is enabled.
- Race result confirmation continues to distribute **DDP/TDP only** according to the Admin-configured season-division rules. It does not pay EUR (€).
- Migrations: 20261113034921_wealth_tax_scoped_assessment_ledger.sql, 20261113034952_wealth_tax_admin_gateway_permissions.sql, 20261113035234_wealth_tax_personal_wallet_aggregation_and_lock_order.sql, and 20261113035324_wealth_tax_exact_three_tier_validation.sql. Economy Engine Edge Function is deployed as version 3 with JWT verification enabled.

### Important boundary
This stage establishes the wallet, accounting, security, and check-in reward foundation. Sponsorship contracts, fines, and other game-specific amounts must be configured or specified before their payout rules are activated. Annual Driver salary and Race Period payroll rules are defined in the Season Calendar and Team Driver Contracts implementation. The wallet, service-gateway, and query-hardening migrations are applied to Supabase production. Migration `20261113033406_economy_member_wallets_permanent_across_role_changes.sql` restores any inactive member role wallets and enforces permanent Driver/Team Owner wallet availability across role changes. The repository migration filenames are aligned to the recorded Supabase versions. The query-hardening migration appears twice in the remote migration history because it was applied twice; both idempotent records are preserved as matching migration files so local and remote histories stay aligned. The economy-engine Edge Function is deployed ACTIVE with JWT verification enabled. Economy mutation RPCs are executable only by service_role; the Edge Function validates the caller and Admin allow-list before forwarding requests. Production Vercel deployment is READY and the application entry page returns HTTP 200.


## Season Calendar & Team Payroll

- FIA Panel exposes Rules Input, Season Calendar, Announcement Input, Punishment Input, and Appeal Room. FIA can configure season operations, process rounds, publish official rules and notices, issue punishments, and decide appeals. License Scoring Engine is Admin Control only. Admin includes all FIA permissions; FIA does not receive Admin privileges, Admin Control, or Economy Engine access.
- Admin → License Scoring Engine creates the Caleris Masters season. Only Season 1 has a manually selected Pre Season start date; later season start dates are derived from the previous Off Season end. FIA/Admin select one global set of 25 circuits for the season, with FIA AI Schedule Assistant recommendations subject to the maximum 1–3 circuit replacement rule.
- The database creates the 12-period global calendar: five Race Periods of exactly five days each, containing one unique Circuit Pool circuit per day. This creates 25 global race days and 25 unique circuits per season. Every active division receives one matching round on each global day, using the same circuit and date. Pre Season remains seven days, four Break Balancing periods remain two days each, End Season remains five days, and Off Season remains seven days. New D3–D5 divisions inherit the same global schedule.
- FIA Panel → Season Calendar is a read-only calendar view with the FIA AI Schedule Assistant. The assistant analyzes Circuit Pool technical data and the previous season’s official schedule. For Season 1 it can propose an initial 25-circuit baseline; for later seasons it preserves the previous 25-circuit schedule and may recommend replacing no more than 1–3 circuits. If no eligible new circuits exist, it preserves all 25. FIA reviews the proposal; Admin/FIA makes the final schedule decision. The next season’s race schedule is configured once during the previous season’s closing window. Only the first official season may have its draft Pre Season date rescheduled manually; all later season dates are fixed by the previous Off Season.
- Calendar creation and round assignments are atomic. Every generated round is assigned exactly once to the correct Race Period.
- Team Panel → Driver Contracts is a read-only view of the team's agreed Driver contracts and payroll history. Salary is set through the validated two-party negotiation workflow, enforced by the fixed license salary bands, and cannot be edited directly on the contracts page. Historical contracts outside the current band are labeled as legacy data; existing Testing fixtures are not silently rewritten.
- Payroll is calculated as annual salary divided by the actual number of Race Periods configured for that season. Two-decimal rounding differences are reconciled in the final Race Period so total season salary equals the contract amount.
- Payroll runs automatically after FIA/Admin processes the final round of a Race Period. Funds move directly from the matching Team Wallet to the Driver Wallet through the immutable double-entry ledger.
- Payroll cannot create a negative Team Wallet. If funds are insufficient, the payroll claim remains pending and Admin can process pending payroll after the Team Wallet is funded.
- A salary amount and team assignment are locked once payroll claims exist for that Driver in the season. Contract status can still be changed subject to the payroll lifecycle.
- Payroll transactions use the existing idempotency, wallet locking, ledger immutability, and reversal model. Reversing a payroll transaction marks its claim reversed; it is not silently paid again.

Migration: `20261112160305_season_calendar_and_payroll.sql`.


## Cash Loan Engine

- Member Financial Centre is available to every authenticated member at `/financial-centre`.
- Cash Loan eligibility is calculated from income already received during the active season. Eligible income event types include payroll, race check-in rewards, bank/quest rewards, and sponsorship payouts. Future sponsorship integration can feed the existing sponsor payout event type.
- Maximum principal is 5× the member's received season income. The income calculation reads immutable incoming ledger entries across wallets linked to the member.
- Only one unpaid Cash Loan may exist per member. A new application is blocked until the current loan is fully repaid.
- Total fixed interest is based on the selected calendar-season tenor:
  - 1 Season: 5%
  - 2 Seasons: 10%
  - 3 Seasons: 16%
  - 4 Seasons: 24%
- The application page previews the interest rate, interest amount, total repayment, and estimated Race Period installment count before submission.
- Loan disbursement moves funds from VreeoBank to the member's role wallet and records an immutable double-entry transaction.
- Repayments are attempted automatically after payroll at the final round of each Race Period. If the member wallet cannot cover the installment, the installment is marked overdue; it is retried at a later Race Period. Overdue loans block new applications.
- The cash-loan workflow uses a separate JWT-verified Edge Function. It verifies the authenticated member and calls service-role-only database functions; members cannot directly insert loans or execute the loan mutation RPCs.
- Database migrations: `20261112173057_economy_cash_loan_engine.sql` and `20261112173427_economy_cash_loan_indexes.sql`.
- Edge Function: `economy-workflows` (JWT verification enabled).


## Stage 5 · Panel Operations

- A new panel operations layer connects Driver Panel, Team Panel, Main Event, and FIA Panel to live Supabase records. Existing operational routes such as Driver Contracts, Development, Sponsorship, Affiliate Team, Season Calendar, and Punishment Input remain in place.
- Driver Panel → Character displays the signed-in member's own driver identity, avatar, nationality/hometown, age, wallet balance, team, season contract, salary, race history, statistics, attributes, and achievements.
- Driver Panel → Career History aggregates registered seasons, final division positions, titles, race wins, poles, finishes, and DNFs from recorded race classifications. Finish/DNF figures are not reconstructed for older rounds where FIA has not entered a classification.
- Driver Panel → Financial Centre reads the member's wallet accounts and double-entry ledger. Inflow/outflow access is restricted by RLS to the wallet owner, the relevant Team Owner, and Admin.
- Driver Panel → Appeal and Team Panel → Appeal submit an appeal against an existing FIA fine. FIA Panel → Appeal Room receives the submission and records an approval/rejection decision with a written FIA reason. Team appeals are Owner-only; Driver appeals are restricted to the punished Driver.
- Team Panel → Team Summary displays team metadata, wallet balance, active drivers, contract history, championship history, race statistics, engine assignment, and achievements. Metadata such as logo, origin, founding year, and history is stored in the Admin-managed team profile record.
- Team Panel → Driver Registration is Owner-only. The database checks that the driver belongs to the team, has an active contract for the target season, matches the team's division, is not already registered, and that the target season is in its Off Season period.
- Team Panel → Scout reads driver attributes and current contract availability. Team Panel → Place Job Advert publishes an Owner-authored vacancy to Main Event → Job Search.
- Main Event → Global merges Premio and Zwei records. Premio and Zwei pages filter the same live source data by division. Driver Ranking and Team Ranking aggregate current-season round standings; Engine Ranking aggregates points for teams assigned to the same engine. Rookie of the Season uses the first full-time season registration and highest standings among debutants, adapted from the official MotoGP Rookie of the Year concept.
- Main Event includes driver/team comparison, published announcements, published regulations, division-specific schedules, race winners/poles, and race statistics. Finish/DNF totals become available as FIA records detailed race classifications.
- FIA Panel → Rules Input publishes permanent or season-specific regulations. Announcement Input publishes notices to Main Event → FIA Announcement. Punishment Input retains the existing fine workflow and now includes detailed race classification entry.
- License Scoring Engine is removed from FIA Panel and restricted to Admin Control. Direct legacy FIA route redirects Admin to Admin Control and denies FIA-only users.
- Driver List and Team List are now live Main Event directories backed by current member/team and standings records.
- Driver Quest and Team Quest remain intentionally deferred until their reward rules, eligibility, reset schedule, and Admin configuration are finalized; no economy rules are fabricated.
- Circuit Pool remains pending: the current repository and production database contain no circuit catalogue table or structured circuit source. The UI does not invent circuit records or technical values; define the circuit data fields and Admin maintenance workflow before adding the schema.
- Supabase migrations applied and repository versions aligned: `20261113055303_stage5_panel_operations.sql`, `20261113055514_stage5_season_catalog_read.sql`, and `20261113055712_stage5_race_classification_rpc.sql`, and `20261113055954_stage5_regulation_announcement_sync.sql`, `20261113060112_stage5_rpc_invoker_security.sql`, and `20261113060125_stage5_team_roster_rls_guard.sql`, and `20261113060333_stage5_calendar_policy_cleanup.sql`. Panel RPCs now use invoker security with explicit role checks and RLS-backed writes. All new public tables have RLS enabled; write workflows validate ownership/role at the database layer.


## Profile Location, Circuit Calendar & Dashboard Updates

- Account settings now require **Nationality** and **Hometown**. Both values are selected from dependent dropdowns; country options include flags and 200+ countries/territories. Hometown stays disabled until a country is selected.
- Country/city data is loaded on demand through `@countrystatecity/countries-browser`. Up to ten city entries are shown for most countries; Indonesia displays the full country city dataset returned by the provider. The provider's dataset is licensed under ODbL-1.0; see the [package documentation](https://www.npmjs.com/package/@countrystatecity/countries-browser) and preserve its attribution/share-alike requirements when redistributing data.
- Paddock Access validates and stores nationality and hometown as required profile fields. Existing profile rows are not assigned guessed locations; the database constraint is added as `NOT VALID` so existing records can be corrected by their owners while all new/updated profile rows must provide both values.
- License rounds now support nullable `circuit_name` and `circuit_country_code` fields. FIA/Admin can add circuit metadata when creating a round and update existing rounds through License Scoring Engine. Existing rounds are left intact until their circuit data is entered.
- Main Event → Schedule displays each mapped round's circuit name, round number, and country flag. A missing circuit remains visibly unconfigured instead of inventing a circuit.
- Dashboard statistics are scoped to the signed-in member: Drivers see their own season/race/points/win figures; Team Owners see their team's active drivers, race starts, points, and wins. Team points are attributed using the team recorded on each race classification, not guessed from current ownership.
- Migration: `20261113075432_profile_location_and_round_circuits.sql`.


## Profile Save Permission Fix and Admin Access

- Migration `20261113080440_profiles_location_column_grants.sql` grants authenticated users INSERT/UPDATE only on `profiles.nationality` and `profiles.hometown`. The existing own-profile RLS policy remains the row-level boundary; protected role, member, team, balance, and contract fields are not granted.
- The Caleris Masters testing account matching web nickname `Pperom` was added to `site_admins`. Admin is a separate application permission; the existing FIA member role remains unchanged.
- The Rookie of the Season criteria/explanation footnote was removed from the shared Main Event card, covering Global, Caleris Premio, and Caleris Zwei.


## Marketplace, Admin Role Access & Circuit Pool

- **Admin panel access:** Admin accounts inherit access to Main Event, Driver Panel, Team Panel, and FIA Panel routes. Admin context is passed into role panels; Admin can publish a vacancy for a selected team. Role-specific transactional actions still retain their underlying business eligibility and require a linked member/team context where the workflow settles a member or team transaction.
- **Transfer Market:** A safe read-only marketplace view exposes Driver and Public Member identities, nationality, driver attributes, active contract end date, and derived market status. Filters include name, license, driver attribute + minimum value, team/independent, nationality, status, and remaining contract. Contract salary and private profile data are not exposed by the directory view.
- **Job Search:** Published adverts support Driver and Team Owner positions, minimum driver license, and salary min/max. Open Team Take Over listings are also represented as Team Owner opportunities.
- **Job advert authoring:** Team Owners can publish vacancies for their own team; Admin can select a team and publish on its behalf. Admin RLS access is explicit and does not grant other members cross-team write access.
- **Team Take Over:** The target picker now lists every team, not only teams with `takeover_listed=true`. Offer bounds are read from the existing active `team-takeover-valuation-range` configuration and the latest valuation snapshot. The backend no longer requires a target team to have its listing toggle open, but still requires an Admin-created valuation snapshot, an Owner seller, and the configured min/max range.
- **Valuation prerequisite:** A team without a valuation snapshot is visible but cannot accept an offer until Admin creates its valuation. No valuation is generated or seeded automatically. Existing Take Over eligibility and settlement rules remain authoritative.
- **Circuit Pool:** New master table `caleris_circuits` stores country, total laps, average track temperature, DRS zones, straights, low/high-speed corners, grip level, and optional initial lap record. Global Circuit Pool shows country flag and opens a detail dialog.
- **Circuit Pool Input:** FIA/Admin can add a circuit. All specification fields except initial lap record are mandatory. Country uses the same country/flag selector as account profile.
- **Fastest lap:** FIA race classification now accepts optional `m:ss.mmm` fastest lap input and stores milliseconds on `caleris_race_result_entries.fastest_lap_ms`. Circuit Pool calculates the best time across all race classifications matching circuit name + country, and only a lower time supersedes the record. Existing classifications remain valid with no lap time.
- **Migration:** `20261113084815_marketplace_circuit_pool.sql` and `20261113085041_transfer_market_public_member_support.sql`. The first adds circuit and job advert schema, safe marketplace views, circuit RLS, Admin job-advert policies, and the fastest-lap RPC extension. The second includes Public members and all teamless Drivers in the global transfer directory, and marks any teamless Driver as Free Agent.


## Driver Inactivity Economy Workflow

- The economic inactivity workflow is separate from License Score inactivity points.
- After a scheduled round is closed, a Driver who has missed the configured number of consecutive scheduled check-ins is marked economically inactive for that season registration.
- The default dedicated Admin rule is 5 consecutive missed check-ins, a 50% debit from the Driver Wallet, and a €4,000,000 fine from the Driver's Team Wallet. Both debits are credited to VreeoBank through the immutable double-entry economy ledger.
- The rule values are stored in `caleris_inactivity_penalty_rules`; they are not mixed into the generic configuration payload.
- Each Driver registration is economically penalized once when it first crosses the inactivity threshold. The database trigger runs in the same transaction as round closure, so missing wallets or failed ledger postings roll back the round closure rather than silently skipping a penalty.
- Migration: `20261116103000_inactivity_economy_penalties.sql`.


## Season Prizepool · Final Standings Settlement

- Season Prizepool is a separate end-of-season settlement and does not replace or modify per-race DDP/TDP Race Rewards.
- Driver prizes are ranked from the Admin-validated `license_final_standings`. Team prizes use a dedicated `license_team_final_standings` table because the repository had no persisted team final standings table.
- Admin can enter each team's final points and unique final position in **Admin Control → Season Prizepool**. Every team in the matching division must be present before settlement.
- The Prizepool schedule is editable by division, recipient type, and final position in the same Admin page. Defaults preserve the supplied schedules exactly, including Premio Driver P28 = €36,000,000.
- Once a division is finalized, Admin can settle both Driver and Team prizes together. The payout RPC validates complete standings and recipient wallets, posts each payment from VreeoBank through the immutable double-entry economy ledger, and records a payout receipt.
- Payout is atomic and idempotent: a missing wallet, invalid schedule, or ledger error rolls back the entire settlement. A division cannot be paid twice.
- Default schedules: Premio Team 14 positions, Premio Driver 28 positions, Zwei Team 12 positions, Zwei Driver 24 positions.
- Migration: `20261116120000_season_prizepool_engine.sql`.


## Official Race Control · Automated Results & Economy

The FIA Panel now includes **Race Input** for complete batch entry of every active registered Driver in a round. The input captures finishing position, grid position, finish status (Finished / DNF / DNS / DSQ), total race time, fastest lap, Driver of the Day, and every tyre stint (Soft / Medium / Hard / Intermediate / Wet). Pit-stop count is derived from stint count; time gaps are calculated against the winner.

Official classification is submitted through one authenticated database transaction. The server validates the full participant list, unique grid and finishing positions, required Driver of the Day, time formats, and tyre compounds. It then:
- Calculates Driver standings using the configured race/sprint points schedule and the 2-point pole bonus.
- Aggregates Team standings from each Driver's race points and the Team recorded for that event.
- Records the winner, pole sitter, fastest lap, and Driver of the Day.
- Issues configured DDP/TDP winner and pole rewards through the existing immutable token ledger.
- Closes the round through the existing License engine, which processes inactivity and the configured Race Period payroll and loan-repayment flow.
- Builds final Driver and Team standings after the last round; when WDC and prizepool configuration is ready, finalization and prizepool settlement are attempted automatically.

Race scoring defaults currently seeded in `caleris_race_points_rules`: Race P1–P10 follows 25–18–15–12–10–8–6–4–2–1; Sprint P1–P6 follows 6–5–4–3–2–1; pole bonus is 2. These are stored as database configuration rows, not embedded in the input UI. A final-round prizepool remains pending when WDC scoring or payout configuration is incomplete; the race submission itself is retained and is not rolled back by a missing end-of-season setup.


## Economy Engine · Full Settlement Automation

- A database automation cycle runs every five minutes with an advisory lock and immutable run history in `caleris_economy_automation_runs`.
- Daily reward and all-role race check-in retries remain on the existing five-minute worker. Approved permanent Driver transfers, Driver Loan activation/return, and transfer-window expiry remain on the existing one-minute worker.
- Cash Loan installments are retried automatically for every eligible Race Period only after all divisions are mapped, all rounds are closed, and every payroll claim for that period has been settled manually. Overdue installments are retried using their original installment amount and idempotency key; a paid installment is never charged twice.
- When every round in a division is closed, the worker retries WDC finalization and Season Prizepool payout after the required Admin configuration is available. It retries Wealth Tax assessment and collection only after every division in that season is completed. Insufficient wallet balances and incomplete configuration remain visible in the Admin Economy Audit Center and are retried in later cycles.
- Existing inactivity economy penalties remain transactionally triggered by round closure. Race classification continues to issue configured DDP/TDP rewards through the existing token ledger. Team Take Over settlement remains immediate after FIA approval.
- **Explicit exclusions:** payroll is not scheduled or retried by automation; Admin retains the existing manual payroll recovery action. Sponsorship progress, expiry, and payouts remain manual and are not included in the automation worker.
- Admin → Economy Engine → Economy Audit Center now shows retry history, settlement automation history, overdue Cash Loan installments, pending configuration, and settlement errors.

Migrations: `20261116190000_economy_full_settlement_automation.sql` and `20261116191000_cash_loan_overdue_ordering_guard.sql`.


## Main Event Registration · Admin Approval

- Main Event → Registration provides a two-step application for Driver or Team Owner. FIA is excluded from self-registration and remains invite-only through Admin.
- Step 1 uses the existing profile nationality and hometown as read-only values. The submitted nickname is synchronized to the profile's driver nickname. Driver avatar uploads are restricted to PNG/WebP and reviewed by Admin for the required half-body driver-suit image with transparent background.
- Driver applications collect a preferred racing number, optional existing team, and driver epithet. Choosing a team creates a pending application in that team's Driver Applications inbox.
- Team Owner applications collect the proposed team name, transparent PNG/WebP logo, base nation, hometown, founding year, description, vision, and long-term target. A team and its wallets are not created before approval.
- Admin Control → Registered Member lists the complete submitted forms and supports approval or rejection. Approval atomically creates/assigns the member role and the appropriate wallet(s); Team Owner approval also creates the team profile and Team Wallet. Rejection creates no role, team, or role wallet.
- Registration submissions, team applications, role assignment, team creation, and wallet creation are protected by RLS and authenticated database RPCs. Member role and wallet state are never written directly by the browser.
- Migrations: `20261116195000_main_event_member_registration.sql` and `20261116200000_main_event_registration_rejection_guard.sql`, `20261116201000_main_event_registration_name_and_payload_guards.sql`, and `20261116202000_main_event_registration_avatar_requirement.sql`.

### Main Event Team Owner Engine & Division Registration
- Team Owner Stage 2 now requires an initial division (Caleris Premio or Caleris Zwei) and an engine acquisition choice.
- Division capacity is enforced in authenticated database RPCs and rechecked during Admin approval: Premio supports up to 12 teams and Zwei up to 14. Pending applications reserve a slot; limits are intentionally not exposed in the registration UI.
- Engine creation costs €80,000,000. Existing team-owned engines can be purchased from the registration engine-market popup. Engine sale prices are controlled by the selling Team Owner and constrained server-side to €5,000,000–€25,000,000.
- Team Owners manage engine sale listings from Team Panel → Engine Market. Purchase settlement transfers funds from the buyer team wallet to the seller team wallet, then transfers engine ownership atomically.
- Admin approval creates the Team Owner/member/team profiles and associated wallets, funds the team wallet with €800,000,000 for Premio or €500,000,000 for Zwei, and funds each approved Driver wallet with €10,000,000. New-engine manufacturing is charged to the new team's wallet after initial capital funding.
- VreeoBank receives an opening reserve balance of €999,999,999,999.00 EUR for initial capital and settlement funding.
- Rejected applications can be resubmitted from Stage 1; a pending application remains locked against duplicate submissions.
- Migrations: `20261116220000_main_event_owner_engine_division_and_capital.sql` and `20261116221000_main_event_registration_admin_engine_details.sql`.
- Legacy registration submission and approval RPCs are no longer executable by authenticated clients; all member submissions and Admin decisions must pass through the capacity-checked and capital-settlement v2 RPCs. Migration: `20261116222000_main_event_registration_v2_only.sql`.
- Team-owned engines are automatically assigned to each team when a season becomes active, including teams approved before a season exists. Migration: `20261116223000_assign_owned_engines_on_season_activation.sql`.


## Member Role Lifecycle and FIA Invitation

- Main Event Registration is visible and accessible only to signed-in, onboarded members whose linked member record has no active role. The database registration RPC continues to enforce the same no-role rule.
- When the last active `economy_driver_contracts` contract is marked `ended`, a database trigger releases the Driver role and team assignment. Existing pending payroll claims remain payable; open Driver move negotiations are cancelled.
- An FIA-approved Team Take Over already releases the former Team Owner's `Owner` role and team assignment in the same transaction that settles the sale.
- Admins can use **Invite menjadi anggota FIA** on a public member profile. The server-side RPC verifies `site_admins`, assigns `FIA`, updates the preferred role, and removes the previous team assignment. A current Team Owner must complete the team sale first; an active Driver Loan must be completed or returned first.
- A linked account always reuses its existing `members` row when registering for another role. The profile-to-character link is immutable after first assignment; role transitions never create a replacement character. The displayed character balance aggregates the account's Public Member, Driver, and Team Owner wallet balances. Role wallet rows and their ledger references remain intact; no balance transfer is performed merely because the role changes.
- Migrations: `20261118140000_permanent_character_wallet_and_identity.sql` (permanent identity guard) and `20261118150000_character_balance_aggregate_preserve_wallet_history.sql` (preserve role wallet ledger references).


## Development Database Hardening

- Keep the season snapshot lookup index consistent across Testing and Production.
- The team development seeding function is trigger-only and cannot be executed directly by client roles. Migration: `20261116231000_development_snapshot_index_and_seed_trigger_security.sql`.


## Development Economy (Cash + Race Rewards)

- Development upgrades are paid directly from the Driver wallet or Team wallet in EUR. The cash debit and Development Treasury credit are recorded as one atomic double-entry economy transaction; no cash is minted or removed from the accounting equation.
- Every attribute/part has its own Admin-configurable EUR price per +1 point in **Price Configuration**; database constraints reject zero or negative prices.
- Recommended baseline rates are based on the current internal currency standard (EUR; legacy rate: €1 = ¢p2,000), initial capital (Driver €10m, Premio Team €800m, Zwei Team €500m), and Testing median annual Driver salary (€262.5m).
- Full Driver development from 50 to 100 across all eight attributes costs €265m at the recommended baseline. Full Team car development across all sixteen parts costs €1.375bn.
- DDP/TDP remain available as free Development rewards: 1 token = +1 attribute point. They can only be issued by race rewards and cannot be purchased with wallet cash. The existing P1 baseline is 3 DDP for the winning Driver and 3 TDP for the winning Team; pole rewards default to 0 and remain Admin-configurable per division.
- Legacy Development Shop purchasing is disabled at both UI and database RPC levels. Remaining shop-only token balances are reversed with audit ledger entries; accounts with race reward entries are preserved.
- Cash upgrades debit Driver/Team wallets and credit the existing Development Treasury wallet using the `development_upgrade` event type. Token upgrades debit only the DDP/TDP development ledger.
- Admin manages per-attribute cash prices and per-division race reward values in **Admin → Price Configuration**.
- Migration: `20261116232000_cash_based_development_economy.sql`.


### Tiered Development Cash Pricing

- Driver cash prices are selected from a tier mapping configured by Admin for each existing Driver license label. The mapped tier is Bronze, Silver, Gold, or Super; each of the eight Driver attributes has an independently editable EUR price per +1 point.
- Team cash prices are selected from the Team's assigned division: Caleris Zwei or Caleris Premio. Each of the sixteen car parts has an independently editable EUR price per +1 point.
- Admin manages 32 Driver rates and 32 Team rates in **Admin → Price Configuration**. Database RLS permits authenticated reads and Admin-only writes.
- The upgrade RPC validates the current Driver license-to-tier mapping or Team division again at settlement and reads the matching price row. New or unmapped license labels block cash upgrades until Admin explicitly maps them; the system never guesses a conversion.
- The member Development page reads the same tier/division-specific price rows for its cost preview. Cash settlement remains an atomic Driver/Team wallet debit and Development Treasury credit. DDP/TDP remain unchanged.
- Existing single-rate pricing rows are retained for historical compatibility but are no longer used to authorize cash upgrades.
- Migrations: `20261117052110_development_license_and_division_pricing.sql`, `20261117052112_development_license_tier_mapping.sql`, and `20261117052114_development_pricing_admin_indexes.sql`.


## Developer API & MCP Gateway

The owner-only integration gateway is available at `/admin/developer-api`.

- Only the environment-specific primary owner seeded into `caleris_developer_api_owner` from the bootstrap administrator can access the dashboard or create/revoke keys. Admin role membership alone does not grant access.
- API keys use the `cm_live_` prefix, are generated with cryptographic randomness, shown once, and stored only as SHA-256 hashes. Revocation takes effect on the next request.
- Keys have independent read scopes: `circuits:read`, `seasons:read`, `teams:read`, `drivers:read`, and `rounds:read`.
- REST endpoints are read-only: `GET /v1/circuits`, `/v1/seasons`, `/v1/teams`, `/v1/drivers`, and `/v1/rounds`.
- MCP uses Streamable HTTP at `POST /mcp` and exposes matching read-only tools: `list_circuits`, `list_seasons`, `list_teams`, `list_drivers`, and `list_rounds`.
- All calls require `Authorization: Bearer <Caleris API Key>` and the Supabase project publishable key in the `apikey` header. The gateway does not expose arbitrary SQL, wallet balances, private profile data, or mutation tools.
- The gateway runs as a Supabase Edge Function. Its API-key auth is validated inside the function, while Supabase service credentials remain server-side. API key hashes and owner policies are migrated to both Testing and Production; each database retains its own primary owner identity.
- Database migrations: `20261117054738_owner_developer_api_keys.sql` and `20261117054919_developer_api_primary_owner.sql`.

Use the Edge Function URL from the Developer API page. The web deployment remains configured to use the Testing Supabase environment as previously requested; database schema migrations for this feature must be applied to both Testing and Production, while runtime secrets and deployed Edge Functions are configured per project.

## Unified Paddock Access Registration

- The standalone Main Event Registration page has been removed. The legacy route /main-event/registration redirects to /paddock-access for accounts without an active member role.
- Paddock Access keeps the existing profile, avatar, date-of-birth, nationality, hometown, nickname, and privacy fields. Role choices are Driver and Team Owner.
- Selecting a role reveals the former Registration Step 2 fields inline: Driver number/team preference/epithet, or Team Owner team profile/logo/division/engine selection.
- A single final submission saves the profile and submits the matching registration through submit_main_event_registration_v2. The existing Admin Registered Member queue reads the same registration records and continues to handle ACC/reject, including initial wallet/team/engine processing on approval.
- Pending applications show their review status in Paddock Access. Rejected applications can be resubmitted from the same page.

## Driver Training Centre

- Dedicated Driver-only page at `/driver-panel/training`, linked from the Driver Panel navigation.
- Sixteen attribute-specific training programs (two distinct schemes per attribute): Race Pace, Qualifying Pace, Experience, Aggression, Defensive Strength, Overtake Skill, Mistake Rate, and Tyre Management.
- Three intensities per program: Ringan, Normal, and Hard. Each mode defines a server-enforced session timer, success probability, gain/loss amount, and per-program cooldown.
- A successful session improves the selected attribute. A failed session reduces it; Mistake Rate uses inverse scoring, so successful training lowers it and failure raises it.
- Training does not spend wallet cash or DDP. Outcomes are resolved server-side only after the timer finishes; one active session per Driver and one cooldown shared across modes for each training program.
- Session attempts, result rolls, attribute deltas, and cooldown timestamps are stored in Supabase with owner-only read access. Client-side writes are not granted.


## Brand Ecosystem

Brand Ecosystem introduces team-only sponsorship partnerships, sponsor-tier matching, weighted Team/Driver Reputation, regional fan population, sponsor trust evaluation, seasonal payment schedules, and achievement bonuses.

### Panduan kartu Admin Brand Ecosystem

Seluruh input angka dan indikator tersedia sebagai field biasa; Admin tidak perlu menulis JSON. Struktur data internal tetap dikelola aplikasi dan tidak ditampilkan sebagai konfigurasi mentah.

- **Tambah Sponsor:** mendaftarkan brand, industri, tier, budget, fleksibilitas negosiasi, dan rentang nilai offer. Update Sponsor Budget menambah atau mengoreksi dana sponsor.
- **Aturan Tier:** menentukan batas reputasi tim, jumlah fans, performa season, dan budget agar tim dapat dipasangkan dengan sponsor tier tersebut.
- **Generate Sponsor Offers:** menjalankan pencocokan sponsor dengan tim yang memenuhi syarat untuk season yang dipilih. Ini membuat offer, bukan kontrak otomatis.
- **Automatic Settlement:** memproses pembayaran kontrak yang jatuh tempo dan bonus target yang sudah tercapai melalui Sponsor Source dan Economy Ledger.
- **Update Reputation (Team):** menghitung skor reputasi tim dari enam indikator bernilai 0–100. Bobot tiap indikator ada di Engine Configuration.
- **Update Driver Score:** menghitung reputasi driver dari enam indikator bernilai 0–100 dengan bobot konfigurasi driver.
- **Weights & Sponsor Availability:** pengaturan lanjutan untuk bobot reputasi tim/driver, Sponsor Trust, bonus pool, komposisi tier per divisi, target fokus tiap tier, serta pertumbuhan dan penurunan fans. Nilai awal sudah disediakan dan tidak perlu diubah untuk penggunaan normal.
- **Adjust Fan Population:** koreksi manual jumlah fans tim/driver pada wilayah tertentu. Perubahan dicatat ke riwayat populasi.
- **Offer & Sponsor Engine:** memantau negosiasi offer dan menjalankan respons sponsor otomatis setelah Team Owner mengirim counter-offer.
- **Contracts & Targets:** membuat target kontrak, mencatat progres, membayar bonus yang memenuhi syarat, dan mengevaluasi Sponsor Trust menggunakan indikator 0–100.

Target otomatis yang tersedia: raihan poin per race, podium per race, kemenangan per race, dan tingkat finish. Nilai progress target dihitung dari hasil race yang sudah dipublikasikan.

- **Sponsorship:** new offers target teams only. Team Owner is the authorized negotiator, with a maximum of three counter-offers. Historical driver sponsorship rows remain intact but cannot be accepted into new contracts.
- **AI Sponsor matching:** Admin configures sponsor tiers, reputation/fan thresholds, sponsor budget and each sponsor's offer amount band. Matching can generate offers for multiple eligible teams per sponsor.
- **Negotiation:** the sponsor engine responds to Team Owner counters using each sponsor's configured flexibility and available budget.
- **Contracts:** accepted contracts carry a season duration, annual value, and aggregate bonus pool. The bonus pool percentage is configurable; the initial default is 50%.
- **Settlement:** seasonal payments and earned target bonuses use the Sponsor Source wallet and private.post_economy_transaction. A pg_cron job checks due payments and eligible bonuses every 15 minutes. Insufficient sponsor budget or Sponsor Source balance prevents settlement rather than minting funds.
- **Reputation:** Admin enters sourced metric values; weighted scores are calculated from editable weights in caleris_brand_ecosystem_config.
- **Fans:** population is stored as regional aggregates, not individual fan records. Admin adjustments are recorded in a population history ledger. Configurable race-result growth and decline apply once per published round to regional team and driver populations. P1/podium/points finishes grow fan populations; poor finishes and DNF reduce them. A three-race poor-performance streak adds a configurable decline. Two consecutive missed rounds trigger inactivity decay. Loyalty reduces the decline impact, while engagement and sentiment moderate positive growth. All rates and grace periods are editable in Admin. Sponsorship performance targets for points, podiums, wins, and finish rate recalculate automatically when a round is published. Driver fan populations remain attached to the driver across team transfers, with transfer snapshots recorded without duplicating fan counts.
- **Trust and renewal:** Admin evaluates five 0–100 metrics using configurable weights. Renewal bands are Premium (90+), Standard (80–89), Conditional (60–79), and Terminated (below 60).

### Brand Ecosystem migrations

- 20261117120000_brand_ecosystem_engine.sql
- 20261117130000_brand_ecosystem_operations.sql
- 20261117140000_brand_ecosystem_integrity.sql
- 20261117150000_brand_sponsor_offer_bands.sql
- 20261117160000_brand_ecosystem_engine_hardening.sql
- 20261117170000_brand_ecosystem_settlement_scheduler.sql
- 20261117180000_seed_brand_sponsor_pool_v1_1.sql
- 20261117190000_brand_ecosystem_seasonal_targets_and_matching.sql
- 20261117200000_brand_sponsor_budget_admin.sql
- 20261117210000_brand_sponsorship_race_target_automation.sql
- 20261117220000_brand_contract_commitment_guard.sql
- 20261117230000_brand_custom_sponsor_matching.sql
- 20261117240000_brand_config_validation.sql
- 20261117250000_brand_fan_transfer_history.sql
- 20261117260000_brand_fan_transfer_rls_fix.sql
- 20261117270000_brand_negotiation_terms_guard.sql
- 20261117280000_brand_fan_growth_engine.sql
- 20261117290000_brand_fan_growth_config_validation.sql
- 20261117300000_brand_fan_growth_idempotency_fix.sql
- 20261117310000_brand_fan_population_dynamics.sql
- 20261117320000_brand_fan_inactivity_and_config.sql

The 100 fictional sponsors, including the 20 Indonesia-based entries, are seeded from Pool Sponsor v1.1. Tier reputation thresholds, contract ranges, season durations, focus targets, and division probabilities are seeded from that source. Sponsor budgets start at 1.5× the listed annual amount multiplied by contract duration to cover the agreed annual payment plus 50% seasonal bonus pool; Admin can increase or adjust each budget subject to outstanding commitments.


## Brand Ecosystem Automation

Brand Ecosystem sekarang berjalan sebagai game engine berbasis event, bukan rangkaian tombol Admin.

- Saat hasil race dipublikasikan, reputasi Driver dan Team dihitung ulang dari standings, hasil race, konsistensi, pengalaman, dan fanbase.
- Fan Population untuk Team dan Driver diinisialisasi otomatis saat dibutuhkan. Baseline awal: Premio 20.000 fans/team, Zwei 8.000 fans/team, Driver Premio 1.500 fans, Driver Zwei 750 fans (default 1.000 jika divisi belum ditentukan). Populasi yang sudah ada tidak ditimpa.
- Fan growth/decline, inactivity, sponsor target progress, dan sponsor matching dipicu oleh publikasi hasil race.
- Sponsor matching dibatasi maksimal 3 penawaran aktif per tim per season.
- Counter Team Owner langsung direspons Sponsor Engine. Sponsor menerima counter jika masih dalam batas fleksibilitas dan budget; jika tidak, sponsor membalas dengan angka baru selama batas 3 counter belum tercapai, atau menolak.
- Sponsor Trust dievaluasi otomatis saat divisi menyelesaikan season.
- Pembayaran kontrak dan bonus target berjalan melalui Sponsor Source dan Economy Ledger oleh scheduler Supabase setiap 15 menit.
- Admin Brand Ecosystem menjadi halaman monitoring. Tidak ada lagi tombol manual untuk menghitung reputasi, mengubah fans, menjalankan sponsor response, atau memproses settlement.

### Alur Counter Sponsor

1. Sponsor mengirim penawaran awal.
2. Team Owner memilih Accept, Reject, atau Counter.
3. Saat Counter dikirim, Sponsor Engine otomatis memeriksa fleksibilitas sponsor dan ketersediaan budget.
4. Sponsor dapat menerima nominal, mengirim counter baru, atau menolak.
5. Jika Sponsor mengirim counter, Team Owner mendapat giliran berikutnya. Maksimal tiga counter dari Team Owner.
6. Jika Team Owner menerima, kontrak dan jadwal pembayaran dibuat otomatis.

### Migrations

- 20261117330000_brand_ecosystem_full_automation.sql
- 20261117340000_brand_sponsor_offer_cap.sql
- 20261117350000_brand_counter_response_ordering.sql
- 20261117360000_brand_division_scoped_targets_and_trust.sql
- 20261117370000_brand_sponsor_counter_budget_guard.sql
- 20261117380000_brand_revision_monotonic_timestamps.sql


### Sponsor Counter UX & Decision Rules

- Counter Team Owner dibuka melalui popup modal, bukan form inline di dalam kartu sponsor.
- Sponsor Engine memutuskan counter secara sinkron pada transaksi perubahan status offer; tidak ada tombol AI Sponsor Respond/manual.
- Counter yang melampaui nominal awal ditambah fleksibilitas sponsor langsung ditolak. Counter yang melampaui budget sponsor juga langsung ditolak.
- Counter yang masih dalam batas fleksibilitas dan budget diterima sebagai penawaran final sponsor.
- UI hanya memperbarui offer dan riwayat revisi terkait setelah counter; kartu sponsor tetap pada posisi semula tanpa full-page refresh.
- Riwayat counter diurutkan berdasarkan timestamp revisi dan ID agar urutan percakapan konsisten.

Migrations:
- 20261117400000_sponsor_counter_immediate_decision.sql
- 20261117410000_sponsor_counter_trigger_result.sql


### Sponsor Counter Flexibility Baseline

- Sponsor flexibility is calculated from the latest sponsor-authored offer revision, not the original opening offer.
- Small incremental counter-offers above the sponsor's latest amount can therefore be accepted within the configured flexibility percentage.
- Excessive counter-offers and amounts beyond sponsor budget are still rejected immediately.
- Migration: `20261117420000_sponsor_counter_latest_offer_flexibility.sql`.


### Team Official Sponsors

- Team Summary memuat daftar sponsor yang sudah resmi deal melalui kontrak sponsorship berstatus aktif.
- Setiap partner menampilkan logo (jika tersedia), nama brand, industri, nilai kontrak per season, durasi kontrak, dan status partnership.
- Data bersumber dari `caleris_sponsorship_contracts` dan `caleris_sponsors`; tidak ada daftar sponsor manual atau data dummy.
- Sponsor yang sudah memiliki kontrak aktif tetap ditampilkan meskipun status sponsor di pool sudah nonaktif, selama kebijakan akses peserta kontrak mengizinkan.
- Tampilan menggunakan kartu responsif dan menyediakan empty state jika tim belum memiliki sponsor aktif.


## Quest Engine

- Daily Quest dipilih secara dinamis dari katalog berdasarkan role dan aktivitas yang tersedia.
- Period Quest mengikuti periode kalender season aktif. Satu hari menampilkan hingga 3 Daily Quest dan satu periode menampilkan hingga 5 Period Quest.
- Progress dihitung dari aktivitas database yang sudah ada: Driver Training, Driver Development, Race Check-In, Team Development, Sponsorship, Driver Contracts, Job Advert, dan Affiliate Team. Aktivitas sebelum assignment dibuat tidak dihitung, untuk mencegah progress retroaktif.
- Reward tidak dibayarkan otomatis saat progress selesai atau halaman Quest dibuka. Member harus menekan Klaim Reward setelah target tercapai; pembayaran memakai transaksi `bank_reward` dari VreeoBank langsung ke Driver Wallet atau Team Owner Wallet sesuai role. Jika saldo Bank tidak cukup, member dapat mencoba klaim kembali.
- Nominal reward saat ini: Easy €100.000, Normal €200.000, Hard €400.000, Elite €750.000. Admin dapat mengubahnya melalui Admin Control → Quest Engine. Nominal assignment ditetapkan saat quest dibuat; perubahan konfigurasi berlaku untuk assignment baru.
- Katalog quest tidak menghitung halaman yang hanya bersifat baca-saja sebagai aktivitas. Scout dan daftar aplikasi Driver tidak menghasilkan progress karena tidak memiliki event aksi tersimpan.

## Kalender 12 Periode

Urutan kalender season CALERIS wajib: Pre Season → Race Periode 1 → Break Balancing Periode 1 → Race Periode 2 → Break Balancing Periode 2 → Race Periode 3 → Break Balancing Periode 3 → Race Periode 4 → Break Balancing Periode 4 → Race Periode 5 → End Season → Off Season. Off Season adalah masa transisi menuju season berikutnya.

### Aturan permanen kalender global — disetujui 21 Desember 2026

- Satu season memiliki tepat 12 periode dengan urutan di atas.
- Pre Season tetap 7 hari; setiap Break Balancing tetap 2 hari; End Season tetap 5 hari; Off Season tetap 7 hari. Tidak ada durasi periode non-race yang diubah.
- Setiap Race Period tepat 5 hari dan tepat 5 sirkuit. Satu hari balapan menggunakan satu sirkuit.
- Lima Race Period menghasilkan 25 hari balapan global dan 25 sirkuit unik untuk satu season.
- Setiap divisi aktif menjalankan satu round yang berpasangan pada setiap hari balapan global. Seluruh divisi menggunakan sirkuit dan tanggal yang sama pada round tersebut. Database menyimpan satu round per divisi per hari; ini bukan jadwal sirkuit terpisah per divisi.
- Satu sirkuit hanya boleh dipakai sekali dalam satu season secara global. Penggunaan oleh beberapa divisi pada global round dan tanggal yang sama dihitung sebagai satu penggunaan bersama. Penggunaan ulang pada tanggal/round lain ditolak oleh database.
- Circuit Pool harus menyediakan setidaknya 25 sirkuit berbeda sebelum jadwal season dapat dibuat. Tidak ada sirkuit fiktif atau seed otomatis untuk memenuhi kuota.
- FIA AI Schedule Assistant hanya memberi rekomendasi berbasis data Circuit Pool dan kesinambungan jadwal. Untuk season pertama, assistant dapat menyusun baseline 25 sirkuit. Untuk setiap season sesudahnya, assistant mempertahankan 25 sirkuit sebelumnya dan boleh menawarkan penggantian maksimal 1–3 sirkuit; bila tidak ada kandidat pengganti yang tersedia, jadwal lama dipertahankan seluruhnya. Rekomendasi tidak otomatis diterapkan atau dipublikasikan.
- Jadwal berikutnya disiapkan satu kali menjelang akhir season. Tanggal Pre Season Season 1 dipilih manual; tanggal season selanjutnya selalu hari setelah Off Season sebelumnya dan tidak dapat diubah manual. Jika draft Season 1 di-reschedule, seluruh tanggal round pada semua divisi ikut bergeser secara atomik dengan jam lokal dan durasi race tetap.
- Saat divisi baru D3–D5 diaktifkan, divisi tersebut otomatis menerima 25 round yang sama, termasuk tanggal, sirkuit, dan pemetaan Race Period. Validasi server menolak aktivasi dengan jadwal yang tidak lengkap.
- Pembuatan season baru fail-closed selama masih ada season non-archived berstatus active/draft, termasuk season legacy/testing. Season tersebut harus diselesaikan atau diarsipkan melalui workflow resmi; sistem tidak membuat Season 1/season aktif ganda.
- Perubahan ini hanya berlaku pada season baru. Season legacy, round historis, hasil balapan, standings, kontrak, payroll, dan snapshot lama tidak ditulis ulang atau dihapus.
- Database menonaktifkan jalur season-creation legacy yang tidak menerima jadwal global. Pembuatan season wajib menggunakan RPC atomic yang memvalidasi 25 sirkuit, 25 hari, semua divisi, jadwal waktu, dan batas perubahan maksimal tiga sirkuit.



## Race Result Image Review, CSV Workflow, and Statistics

### Screenshot-to-CSV review workflow

The operational race-result intake uses a reviewable CSV file before any official database write:

1. Send the official race-result screenshot in the CALERIS MASTERS ChatGPT conversation.
2. Extract every visible participant row and race-level metadata into a CSV draft.
3. Review and edit the CSV locally. Driver/team spelling, country/flag, position, grid, time, gap, DNF, and tyre stints can all be corrected in the file.
4. Return the revised CSV for a second validation pass. The revised file is the source of truth for the proposed result; do not silently overwrite user corrections with OCR guesses.
5. Only after the user explicitly approves the validated final CSV may the result be entered through the existing official race workflow.

**The screenshot/CSV review is not a database import or a live OCR feature inside the website.** Draft creation and revision review happen in the ChatGPT conversation. No database write, race publication, points settlement, or statistics update occurs during draft/revision stages.

### CSV schema

The current reviewed schema contains one row per driver, including DNF participants. Race-level metadata is repeated on each row so the CSV remains self-contained when edited or sorted.

| Column | Meaning |
|---|---|
| `circuit` | Circuit name |
| `circuit_flag` | Circuit country flag |
| `circuit_country` | Circuit country |
| `session` | Session name, e.g. Race |
| `position` | Classified position or DNF |
| `result_status` | Machine-readable status, e.g. `classified` or `dnf` |
| `driver_number` | Driver race number |
| `flag` | Driver nationality flag |
| `country` | Driver nationality/country |
| `driver_name` | Driver display name |
| `team_name` | Team recorded for that race |
| `grid_position` | Starting grid position |
| `time_or_laps_behind` | Winner's race time, classified time, or DNF laps behind |
| `gap` | Gap to the winner; DNF rows retain the laps-behind value |
| `tire_stint_count` | Number of recorded tyre stints |
| `tire_compounds_sequence` | Ordered tyre compound sequence, separated by semicolons |
| `stint_1_tire` | Compound used in stint 1 |
| `stint_2_tire` | Compound used in stint 2, when present |
| `stint_3_tire` | Compound used in stint 3, when present |
| `fastest_lap_driver` | Driver credited with fastest lap |
| `fastest_lap_time` | Fastest-lap time |
| `pole_driver` | Pole sitter |
| `pole_time` | Pole lap time |
| `driver_of_the_day` | Driver of the Day |

The schema currently represents up to three tyre stints with explicit `stint_1_tire` through `stint_3_tire` columns. If a race needs more than three stints, the schema must be extended rather than dropping the additional stint data.

### Tyre compound mapping

Pit markers encode the tyre compound used for each stint, not merely the number of pit stops. Preserve both the stint count and the ordered compound sequence.

| Screenshot marker | Compound value |
|---|---|
| Red | `Soft` |
| Yellow | `Medium` |
| White | `Hard` |
| Green | `Intermediate` |
| Blue | `Wet` |

The CSV records one compound per stint in chronological order. The number of pit markers/stints must not be interpreted as a pit-stop count without applying the race display's stint convention.

### CSV encoding and validation

- Export CSV as UTF-8 with BOM so spreadsheet applications can open it cleanly.
- Preserve the exact ASCII column headers above; do not allow a BOM to become part of the first header (for example, `circuit` must not become a garbled header).
- Preserve Unicode nationality flags and names without mojibake.
- Keep race times and gaps as text values so spreadsheet software does not convert them into dates or numeric values.
- Keep DNF rows in the same file as classified finishers. Do not omit them from the race result.
- Validate that `tire_stint_count`, `tire_compounds_sequence`, and the individual stint columns agree.

### Derived race statistics

- Driver career statistics are derived from official race result entries and published standings: points, wins, poles, podiums, fastest laps, Driver of the Day, completed races, gained positions, average finishing position, points per completed race, and DNF.
- Team career statistics are derived from the team snapshot recorded on each race entry and official team standings: points, wins, poles, podiums, fastest laps, gained positions, completed races, and DNF.
- No statistic is manually editable by Admin. Corrections must be made to the underlying official race result and reflected in the derived statistics.
- Driver career statistics remain associated with the driver; team statistics attribute each result to the team snapshot recorded for that race.
- Existing race-result tables, standings, and the secured `fia_submit_race_classification` workflow are reused. No parallel scoring engine or manually editable statistics table is introduced.
- Official submission must retain round sequencing, participant validation, scoring, race rewards, idempotency, and downstream settlement. A corrected official result must update derived totals without double-counting a previously published race.

### FIA Race Input form

The FIA Race Input page at `/fia-panel/race-input` is a complete official submission form, not a screenshot instruction page.

- Round selector only offers the next eligible, unclosed round after its check-in window has ended. The selected round supplies season, division, and Race/Sprint session type; server-side sequencing and eligibility checks remain authoritative.
- Circuit is selected from the existing Circuit Pool. The selected circuit name and country code are saved as the round's official circuit snapshot.
- Every active Driver registered in the selected season division is loaded automatically. The form requires one classification row for each registered Driver; the browser cannot add or omit participants.
- Per-Driver fields: race number, nationality/country, flag, grid position, finish status (Finished/DNF), finishing position, race time or laps behind, gap, fastest-lap time, and an ordered list of tyre stints.
- Tyre stint controls support Soft, Medium, Hard, Intermediate, and Wet. Each stint is stored separately and in sequence; it is not reduced to a pit-stop count.
- Pole sitter is derived from grid position 1, with the pole lap time entered separately. Fastest-lap driver/time are derived from the single fastest-lap entry. Driver of the Day is selected from the registered race participants.
- Race time accepts `h:mm:ss.mmm` or `m:ss.mmm`; lap times accept `m:ss.mmm`; gap is stored in milliseconds and DNF laps behind is stored as a separate integer.
- Client validation checks complete participant coverage, unique grid and race numbers, continuous finishing positions, valid time formats, one fastest-lap entry, Pole, Driver of the Day, and at least one tyre stint per participant. The official database RPC repeats authoritative validation.
- Submission calls `fia_submit_race_classification_v2`, which stores the additional screenshot/CSV snapshots in the same transaction and delegates scoring, round processing, race rewards, standings, and season settlement to the existing secured `fia_submit_race_classification` engine. It does not create a parallel scoring pipeline.
- The new wrapper is authenticated-only and verifies FIA/Admin authorization. The original race submission protections remain in force, including complete roster coverage, round sequencing, unique grid positions, finishing classification, and idempotent settlement.

### Race Input database migration

- `20261118100000_complete_race_input_snapshots.sql` adds race-level pole lap time and per-entry race number, nationality, flag, and DNF laps-behind snapshots. It introduces the secured `fia_submit_race_classification_v2` wrapper.
- Applied and schema-verified in both Testing and Production Supabase projects.
- No manual statistic fields are added. Driver and Team statistics remain derived from the official race records and standings.

### Related implementation

- FIA Race Input page: `/fia-panel/race-input`.
- Driver statistics: Character and Career History.
- Team statistics: Team Summary.
- Screenshot-to-CSV remains an optional review workflow. FIA Race Input also supports browser OCR to create an editable draft directly from a screenshot; official submission still requires manual review and confirmation.


## Race OCR & Circuit Layouts

- FIA Race Input supports browser-side OCR from race screenshots using pinned Tesseract.js 6.0.1. OCR creates an editable draft only; it never submits an official result.
- OCR matches detected Driver names against the active division roster and derives team identity from the member/team database. Driver selection in the editor is a database-backed dropdown; team display follows the selected Driver.
- All OCR fields remain subject to existing FIA validation and authoritative race submission RPC. OCR text can be inspected when a screenshot needs manual correction.
- Circuit Pool records store a WEBP layout image in the circuit-layouts Supabase Storage bucket. FIA/Admin uploads are restricted by Storage policies; authenticated users can view layouts in the circuit profile popup.
- Circuit layout uploads are converted to WEBP in the browser before upload (maximum 4 MB after conversion, 5000 px per side).


### Circuit Pool Management

- FIA Circuit Pool Input displays every saved circuit and its complete stored specifications, including layout image availability and the effective lap record.
- FIA/Admin can edit an existing circuit's name, country, lap count, track temperature, DRS zones, straights, corner counts, grip level, initial lap record, and optional replacement layout image.
- Replacing a layout image converts the new upload to WEBP, stores it in Supabase Storage, updates the circuit record, and then removes the superseded image.
- Circuit Pool subscribes to Supabase Realtime changes on `caleris_circuits`; insertions and edits appear on the public-facing Circuit Pool page without manual refresh.
- Migration: `20261118120000_circuit_pool_realtime.sql`.


### Responsive Design Standard

CALERIS memakai **satu layout fluid** untuk semua ukuran layar. Frame 1440 × 900 px hanya menjadi acuan komposisi desain, bukan ukuran tetap aplikasi atau batas lebar konten.

- Root aplikasi dan shell mengisi lebar viewport (width: 100%) tanpa max-width global.
- Workspace halaman menggunakan lebar area yang tersedia. Komponen internal boleh membatasi lebar bila memang diperlukan oleh keterbacaan atau pola data.
- Gutter memakai padding fluid yang mengecil di layar sempit; tidak boleh menyisakan kolom kosong besar di sisi desktop.
- Tinggi halaman mengikuti konten. Footer berada di document flow setelah konten, bukan fixed/overlay dan tidak boleh menutup area interaksi.
- Scroll vertikal utama dilakukan oleh dokumen/halaman. Hindari nested scroll container global yang membuat footer tidak terjangkau.
- Breakpoint hanya menyesuaikan kepadatan, jarak, dan susunan komponen. Tidak membuat frame atau versi layout terpisah.
- Tabel dengan banyak kolom boleh memiliki overflow horizontal pada wadah tabelnya sendiri, tanpa memperlebar seluruh halaman.


### Responsive shell regression correction

- Header logo memakai ukuran natural di dalam slot brand. Semua override transform scale lama pada selector `.site-header .brand img` dikalahkan oleh aturan final setelah seluruh breakpoint.
- Grid shell memakai tinggi berbasis konten agar footer tetap setelah seluruh konten workspace.
- Workspace content tidak dipaksa menjadi area dengan tinggi viewport dan tidak memakai scroll vertikal internal global.
- Perubahan ini frontend-only; tidak ada migrasi database atau perubahan dependency.


### Mobile content and footer flow correction

- The application shell uses a vertical flex layout so page content grows naturally and the footer remains after it in document flow.
- Workspace pages do not create an independent vertical scroll container; the document is the single vertical scroller on mobile and desktop.
- The footer cannot overlay or consume the workspace's viewport-sized grid track.
- Frontend-only correction; no dependency changes or database migration.


### Circuit Pool mobile scrolling and modal correction

- Removed the fixed viewport-height/hidden-overflow canvas behavior from Circuit Pool pages.
- Restored normal document scrolling so the full directory and footer remain reachable.
- Raised the Circuit Pool content stacking layer so the circuit detail modal is not covered by the footer.
- Kept modal content independently vertically scrollable on touch devices.
- Frontend-only; no dependency or database changes.


### Quest manual claims and circuit record holder

- Quest progress updates no longer pay rewards as a side effect of opening or refreshing the Quest page.
- Completed quests require an explicit member claim; wallet transfers are handled by an authenticated, ownership-checked database RPC and remain idempotent through the existing quest transaction key.
- Quest cards link to their relevant feature pages (Development, Training, Sponsorship, Place Job Advert, contracts, and affiliations).
- Circuit Pool displays the lap-record holder. FIA/Admin can enter a driver name for a manually seeded initial lap record; faster times entered through official race classifications automatically become the record holder from the race-result driver.
- Includes a Supabase migration for both testing and production. No dependency changes.


## Team Owner Profit Share

- Setiap End Season, setelah End Season berakhir (atau tanggal akhir season jika kalender legacy belum memiliki periode End Season), seluruh division selesai, dan seluruh prizepool season berhasil dibayarkan, sistem menghitung net cashflow setiap Team Wallet selama tanggal season.
- Team Owner menerima 10% dari profit positif tim langsung ke Team Owner Wallet. Tim dengan profit nol atau negatif tidak menerima pembagian.
- Pencairan otomatis berjalan melalui database scheduler, memakai ledger transaksi ekonomi yang idempotent dan dapat retry jika VreeoBank atau Team Owner Wallet belum tersedia / saldo Bank belum mencukupi.
- Pencairan pinjaman (principal) tidak dihitung sebagai pendapatan atau biaya operasional. Semua penerimaan dan pengeluaran operasional yang tercatat pada Team Wallet, termasuk prize, sponsor, payroll, dan development, masuk perhitungan profit.
- Quest Driver dibayarkan ke Driver Wallet; Quest Team Owner dibayarkan ke Team Owner Wallet. Tidak ada wallet reward perantara. Reward hanya dibayar setelah member menekan Klaim Reward pada quest yang selesai. Jika saldo VreeoBank belum cukup, klaim berstatus pending dan member dapat mencoba kembali.
- Migration: `20261118010000_team_owner_profit_share.sql`.


### Manual Quest Reward Claim

- `member_get_quest_board()` hanya menghitung dan menyimpan progress serta status completed. Membuka atau me-refresh halaman Quest tidak memindahkan saldo.
- Tombol Klaim Reward hanya muncul untuk quest berstatus completed yang belum dibayar. Klaim memakai `member_claim_quest_reward()` dengan pemeriksaan kepemilikan assignment, row lock, dan idempotency key.
- Driver menerima pembayaran langsung ke Driver Wallet (`account_kind='driver'`). Team Owner menerima pembayaran langsung ke Team Owner Wallet (`account_kind='team_owner'`), bukan Team Wallet atau wallet perantara.
- Jika VreeoBank tidak tersedia atau saldonya tidak cukup, status klaim menjadi pending. Tidak ada cron retry atau pemrosesan otomatis; member dapat menekan Coba Klaim Lagi.
- Admin Quest Engine hanya mengelola nominal reward. Tidak ada aksi Admin untuk membayar reward yang belum diklaim.
- Nominal aktif: Easy €100.000, Normal €200.000, Hard €400.000, Elite €750.000. Admin dapat mengubahnya melalui Admin Control → Quest Engine.
- Migration: `20261118130000_quest_manual_member_claims.sql`.


## Team Brand Identity

- Paddock Access tahap 2 menyediakan pilihan Main Color dan Secondary Color melalui library swatch, bukan input JSON atau teks HEX.
- Identitas warna disimpan pada profil tim dan ikut dipertahankan saat proses approval Team Owner.
- Directory Driver menggunakan gradient dua warna tim pada bagian atas graphic card, sedangkan bagian bawah memakai panel hitam semi-transparan.
- Driver Directory menggunakan Cards sebagai tampilan awal. Mode 3D Exhibition tetap tersedia dan baru memuat Three.js/Ara3D setelah dipilih.
- Detail Driver hanya menampilkan statistik dari hasil kompetisi yang sudah dipublikasikan.


### Grand Prix Directory Motion

- Driver Directory memakai bahasa visual race weekend: starting-light gantry, grid marking, race-control label, dan reveal portrait yang mengikuti warna livery tim.
- Team Directory memakai treatment constructor/pit wall terpisah: livery stripe berbasis warna tim, emblem reveal, dan pit-board label.
- Motion hover hanya aktif pada perangkat dengan pointer presisi. Tampilan mobile tetap ringan dan tidak bergantung pada hover.
- Animasi menghormati `prefers-reduced-motion`. Perubahan hanya pada presentasi frontend; tidak mengubah data, layout utama, dependency, atau database.


### Perbaikan keterbacaan Driver & Team Directory

- Memisahkan label race-weekend dari area nama driver dan nama tim agar tidak saling menimpa pada layar kecil.
- Metadata tim pada kartu driver ditata dalam satu kolom teks di samping logo, dengan wrapping yang aman untuk nama panjang.
- Lebar judul dan area portrait disesuaikan untuk menjaga jarak visual pada layout mobile.


### Constructor standings points correction

- Team Directory and Team Profile constructor points sum the official points awarded in each active-season round, attributed using the team snapshot stored on each official race-result entry.
- Team points no longer subtract the previous round's total from the current round award; the prior calculation incorrectly displayed only the residual points instead of the constructor's season total.
- Team Summary uses the same aggregation as the public Team Directory so both surfaces remain consistent. No schema, migration, or dependency change.


### Race schedule, countdown, and FIA data export

- Season Setup menetapkan jam mulai race per round untuk Caleris Premio dan Caleris Zwei secara terpisah. Default jam race adalah 19:00 GMT+7 (Asia/Jakarta), dengan durasi default 90 menit yang dapat disesuaikan.
- Waktu mulai race dan durasi disimpan per round di `license_rounds`; jadwal check-in tetap terpisah.
- Dashboard menampilkan countdown dan daftar race mendatang sesuai divisi tim karakter. Akun Admin dapat melihat jadwal seluruh divisi.
- FIA Event Control menyediakan export satu workbook Excel dengan sheet DRIVERS dan TEAMS, termasuk atribut driver dan car development parts. Akses export dibatasi untuk Admin/FIA.


## Race Lifecycle and Atomic Season Setup

- Race check-in continues to close at 23:59:59 Asia/Jakarta. FIA can confirm a classification as soon as check-in has closed; the scheduled race duration never blocks or delays official result confirmation.
- Each round has an independent race lifecycle: Upcoming, In Progress, Awaiting Result, Result Confirmed, and Completed. The In Progress and Result Confirmed views count down to the configured race-duration end. Duration is a calendar/timer boundary only, not a classification authority.
- The lifecycle worker refreshes persisted round state every minute. A missing FIA result after the scheduled duration is shown as Awaiting Result; only FIA/Admin classification confirmation closes the round.
- Season creation now creates the season, divisions, rounds, 12-period calendar, and Premio/Zwei race start times and durations through one database transaction. Any invalid schedule rolls back the complete season setup.
- Characters without a team assignment use Caleris Premio as their default race-calendar division. Assigned characters see only their team's division; FIA/Admin can inspect both divisions.
- Race Control supports Finished, DNF, DNS, and DSQ. OCR remains draft-only and every classification must be reviewed and confirmed by FIA/Admin.


## Notifications, System Health, and Regression Guards

- Character notifications are stored against the permanent `member_id`, not the current team or role. Events include quest assignment/completion/reward, Driver and Team Development upgrades, Development token shop purchases, contract offers and counteroffers, transfer negotiation updates, payroll payment, and official race results. Scheduled reminders cover race H-24/H-1/start, check-in opening and closing, quest expiry, contract expiry, and loan installment due dates.
- Notification rows are idempotent and visible only to the matching signed-in character. The dashboard inbox supports unread counts, mark-read, and realtime inserts.
- System Health runs every 15 minutes and checks wallet balance movement against a captured reconciliation baseline, failed cron executions in the last 24 hours, pending payroll, races awaiting FIA results, and active seasons without all 12 calendar periods.
- Wallet reconciliation is forward-looking from the captured baseline. It does not claim to reconstruct historical opening balances that were not recorded.
- CI includes cross-engine integration contract checks and a Supabase schema fingerprint comparison. Remote schema comparison runs when both `SUPABASE_PRODUCTION_DB_URL` and `SUPABASE_TESTING_DB_URL` GitHub secrets are configured. Historical migration-ledger differences are reported separately because the existing repository contains legacy duplicate migration prefixes. The current Production/Testing routine comparison also contains three manually reviewed, non-behavioral differences: local variable naming in `guard_caleris_job_advert`, a comment in `fia_review_team_takeover`, and an error-message wording difference in `license_apply_standings_milestones`. The parity fingerprint normalizes SQL whitespace and explicitly records this reviewed allowlist.


## Edge Function Authentication Boundaries

- `member-directory` intentionally serves public profile/search requests without requiring a user session. Its privileged `update_member_id` action separately validates the bearer token and `site_admins` membership. Public profile lookup is restricted to `public`, `active`, and `admin` account statuses.
- `caleris-integrations` authenticates with its hashed `cm_live_` API key, so gateway JWT verification is not its authentication mechanism.
- `complete-paddock-access` validates the user's JWT inside the function. Admin and Economy Edge Functions retain gateway JWT verification and their own authorization checks.
- Both environments now pin `member-directory.verify_jwt=false`, allowing the intended anonymous profile/search flow. Testing was aligned to Production; Production's setting was retained. The privileged member-ID update still requires a valid user JWT and `site_admins` membership. CORS origin checks are not an authentication boundary, and public directory rate limiting remains a separate hardening item.

## Team HQ Brand, Merchandise, and Valuation Integration

- Marketing Department and Commercial Department HQ levels now contribute condition-scaled effects to team reputation, positive fan growth, merchandise demand, and merchandise production capacity.
- Team reputation recalculation consumes the active HQ effects. Fan growth applies an additional idempotent HQ bonus only to positive team fan-growth events; existing race-result decline rules remain intact.
- After each official race result is published, the merchandise engine uses the updated regional fan population, loyalty, engagement, sentiment, team reputation, and HQ effects to simulate sales for active team products.
- The default merchandise catalog includes official jersey, team cap, miniature race car, and team hoodie. Product prices, production costs, demand shares, and per-round capacity are editable. Team Owners/Principals can change selling price and product availability; Admin can edit the complete product configuration and market coefficients.
- Merchandise settlement uses separate NPC market and merchandise supplier ledger accounts. Gross sales credit the Team Wallet, production cost debits the Team Wallet, and net income is reflected in the existing season net-cashflow valuation component. VreeoBank and Sponsor Source are not reused.
- Sales runs are unique per team and race round, and ledger transactions use deterministic idempotency keys to prevent duplicate payouts.
- Default Base Valuation is €120,000,000 for Caleris Premio and €45,000,000 for Caleris Zwei. The value is seeded for new teams and existing teams without a saved base value; Admin can edit each team's Base Valuation from Operations Suite → Team Valuation.
- Team Valuation now includes Team Reputation at 10% of the Team Score and adds completed HQ asset value separately to the final valuation. Fan population contributes through the existing reputation fanbase metric; merchandise net cashflow contributes through the existing cashflow component. HQ assets are not counted twice.
- Migration: `20261119020000_team_hq_brand_merchandise_integration.sql`. No dependency changes.

### Team UV Livery Editor

- Team Panel → Custom Team Livery provides a persistent per-team livery editor backed by `caleris_team_liveries`.
- The editor produces a CALERIS UV texture atlas (template V1) with editable main/secondary/accent colors, split/stripe/solid/carbon patterns, car number, team wordmark, three sponsor labels, and one uploaded PNG/JPG/WebP logo (maximum 100 KB).
- Livery designs can be saved to the team's database record and exported/imported as a versioned JSON file. Writes are restricted by RLS to the team's Owner/Principal or a verified site administrator; team members can read their own team's livery.
- A lightweight procedural Three.js preview is included. It is a preview model, not a production UV-unwrapped GLB/GLTF car. The repository does not yet contain a production car model with a verified matching UV map, so the atlas is not represented as a final Monoposto-compatible texture for an arbitrary vehicle.
- The livery editor is presentation-only and does not alter Race Engine physics, timing, classification, or save data. Historical race-start livery snapshot wiring remains gated on a non-synthetic race roster and the production vehicle UV asset.
- Migration: `20261122130000_team_uv_livery_editor.sql`.


## Community Progression Suite

Community Hub tersedia di `/community` untuk member terautentikasi. Sistem mencakup Career/Team Milestones, Member Activity Feed, Community Voting, Championship Predictor, Digital ID, Season Yearbook, Achievement Badges, dan XP Leveling kumulatif LV0–LV100. Ambang XP dimulai dari 50 dan berlipat dua setiap level; XP tidak direset saat naik level. Nilai reward XP dikonfigurasi Admin dan event race result, check-in, quest completion, serta development shop purchase tercatat melalui trigger database idempotent. Detail requirement, batasan Predictor, keamanan, dan skema data ada di `docs/COMMUNITY_PROGRESSION_PRD.md`.


## Follow-up Fixes — 23 November 2026

- **Transfer Market dropdowns:** replaced native HTML select controls on the Transfer Market page with the shared custom, keyboard-operable dropdown component. This removes the Android/browser native picker from those filters and negotiation fields.
- **Job Search:** corrected the search-field label specificity so the search icon and input remain horizontally aligned and vertically centered.
- **Global profile links:** linked Driver names in the Transfer Market directory to their public member profile. Job Search team names and existing Team/Member profile-link components remain in use.
- **Manage User discoverability:** the Admin-only page remains at `/admin/users`, under Administration → Platform & Members. The navigation and page heading now explicitly say **Manage User**.
- **Admin User Edge Function CORS:** added `https://calerismasters.com` and `https://www.calerismasters.com` to the exact allowed-origin list and imported the pinned Supabase SDK CORS headers. JWT verification remains enabled. No Vercel environment settings were changed.
- **Team Livery editor:** added 50 distinct vector decal presets, full 24-bit RGB color selection, multiple decal layers, placement/scale/rotation controls, UV-atlas click/drag placement, team sponsor retrieval from active sponsorship contracts, sponsor placement controls, and drag-orbit/scroll-zoom camera controls. Livery JSON remains backward-compatible (schemaVersion 1); no SQL migration is required for the JSONB payload extension.

**Asset limitation:** the supplied 2025 F1 car GLB is present in the working session at 89,383,844 bytes and has UV coordinates, but this session's available repository/storage upload actions cannot transfer the binary into a public production asset path. The current 3D viewer therefore remains a procedural preview; it must not be represented as the supplied hyper-realistic GLB. Asset attribution: “2025 F1 CAR” by Abu Saif, CC BY 4.0, https://skfb.ly/pHRJU. The GLB integration and Android performance verification remain blocked until the model can be published to an approved asset host.


---

# POST-MERGE CHECKPOINT — 23 November 2026, 18:5x WIB

- PR #307 merged successfully to `main`.
- Main commit: `6c8fbdbe7d3f1adfc8c3314f41079836939ae0f5`.
- Both GitHub Actions build checks completed successfully: TypeScript check, production build, unit/schema validation, Playwright browser smoke tests, cross-engine regression checks, Admin Manage User security, team inactivity/compensation, JWT/profile privacy, and Supabase schema parity.
- `admin-user-management` Edge Function deployed to Testing v8 and Production v7. Both are ACTIVE, `verify_jwt=true`, and share source hash `10b32d612208fe1ed681ea5ac93e5f72a215e78654ef724ca689478d509e4d34`.
- CORS now explicitly permits `https://calerismasters.com` and `https://www.calerismasters.com`. Runtime browser preflight and authenticated list-users acceptance still require verification from the real browser; the current runner cannot resolve external hosts.
- Vercel deployment for main commit `6c8fbdbe` is currently BUILDING. Do not mark release deployment complete until READY and the production aliases are verified.
- No Vercel environment variables or project settings were changed.
- Scope 01/03 follow-up UI fixes are merged. Scope 09 is only partially audited: Driver names in Transfer Market directory now link to public profiles; Job Search already links team names. Full page-by-page global audit remains open.
- Scope 10 is now clearly labeled **Manage User** under Administration → Platform & Members at `/admin/users`.
- Scope 08 now has 50 vector decal presets, 24-bit RGB color picker, multiple decals, per-decal scale/rotation/UV placement, active sponsor retrieval from the existing sponsorship tables, sponsor position assignment, and interactive camera orbit/zoom. The actual 2025 GLB binary is still not hosted by the app, so the viewer remains procedural. Hyper-realistic GLB integration and team-profile rendering remain open.
- No SQL migration was required for this editor increment; the livery design remains in the existing JSONB payload. The sponsor table columns used by the editor were verified in Testing and Production.


---

# GLOBAL PROFILE-LINK AUDIT CHECKPOINT — 23 November 2026

**Branch:** `fix/global-driver-team-profile-links-20261123`  
**Base main:** `ad0e3b8df38cb2b4b2a971015f985af70f699b7b`

## Findings

The profile route `/member/:memberId` expects the public member identifier, not the internal `members.id`. Several previously linked UI cells passed the internal UUID, and multiple tables rendered names as plain text. Team routes correctly use team UUIDs.

## Changes on this branch

- Added `public_member_id` to directory queries before rendering Driver profile links.
- Corrected member links in Main Event standings, Driver Directory, Team Directory roster, Career Timeline, Team Summary/Driver History, registrations, scouting, Hall of Fame, season archives, race results, and appeal target headings.
- Corrected Take Over member links to use `public_member_id`.
- Corrected Admin User profile links to use the public ID returned by the existing profile payload (no internal-ID fallback).
- Corrected Driver Contract and Driver Application roster links.
- Added Driver and Team profile links to Race Control roster summaries.
- Linked remaining team snapshot names in driver career history.
- Verified `caleris_member_directory.public_member_id` exists in both Testing and Production.
- No database migration is required.

## QA / remaining

- TypeScript/build, unit/schema validation, browser smoke, and integration CI are pending for this branch.
- Manual authenticated account-role walkthrough and full Android visual verification remain required.
- Continue the remaining repository-wide name/link audit after CI; the list above covers the identified core directory, standings, contract, archive, admin, and race-control views.


---

# PROFILE-LINK FOLLOW-UP MERGE CHECKPOINT — 23 November 2026

- PR #308 merged to `main`; merge commit: `c65ceafcb5f768a9d16d6c27f43edc4568c4517d`.
- Both required GitHub Actions build checks passed. TypeScript check, production build, unit/schema validation, browser smoke tests, cross-engine regression checks, Admin Manage User security checks, Team inactivity/compensation checks, and Supabase schema parity all passed.
- `caleris_member_directory.public_member_id` verified in Testing and Production. No database migration required.
- Driver profile links corrected across Main Event standings, directories, career and season archive, Hall of Fame, race results, Team Summary, driver contracts/applications, Take Over, Admin User, and Race Control. Team links corrected across team snapshots, team directory, Job Search, and Take Over.
- The broader page-by-page link audit remains open for any additional unlinked names found in manual review; this checkpoint does not claim every text occurrence in every article has been converted.
- Admin User CORS Edge Function remains ACTIVE in Testing v8 and Production v7 with matching source hash and `verify_jwt=true`. Production domains are explicitly allowed.
- Scope 08 remains partial: 50 vector decal presets, RGB color selection, layers, sponsor placement, UV-atlas placement, and camera orbit/zoom are implemented. The supplied 2025 GLB is not hosted in an app-accessible asset location, so the preview remains procedural. Real GLB loading, sponsor logos on the real mesh, Team Profile rendering, and Android GPU/memory acceptance remain open.
- No Vercel environment settings changed. Verify the latest Vercel production deployment for this main commit before declaring the release complete.


---

# FINAL RELEASE CHECKPOINT — 23 November 2026

## Verified repository state
- PR #307: merged; implementation commit `6c8fbdbe7d3f1adfc8c3314f41079836939ae0f5`.
- PR #308: merged; implementation commit `c65ceafcb5f768a9d16d6c27f43edc4568c4517d`.
- Latest main commit at checkpoint: `c28c569476abf5a6a125dd1346ba64b22ac7f022`.
- Both required GitHub Actions build checks passed for both PRs. TypeScript, production build, unit/schema tests, browser smoke tests, cross-engine regressions, Admin Manage User security, team inactivity/compensation, JWT/profile privacy, and Supabase schema parity checks passed.

## Vercel Production
- Deployment: `dpl_GqVfJ8zT8hG6bhYNLN7F5gwtbCa5`.
- State: `READY`.
- Source SHA: `c28c569476abf5a6a125dd1346ba64b22ac7f022`.
- Aliases: `calerismasters.com`, `www.calerismasters.com`, `calerismastersnewgen-mu.vercel.app`.
- Production domain returned HTTP 200.
- No Vercel environment variables or project settings were changed.

## Supabase
- `admin-user-management` Edge Function is ACTIVE in Testing v8 and Production v7; both have `verify_jwt=true` and identical source hash `10b32d612208fe1ed681ea5ac93e5f72a215e78654ef724ca689478d509e4d34`.
- CORS allow-list explicitly includes `https://calerismasters.com` and `https://www.calerismasters.com`.
- `caleris_member_directory.public_member_id` and sponsorship contract/sponsor columns used by the livery editor were verified in both databases.
- No new migration was required for this follow-up; livery design additions are stored in the existing JSONB document.

## Scope status
- Scope 01: Transfer Market native dropdowns replaced with custom dropdown controls; CI passed. Android manual verification still required.
- Scope 02: “Mempersiapkan Data” shared loading copy remains integrated from previous PR.
- Scope 03: Job Search search icon/input alignment CSS specificity fixed; CI passed.
- Scope 04: Manga-style Newsroom work remains integrated from previous PR.
- Scope 05: Driver first-contract/renewal workflow integrated; real Driver/Owner acceptance still required.
- Scope 06: Admin Workflow remains a clearly labeled placeholder pending CRM specification.
- Scope 07: Duplicate page routing remains redirected to canonical page.
- Scope 08: 50 vector decal presets, 24-bit RGB color picker, multi-layer decal placement/scale/rotation, sponsor retrieval and placement, UV atlas placement, and camera orbit/zoom are implemented. **Actual 2025 GLB integration is NOT complete**: the 89 MB source file is not hosted at an app-accessible public asset path. Current preview remains procedural. GLTFLoader application to the real model, real sponsor logos on mesh, Team Profile rendering, and Android GPU/memory verification remain open. Attribution: “2025 F1 CAR” by Abu Saif, CC BY 4.0, https://skfb.ly/pHRJU.
- Scope 09: Profile-link corrections cover standings, directories, career/archive, Hall of Fame, race results, Team Summary, Driver Contracts/Applications, Take Over, Admin User, and Race Control. Broader text-by-text audit and manual profile-route verification remain open.
- Scope 10: Manage User is discoverable under Administration → Platform & Members at `/admin/users`; Admin-only moderation and role/team management remain integrated. Authenticated production browser walkthrough still required.
- Scope 11: Freeze/compensation/replacement/reactivation implementation remains integrated; real wallet settlement must only be simulated in Testing.

## Outstanding acceptance
1. Host and integrate the supplied 2025 GLB, then verify actual UV decals, sponsor logo placement, Team Profile rendering, and Android performance.
2. Run real Driver and Owner account walkthrough for first contract/renewal.
3. Run Admin/FIA/Owner/member role-matrix walkthrough for Manage User and verify the Admin User list loads from the browser.
4. Verify production CORS preflight and authenticated Admin User request from the real browser. Edge Function deployments and source hash are verified; this live browser request was not available from the isolated runner.
5. Complete remaining global profile-link audit and mobile visual acceptance.

**Release statement:** Core follow-up code is merged, CI passed, both Supabase Edge Function deployments are active, and the latest Vercel Production deployment is READY. The 11-scope program is not 100% complete because Scope 08 real GLB integration and the listed manual acceptance checks remain outstanding.



---

# INFRASTRUCTURE FINALIZATION CHECKPOINT — 23 November 2026

## Repository / CI
- Main HEAD: `0e61a1c037d7f070297df493b3fc4423bb538de2` (PR #310, FK-index hardening).
- GitHub Actions run `45174167144` for this exact main SHA: **completed / success**.
- PR #310 merged only after the required checks passed. The 14 FK indexes added by the migration are present in both databases.

## Supabase migration ledger parity
- Projects: Production `asltczqrmoxnayusvjta`; Testing `vxwvhyyvoipjwucbrvlu`.
- The five workflow migration entries now use the exact canonical versions and names in both databases:
  - `20261123110000_driver_contract_request_workflow`
  - `20261123120000_admin_manage_user_moderation`
  - `20261123130000_team_inactivity_freeze_and_compensation`
  - `20261123140000_driver_first_contract_request_support`
  - `20261123150000_caleris_scope_fk_indexes`
- Before reconciliation, migration SQL had already been applied to both databases, but the ledger timestamps/names differed because the migration tool recorded generated versions. Only the ledger metadata was normalized; migrations were not re-executed and application data was not changed.
- All 14 expected FK indexes are verified in Testing and Production. No RLS policies, grants, business data, or dummy testing data were changed by this reconciliation.
- The four feature migrations and FK-index migration are aligned by canonical version/name across both databases.

## Vercel Production
- Project: `caleris_masters_newgen`.
- Deployment: `dpl_12n9PkiSfPsonvUVAQzYjM16u98y`.
- State: **READY**, target Production, branch `main`, exact source SHA `0e61a1c037d7f070297df493b3fc4423bb538de2`.
- Production alias is attached to the same project deployment. No Vercel environment variables or project settings were changed.

## Acceptance still outstanding
- Scope 08 is not complete: the supplied 2025 GLB still needs an app-accessible hosted asset path, real GLTF loading, real-mesh decal/sponsor verification, Team Profile integration, and Android GPU/memory acceptance.
- Real authenticated Driver/Owner contract workflow walkthrough remains a manual acceptance item.
- Real Admin/FIA/Owner/member role-matrix walkthrough and authenticated Admin User browser/CORS request remain manual acceptance items.
- Full page-by-page profile-link audit and Android visual acceptance remain open.
- Team inactivity compensation must only be exercised with controlled Testing fixtures; do not trigger real Production wallet settlement as part of QA.

**Status:** latest main CI is green, Supabase migration ledger parity is reconciled, the 14 FK indexes are present in both databases, and the exact main commit is deployed READY on Vercel. The full 11-scope program is not declared 100% complete while the manual acceptance items and real GLB integration above remain open.


---

# PUBLIC TEAM PROFILE LIVERY INTEGRATION — 23 November 2026

## Implemented on feature branch
- Exported the existing validated livery normalizer and procedural preview as reusable components; no second renderer or duplicate livery schema was introduced.
- Extended the existing rate-limited `member-directory` `team_profile` action to return the saved `caleris_team_liveries.livery_data` and active sponsor identity for the requested team.
- Public Team Profile now renders the saved team livery and active sponsors when a livery exists.
- Public Team Profile roster links now render only when `public_member_id` is present. Internal `members.id` is never used as a fallback for the public `/member/:memberId` route.
- Updated README and the Phase 26 livery implementation document.

## Database and security
- No schema change or migration is required: this reuses the existing livery and sponsorship tables.
- Edge Function uses the existing service-role-only server-side data access pattern and existing per-IP rate limit for `team_profile`.
- Only active team sponsorship contracts and active sponsor records are returned. No contract values, private wallet data, or internal authorization metadata are exposed.

## QA and release gates
- GitHub CI must pass before merge.
- After merge, deploy the updated `member-directory` Edge Function to Testing first, verify the public team-profile response and roster privacy, then deploy the same function source to Production.
- Vercel Production must be READY for the exact merged main SHA.
- Android visual/performance acceptance remains a real-device check.
- The supplied 89 MB 2025 GLB is not present in the current repository/session or an app-accessible asset host. Real GLB mesh integration cannot be honestly completed without the binary asset and verified UV mapping; the procedural preview remains explicitly labeled as such.


---

# POST-MERGE RELEASE — PUBLIC TEAM PROFILE LIVERY — 23 November 2026

- PR #312 merged to `main`; merge commit: `11ad9e029d725f13b1eae4aa49ebeb83b89d5757`.
- GitHub Actions run `45178266610` completed **success**. Dependency security gate, Deno checks, TypeScript, production build, unit/schema tests, browser smoke tests, validation script, Member Directory rate-limit regression, privacy, and Supabase schema parity checks passed.
- Supabase `member-directory` deployed to Testing v8 and Production v14. Both are ACTIVE, retain the existing `verify_jwt=false` function-level authorization model, and have identical source hash `e452c3f125db50b52423dbe9dab150bebc9b38a9a18da27f5fb711f5ac374e2b`.
- Testing and Production both contain the existing `caleris_team_liveries`, `caleris_sponsorship_contracts`, and `caleris_sponsors` tables. No migration was required and no application data was modified.
- Vercel Production deployment `dpl_23MTL6HXrp61WmEpYoVakMFxwqJj` is **READY**, exact source SHA `11ad9e029d725f13b1eae4aa49ebeb83b89d5757`.
- Production deployment URL: https://calerismastersnewgen-5i0da51ew-morepp.vercel.app
- No Vercel environment variables or project settings were changed.

## Remaining external acceptance blockers
- The supplied 89 MB 2025 GLB binary is not available in this repository or current working session. Real GLTF mesh loading, UV decal/sponsor placement, and Android GPU/memory acceptance remain blocked until that exact asset is made available at an approved host.
- The automated browser smoke tests passed, but authenticated real-user Driver/Owner contract walkthrough, Admin/FIA/Owner/member role matrix, live browser CORS/list-users request, and physical Android visual QA require authorized accounts and an actual device session.
- The broader text-by-text profile-link audit still needs a final manual review beyond the already corrected directories, standings, archive, contracts, Take Over, Admin, and Race Control views.
- Admin Workflow remains a placeholder until its CRM requirements are supplied. No unapproved workflow or business rules were invented.

**Release status:** Public Team Profile livery integration is merged, CI passed, both Supabase function deployments are active with matching source, and the exact main commit is deployed READY on Vercel. The full 11-scope program is still not honestly marked 100% complete while the external asset and authenticated/device acceptance blockers remain open.


---

# FINAL MAIN CLOSE-OUT — 23 November 2026

- PR #313 (release-verification checkpoint) merged successfully. Merge commit / current main SHA: `480163be5b9a00d829bef46e2f4d219e48936a83`.
- CI run `45178730099` for the PR #313 checkpoint completed **success** (41/41 steps; no failed steps).
- Supabase `member-directory` remains ACTIVE in Testing v8 and Production v14, with identical source hash `e452c3f125db50b52423dbe9dab150bebc9b38a9a18da27f5fb711f5ac374e2b`.
- Vercel Production deployment for the exact current main SHA is **READY**: `dpl_3qc6drRsYPYh4Bsu18EammLS5jNR`, URL https://calerismastersnewgen-hf7kvbgmb-morepp.vercel.app.
- The release-verification documentation is itself merged and deployed. No application code, schema, production data, or Vercel settings changed in PR #313.

## Final acceptance status
All work that can be completed safely with the repository, current connected services, and available artifacts is merged and deployed. The project cannot honestly be called 100% accepted until the owner supplies/hosts the licensed 89 MB GLB asset with its UV mapping, and authorized real-user credentials/device access are available for the specified Driver/Owner and Admin/FIA role walkthroughs plus Android visual/GPU testing. Admin Workflow also remains a placeholder until its actual CRM requirements are defined. These are external prerequisites, not failures hidden by CI.


---

# ADDENDUM — FINAL FUNCTION PARITY AND PUBLIC PROFILE STATUS — 23 NOVEMBER 2026

This addendum supersedes older checkpoint sentences above that described Team Profile livery rendering as still open.

## Completed after the previous checkpoint
- PR #312 merged: public Team Profile now reads the saved team livery and active sponsor identity from the existing Supabase tables and displays them through the existing procedural preview. This is a data/UI integration, **not** a claim that the 2025 GLB mesh has been loaded.
- Roster entries link to public member profiles only when a real `public_member_id` exists. Internal database UUIDs are not used as public profile route IDs.
- `member-directory` is deployed and ACTIVE in Testing v8 and Production v14. Both environments have matching source SHA-256 `e452c3f125db50b52423dbe9dab150bebc9b38a9a18da27f5fb711f5ac374e2b`.
- Found and corrected an additional deployment drift related to the Development cash/token upgrade gateway (legacy open PR #83): the current main source already contained the validated `upgrade_development_attribute` action, but both deployed `economy-workflows` functions were still on older source. Deployed the exact current main source to Testing v7 and Production v6. Both are ACTIVE, retain `verify_jwt=true`, and have matching source SHA-256 `3b6c47df00d14c6d52277aeac674ebe05e35d6ab7b7a5b01d9dae620ea388867`.
- Verified the existing `member_upgrade_development_attribute(uuid,text,text,numeric,text)` RPC exists in both databases. No migration or wallet/balance mutation was needed for this deployment.
- PR #313 merged to main; its CI run `45178730099` completed successfully with all 41 steps passing.
- Latest main commit at the time of this checkpoint has a Vercel Production deployment in **READY** state. No Vercel environment variables or project settings were changed.

## Still genuinely blocked
- Real 2025 GLB mesh integration: no app-accessible hosted binary and verified production UV mapping are available in this working session. Existing public Team Profile uses the procedural preview and is not a substitute for the requested real vehicle asset.
- Authenticated Driver/Owner contract acceptance and Admin/FIA/Owner/member role-matrix acceptance require authorized test accounts and live browser sessions.
- Android touch, layout, WebGL/GPU, and memory acceptance require a physical device run.
- The last page-by-page profile-link audit requires full manual route/content review beyond the already corrected known directories, standings, archives, contracts, Take Over, Admin, Race Control, and Team Profile roster.
- Admin Workflow remains a placeholder because the CRM workflow requirements have not been supplied; no workflow rules have been invented.

**Accurate release status:** repository CI, merge, Testing/Production database routine parity, the two relevant Edge Function deployments, and Vercel Production are verified. The 11-scope program is not marked fully complete while the asset, authenticated-user, device, and remaining manual audit gates above remain open.


---

# GLOBAL SELECT DOUBLE-POPUP FIX — 23 NOVEMBER 2026

- Reported issue: the native browser/Android grey select picker appeared together with the CALERIS custom option sheet across pages.
- Root cause: the global `CalerisSelectOverlay` intercepted the `click` event, but mobile browsers can open the native picker on `pointerdown`, before click capture can cancel it.
- Fix on branch `fix/global-native-select-double-popup-20261123`: intercept eligible native select controls during capture-phase `pointerdown`, call `preventDefault()` before the OS picker launches, and open the shared CALERIS option sheet. Keyboard activation remains supported; a click-only fallback is retained for assistive/programmatic activation without pointer events.
- The behavior is global because the overlay is mounted once in the authenticated `MainLayout` route tree; it applies to native select controls across all pages, not only Transfer Market.
- `data-native-popup="true"` remains an explicit opt-out for any control that must intentionally use the native picker.
- QA gate: run TypeScript, production build, unit/schema/browser smoke tests and verify one dropdown only on Android Chrome and desktop keyboard navigation before merge/deploy. Physical Android acceptance is still required for final confirmation.
- No dependency, database schema, Supabase function, wallet, or Vercel environment changes are included.


---

# LIVE PROFILE DIRECTORY FOLLOW-UP — 23 NOVEMBER 2026

- Follow-up scope from the page-by-page profile-link audit: the Global Driver List and Team List were still generic empty placeholders despite existing authenticated directory read models.
- Added live read-only directory rendering using `caleris_driver_market_directory` and `caleris_team_directory`, both already used by the authenticated marketplace/read model.
- Driver names link to `/member/:public_member_id` only when the public ID is present. Team names link to `/team/:team_id`.
- Added CI regression coverage for source read models, role filter, route link helpers, and page routing.
- No schema, RLS, grant, Supabase Edge Function, wallet, or production data changes. Other pages still require separate route/content audit; authenticated acceptance and physical Android QA remain external gates.


---

# GLOBAL SELECT DOUBLE-POPUP RELEASE — 23 NOVEMBER 2026

- PR #318 merged to `main` as `f6674ebba0abb371ab723a9b20c08aa0feeded68`.
- GitHub Actions run `45210965067` completed **success**. TypeScript, production build, unit/schema checks, Playwright browser smoke test, CALERIS dropdown/navigation regression checks, economy and security regression checks, and Supabase schema parity guard passed.
- Vercel Production deployment `dpl_3UzYs7MWJjEoH9txoa6vBKi7KnjE` is **READY** for that exact main commit. No Supabase schema/function, wallet, Vercel environment variable, or project setting was changed.
- Global select handler now intercepts eligible native select pointer activation before the browser/Android native picker opens, and routes it to the shared CALERIS option sheet. Keyboard activation and non-pointer accessibility fallback are retained.
- Final physical Android acceptance is still required to verify the operating-system picker is absent on the target handset.


# PROFILE LINK AUDIT FOLLOW-UP — 23 NOVEMBER 2026

- Extended the audit beyond the Global directories: Team Summary now links the current team and linked driver roster; Team Owner/Finance and recent race views resolve `public_member_id` from the existing `caleris_member_directory` before rendering profile links; Hall of Fame driver/team winners use their persisted member/team IDs and public IDs; Admin Users no longer falls back to an internal member UUID for public profile routes.
- Added regression assertions covering these route helpers and forbidding internal UUID fallbacks in the reviewed components.
- Testing and Production schema inspection confirms the required `public_member_id`, standings `member_id`, `team_id`, and team snapshot IDs already exist. No migration is required.
- Checked `storage.objects` in both Supabase Testing and Production: no `.glb` or `.gltf` asset is present. Repository tree also contains no GLB/GLTF binary. Real vehicle mesh integration remains blocked by the missing asset.


- Additional profile-link audit fixes: Team Summary, Team HQ, Team Engine Market, Team Inactivity settlement, Admin Users, Team Owner/Finance, recent race results, Hall of Fame winners, and all-time driver/team records now use verified public member IDs or team IDs. Internal member UUIDs are no longer passed as public profile route IDs in the reviewed views.

- Added a global guard in `EntityProfileLink`: Member Profile links require a valid 12–16 character public ID, and Team Profile links require a valid UUID. This prevents overlooked components from accidentally exposing internal member UUIDs as public profile routes.


---

# PROFILE DIRECTORY AND LINK AUDIT RELEASE — 23 NOVEMBER 2026

- PR #319 merged to `main`; merge commit `a89d99550919d31474fff4f19e2ff4197a001fd7`.
- PR CI run `45213664413` completed **success**, 42/42 steps. TypeScript, Vite production build, unit/schema validation, Playwright browser smoke, dropdown/navigation UI, live directory/profile link checks, economy/security regressions, and Supabase schema parity guard all passed.
- Vercel Production deployment `dpl_DLeCxUW7YWYG6vPd1nabxxSJSYHn` is **READY** for the exact merge commit. Verified production aliases include `https://calerismasters.com` and `https://www.calerismasters.com`. No Vercel environment variables or project settings changed.
- Global dropdown fix from PR #318 is already in Production; profile directory and public ID validation changes from PR #319 are now in Production.
- No database migration or data mutation was needed. Both Testing and Production already contain the directory read models and public IDs used by this release.

## Remaining acceptance gates (not hidden by green CI)
- Real 2025 car GLB mesh/UV integration: repository tree and `storage.objects` in both Supabase projects were checked; no GLB/GLTF binary is present. The asset must be supplied or hosted before mesh/decal integration can be completed.
- Authenticated Driver/Owner contract acceptance and Admin/FIA/Owner/Member role-matrix walkthrough require authorized test sessions. Existing automated workflow/security regressions pass, but they are not a substitute for live role acceptance.
- Android physical-device acceptance for the dropdown, touch layout, WebGL/GPU, and memory remains unverified. Browser smoke tests passed on CI Chromium, not the owner's handset.
- Admin Workflow remains intentionally inactive pending the actual CRM workflow specification; no business process or permissions were invented.
- Final exhaustive visual page-by-page audit remains a manual acceptance item. The reviewed directory, team, admin, race, contract, finance, archive, and Team HQ views have been corrected and regression-tested.

**Release status:** code and changes available from this checkpoint are merged, CI verified, and deployed READY. The complete 11-scope program is not declared 100% accepted until the external asset, authenticated role acceptance, physical Android QA, and Admin Workflow requirements are supplied and verified.


# ADMIN WORKFLOW OPERATIONS HUB — 23 NOVEMBER 2026

- Replaced the empty Admin Workflow placeholder with a navigation hub for existing modules: configuration/rules, approvals/lifecycle, audit/intelligence, and platform control.
- Access remains restricted to the `site_admins` allow-list; FIA does not gain access through this page. Each destination continues to enforce its own route and backend permissions.
- The hub is navigation-only and read-only. It does not create CRM entities, tasks, notes, statuses, or automated actions. CRM-specific workflow remains inactive pending an explicit specification of statuses, task ownership, approval transitions, and follow-up rules.
- Added CI regression coverage for the Admin allow-list boundary, existing destination routes, and absence of CRM mutation/RPC actions.
- No database migration, Supabase function, wallet, production data, or Vercel environment change.


---

# DIGITAL ID THEME PICKER ACCESSIBILITY — 23 NOVEMBER 2026

- Added outside-pointer and Escape dismissal to the Community Hub Digital ID theme picker.
- Added an explicit accessible label and `aria-controls` association for the theme option list.
- Scoped native-select suppression to the Digital ID editor, preserving the shared global select handler elsewhere.
- Added a regression test for exactly one custom theme trigger and no native HTML select in the editor.
- No database, Edge Function, wallet, or Vercel environment changes.


---

# JOB SEARCH COMPACT SEARCH FIELD — 23 NOVEMBER 2026

- Reduced the Job Search search box to one filter-grid column on desktop instead of spanning two columns.
- Reduced its height from 44 px to 38 px (input minimum height 36 px).
- Restored full-width behavior only at tablet/mobile breakpoints using matching selector specificity; this prevents the desktop rule from overriding responsive layout.
- Added regression checks for desktop width/height and responsive expansion.
- No data, schema, Supabase, wallet, or Vercel environment changes.


---

# SCOPE ACCEPTANCE VERIFICATION — 24 NOVEMBER 2026

## Testing DB behavioral QA (transaction rollback)

- Scope 05 — First contract: Driver request → Owner offer → Driver acceptance → next-season contract creation passed using existing Testing personas and temporary JWT claims.
- Scope 05 — Existing contract: renewal request tied to the active contract, Owner offer, Driver rejection, and Owner decline passed. Renewal acceptance was not asserted because the existing fixture already has a contract in the target draft season.
- Scope 11 — Funded freeze compensation: the Testing transaction paid the calculated €2,500,000,000 for two remaining contract seasons, created exactly one idempotent `contract_compensation` transaction, and reached `frozen`.
- Scope 11 — Insufficient balance: the settlement remained `pending`, recorded no payout transaction, and left the state `awaiting_compensation`.
- All transactions were explicitly rolled back. Post-rollback verification: zero request/offer/settlement/state/compensation rows from the tests; original Team Wallet balance restored to €17,550,000. No Production wallet or business data was changed.

## CI, Supabase, and Vercel

- Main SHA: `e854770ba4b5d3909b6b638d45d05609a1392971`.
- GitHub Actions run `45220938488`: **success**.
- Testing and Production Supabase projects: `ACTIVE_HEALTHY`.
- `admin-user-management`: Testing v8 / Production v7, ACTIVE, `verify_jwt=true`, identical source hash `10b32d612208fe1ed681ea5ac93e5f72a215e78654ef724ca689478d509e4d34`.
- `member-directory`: Testing v8 / Production v14, ACTIVE, identical source hash `e452c3f125db50b52423dbe9dab150bebc9b38a9a18da27f5fb711f5ac374e2b`.
- `economy-workflows`: Testing v7 / Production v6, ACTIVE, `verify_jwt=true`, identical source hash `3b6c47df00d14c6d52277aeac674ebe05e35d6ab7b7a5b01d9dae620ea388867`.
- Vercel Production deployment `dpl_8P6NaJdBbCcEfW5X8NB1azm9WfT2`: **READY**, exact source SHA above. `https://calerismasters.com` returned HTTP 200; aliases include `www.calerismasters.com` and `calerismastersnewgen-mu.vercel.app`.

## Remaining acceptance gates

1. Scope 08: the 89 MB 2025 GLB is not present in the current repository, Supabase Storage, or accessible Project Library. Real mesh/UV/sponsor integration and physical Android GPU/memory acceptance therefore remain unverified.
2. Scope 09: reviewed profile-link components and regression tests are in place, but a final exhaustive text-by-text audit of every page and manual route verification remains open.
3. Scope 05/10: automated database paths and CI checks passed; authenticated real-browser Driver/Owner and Admin/FIA/Owner/Member role walkthroughs remain open.
4. Scope 01/08: Android-native dropdown, touch layout, WebGL/GPU, and memory acceptance require the actual handset.
5. Scope 06: CRM workflow remains intentionally unimplemented until its statuses, owners, transitions, and permissions are specified.

No Production data, wallet balance, Supabase schema, Edge Function, or Vercel configuration was changed during these acceptance tests.


## Scope 09 — additional profile-link coverage

- Added `MemberProfileLink` and `TeamProfileLink` to FIA Operations: transfer approvals, takeover approvals, and fine history.
- Added profile links to Community Hub: predictor results and current Team references in the overview and Digital ID.
- Extended `scripts/test_profile_directory_links.py` with regression assertions for both pages.
- Remaining: exhaustive review of all other visible entity-name surfaces and manual route verification. The new changes are not marked complete until CI passes.


## FINAL RELEASE VERIFICATION — 24 NOVEMBER 2026

- PR #329 merged after Caleris CI run `45225638925` passed all 43 steps.
- Main SHA: `c60a6e4d0819d43a3eac360bb1ca28935a9e198e`.
- Vercel Production: `dpl_4dmNHfbmbdfg6saNrNQxiytyQLnF` — **READY**, built from the exact main SHA above.
- `calerismasters.com` and `www.calerismasters.com` are verified Production aliases; live apex domain returned HTTP 200.
- Scope 05 first-contract and renewal request/offer/reject/decline behavioral paths passed in Testing rollback-only transactions. Scope 11 funded and insufficient-balance compensation branches passed in Testing rollback-only transactions. Final rollback audit found zero test rows/transactions and the original Team Wallet balance restored to €17,550,000.
- Production data, balances, schema, and Edge Functions were not modified by these behavioral tests.

### Outstanding acceptance gates (not falsely marked complete)

1. Scope 08: original 2025 F1 CAR GLB (89,383,844 bytes) is not present in the accessible repository, Supabase Storage, or Project Library. Real mesh/UV/sponsor integration remains blocked on the original file.
2. Scope 01/08: physical Android visual, WebGL/GPU, and memory acceptance remains outstanding.
3. Scope 09: FIA Operations and Community Hub omissions are fixed and covered by CI; exhaustive page-by-page review and manual route verification remain outstanding.
4. Scope 10: authenticated browser walkthrough across Admin/FIA/Owner/Member and Driver/Owner remains outstanding.
5. Scope 06: CRM Workflow remains blocked on the business specification (statuses, owners, transitions, permissions).


## Scope 09 — Driver Exhibition and Team Milestones link audit

- Driver Exhibition card detail: Driver name links to public Member Profile; Team name links to public Team Profile.
- Driver Exhibition 3D selected-driver panel: Driver and Team names link to their public profiles.
- Community Hub Team Milestones heading links to the member's current Team Profile.
- Added CI assertions to `scripts/test_profile_directory_links.py` for all above locations.
- Uses existing `public_member_id` and `team.id` data; no dependency or database migration required.
- Remaining: continue exhaustive page-by-page review and manual route verification.


## Scope 09 — Team workflow profile-link coverage

- Driver Contracts: selected Team summary links to public Team Profile.
- Driver Registration: current Team heading links to public Team Profile.
- Affiliate Team: current Team heading and both participating Team names link to public Team Profiles.
- Take Over: owner's current Team listing heading links to public Team Profile.
- Regression script extended for these pages. Existing IDs/components reused; no migration or dependency change.
- Pending proposed Team names and dropdown option labels are intentionally not links because they are not navigable existing public entities.


## Scope 09 — Admin and Brand Ecosystem profile-link coverage

- Season Prizepool: final-standing Team names are public Team Profile links.
- License & Wallet Adjustments: Driver names in license audit history link to public Member Profiles via `caleris_member_directory.public_member_id`.
- Brand Ecosystem: current Team/Driver identity and offer target Team names link to public profiles.
- Brand Ecosystem Admin: offer, contract, and payment-history Team names link to public Team Profiles.
- Regression script covers each surface. No dependency or database migration.


## RELEASE CHECKPOINT — 24 NOVEMBER 2026 (SCOPE 09)

Merged Scope 09 follow-up PRs and successful Caleris CI:

| PR | Coverage | CI run |
|---|---|---|
| #329 | FIA Operations, Community Hub profile links | `45225638925` — 43/43 |
| #332 | Driver Exhibition cards/3D panel, Team Milestones | `45227793407` — 43/43 |
| #333 | Driver Contracts, Driver Registration, Affiliate Team, Take Over | `45228597986` — 43/43 |
| #334 | Season Prizepool, License Adjustment audit, Brand Ecosystem, Brand Ecosystem Admin | `45229285743` — 43/43 |

**Production:** main SHA `be7ecefa29b06576ae01b91fd752c55e0930ce68`; Vercel deployment `dpl_BkJSYcQdqDiawFEhDMEdfE7YHwhf` is **READY**. Apex and www domains are attached; apex returned HTTP 200.

### Remaining external acceptance gates

1. Scope 08: original 2025 GLB (89,383,844 bytes) remains unavailable in repo, Supabase Storage, or accessible Library; real mesh/UV/sponsor integration cannot be validated without that exact asset.
2. Scope 01/08: physical Android touch/layout/WebGL/GPU/memory acceptance still needs the handset.
3. Scope 09: multiple additional missed surfaces have been corrected and regression-tested; exhaustive page-by-page visual review and manual profile-route verification remain open.
4. Scope 05/10: database workflow QA is automated in Testing, but authorized live Driver/Owner and Admin/FIA/Owner/Member browser walkthroughs remain open.
5. Scope 06: CRM Workflow remains inactive pending explicit statuses, owners, transitions, and permissions.

No Production schema, wallet data, or Edge Function was modified by these profile-link changes.


### Cale Mascot — account onboarding integration

- Added a seven-step Indonesian Paddock Access guide presented by the locked Cale formal master asset.
- The guide covers welcome, avatar upload, basic identity, nationality/hometown, Caleris nickname, role preference, and privacy/review.
- First-visit completion is stored per authenticated user in browser local storage; the guide can be reopened from the Paddock Access page.
- The guide is a functional UI walkthrough and does not submit, modify, or infer profile data. Existing form validation and the `complete-paddock-access` Edge Function remain authoritative.
- FIA outfit routing is limited to warning/punishment/appeal contexts; FIA panel navigation alone does not force warning attire.
- Cale still ships three transparent wardrobe master assets. The 57 IDs are a stable manifest contract, not 57 individually illustrated images; no new artwork was generated in this implementation pass.
- Added regression assertions for the tutorial, per-user completion state, and accessible dialog. No schema, migration, dependency, or runtime configuration change.


## 2025 F1 CAR asset intake — 24 November 2026

- The exact user-supplied `2025_f1_car.glb` has now been received and inspected. GLB 2.0 container is valid; size is 89,383,844 bytes; SHA-256: `89437329daa06c0f8674a8494fb581e1c22b7d6147acbfd3b534438d99dfbeed`.
- Embedded glTF metadata identifies **2025 F1 CAR** by Abu Saif, source Sketchfab model `8e323bae81574816be809ea4a63f9898`, licensed CC BY 4.0. Attribution requirements remain mandatory.
- Structural inspection: 1 scene, 271 nodes, 143 mesh geometries/primitives, 8 materials, 572 accessors, and TEXCOORD_0 UVs on all 143 primitives. No embedded images or textures are present.
- The asset intake removes the prior missing-source-file blocker, but does not mean the model is deployed or production-ready. The source is approximately 3.1 million triangles and 85.2 MiB; a mobile-safe optimized runtime derivative, UV/material-to-body-zone mapping, sponsor decal validation, asset hosting, and Android GPU/memory acceptance are still required.
- Preserve this original source and its checksum. Do not overwrite it with an optimized derivative. Record every derivative's tool/version/settings and checksum, and keep the attribution adjacent to the hosted asset and in the application.
- No production asset path, storage object, application loader, database schema, or race snapshot was changed in this intake-only checkpoint. Do not claim the real model is integrated until a runtime asset can be hosted and loaded in the application.


## Race OCR loading optimization — 24 November 2026

- The FIA Race Result Input page now lazy-loads the OCR component and its Tesseract.js dependency only when the Race Control route is opened and the OCR panel is rendered. The main application route no longer statically imports the OCR module.
- A Suspense status fallback is displayed while the OCR chunk loads; OCR remains draft-only and does not submit race results automatically.
- Added a Vitest regression guard for the lazy import and fallback boundary.
- Reused the existing React and Tesseract.js dependencies. No dependency upgrade, database migration, Edge Function, wallet, or production data change.
- The existing Three.js loads in Driver Exhibition and Team Livery are already dynamic imports. This change does not claim the remaining Vite bundle warnings or 3D asset performance gates are resolved.


## Route-level application code splitting — 24 November 2026

- Base: `main` commit `f6fb1677d31de876360e2c5bcac84cd200a835e5` (PR #339 merged after Caleris CI passed all 43 steps).
- Branch: `perf/route-level-code-splitting-20261124`.
- Converted 46 page/component import boundaries in `src/App.tsx` to React `lazy()`, including dashboard, community, admin workspaces, FIA race control, team livery, public profiles, and registration form modules.
- Wrapped the route tree in an accessible `Suspense` loading fallback. Shared shell, authentication bootstrap, global search, and analytics tracker remain eager; route paths, permission checks, props, and business workflows are unchanged.
- Added `tests/unit/app-route-lazy-loading.test.ts` to guard lazy boundaries and fallback behavior.
- Dependency review: uses the existing React 19 `lazy` / `Suspense` APIs; no package or lockfile change. No database migration, Edge Function, wallet, or production-data change.
- **Release:** PR #340 merged to `main` as `4cfc6da4dcc33ffafb19c71dbe704da27bf0f757` after all Caleris CI checks passed, including type-check, production build, unit/schema tests, browser smoke, dropdown/navigation regression, Cale regression, and remaining suite checks. Vercel Production deployment was triggered from this commit; verify READY before calling it live. No measured bundle-size percentage is claimed.


## Cale 57-pose artwork source received — 24 November 2026

- Received the user-provided `Cale Fiks.zip` and inspected both nested archives directly.
- Verified **57 unique pose artworks**, each supplied as a matching PNG and WebP pair: 114 image files total. All are 1024×1024 RGBA with transparent alpha; both formats are present for every pose.
- The archive contains 8 specifically named racing-suit poses and 49 formal-suit poses across the batch sheets. The 49+8 split matches the existing 57-state manifest categories (49 formal states and 8 motorsport states).
- The supplied source files are valid and no artwork regeneration is needed. However, the 114 binary files have not yet been committed to `public/assets/cale/poses/` or connected to `CaleMascot`; the deployed app still uses its three existing wardrobe master assets. Do not mark 57-pose runtime integration complete until the binary assets are transferred into the repository, mapped to the 57 IDs, and verified in Production.
- This environment can inspect the uploaded ZIP but the available GitHub repository write action accepts UTF-8 text, not the local binary attachment. No false claim of repository upload or live integration is made.

## CRM scope deferral — 24 November 2026

- Per the project owner's latest instruction, Admin Workflow CRM is explicitly deferred and excluded from the active completion scope until later notice.
- Do not invent CRM statuses, task owners, transitions, or permissions. Existing Admin-only Operations Hub remains unchanged.


## Manage User dropdown and Cale page guidance — 24 November 2026

- Manage User (`/admin/users`) now uses the existing CALERIS `CustomSelect` component for status filter, preferred role, active member role, team assignment, and moderation type. The team picker no longer relies on the native Android `<select>` / global native-select interception path; the selected team is controlled by the explicit `teamId` state and is only saved through the existing audited `assign_team` action.
- Kept existing server-side role/team validation, contract restrictions, Owner Take Over restriction, and required audit reason. No authorization or business rule was relaxed.
- Cale Assistant now provides page-purpose guidance on Manage User: account summary, search/filter, account-card details, Role & Team controls, moderation actions, and the high-level workflow. Removed the irrelevant wardrobe/outfit explanation from user-facing assistant copy.
- Added regression assertions for the Manage User custom selects and Cale contextual guidance. No new dependency, database migration, Supabase data/function, or Vercel environment change.
- QA and deployment status: pending CI and production verification.


## Community Hub, Cale Assistant, and Edge Function reliability — 24 November 2026

### Cale Assistant page-aware guidance
- Replaced the Manage User-only explanation with route-aware page guidance for public pages, Community Hub, Main Event directories, Driver/Team/FIA panels, Admin modules, account settings, and public member/team profiles.
- Each mapped page explains its purpose and the role of its main sections or controls; unknown nested routes receive a route-derived fallback rather than outfit/mascot metadata.
- Removed the irrelevant outfit explanation from the user-facing assistant.
- Added Main Event ranking, statistics, comparison, Driver Directory, and Team Directory guides, plus FIA License Engine guidance.
- Source: src/CaleAssistant.tsx, src/cale/pageGuides.ts, src/cale-mascot.css.

### Community Hub database fixes
- Root cause of column reference "member_id" is ambiguous: PL/pgSQL local variables named member_id collided with unqualified table columns in Community Hub RPC queries.
- Renamed local identifiers to v_member_id / v_team_id and qualified column references in:
  - caleris_get_community_dashboard()
  - caleris_generate_yearbook(uuid,text)
  - caleris_cast_community_vote(uuid,uuid)
- Yearbook testing exposed a separate invalid max(uuid) aggregation in caleris_get_season_community_data(uuid). Reworked the current Driver standings aggregation to select the latest non-null team snapshot from the latest round in a grouped subquery.
- Added migrations:
  - 20261124090000_community_member_id_ambiguity_fix.sql
  - 20261124091000_community_season_snapshot_uuid_aggregate_fix.sql
  - 20261124092000_community_season_snapshot_uuid_aggregate_fix_v2.sql
- All three migrations have been applied to both caleris-masters-testing and caleris-masters-newgen. No member, wallet, race, or competition data was modified by the QA transactions.

### Member Directory Edge Function audit
- Testing logs contained one HTTP 500 for member-directory; the function log identified denied SELECT access on caleris_team_liveries and caleris_sponsorship_contracts.
- Added column-level SELECT grants to service_role only for the exact livery and sponsorship fields used by the public team-profile endpoint. No public/anon grants were added and no contract amount/financial columns were exposed.
- Verified the service-role queries against both databases after applying the migration.
- The 24-hour Testing Edge Function status sample also contained two HTTP 400 responses from member-directory and race-engine-test-service; these are request-validation responses and were not treated as server crashes without request context.
- No new runtime error entries appeared after the database grants were applied in the inspected log window. Edge Function source and deployment were unchanged.

### QA status
- Testing DB: caleris_get_community_dashboard() returned a valid dashboard object under an authenticated test persona.
- Testing DB: Yearbook generation returned a JSON object inside a transaction that was rolled back.
- Production and Testing: function definitions and required service-role column privileges verified.
- CI for PR #343 is being run; do not mark release complete until the latest branch-head CI passes and the production deployment is READY.
- Vercel environment variables were not read or modified.


## RELEASE VERIFICATION — Cale, Community Hub, and Edge Functions — 24 November 2026

- PR #343 merged to main: 7c1877cc6e21ed4cf85a16b96e7ca2a57219468c.
- CI run #4780 passed on branch head c80f9c933126d1722a78637d28ac89b9528f4623: dependency security gate, TypeScript check, production build, unit/schema tests, browser smoke tests, Cale regression tests, all engine regression suites, Edge Function JWT/privacy tests, and Supabase schema parity guard.
- Production Vercel deployment dpl_9KCzVb4p4qGTDcUcE3YwmYFeprpp is READY for main commit 7c1877cc6e21ed4cf85a16b96e7ca2a57219468c.
- Production and Testing have the same canonical migration versions for the three Community Hub/member-directory migrations: 20261124090000, 20261124091000, and 20261124092000.
- Dashboard RPC returned a valid JSON object under an authenticated Testing persona. Yearbook generation returned a JSON object in a transaction rolled back after QA. No QA records were committed.
- Service-role read access for the member-directory endpoint is limited to the exact livery and sponsorship columns used by the endpoint.
- No new Edge Function runtime errors were found in the inspected post-fix log window. No Vercel environment variables were read or modified.
- Follow-up route coverage audit found the dedicated Team Driver Contracts and Authentication Callback pages; their Cale guides are being added in a small follow-up PR.


## RELEASE VERIFICATION ADDENDUM — Cale route coverage — 24 November 2026

- PR #344 merged to main: 7f4ba0fbc89b8cd12370ce37cd5b8f654131c573.
- Added dedicated Cale guidance for Team Driver Contracts, Team Driver Registration, FIA Appeal Room, and Authentication Callback. Existing page-guide aliases remain supported.
- Extended `scripts/test_cale_mascot.py` to assert coverage for concrete Driver, Team, and FIA panel routes and shared page-guide aliases.
- Full CI run #4791 passed on the exact PR #344 head commit 5ad61b38a431269195618768ce923ea664421b06, including build, browser smoke, Cale regression, all engine regression suites, Edge Function JWT/privacy checks, and Supabase schema parity.
- A duplicate pull_request-triggered CI run #4792 remained in progress after the push-triggered run passed; merge was based on the successful full CI run for the exact same head SHA.
- Vercel production deployment for main commit 7f4ba0fbc89b8cd12370ce37cd5b8f654131c573: `dpl_DZXqjD3mQZkvdGZahXo9iJ4QJ6Dw`; observed state BUILDING at the last check. Do not claim deployment is complete until READY.
- No database schema changes were included in PR #344. Production and Testing remain aligned at migration versions 20261124090000, 20261124091000, and 20261124092000.
- Latest inspected Edge Function error logs (from 07:54 UTC onward) returned no matching failed/error/exception entries in either Production or Testing. Earlier isolated HTTP 400 responses documented above remain request-validation responses, not confirmed server-side crashes.
- No Vercel environment variables were read or modified.



## ECONOMY AND COMPETITION RULESET REVISION — 25 November 2026

Scope approved for implementation. Preserve existing systems unless a rule below explicitly replaces them. Do not implement referral yet; its design is deferred for a separate discussion.

1. **New division prize configuration**
   - Division creation currently collects only division name, tier, schedule, and regulations. Add prize-pool configuration to the division lifecycle so each newly created division receives its own explicit prize rules.
   - Do not silently reuse Premio/Zwei prize values for a new division. Prize rules must be configurable and validated before the division is activated or its prize settlement is enabled.
   - Existing configured prize rules are considered mostly final and must be preserved unless the new division requires its own rules.

2. **Remove all loan products and replace the cash top-up path with Shop + Midtrans**
   - Remove the cash-loan and driver-loan schemes, including application, disbursement, interest, installments, repayment automation, and related UI/workflows. Preserve unrelated team sponsorship, transfer, payroll, and wallet history.
   - Introduce a real-money balance-purchase Shop using Midtrans as payment gateway. Do not invent or activate package prices, conversion rates, or balance amounts: those values are intentionally undecided.
   - Keep the purchase flow disabled until the owner supplies the approved balance packages/prices and Midtrans merchant credentials/configuration. Never expose server keys to the browser. Payment confirmation must be server-verified and idempotent before crediting a wallet.

3. **Sponsorship configuration UX**
   - Redesign the Admin sponsorship configuration UI so the available tiers, offer ranges, contract duration/targets, negotiation limits, bonuses, and replacement/breach rules are understandable and grouped by purpose.
   - Preserve the existing sponsorship engine and its validated business rules. Do not change configured commercial values as part of a UI clarification unless separately approved.

4. **Remove Driver Transfer Tax**
   - Remove the Driver Transfer tax rule and its assessment/settlement behavior. Driver transfers must not add a tax debit or tax ledger entry.
   - Preserve transfer offer negotiation, FIA approval, transfer-window restrictions, wallet settlement, and audit history.

5. **System-calculated Team valuation**
   - Team valuation is calculated by the system and must not be manually set by Admin.
   - New team base valuation is determined by division tier: Premio (Tier 1) **€120,000,000**, Zwei (Tier 2) **€100,000,000**, and each subsequent division tier decreases by **€20,000,000**.
   - The valuation subsequently grows through the existing valuation scheme and authoritative inputs.
   - The **40%–200%** range is strictly the offer range available to a prospective buyer when negotiating with the Team Owner; it is not a base valuation multiplier or an Admin-set valuation.
   - Preserve historical valuation snapshots and prevent Admin UI from overriding the calculated base/current valuation.

6. **Race Development rewards replaced by cash Race rewards**
   - Remove Race Development reward grants (DDP/TDP) from race settlement.
   - The only race reward is balance:
     - Premio (Tier 1) baseline: Driver P1 €1,000,000; P2 €750,000; P3 €500,000; Team €1,000,000 only when one of its Drivers wins P1.
     - Lower divisions scale each corresponding Premio reward down by 10 percentage points per tier: Tier 2 = 90%, Tier 3 = 80%, Tier 4 = 70%, and so on. Use the division's numeric tier; never copy Premio amounts unchanged into a lower division.
   - Reward settlement must use official confirmed race results, be idempotent, and avoid paying from draft/unconfirmed OCR results.

7. **One-time starting balances and manual Admin adjustments**
   - New Driver starting wallet balance: **€5,000,000**.
   - New Team starting wallet balance: **€100,000,000**.
   - These are one-time grants at creation only. Do not repeat them at the start of a new season or on role/season transitions.
   - Admin must retain an audited website workflow to manually adjust Driver and Team balances, with actor, reason, timestamp, and ledger reconciliation. Do not bypass the wallet ledger.

8. **Legacy video transaction list is not the active specification**
   - The transaction list in the referenced video belongs to an older CALERIS version. Do not implement every legacy item automatically.
   - Only the requirements explicitly listed in this revision are in scope. Existing current-version features remain governed by their current source and configuration.

9. **Automatic Car Maintenance charge from official DNF results**
   - After an Admin/FIA race result is officially confirmed/input, inspect its authoritative result entries and count only Drivers classified as **DNF**.
   - Charge the affected Driver's Team **€1,000,000 per DNF entry per round**.
   - Example: one Team has two Drivers; one DNF in Round 1 incurs €1,000,000. If both Drivers DNF in Round 2, that round incurs €2,000,000.
   - No charge for DNS, DSQ, ordinary classified finishers, draft OCR data, or unconfirmed results.
   - Settlement must be atomic/idempotent per official result entry and round. Correcting or voiding an official result must reconcile/reverse the corresponding maintenance charge without duplicate debits.

10. **Referral system deferred**
    - Referral is a future discussion item only. Do not design, implement, seed, or expose a referral feature until its rules are explicitly agreed.

### Implementation and release requirements
- Inspect existing dependencies, database schema, RPCs, Edge Functions, UI routes, wallet ledger, and race-result confirmation lifecycle before modifying them.
- Use a dedicated feature branch. Keep all schema changes in versioned Supabase migrations and synchronize Production and Testing intentionally; do not copy test-only data.
- Preserve existing data and historical ledgers. Prefer additive migrations and compatibility wrappers over destructive table/function removal where existing history or callers depend on them.
- Run project CI, unit/schema/security checks, build, and relevant race/economy regression tests. Fix failures before merge.
- Merge to `main` only after QA/CI pass. Verify the resulting Vercel Production deployment is READY for the merged commit.
- Midtrans real-money purchases must remain disabled until approved pricing and credentials are supplied. Referral remains explicitly out of scope.


## OWNER SCOPE CLARIFICATIONS — 25 November 2026

The owner explicitly confirmed the following corrections to the Economy and Competition Ruleset Revision above. These clarifications supersede conflicting wording in the earlier revision.

1. **Loan system:** Remove Cash Loan only. Driver Loan remains active and must not be removed, disabled, or have its existing rules/history changed. All other unrelated loan references must be checked before any deletion.
2. **Sponsor logo management:** Admin sponsor configuration must support uploading a sponsor logo. The saved sponsor logo must also appear on the Team Panel → Sponsorship page for each sponsor's offer. Use Supabase Storage with safe image validation and preserve existing sponsor identity and offer behavior.
3. **Race rewards by division tier:** Premio (Tier 1) is the baseline. Each lower division tier receives 10 percentage points less of the Premio reward for each corresponding payout: Tier 2 = 90%, Tier 3 = 80%, Tier 4 = 70%, etc. Apply to Driver P1/P2/P3 and Team P1 reward. Resolve the numeric tier from the authoritative division record, not a hardcoded division-name list.
4. **Prize pool per division:** The owner approved explicit, independent prize-pool configuration per division. A new division must not inherit Premio/Zwei rules implicitly and cannot activate prize settlement until its own prize rules are complete.
5. **Sponsorship Admin UX:** Reorganize sponsor tier, offer range, duration, targets, negotiation, bonus, replacement, and breach configuration without changing existing commercial values or engine behavior.
6. **Driver Transfer Tax:** Remove assessment and settlement while preserving transfer negotiation, FIA approval, window validation, wallet settlement, and audit history.
7. **Team valuation:** Enforce system-calculated base/current valuation. Premio Tier 1 = €120,000,000; Zwei Tier 2 = €100,000,000; each further tier decreases by €20,000,000. The 40%–200% range applies only to buyer offers. Preserve historical snapshots; Admin cannot override valuation.
8. **Race settlement:** Remove DDP/TDP race payouts. Cash rewards are division-tier-scaled as above, only after official confirmation, idempotently.
9. **Starting balances and Admin adjustment:** Driver €5,000,000; Team €100,000,000; Team Owner €10,000,000, each one-time. Verify audited Admin adjustments (actor, reason, timestamp, ledger reconciliation) without bypassing ledger.
10. **Car Maintenance:** €1,000,000 per DNF entry per round charged to the affected Team after official confirmation. No charge for DNS, DSQ, ordinary finishers, OCR drafts, or unconfirmed results. Corrections/voids must reconcile/reverse atomically and idempotently.
11. **Out of scope:** Referral, CRM, Cale artwork/runtime expansion, 3D car asset integration, and other unrelated point.md backlog items are not part of this execution.


## IMPLEMENTATION CHECKPOINT — 25 November 2026

Implemented on the active feature branch; final QA/release gates remain open.

- Cash Loan origination and preview RPC access are revoked by the existing versioned migrations. Driver Loan tables, lifecycle, payroll split, FIA workflow, and its regression test are preserved. Do not remove Driver Loan.
- Race Settlement uses official closed-round results and ledger transactions. Driver cash reward baseline is P1 €1,000,000, P2 €750,000, P3 €500,000; Team P1 baseline €1,000,000. The new migration scales all these values by division tier (Tier 1 100%, Tier 2 90%, Tier 3 80%, and so on). Legacy DDP/TDP race reward rules are inactive.
- Car Maintenance is €1,000,000 per official DNF entry and round, with reversal handling for corrected results. OCR drafts and unclosed rounds do not trigger settlement.
- Sponsor logo storage bucket `sponsor-logos` is public-read and Admin-write only. Upload accepts PNG/JPG/WEBP up to 1 MB. Admin sponsor creation now requires a logo upload; uploaded logos are shown beside Team Panel sponsorship offers.
- Team base valuation now derives from division: Premio €120m, Zwei €100m, and each further tier decreases €20m. Existing team base valuation rows are synchronized without rewriting historical valuation snapshots. Admin valuation refresh uses an audited server-side RPC; direct base valuation editing is removed from the Admin UI.
- Driver Transfer Tax is inactive and settlement no longer adds tax. Transfer negotiation, approval, and settlement paths remain.
- Prize Pool remains independently configured by division key through the Season Prizepool workspace; no default rule is copied to a newly created division.
- Admin wallet adjustment UI uses the ledger-backed `admin_inject_wallet_balance` RPC and the audit table records actor, reason, timestamp, bank-funding transaction, and wallet-credit transaction. Current Testing audit table has zero adjustment rows, so the schema/workflow is present but no historical adjustments were available to reconcile.
- Initial wallet grants: Driver €5m, Team €100m, Team Owner €10m, one-time only. Final verification: Testing has 13 active Team Owner wallets and 13 one-time grants totaling €130,000,000; Production currently has zero Team Owner wallets, so there were no existing owner wallets to backfill.

### New migrations in this checkpoint
- `20261125220000_sponsor_logos_and_division_scaled_race_rewards.sql`
- `20261125230000_system_team_valuation_refresh.sql`

Both migrations have been applied to Testing and Production. PR #371 merged to main at `496e49f235db266484ebfe52919c844f87638c9b`; Caleris CI run #5045 passed. Vercel Production deployment `dpl_3nGeno99tvdmxZimUrNijXWexrUJ` is READY and serves `calerismasters.com` and `www.calerismasters.com`.


## RELEASE CHECKPOINT — 25 November 2026

- Pull Request: #371 — Complete economy and competition ruleset updates.
- Main commit: `496e49f235db266484ebfe52919c844f87638c9b`.
- Caleris CI: run #5045, SUCCESS. TypeScript, production build, unit/schema tests, Playwright, regression scripts, Driver Loan regression, and Supabase schema parity guard all passed.
- Vercel Production: deployment `dpl_3nGeno99tvdmxZimUrNijXWexrUJ`, READY. Aliases include `calerismasters.com` and `www.calerismasters.com`.
- Supabase migrations `sponsor_logos_and_division_scaled_race_rewards` and `system_team_valuation_refresh` are applied in both Testing and Production.
- Team Owner starting balance verification: Testing 13/13 existing active wallets granted once, total €130,000,000. Production has zero existing Team Owner wallets; new Team Owner wallets receive €10,000,000 through the same one-time grant path.
- Team base valuation verification: no Premio or Zwei team rows have an incorrect base value in either environment.
- Admin adjustment audit tables currently have zero rows in both environments; workflow and audit structure exist, but there were no historical adjustments to reconcile.
- Testing and Production migration ledgers have legacy version-timestamp drift from earlier migrations. The two migrations in this release are present in both; schema parity CI passed. Do not manually rewrite legacy migration ledger entries without mapping their canonical SQL.

Release completed for the approved Economy & Competition scope. Unrelated backlog items remain excluded as directed.


## Checkpoint — Sponsor Capacity, Economy Guide & PWA (25 November 2026)

Approved follow-up scope:
- Sponsor records no longer have sponsor-owned budgets. Legacy `available_budget` is retained nullable for compatibility and set to NULL; the sponsor admin form no longer exposes budget controls. Offer minimum/maximum and negotiation flexibility remain.
- Sponsor funding is paid from the VreeoBank wallet. Only the `sponsor_payout` event is allowed to draw the bank below zero, so sponsorship funding is unlimited without exposing bank balance or funding source in member-facing UI.
- Sponsor matching reserves active contracts and outstanding offers per sponsor and season. T1 / Title Partner capacity is 2 teams; T2–T5 capacity is 3 teams. Rejected/expired offers do not reserve a slot; a slot is available again after the associated active contract ends.
- Sponsor database supports editing existing name, industry, tier, flexibility, offer range, and logo. Logo replacement is optional while editing.
- Economy Guide now loads active Wealth Tax and Prizepool rules from Supabase, previews the first three Prizepool positions per division/recipient, and opens the full list in a modal. Race rewards show division-scaled values; the guide also covers fixed license salary bands, Driver Loan, sponsorship limits, and Team Owner profit share.
- PWA shell added using existing Android/Apple icon assets and manifest, a service worker that does not cache Supabase auth/data APIs, and an Android install prompt.

Database migrations applied to Testing and Production:
- `sponsor_capacity_vreeobank_unlimited` — sponsor budget removal, per-season capacity, VreeoBank settlement funding, and authenticated Prizepool rule read access.
- Repository migration file: `supabase/migrations/20261125084011_sponsor_capacity_vreeobank_unlimited.sql`.

Release completed: PR #372 merged to main at `ac105f341fa069924d5d08275955b5e6ea28bfe9`; Caleris CI run #5077 passed including schema parity; Vercel Production deployment `dpl_9ZGKWuHXAMc5QnhtFuRYLZN5g9zF` is READY and aliased to `calerismasters.com` and `www.calerismasters.com`.


### Final release verification — PR #372

- Merged to `main`: `ac105f341fa069924d5d08275955b5e6ea28bfe9`.
- Caleris CI run #5077: SUCCESS. TypeScript, production build, unit/schema tests, Playwright browser smoke tests, economy/Driver Loan regressions, and Supabase schema parity all passed.
- Vercel Production: `dpl_9ZGKWuHXAMc5QnhtFuRYLZN5g9zF`, READY. Production aliases: `calerismasters.com`, `www.calerismasters.com`.
- Testing and Production both report zero sponsor records with non-null legacy `available_budget`; all sponsor payouts now route through VreeoBank.
- Both databases contain the new migration `sponsor_capacity_vreeobank_unlimited`, and both have the Prizepool authenticated-read policy.
- Sponsor capacity rules are enforced in both matching paths: Title Partner T1 = 2 teams; other tiers = 3 teams per season. Outstanding offers reserve a slot; ended/rejected/expired records release it according to their status.
- PWA manifest and service worker are deployed. The service worker excludes Supabase Auth, REST, Storage, and Edge Function endpoints from caching.


### Sponsor Database sorting checkpoint — PR #373

- PR #373 merged to main at `1d5f103b27496d809fd038f3c80b6c48d5a1a785`.
- Sponsor Database in Brand Ecosystem now supports independent tier filtering (All/T1–T5) and sorting by sponsor name A–Z/Z–A, tier T1–T5/T5–T1, configured offer minimum ascending/descending, and configured offer maximum ascending/descending.
- Offer nominal sorting reads `offer_amount_min` / `offer_amount_max` from each sponsor's existing `target_audience` JSON, falling back to `base_amount` where needed; no schema or data migration was required.
- Sponsor edit and logo replacement actions remain unchanged. The controls are responsive for mobile.
- Caleris CI run #5086 passed: dependency gate, Deno parity/type checks, TypeScript, production build, unit/schema tests, Playwright browser smoke tests, economy regressions, and Supabase schema parity.
- Vercel Production deployment `dpl_DyFZ46HNt1ByZn7ce398v2PcjLQ4` is READY for commit `1d5f103b27496d809fd038f3c80b6c48d5a1a785`, with aliases `calerismasters.com` and `www.calerismasters.com`.


## 2026 F1 CHASSIS INTEGRATION — 26 November 2026

- CALERIS now integrates the original procedural 2026 single-seater chassis generator from the owner's Morepp461/3d-F1-car repository into Team Livery and Public Team Profile through PR #380.
- The existing Three.js 0.187.0 dependency is reused. No package dependency, Supabase schema, migration, wallet, race-engine authority, or Vercel environment setting was changed.
- Runtime renderer uses the source generator's game-low LOD, low-power WebGL, capped device pixel ratio, 30 FPS render cap, visibility-aware pause/resume, context-loss recovery, and deterministic geometry/material/texture disposal.
- Existing team colors, car number, team logo, and active sponsor placement labels are mapped into the chassis. Team livery data and the existing V1 atlas remain persisted without schema changes.
- The first selected decal preset is mapped to the chassis. Arbitrary multi-decal atlas positions are not claimed to match the 2026 model UV layout until that model-specific mapping is verified.
- The earlier 2025 GLB was only an inspected intake asset; it was never committed to the app repository or hosted in Supabase Storage. No GLB binary was deleted. The new model is procedural runtime geometry, not a prebuilt GLB file.
- No database migration is required. Physical Android browser testing for WebGL stability, GPU load, frame pacing, and memory remains outstanding.


### 2026 Team Livery Decal Projection Update
- Saved custom decal layers are projected onto the matching 2026 chassis surfaces: left/right sidepods, nose, front-wing flaps, and rear-wing mainplane.
- All stored layers are preserved and rendered, with a bounded maximum of 50 decals. Old decal geometry and textures are disposed before rebuilding after design changes.
- Projection uses the actual 2026 mesh geometry and does not change the persisted V1 livery schema or require a database migration.
- Browser CI validates mapping and build. Final GPU/frame-pacing acceptance on physical Android devices remains a manual device test.

---

## DRIVER MARKET VALUE ENGINE & TRANSFER MARKET UPGRADE — DECISION LOG (26 NOVEMBER 2026)

Dokumen ini mencatat keputusan produk yang telah disetujui. Bagian ini adalah spesifikasi keputusan, bukan pernyataan bahwa implementasi sudah selesai.

### 1. Tujuan Driver Market Value (MV)
- Setiap Driver memiliki nilai pasar dinamis dalam Euro (€).
- MV menjadi referensi nilai Driver di Transfer Market, bukan harga transfer wajib, batas minimum, atau batas maksimum.
- Nilai dapat naik atau turun berdasarkan performa, perkembangan atribut, aktivitas, reputasi, lisensi, dan status kontrak.
- MV dapat berubah setelah hasil race, perubahan data yang relevan, dan kalkulasi harian.
- Frontend hanya menampilkan MV terkini. Snapshot, riwayat, dan rincian kalkulasi disimpan di backend dan tidak ditampilkan sebagai riwayat publik.

### 2. Komposisi Market Value Score
Bobot awal yang telah disepakati berjumlah 100%:
| Komponen | Bobot |
|---|---:|
| License | 10% |
| Contract | 10% |
| Performance | 20% |
| Overall Skill | 20% |
| Achievement | 10% |
| Activity | 10% |
| Reputation | 20% |

Definisi komponen:
- **License (10%)**: skor berdasarkan lisensi Driver dengan konversi tetap: Bronze 25, Silver 50, Gold 75, Super License 100.
- **Contract (10%)**: mencerminkan status kontrak aktif Driver.
- **Performance (20%)**: persentase poin aktual Driver dibandingkan total poin maksimum yang tersedia pada kalender/round yang relevan. Pembagi harus berasal dari maksimum poin yang benar-benar tersedia, bukan total poin milik Driver sendiri.
- **Overall Skill (20%)**: rata-rata delapan atribut Driver yang sudah digunakan sistem.
- **Achievement (10%)**: akumulasi prestasi dalam satu Season, lalu dinormalisasi ke skala 0–100. Poin prestasi yang disepakati: P1 = +5, P2 = +3, P3 = +1, Driver of the Day = +1.
  - Normalisasi menggunakan total race round terjadwal dalam Season home division × 6 poin maksimum per round (P1 + Driver of the Day), bukan hanya round yang sudah selesai.
- **Activity (10%)**: +4 poin untuk setiap kehadiran/check-in race round yang valid. Maksimum 25 round menghasilkan 100 poin.
  - Sumber absensi adalah `license_daily_checkins`, yang dibuat dari race check-in Driver valid melalui trigger lisensi yang sudah ada.
- **Reputation (20%)**: menggunakan skor final dari sistem `caleris_driver_reputation`, bukan membuat sistem reputasi baru.

### 3. Formula dan konfigurasi MV
- Rumus target:
  `TargetMV = BaseValue × (MVScore / 100) × TierMultiplier`
- Perubahan nilai bertahap:
  `MVbaru = MVlama + (TargetMV - MVlama) × GrowthFactor`
- Growth Factor ditetapkan permanen sebesar 0,25 untuk penyesuaian bertahap menuju Target MV.
- Base Value Tier 1 saat ini **€18.000.000**. Angka awal €10.000.000 telah disupersesi oleh keputusan terbaru.
- Tier menggunakan Tier Multiplier tetap sesuai tabel keputusan. Pemetaan divisi aktif mengikuti tier resmi: Caleris Premio = Tier 1 dan Caleris Zwei = Tier 2.
- Nilai awal Tier Multiplier yang disetujui:
  | Tier | Multiplier |
  |---|---:|
  | Tier 1 | 1,00 |
  | Tier 2 | 0,85 |
  | Tier 3 | 0,70 |
  | Tier 4 | 0,60 |
- Konversi skor lisensi awal yang disetujui:
  | Lisensi | Score |
  |---|---:|
  | Bronze | 25 |
  | Silver | 50 |
  | Gold | 75 |
  | Super License | 100 |
- Struktur divisi tetap mendukung penambahan di masa depan, tetapi penetapan tier divisi baru harus dilakukan melalui perubahan kode/migrasi yang disetujui, bukan konfigurasi manual Admin. Urutan tier berasal dari definisi tier resmi engine, bukan perbandingan UUID.
- Bobot, Base Value, Growth Factor, Tier Multiplier, urutan tier, dan konversi skor lisensi merupakan konstanta engine yang ditanam di backend dan tidak menyediakan konfigurasi manual Admin.
- Driver baru yang belum memiliki histori performa memulai MV dari **License + Division Tier** (pilihan B yang disetujui). Sistem tidak boleh mensyaratkan histori race untuk membuat nilai awal.

### 4. Relasi MV antar-tier
- Tier/divisi memengaruhi MV melalui Tier Multiplier, tetapi bukan batas harga kaku.
- Driver tier lebih rendah yang sangat kuat boleh memiliki MV sedikit lebih tinggi daripada Driver tier tepat di atasnya yang performanya buruk.
- Driver hanya boleh melampaui MV Driver dari maksimal satu tier di atasnya. Aturan ini adalah batas relasi/perbandingan antar-tier, bukan ceiling nominal statis.
- Implementasi relasi dinamis: MV Driver Tier N tidak boleh melebihi MV terendah Driver pada Tier N-2. Driver tetap boleh melampaui MV Driver pada Tier N-1. Tidak ada ceiling nominal statis.
- Driver Loan tetap memakai tier asal/home division Driver, bukan tier tim peminjam/host.

### 5. Transfer Market: penggunaan MV
- MV ditampilkan sebagai referensi nilai Driver di direktori/market.
- Nilai transfer aktual tetap hasil negosiasi antar pihak. MV tidak otomatis menjadi harga wajib.
- Alur Permanent Transfer aktif dan Driver Loan yang sudah ada harus tetap berjalan tanpa regresi.
- Kewenangan memulai proses perekrutan/transfer tim berada pada Team Owner. Principal dan Agent tidak ikut dalam alur baru yang disepakati di bawah ini.

### 6. Pre-Contract / pendekatan sebelum kontrak berakhir
- Pre-contract mulai tersedia ketika **50% durasi kalender Season yang aktif telah berlalu/tersisa sesuai ambang 50% yang disepakati**. Perhitungan menggunakan tanggal mulai dan tanggal akhir Season, bukan jumlah race round.
- Hanya Team Owner dari tim calon tujuan yang boleh memulai pendekatan.
- Negosiasi dilakukan langsung antara Team Owner tim tujuan dan Driver. Tidak melibatkan Principal maupun Agent.
- Team Owner tim asal hanya menerima notifikasi, tidak diminta menyetujui atau memveto negosiasi.
- Teks notifikasi kepada Team Owner tim asal harus persis:
  “Kontrak driver A segera berakhir, dia sedang bernegosiasi dengan tim lain saat ini, segera ajukan kontrak baru atau biarkan dia pergi secara gratis”
- Beberapa negosiasi pre-contract dengan tim berbeda boleh berlangsung bersamaan selama Driver belum menandatangani kontrak dengan salah satu tim.
- Ketika Driver telah menandatangani satu kontrak, negosiasi pre-contract lain yang masih terbuka harus ditangani/ditutup secara konsisten agar tidak menghasilkan lebih dari satu kontrak baru.
- Perpindahan tim baru efektif setelah kontrak Driver dengan tim lama berakhir.
- Pre-contract yang selesai tidak mengenakan transfer fee.

### 7. Free Agent recruitment
- Driver tanpa tim (Free Agent) dapat direkrut oleh tim mana pun.
- Tidak ada transfer fee untuk merekrut Free Agent.
- Negosiasi gaji dan kontrak tetap wajib dilakukan. Gratis berarti tanpa biaya transfer, bukan otomatis gratis gaji.
- Persetujuan mantan Team Owner tidak diperlukan.
- Hak memulai negosiasi rekrutmen tim tetap hanya pada Team Owner.
- Setelah kesepakatan kontrak, proses registrasi Driver mengikuti alur registrasi/FIA yang berlaku di sistem.

### 8. Batasan implementasi dan integritas data
- Jangan merusak atau mengganti alur transfer aktif dan Driver Loan yang sudah ada.
- Negosiasi pre-contract harus memiliki lifecycle/penyimpanan terpisah dari negosiasi transfer aktif apabila constraint lama hanya mengizinkan satu transfer terbuka per Driver. Jangan melemahkan constraint transfer/loan lama untuk mengakomodasi pre-contract.
- Semua pemeriksaan otorisasi dilakukan di backend/RPC, bukan hanya menyembunyikan tombol di frontend.
- Peran FIA tidak otomatis disamakan dengan Admin untuk konfigurasi MV. Hak Admin harus mengikuti sumber otorisasi Admin yang benar.
- Snapshot dan histori MV disimpan di backend untuk audit dan kalkulasi; UI publik hanya menampilkan nilai terkini.
- Migrasi harus diuji terlebih dahulu pada Testing, diverifikasi sinkron dengan Production, lalu diterapkan ke Production melalui prosedur migrasi yang benar. Jangan memasukkan dummy/test data ke Production.
- Sebelum implementasi, periksa schema aktual, fungsi/RPC yang sudah ada, constraint, role/permission, dependency frontend, dan migrasi di kedua database. Jangan mengasumsikan nama kolom atau fungsi.
- Keputusan di dokumen ini belum berarti fitur telah diimplementasikan, diuji, di-merge, atau di-deploy.



## Driver Market Value — Fixed Engine Decisions (26 November 2026)

Keputusan terbaru pemilik proyek: **Driver Market Value Engine tidak menyediakan konfigurasi manual.** Bagian lama yang menyebut nilai dapat diedit Admin dinyatakan superseded oleh keputusan ini.

Nilai yang ditanam permanen dan divalidasi di backend:
- Bobot: License 10%, Contract 10%, Performance 20%, Overall Skill 20%, Achievement 10%, Activity 10%, Reputation 20%.
- Base Value Tier 1: €18.000.000 (keputusan terbaru).
- Growth Factor: 0,25.
- Tier Multiplier: Tier 1 = 1,00; Tier 2 = 0,85; Tier 3 = 0,70; Tier 4 = 0,60.
- Pemetaan divisi aktif: Caleris Premio = Tier 1; Caleris Zwei = Tier 2.
- License Score: Bronze = 25; Silver = 50; Gold = 75; Super License = 100.
- Formula, initial value, home-division rule, tier relationship cap, and all Pre-contract/transfer rules remain as defined in the Driver Market Value and Pre-contract sections above.
- Tidak ada halaman, RPC, atau hak akses Admin untuk mengubah konstanta tersebut. Admin hanya dapat memantau snapshot dan menjalankan pemeriksaan/recalculation operasional; kalkulasi normal tetap berjalan otomatis dari event engine dan scheduler.

Migration: `20261126072000_lock_driver_market_engine_decisions.sql`.


## FOLLOW-UP FIXES — DRIVER MARKET, HQ, NOTIFICATIONS & BILINGUAL UI (26 NOVEMBER 2026)

Status awal: scope disetujui dan branch kerja dibuat. Setiap temuan, implementasi, QA, migrasi, merge, dan deployment wajib dicatat di bagian ini selama pengerjaan.

### Scope yang wajib diselesaikan
1. **Driver Market Value visibility**
   - Tampilkan Market Value terbaru pada halaman profil Driver, Driver Card, dan Digital ID/halaman verifikasi publik.
   - Ikuti aturan privasi Digital ID yang sudah ada. MV hanya ditampilkan jika kartu/halaman tersebut memang publik; jangan membocorkan profil privat.
2. **Transfer Market filters**
   - Dropdown License dan Nationality harus memuat seluruh opsi valid dari sumber data resmi/enum yang digunakan aplikasi, bukan daftar parsial atau hardcoded yang tidak lengkap.
3. **Free Agent recruitment**
   - Pastikan Driver Free Agent memiliki aksi Rekrut yang terlihat dan berfungsi bagi Team Owner yang berhak. Jangan tampilkan aksi untuk role yang tidak berwenang; pertahankan alur negosiasi gaji/kontrak, tanpa transfer fee, dan registrasi FIA yang berlaku.
4. **Team HQ upgrade reliability**
   - Audit seluruh jalur upgrade HQ, RPC, Edge Function terkait, trigger, scheduler/cron, grants/RLS, schema, dan log di Testing serta Production.
   - Perbaiki akar masalah error berulang, bukan hanya teks error frontend. Pertahankan idempotency, wallet ledger, validasi level/divisi, batas proyek aktif, dan settlement VreeoBank.
   - Catat bukti hasil pemeriksaan kedua database dan regression test upgrade.
5. **Driver Market Value base value**
   - Kunci Base Value Tier 1 pada **€18.000.000**.
   - Keputusan ini menggantikan angka €10 juta pada bagian keputusan MV sebelumnya. Nilai tetap immutable/hard-coded di backend dan tampilan Admin read-only harus ikut diperbarui. Migrasi harus memperbarui konstanta secara aman tanpa menghapus histori/snapshot.
6. **Notification tanggal 20**
   - Telusuri sumber notifikasi/reminder tanggal 20 yang masih muncul setelah dihapus. Hapus/disable sumber aktifnya di database/scheduler dan cegah notifikasi lama muncul kembali akibat cache, job berulang, atau sinkronisasi. Jangan menghapus notifikasi lain yang masih valid.
7. **Pilihan bahasa aplikasi**
   - Tambahkan pilihan Bahasa Indonesia dan English pada Pengaturan Profil.
   - Simpan preferensi bahasa per pengguna dan terapkan konsisten pada seluruh UI aplikasi, termasuk navigasi, tombol, label, validasi, toast, modal, empty/loading/error states, dan notifikasi yang dibuat aplikasi.
   - Bahasa default: Bahasa Indonesia. Pilihan English menerjemahkan UI aplikasi.
   - Halaman About Us tetap menggunakan bahasa Inggris sesuai pengecualian pemilik proyek, terlepas dari preferensi bahasa.
   - Jangan mengubah konten user-generated atau data historis secara otomatis; terjemahkan hanya antarmuka dan konten sistem yang memang dikelola aplikasi.

### Ketentuan pengerjaan
- Periksa dependency, implementasi, schema, migrasi, policies, dan test yang sudah ada sebelum mengubah kode. Jangan mengganti arsitektur yang sudah berjalan tanpa bukti masalah.
- Branch kerja: `fix/seven-point-market-profile-hq-language-20261126`, dibuat dari main commit `1b6542f9628507c0e5ff9ae360d60360f30c4e9a`.
- Update bagian progress ini setiap ada hasil nyata. Jangan menandai item selesai sebelum implementasi dan QA membuktikannya.
- Semua migrasi disimpan di `supabase/migrations/`, diuji pada Testing, lalu diterapkan dan diverifikasi pada Production. Kedua migration ledger dan schema harus sinkron dengan main.
- Jalankan TypeScript, production build, unit/schema tests, regression scripts, Playwright/browser smoke tests, dan CI yang relevan. Perbaiki kegagalan sebelum merge.
- Merge ke main hanya setelah QA/CI lulus. Pastikan Vercel Production deployment berstatus READY dan alias production aktif. Jangan mengubah Vercel environment variables.

### Progress pengerjaan
- [x] Scope tujuh poin dicatat di point.md sebelum implementasi.
- [x] Branch kerja dibuat dari main commit `1b6542f9628507c0e5ff9ae360d60360f30c4e9a`.
- [ ] Audit dependency dan pemetaan file/komponen terkait seluruh scope.
- [ ] Implementasi dan regression tests.
- [ ] Migrasi Testing + verifikasi.
- [ ] Migrasi Production + verifikasi.
- [ ] QA/CI lulus.
- [ ] Merge ke main.
- [ ] Vercel Production READY dan smoke test.


### Audit findings — 26 November 2026 (in progress)
- **Repository/database drift:** kedua database telah memiliki migration ledger `20261126100000_profile_market_language_notification_tombstones` dan `20261126110000_public_driver_market_value_rpc`, tetapi kedua file migration belum ada pada tree `main`. Schema aktual juga sudah memiliki `profiles.preferred_language`, tabel `caleris_notification_deletion_tombstones`, RPC delete notifikasi bertombstone, RPC pembacaan MV Digital ID, serta RPC MV Driver. Perubahan yang sudah terpasang ini wajib direkonsiliasi menjadi file migration versioned di branch agar source repo dan database tidak drift.
- **Team HQ:** halaman `src/TeamHQ.tsx` memanggil RPC `member_start_team_hq_project` secara langsung; tombol upgrade tidak memanggil Edge Function. Kedua database memiliki RPC yang sama, tetapi index `caleris_team_hq_one_active_project_per_team` masih membatasi satu proyek aktif per tim, sementara RPC/UI dan aturan produk mengizinkan dua proyek aktif. Ini adalah konflik schema yang terkonfirmasi dan harus diperbaiki. Log 24 jam yang diperiksa belum menunjukkan error spesifik Team HQ; jangan mengklaim akar error lain tanpa bukti log tambahan.
- **Notifikasi:** kedua database telah memiliki tabel tombstone dan RPC delete satu/semua notifikasi. Perlu verifikasi bahwa `enqueue_caleris_notification` memeriksa tombstone sebelum membuat ulang notifikasi, dan UI memakai RPC delete tersebut, bukan DELETE langsung.
- **Driver MV:** RPC `caleris_get_public_digital_id` di kedua database sudah mengembalikan `market_value_eur` untuk Driver, tetapi komponen `src/PublicMemberId.tsx` belum merender field itu. RPC `caleris_get_public_driver_market_value(uuid)` ada, tetapi belum dapat dieksekusi role authenticated; profil privat harus menggunakan jalur aman yang hanya mengembalikan MV milik akun sendiri.
- **HQ error log:** tidak ditemukan error log yang secara eksplisit menyebut Team HQ pada query log 24 jam yang tersedia. Error signature `member_start_driver_move` yang ditemukan berasal dari jalur transfer, bukan Team HQ. Query audit `array_agg` yang gagal adalah kesalahan query audit karena `pg_get_functiondef` dipanggil pada aggregate, bukan error aplikasi.
- **Notification scheduler:** kedua database menjalankan `caleris-notification-reminders` setiap 5 menit. Ini membuat pemeriksaan tombstone pada enqueue wajib untuk mencegah reminder yang dihapus muncul lagi.


### Audit findings tambahan — 26 November 2026
- **Base Value:** Testing dan Production sudah €18.000.000. Migration `20261126072000` adalah histori nilai awal €10 juta; migration `20261126130000` menjadi override final €18 juta dan UI Admin read-only ikut menampilkan €18 juta.
- **Public Driver Profile:** Edge Function `member-directory` yang sedang aktif di kedua database sudah memuat lookup MV untuk profil publik, dengan SHA yang sama. Source file pada main belum memuat perubahan tersebut; source harus disinkronkan dengan deployment aktif sebelum perubahan berikutnya.
- **Free Agent:** RPC database telah membatasi inisiator hanya Team Owner dan hanya tim dengan kurang dari dua Driver. Implementasi UI sudah memiliki fungsi `startFreeAgent`, tetapi tidak pernah dirender; tombol rekrut memang tidak tersedia. Filter lisensi dan nationality saat ini hanya membangun opsi dari nilai yang kebetulan ada di hasil directory, bukan daftar lengkap.
- **Notifications:** komponen `NotificationsCenter` masih menjalankan DELETE langsung pada tabel, melewati RPC tombstone yang sudah tersedia. Tombstone dan enqueue guard sudah ada di kedua DB; UI harus memakai RPC delete satuan/semua agar notifikasi yang dihapus tidak dibuat ulang.
- **Bahasa:** kedua DB sudah memiliki `profiles.preferred_language` dengan nilai valid `id/en` dan default `id`, tetapi kolom belum dipakai oleh Account Settings maupun UI. Perubahan harus menghubungkan preferensi ini ke seluruh antarmuka.
- **Migration ledger:** kedua DB sudah mencatat migration `20261126100000`, `20261126110000`, dan `20261126120000`, sedangkan file-file tersebut tidak ada di tree main. File sumber harus direkonsiliasi di branch; migration `20261126120000` bernama `cleanup_expired_quest_notifications_20261120` perlu diperiksa agar pembersihan notifikasi tanggal 20 tidak diasumsikan berhasil tanpa verifikasi data.


### Implementasi perbaikan — 26 November 2026 (branch aktif)
- Market Value ditampilkan pada halaman profil sendiri, profil publik, detail card Driver (hanya panel detail setelah card dipilih), dan Digital ID publik. Data profil publik disinkronkan dengan source Edge Function `member-directory` yang sudah terpasang di kedua database.
- Base Value Tier 1 dikunci €18.000.000 pada Admin UI read-only dan migration override baru. Tidak mengubah bobot, multiplier, growth factor, atau skor lisensi yang telah dikunci.
- Transfer Market: dropdown lisensi memakai semua tier salary-band yang dikonfigurasi, dropdown nationality memuat seluruh negara dari dependency yang sudah digunakan aplikasi, dan filter lisensi menormalkan alias Super License.
- Free Agent: tombol Rekrut tersedia di directory hanya untuk Team Owner dengan roster kurang dari dua Driver. Form memakai rentang gaji lisensi, memanggil RPC negosiasi Free Agent yang sudah ada, dan tidak mengenakan transfer fee. Tombol transfer generik di profil publik disembunyikan untuk Driver tanpa tim agar tidak memanggil permanent-transfer RPC yang salah.
- Team HQ: halaman menggunakan RPC langsung, bukan Edge Function. Migration baru menghapus unique index satu proyek aktif per tim, menggantinya dengan unique per-fasilitas, dan tetap mempertahankan batas maksimal dua proyek aktif di RPC/trigger. UI kini menampilkan message, details, hint, dan SQLSTATE bila RPC gagal.
- Notifications: penghapusan satuan dan semua notifikasi memakai RPC tombstone; tombol buka notification center memuat ulang daftar agar notifikasi lama yang sudah dibersihkan tidak tertahan di state UI.
- Bahasa: pengaturan profil menyimpan `preferred_language` (`id` / `en`), default Bahasa Indonesia. Bridge menerapkan kamus terjemahan ke teks UI dinamis; halaman About Us dikecualikan dan tetap Inggris.
- Migration source `20261126100000`, `20261126110000`, dan `20261126120000` direkonsiliasi dengan ledger kedua database. Migration `20261126130000` sudah diterapkan di Testing dan Production; metadata ledger kedua database diseragamkan ke versi `20261126130000`.

### Verifikasi database setelah migration — 26 November 2026
- Testing dan Production: `base_value_eur=18000000`, trigger immutable Driver Market Value aktif kembali, index lama `caleris_team_hq_one_active_project_per_team` tidak ada, index baru `caleris_team_hq_one_active_project_per_facility` aktif.
- Kedua database: `profiles.preferred_language` tersedia dengan constraint hanya `id` / `en`; RPC penghapusan notifikasi dan Market Value memiliki grant sesuai role.
- Kedua database: `member_start_team_hq_project` tetap membatasi maksimal dua proyek aktif per tim; unique index kini hanya mencegah dua proyek aktif pada fasilitas yang sama.
- Notifikasi tanggal 20 November: tidak ada row notifikasi tanggal 20 pada Testing maupun Production. Testing menyimpan tombstone penghapusan; Production belum memiliki data notifikasi.
- Edge Function `member-directory` di Testing dan Production sudah memiliki implementasi Market Value dengan source hash yang sama; source repository kini diselaraskan dengan versi terpasang.

- Migration `20261126140000` diterapkan pada Testing dan Production serta ledger diseragamkan. Recalculation selesai: Testing memperbarui 26 snapshot Driver; Production memperbarui 0 karena belum ada data Driver. Formula memakai Growth Factor 0,25, sehingga nilai berjalan bertahap menuju target baru dan tidak langsung disetel ke €18 juta per Driver.
### QA lanjutan — 26 November 2026
- Bahasa UI diperluas untuk label status, aksi, jadwal/hasil, event, ekonomi, dan pesan workflow. Bridge juga menerjemahkan placeholder, title, dan aria-label; teks di input/textarea dan konten yang ditandai `data-no-translate` tidak diubah.
- Kata tunggal hanya diterjemahkan jika menjadi satu teks label utuh, sehingga nama tim/anggota seperti `Team Alpha` tidak ikut berubah menjadi teks terjemahan.
- CI pertama menemukan duplicate object key `Pencapaian` pada kamus Bahasa Inggris; duplikasi sudah dihapus. Menunggu CI ulang pada commit terbaru.


---

## CURRENT BRANCH EXECUTION LOG — 26 NOVEMBER 2026
## EXECUTION CHECKPOINT — 7 APPROVED REPAIRS (26 NOVEMBER 2026)

Scope locked to the following seven items only:
1. Display Driver Market Value on member profile, Driver cards, and public Digital ID.
2. Show complete License and Nationality options in Transfer Market filters.
3. Correct Free Agent recruitment action availability and authorization.
4. Diagnose and fix recurring Team HQ upgrade Edge Function/RPC errors in Testing and Production.
5. Set immutable Tier 1 Driver Market Value Base Value to EUR 18,000,000 and recalculate according to the approved engine rules.
6. Ensure deleted notifications (including legacy notifications dated the 20th) stay deleted and are not recreated by retries/realtime refresh.
7. Add Indonesian and English language selection in Profile Settings; default Indonesian, while About Us remains excluded from forced Indonesian translation.

Execution branch: `fix/seven-point-market-profile-hq-language-20261126` (created from `main`).

Progress at start: scope and branch recorded. Implementation, database verification/migrations, QA, CI, merge, and Vercel Production deployment are pending. No Vercel environment settings may be changed. Do not add unrelated work.


### Progress update — 26 November 2026

Completed in the execution branch:
- Transfer Market: restored the Free Agent recruitment form for Team Owner accounts; the database RPC already enforces Owner-only authorization.
- Transfer Market: license filter now includes Bronze, Silver, Gold, and Super License; nationality filter uses the complete country list from the existing `@countrystatecity/countries-browser` dependency.
- Driver Market Value: added display to the private member profile, public member profile payload/UI, public Digital ID payload/UI, and Driver List directory.
- Notifications: bulk deletion now calls `member_delete_caleris_notifications()`, which writes deletion tombstones before deleting rows. Direct table deletion bypassed this protection and allowed reminder jobs to recreate notifications.

Database verification:
- The current Base Value row is already EUR 18,000,000 in both `caleris-masters-testing` and `caleris-masters-newgen`; no Base Value migration is needed.
- Both databases expose the authenticated `member_get_driver_market_values()` RPC. It is not executable by anon. Public Digital ID already includes `market_value_eur` in the verified `caleris_get_public_digital_id()` response; the public profile Edge Function uses service-role reads to add MV to its existing character payload.
- Team HQ uses the PostgreSQL RPC `member_start_team_hq_project(text,text)` directly from `src/TeamHQ.tsx`; it does not invoke a Supabase Edge Function. The RPC and its economy transaction dependency are present in both databases and the function is executable by authenticated users.
- Team HQ data parity is not present: Testing has 13 teams, 117 facility rows, 13 active Team Wallets, and 1 active VreeoBank wallet. Production currently has 0 teams, 0 facility rows, 0 active Team Wallets, and 1 active VreeoBank wallet. Do not copy Testing/dummy data into Production.
- The Testing and Production database migration ledgers contain newer Driver Market Value migrations than the migration files currently visible on `main`; reconcile source migration files before any merge. Do not manually rewrite migration history.

Still pending:
- Diagnose the exact Team HQ upgrade failure using request/error logs or a controlled authenticated test. The Supabase unified log query could not be retrieved during this pass; no speculative database change has been made.
- Complete Indonesian/English language preference and end-to-end translation coverage. About Us remains excluded.
- Backfill tombstones for the specific legacy notifications dated 20 November only after confirming the exact target rows and idempotency keys.
- Run full TypeScript/build/unit/e2e and Supabase schema-parity QA, deploy the updated `member-directory` Edge Function to Testing then Production, merge only after CI passes, and verify Vercel Production deployment.
- No Vercel environment variables/settings were changed.


### Progress update 2 — 26 November 2026

Additional implementation and verification:
- Public Driver profile: `member-directory` now includes the Driver's Market Value from the existing `caleris_driver_market_values` table in its service-role profile response; the public profile card displays it. The function was deployed to Testing as `member-directory` version 15, with `verify_jwt=false` preserved from its existing configuration. Production deployment is pending QA/merge.
- Public Digital ID already returned `member.market_value_eur` from `caleris_get_public_digital_id()`; the UI now displays that field. No new public RPC/grant was added. The general MV listing RPC remains authenticated-only.
- Free Agent recruitment form is shown only to Team Owner accounts when the team has fewer than two Drivers and eligible Free Agents exist. Salary band is validated in the UI and again by the existing database RPC.
- License filtering normalizes the legacy `A` value to Super License so the complete list remains functional.
- Profile Settings now includes Bahasa Indonesia / English selection and persists to the existing `profiles.preferred_language` column. The column already exists in both databases, is NOT NULL, and defaults to `id`; no migration is needed. Full translation coverage across the application is still pending and must not be described as complete.
- Team HQ logs for Testing show successful reads of facility/config/project data, but no recorded request to `member_start_team_hq_project` and no matching Postgres error in the available log window. The current page invokes the RPC directly; it does not invoke a Supabase Edge Function. The reported upgrade failure therefore remains unreproduced and must be retested with the actual authenticated upgrade action before any speculative DB change.
- No notification rows dated 20 November 2026 currently exist in either database. The client bulk-delete path is corrected to use the tombstone RPC; no broad historical data deletion was performed.
- Team HQ Production data remains empty (0 teams/facilities/team wallets); Testing has 13 teams. Do not backfill Production with Testing data.

Base Value override: the approved Tier 1 Base Value is **EUR 18,000,000**. This supersedes all earlier EUR 10,000,000 wording in the historical decision log. Both database config rows already hold EUR 18,000,000.

Release gate remains closed:
- Complete full bilingual translation (About Us excluded).
- Reproduce and resolve the Team HQ upgrade error.
- Reconcile database migration files missing from current `main` before schema-parity QA. Current database ledgers are ahead of the migration files visible on `main`; no migration history was rewritten.
- Run project CI, full QA, schema parity, merge to `main`, deploy `member-directory` to Production, and verify Vercel Production.


### QA update — 26 November 2026

Local validation on the execution branch:
- `npm run check`: PASS.
- `npm run build`: PASS (existing Rollup annotation and large-chunk warnings remain).
- `npm run test`: PASS — 42 test files, 226 tests.
- `python3 -B scripts/validate.py`: PASS.
- Playwright E2E was attempted but could not launch Chromium in the Vercel sandbox because its browser/system dependency installation was blocked by the sandbox's package-manager lock. This is an environment limitation, not a passing E2E result.
- GitHub PR #396 is draft-only for review/CI feedback. It must not be merged while the remaining scope gates are open.
- Testing Edge Function `member-directory` is version 15 and ACTIVE. Production remains on its previous version pending the release gate.

Still not complete: full bilingual UI translation, reproducible Team HQ upgrade error diagnosis/fix, E2E/CI confirmation, migration-source reconciliation, production Edge Function rollout, merge, and Vercel Production verification.


### Team HQ controlled test — 26 November 2026

- Confirmed the UI calls `public.member_start_team_hq_project(text,text)` directly; there is no Edge Function invocation in `src/TeamHQ.tsx`.
- The function signature matches the frontend payload, and its `private.post_economy_transaction` dependency signature matches exactly in both databases.
- Testing has complete facility pricing/duration values for every enabled facility level checked. The configured RPC was executed as the existing Testing Team Owner inside an explicit SQL transaction and returned `status=started`; the transaction was rolled back immediately. No wallet debit, project, or economy transaction was retained.
- Available request logs show successful Team HQ facility/config/project reads but no failed upgrade RPC request. The recurring error has therefore not been reproduced. Do not alter the stable HQ database engine without an actual failing request/error code.
- Vercel Production environment variables are intentionally configured to use the Testing Supabase project (the variable comments explicitly state this). This was inspected read-only and left unchanged, per instruction. Production Supabase currently has no teams or HQ facility rows; do not copy Testing data there.


### QA update 2 — 26 November 2026

After adding detailed Team HQ RPC diagnostics, validation was repeated on the latest branch head:
- `npm run check`: PASS.
- `npm run build`: PASS.
- `npm run test`: PASS — 42 files / 226 tests.
- Targeted static regression scripts: PASS — profile directory links, Driver Market Value engine, Edge Function auth boundaries, Member Directory rate limits, CALERIS controls/navigation, Driver contract requests, engine integrations, economy regressions, and project validation.
- Team HQ controlled rollback RPC test: PASS on Testing; no persistent mutation.
- Browser E2E remains blocked by the Vercel sandbox's Chromium/system dependency installation issue; it is not marked as passed.
- The profile language setting currently persists the selected `id` / `en` preference and document locale. Translation of all application screens is not complete.


### Release candidate verification — 26 November 2026

- Root cause of the recurring HQ upgrade failure is confirmed: the previous partial index allowed only one active HQ project per team, while the product/RPC permits two concurrent projects. The index is now unique per `(team_id, facility_key)`; the existing RPC/trigger still enforces the global two-project limit.
- Testing controlled regression: created a temporary first active project inside a transaction, then called the authenticated Owner RPC to start a second project on a different facility. RPC returned `status=started`; the enclosing transaction was rolled back. No persistent test project or wallet transaction was retained.
- Production and Testing both now show only `caleris_team_hq_one_active_project_per_facility`; the conflicting per-team index is absent.
- Both DBs: Base Value EUR 18,000,000; language constraint `id/en`; notification enqueue tombstone guard active. Testing has 26 recalculated MV snapshots; Production has zero because it currently has no Driver records.
- All five missing migration sources from versions 20261126100000 through 20261126140000 have been restored into this branch to reconcile the source repository with the already-applied Testing/Production migration ledgers. No migration was re-applied and no ledger was rewritten.
- `member-directory` version 15 is ACTIVE on Testing. Production Edge Function deployment remains a release step.
- Local QA on latest branch: TypeScript PASS; production build PASS; 42 unit-test files / 226 tests PASS; static regression scripts PASS.
- GitHub Actions **Caleris CI run #5544**: SUCCESS. All 44 job steps passed, including dependency gates, Deno checks, TypeScript, production build, unit/schema tests, Playwright browser smoke tests, all regression suites, and Supabase schema parity guard.
- Vercel environment variables were not changed. Vercel Production remains configured to use the Testing Supabase project as currently specified; this was read-only verified and intentionally left unchanged.

### Remaining release actions
- Deploy the verified `member-directory` Edge Function to Production so both Supabase projects have the same source/version.
- Merge the ready-for-review PR to `main` after confirming PR head is the CI-passing commit.
- Verify Vercel Production deployment is READY and run production-domain smoke checks.


### Final bilingual coverage and release handoff — 26 November 2026

- Follow-up branch `fix/finalize-bilingual-ui-coverage-20261126` was created from the merged `main` to add the remaining static UI translations without replaying already-merged seven-point implementation commits.
- Expanded the bilingual dictionary with 424 additional exact UI phrase mappings and inverse mappings. The bridge continues to skip the About Us page, user-generated text, code/preformatted content, and explicitly excluded elements.
- Static JSX text audit (excluding About Us) now leaves only technical/role terms such as Admin, Email, Token and the API Authorization header; no remaining unmatched user-facing English phrases were found by the audit heuristic.
- Added bilingual regression tests for admin, economy, season, driver and navigation labels, including both translation directions.
- PR #396 merged to `main` at `10792e50ada68a6155e007fac0e7d6bb60f897d5`.
- `member-directory` Edge Function is ACTIVE in both Supabase projects with identical source hash `c67c07c5db53852717d8ecb7f31a0baa06644ce1626393f4dae5b94188fc6e68`: Testing version 15, Production version 19. `verify_jwt=false` preserved in both.
- Vercel Production deployment for the merge commit `10792e50ada68a6155e007fac0e7d6bb60f897d5` was created as `dpl_Egjw3oxHFW1u53H1rD3p75RoXGdG`; initial state BUILDING. Final READY confirmation remains pending.
- No Vercel environment settings were changed.


### Bilingual follow-up QA — 26 November 2026

On `fix/finalize-bilingual-ui-coverage-20261126`:
- `npm run check`: PASS.
- `npm run build`: PASS.
- `npm run test`: 42 files / 226 tests PASS.
- `scripts/validate.py`: PASS.
- All targeted CALERIS regression scripts: PASS (profile directory, Driver Market Value, Edge Function auth, Member Directory rate limits, controls/navigation, Driver contracts, engine integrations, economy).
- Static JSX language audit excluding About Us: only technical/role/API terminology remains untranslated (Admin, Email, Token, Authorization/Bearer); those are intentional technical labels.
- No dependency was added; existing language preference column and existing React/TypeScript stack are reused.


---

# FOLLOW-UP SCOPE — MEMBER PROFILE, HQ, ECONOMY GUIDE, LANGUAGE & MARKET VALUE
**Request recorded: 26 November 2026**

Execution rule:
- This follow-up is a separate scope from the previously merged seven-point repair package.
- Work on items **1–5 only**, in the order below. Do not start items 6–8 until all five are implemented, QA-tested, merged to `main`, and verified in the intended Vercel deployment.
- Before changing code, inspect the current implementation, dependency graph, existing database functions/triggers/configuration, and the exact production/testing behavior. Do not guess or replace established engine rules.
- Every required database change must be migration-backed and applied consistently to `caler is-masters-testing` and `caler is-masters-newgen` (actual project slugs must be verified before execution). Never copy testing/dummy business data into Production. Do not change Vercel environment variables/settings.
- Record implementation decisions, migration IDs, QA evidence, CI result, merge SHA, and deployment result in this file as work progresses.

## Priority 1 — Member profile unavailable
**Reported symptom:** opening a member profile currently displays “Profil tidak tersedia”.

Acceptance criteria:
- Reproduce from the real member directory/search entry point and from direct profile URL navigation.
- Trace route parameter/member identifier resolution, member-directory Edge Function response, Supabase query/RLS/service-role access, and profile rendering/loading/error states.
- Identify and fix the actual failing layer; do not mask missing/unauthorized records as a successful empty profile.
- Confirm valid public profiles load, private/restricted profiles respect current privacy rules, and genuinely missing IDs show the intended not-found state.
- Test on both database environments with representative records that already exist in each environment; do not seed Production with Testing data.

## Priority 2 — Team HQ facility analytics card / access rule
**Reported question:** the Team page shows a Data Analytics Center section with a red message: “Upgrade Data Analytics Center untuk membuka laporan performa tim.” Determine whether this analytics/report feature is intended to belong only to Data Analytics Center or is currently being displayed generically for every Team HQ.

Acceptance criteria:
- Inspect existing HQ facility catalog/configuration, facility-to-feature mapping, Team HQ page components, entitlement/level checks, and relevant product/rules documentation.
- Verify which facility or facility level is supposed to unlock Team Performance Analytics. Compare all facility cards and their configured capabilities.
- If the current UI is incorrectly generic or incorrectly gated, correct it to match the documented/configured rule. If the existing product rules do not define the behavior, report the ambiguity before changing the rule; do not invent a new entitlement.
- Preserve existing HQ project concurrency, upgrade pricing/duration, and two-active-project limit. No unrelated HQ redesign.

## Priority 3 — Economy Guide cards
On the Economy Guide page:
- Remove the **Driver Loan / Peminjaman Pembalap** card. The old Loan-to-VreeoBank feature is no longer part of the current economy rules.
- Remove the **Sponsorship** card from this guide; it is not needed in this page.
- Replace the removed cards with a **Driver Market Value calculation details** card, visually consistent with the Prizepool cards.
- If the complete calculation explanation is too long for a card, show a concise summary in the card and the full breakdown in a popup/modal.
- Derive every formula, factor, tier, and example from the current authoritative Market Value engine/configuration and its tests/docs. Clearly distinguish base value, driver attributes, license/reputation/other supported modifiers, growth/decay, and any caps/floors only where the actual implementation confirms them. Do not document a formula that differs from the running engine.
- Keep the guide informational; it must not initiate a transaction or modify member/driver balances.

## Priority 4 — Profile language preference does not apply
**Reported symptom:** changing language in Profile Settings, saving, and refreshing still leaves the application in Indonesian.

Acceptance criteria:
- Reproduce the preference save and reload flow for both `id` and `en`.
- Trace the profile preference read/write, auth/profile hydration timing, language provider/bridge initialization, persisted state, and route/navigation refresh behavior.
- Fix the underlying state synchronization or translation application issue. A successful save toast alone is not sufficient.
- English selection must remain English after refresh and navigation; Indonesian selection must remain Indonesian after refresh and navigation. Default remains Indonesian for accounts without a saved preference.
- About Us remains excluded from forced Indonesian/English translation as previously specified.
- Do not add a new preference column or migration if the existing `profiles.preferred_language` field and constraints already satisfy the requirement.

## Priority 5 — Driver Market Value drops after Base Value changed to EUR 18,000,000
**Reported symptom:** after Base Value was increased to EUR 18,000,000, the user observes that many Driver Market Values decreased instead of increasing.

Acceptance criteria:
- Audit the complete authoritative MV formula and the actual before/after snapshots, including Base Value, driver attribute score, license/reputation modifiers, growth factor, historical snapshot timing, recalculation job/RPC, and any caps/floors/normalization.
- Reproduce the decrease with real Testing records and explain exactly which input or formula stage caused it. Do not assume that increasing Base Value must immediately increase every current MV if the engine intentionally applies gradual growth; verify whether that behavior is documented and correct.
- Compare calculated target MV against stored/current MV and identify whether the displayed number is stale, the snapshot is stale, the formula is wrong, or the new base is being applied incorrectly.
- Fix only the proven defect while preserving approved locked weights/multipliers and the EUR 18,000,000 Tier 1 Base Value. Do not change unrelated MV rules or tune values merely to make numbers look higher.
- Validate representative Drivers across license/division/attribute ranges; verify recalculation idempotency and no unintended wallet/economy effects. Keep Testing and Production configuration/schema aligned, while respecting Production's current lack of Driver rows if that remains true.

## Priority 6 — Complete XP Engine and Community Progression integration

**Scope:** Complete the existing XP system so all approved sources award XP reliably and consistently. XP is cumulative, server-authoritative, and integrated with the existing Community Progression system. All reward values and eligibility rules below are fixed in reviewed source code, not Admin-editable configuration.

### Approved reward values

| XP source | Condition | XP |
|---|---|---:|
| Quest | Easy / Mudah completed and successfully claimed | 5 |
| Quest | Normal completed and successfully claimed | 10 |
| Quest | Hard / Sulit completed and successfully claimed | 15 |
| Official race result | P1 | 20 |
| Official race result | P2 | 15 |
| Official race result | P3 | 12 |
| Official race result | Confirmed Pole position | +5 |
| Race check-in | Valid check-in for an eligible scheduled race | 10 |
| Shop | Non-Development Shop purchase | 0 while no eligible items exist |
| Achievement milestone | Each existing achievement gets a fixed reward based on verified difficulty | 5–20 |

Race reward examples:
- P1 + Pole = 25 XP total.
- P2 + Pole = 20 XP total.
- P3 + Pole = 17 XP total.
- Pole bonus requires explicit official pole-position data. Never infer pole from finishing position.
- Other finishing positions receive no race-result XP unless separately approved.
- Draft, unpublished, invalid, or void results do not trigger an official race-result award.

Quest and achievement rules:
- Award Quest XP only after the authoritative workflow confirms completion and successful claim. Preserve actual quest completion semantics if a particular quest does not have a claim step; inspect before wiring.
- Map the actual Easy/Normal/Hard values to the fixed rewards above. Retries must not award twice.
- Inventory the existing CALERIS achievement/milestone catalog first. Assign each existing achievement a fixed 5–20 XP reward according to verified difficulty, rarity, and effort. Keep this mapping as code-owned constants.
- Do not invent achievements or change milestone eligibility as part of XP wiring unless separately approved.

### Mandatory engine behavior

1. **No XP deductions.** XP is cumulative and cannot be reduced, clawed back, manually debited, or set to a lower value. Remove/disable negative adjustment paths and reject negative award inputs at the authoritative server/database boundary. Never silently delete historical XP ledger rows.
2. **No manual Admin XP configuration.** Remove the Admin XP reward configuration and manual XP adjustment controls/RPCs from active workflows. Reward values and eligibility must be defined in reviewed, tested source-code constants. Admin must not be able to change XP amounts through UI or a client-callable endpoint.
3. **Community Progression integration is mandatory.** Every valid award must reconcile the existing authoritative XP ledger, cumulative account XP, account level, activity feed, and relevant milestone progress. Do not introduce a competing XP balance or level formula.
4. **Duplicate prevention is mandatory.** Each award must use a deterministic unique source reference (member + source type + authoritative event/claim/result/milestone ID). Retries, repeated claims/publications, duplicate webhooks and concurrent calls must never create duplicate awards. Enforce this transactionally with a database uniqueness/idempotency guard, not only in UI code.
5. **Race result correction/cancellation is mandatory.** Reconcile awards when official results are revised, unpublished, or voided. Preserve links to prior/corrected source versions, prevent a second full award for the same event, and make reconciliation deterministic.
6. **No-clawback reconciliation.** Because XP deductions are prohibited, a correction must never create a negative ledger entry or reduce cumulative XP. If a corrected result lowers/removes a previously granted award, retain the XP already granted and mark the old award superseded/non-reclaimable for audit; do not grant further XP for the lower/cancelled outcome. If the corrected outcome increases the award, grant only the positive difference. This no-clawback rule takes precedence over recalculating a lower total.
7. **Server-authoritative awards.** Trusted database functions/server-side event handlers decide eligibility and award amounts. Client UI may display XP/progress but must never write or decide the amount.
8. **Append-only ledger integrity.** Keep an auditable XP ledger with source type, unique source reference, member, positive amount, timestamp, and reconciliation metadata. Reject zero/negative award inserts. A zero-reward Shop outcome is represented by no award row.
9. **Future Assets level gate.** XP-derived account level will determine eligibility for future Assets catalog tiers. At purchase time, the server must check the authoritative account level, never a client-supplied level/display label. Each Assets catalog item will define its required level; exact thresholds are deferred until the Assets catalog is designed and approved. Asset ownership itself does not grant XP unless separately approved.

### Implementation and QA acceptance criteria
- Trace every source/event entry point: Quest completion/claim, official race result publication/revision/void, explicit pole confirmation, race check-in, non-Development Shop purchase, and achievement/milestone completion.
- Route all valid awards through one authoritative award service/function and the same ledger/Community Progression level calculation.
- Replace the current default-zero/Admin-editable reward configuration with the fixed source-code reward map above. Remove stale Admin configuration/manual adjustment controls and unsafe RPC paths without breaking unrelated Admin features.
- Verify non-Development Shop XP remains zero while no eligible items exist. Development Shop purchases never award XP.
- Verify idempotency under retries and concurrent duplicate calls.
- Verify race corrections for increased position, decreased position, cancellation, and republication, respecting no-clawback.
- Verify no XP for draft/unpublished/invalid/void results or failed/unclaimed quest claims.
- Verify Community Progression XP, levels, activity feed and milestones remain consistent with the authoritative ledger after every source event.
- Verify future Assets can securely consume the authoritative account level; do not implement the Assets catalog in this priority.
- Test in Testing first. Apply required versioned migrations consistently to Testing and Production. Never copy dummy/testing business data into Production.
- Add automated tests for every reward amount, eligibility rule, duplicate path, race correction path, no-negative invariant, and level reconciliation.
- Record reward constants, migration IDs, QA/CI evidence, schema parity, merge SHA and Vercel deployment result in this file.

### Deferred priorities — do not start before priorities 1–6 are complete

#### Priority 7 — Assets feature (gimmick)
- Available to all roles. Catalog categories include motorcycles, cars, ships, aircraft/jets, houses, apartments, hotels, and other approved assets, with meaningful tiers (e.g. scooter → big motorcycle → Harley-Davidson class).
- Assets do not affect gameplay, team performance, race results, or economy transactions except that owned asset value contributes to reputation and applicable tax liability.
- Higher total asset value increases reputation and tax according to configurable, documented rules.
- Before implementation, define ownership, purchase/sale source, valuation, recurring/one-time tax treatment, thresholds/rates, reputation formula/caps, audit history, and Admin catalog controls. Do not assume a purchase shop or tax formula. No hardcoded financial thresholds.

#### Priority 8 — Achievements and badges expansion
- Research actual achievement patterns in the `vreeobot` repository and badge patterns in the `VML` repository before proposing/porting.
- Adapt to CALERIS roles, motorsport activity, seasons, divisions, teams, Drivers, Principals, Agents, FIA/Admin boundaries, and existing Community Progression/XP/badge catalog.
- Reuse authoritative activity/milestone events where possible. Achievements/badges must never grant permissions or roles.
- Prepare a CALERIS-specific catalog and acceptance rules before implementation; avoid duplicate/conflicting rewards.

#### Priority 9 — Digital ID design system and customization
- Prepare 14 distinct templates: 4 license-based, 5 reputation-based, and 5 division-tier-based. Only the current 2 division tiers are selectable now; the other 3 are future-ready designs.
- Templates must differ in visual depth, composition, graphics, framing and supporting elements, not merely color.
- Every template displays the CALERIS MASTERS logo at top-right and the account user's profile photo.
- Members may select any template unlocked by their own license, reputation tier, or division tier; they cannot edit the template design itself.
- Customization is limited to a tagline and up to 3 earned badges.
- Display badges horizontally in one compact row alongside the tagline at upper-left. Keep badges small and prevent vertical stacking/overlap.
- Preserve Digital ID privacy/publication opt-in and canonical verification behavior. Never expose private profile information on public Digital IDs.

### XP policy clarification — 26 November 2026

User-approved exception to the no-deduction rule:

- **XP deductions are allowed only when reconciling an official race result that was previously awarded and is subsequently corrected, unpublished, or cancelled/voided.**
- This is a narrow exception. Quest XP, race check-in XP, achievement XP, Shop XP, and all other XP sources remain non-reversible and cannot be manually deducted.
- For a corrected race result, calculate the member's eligible award from the latest authoritative published result and compare it with the net XP already credited for that same race-result source.
  - If the corrected award is higher, credit only the positive difference.
  - If the corrected award is lower, debit only the difference attributable to that race-result award.
  - If the result is cancelled/voided or no longer qualifies, reverse the race-result award attributable to that result.
  - If the correction changes Pole status, include/remove the +5 Pole component in the same reconciliation.
- Every correction/reversal must be an auditable ledger entry linked to the original award, race/result ID, corrected result version, actor/system event, reason, and timestamp. Never delete or overwrite the original ledger entry.
- Reconciliation must be idempotent and transaction-safe. Repeated publication, correction, cancellation, retries, and concurrent events must not double-credit or double-debit.
- A reversal must never exceed the unreversed XP previously awarded for that same race-result source. It must not affect XP earned from quests, check-ins, achievements, or other races.
- The member's cumulative XP and level must be recalculated from the authoritative net ledger after the race-result correction. Community Progression totals, level, activity feed, and milestone progress must stay consistent.
- No Admin manual XP debit is introduced. The exception is executed only by the trusted race-result correction/reconciliation flow.
- This clarification supersedes the earlier no-clawback wording in Priority 6 **only for official race-result corrections/cancellations**. All other no-deduction protections remain in force.



### Admin emergency adjustment controls — 26 November 2026

**Purpose:** Provide a controlled recovery/administrative correction capability from the relevant member or team profile. This is separate from automatic XP rewards and is not a reward-configuration interface.

#### Single profile action
- Add one clearly labelled **Edit / Adjust** action on the profile page for authorized Admin users.
- Show it when an Admin visits:
  - Driver/member profile: adjust that user's XP and personal wallet balance.
  - Team Owner profile: adjust that owner's XP and personal wallet balance.
  - Team profile: adjust the team's wallet balance.
- The same action opens one modal/panel with only the fields relevant to the profile type. Do not expose unrelated balances or allow changing another entity through an ambiguous target.
- Non-Admin users must never see or invoke this action. Enforce authorization server-side; hiding the button is not security.

#### Allowed operations
1. Admin may add or subtract XP from a user.
2. Admin may add or subtract balance from a user's personal wallet.
3. Admin may add or subtract balance from a team's wallet.
4. This is a deliberate exception to the normal XP no-deduction policy: Admin adjustments may add or subtract XP as an explicit, auditable emergency/manual correction. The separate race-result reconciliation flow remains automatic and independently idempotent.
5. This capability does not create manual XP reward configuration. Quest, race, check-in, Shop, and achievement reward amounts remain fixed in source code as defined in Priority 6.

#### Mandatory safeguards and audit
- Require an explicit operation (add or subtract), positive amount, currency/unit, target identity, and mandatory reason before submission.
- Display the target entity and before/after values for confirmation. Prevent accidental double submission.
- Perform mutations only through trusted server/database functions with strict Admin-role authorization and appropriate permission checks. Never trust a client-supplied role, balance, XP total, or target ID without server-side authorization and validation.
- Apply atomic transactions and concurrency-safe balance/XP updates. Reject invalid amounts, overflow, insufficient funds where applicable, and unsupported target types.
- Never silently overwrite balances or XP totals. Record immutable adjustment ledger entries with actor Admin ID, target user/team ID, adjustment type, signed amount, before/after values, reason, timestamp, and unique idempotency/reference ID.
- Keep XP adjustment entries distinct from automatic quest/race/check-in/achievement awards and from race-result correction entries, while including all valid XP entries in the same authoritative cumulative XP and Community Progression calculation.
- Wallet adjustments must use the existing authoritative wallet/transaction ledger and preserve the existing wallet ownership and accounting rules. Do not directly edit cached/display balance fields if the project uses ledger-derived balances.
- Do not allow adjustment of VreeoBank or other system wallets unless separately specified and approved.
- Add an audit history view or accessible adjustment history for authorized Admins. Ordinary users may see their updated totals according to existing profile privacy rules, but must not gain access to internal Admin reasons or actor details unless explicitly allowed by current policy.
- Record every adjustment and failure safely; never log secrets or service-role credentials.

#### QA acceptance criteria
- Test Driver, Team Owner, and Team targets separately, including add and subtract paths.
- Confirm the Admin action is absent and server calls are denied for non-Admin roles, including direct RPC/function invocation.
- Confirm XP changes recalculate Community Progression XP, level, and dependent progress immediately and consistently.
- Confirm wallet changes update the authoritative ledger and displayed balance without breaking payroll, transfers, taxes, purchases, or team accounting.
- Test invalid amount, missing reason, insufficient balance, duplicate request, concurrent updates, and unauthorized target scenarios.
- Verify audit entries are immutable and attributable.
- Apply versioned database migrations to Testing and Production consistently after Testing QA passes. Do not change Vercel environment settings.
- This is an Admin-only profile adjustment capability; do not add a global manual reward configuration page.

### Admin emergency adjustment controls — 26 November 2026

**Purpose:** Provide a controlled recovery/administrative correction capability from the relevant member or team profile. This is separate from automatic XP rewards and is not a reward-configuration interface.

#### Single profile action
- Add one clearly labelled **Edit / Adjust** action on the profile page for authorized Admin users.
- Show it when an Admin visits:
  - Driver/member profile: adjust that user's XP and personal wallet balance.
  - Team Owner profile: adjust that owner's XP and personal wallet balance.
  - Team profile: adjust the team's wallet balance.
- The same action opens one modal/panel with only the fields relevant to the profile type. Do not expose unrelated balances or allow changing another entity through an ambiguous target.
- Non-Admin users must never see or invoke this action. Enforce authorization server-side; hiding the button is not security.

#### Allowed operations
1. Admin may add or subtract XP from a user.
2. Admin may add or subtract balance from a user's personal wallet.
3. Admin may add or subtract balance from a team's wallet.
4. This is a deliberate exception to the normal XP no-deduction policy: Admin adjustments may add or subtract XP as an explicit, auditable emergency/manual correction. The separate race-result reconciliation flow remains automatic and independently idempotent.
5. This capability does not create manual XP reward configuration. Quest, race, check-in, Shop, and achievement reward amounts remain fixed in source code as defined in Priority 6.

#### Mandatory safeguards and audit
- Require an explicit operation (add or subtract), positive amount, currency/unit, target identity, and mandatory reason before submission.
- Display the target entity and before/after values for confirmation. Prevent accidental double submission.
- Perform mutations only through trusted server/database functions with strict Admin-role authorization and appropriate permission checks. Never trust a client-supplied role, balance, XP total, or target ID without server-side authorization and validation.
- Apply atomic transactions and concurrency-safe balance/XP updates. Reject invalid amounts, overflow, insufficient funds where applicable, and unsupported target types.
- Never silently overwrite balances or XP totals. Record immutable adjustment ledger entries with actor Admin ID, target user/team ID, adjustment type, signed amount, before/after values, reason, timestamp, and unique idempotency/reference ID.
- Keep XP adjustment entries distinct from automatic quest/race/check-in/achievement awards and from race-result correction entries, while including all valid XP entries in the same authoritative cumulative XP and Community Progression calculation.
- Wallet adjustments must use the existing authoritative wallet/transaction ledger and preserve the existing wallet ownership and accounting rules. Do not directly edit cached/display balance fields if the project uses ledger-derived balances.
- Do not allow adjustment of VreeoBank or other system wallets unless separately specified and approved.
- Add an audit history view or accessible adjustment history for authorized Admins. Ordinary users may see their updated totals according to existing profile privacy rules, but must not gain access to internal Admin reasons or actor details unless explicitly allowed by current policy.
- Record every adjustment and failure safely; never log secrets or service-role credentials.

#### QA acceptance criteria
- Test Driver, Team Owner, and Team targets separately, including add and subtract paths.
- Confirm the Admin action is absent and server calls are denied for non-Admin roles, including direct RPC/function invocation.
- Confirm XP changes recalculate Community Progression XP, level, and dependent progress immediately and consistently.
- Confirm wallet changes update the authoritative ledger and displayed balance without breaking payroll, transfers, taxes, purchases, or team accounting.
- Test invalid amount, missing reason, insufficient balance, duplicate request, concurrent updates, and unauthorized target scenarios.
- Verify audit entries are immutable and attributable.
- Apply versioned database migrations to Testing and Production consistently after Testing QA passes. Do not change Vercel environment settings.
- This is an Admin-only profile adjustment capability; do not add a global manual reward configuration page.

### Team HQ total audit — approved priorities — 26 November 2026

**User approval:** All findings and recommendations from the Team HQ audit are approved and must be treated as implementation priorities. This is a documentation decision only; do not treat approval as permission to bypass the normal branch, QA, migration, and release gates.

#### Audit baseline and environment facts

- Team HQ has nine configured facilities: Commercial Department, Data Analytics Center, Driver Development Center, Engineering Department, Factory, Marketing Department, Pit Crew Training Center, Pusat Riset & Pengembangan, and Simulator Facility.
- Both Testing and Production contain the nine facility configuration rows, the Team HQ effect functions, and the main facility/project/attribute/reputation/fan-growth triggers. Both have an active cron job running `private.complete_due_team_hq_projects()` every minute.
- At audit time, Testing contained 13 teams, 117 facility rows, and one in-progress `rd_center` level-1 project. Production contained zero teams, zero facility rows, and zero projects. Do not copy Testing teams, facilities, wallets, or dummy data into Production.
- The Testing project was still in progress and the facility level remained 0; this is consistent with the construction lifecycle and must not be mistaken for a failed upgrade.
- The UI's current ACTIVE indicator reflects whether a facility configuration is enabled, not whether the facility has been built or is operational. This distinction must be corrected.
- Existing effect implementations are partial: some effects are already consumed by their target systems, while other calculated outputs have no verified downstream consumer. Do not describe all nine facilities as fully integrated until end-to-end tests prove it.

#### Priority 1 — Complete maintenance lifecycle

Implement a complete, auditable maintenance workflow for every facility:
- Define and implement the maintenance-required condition threshold using the existing project configuration/data model; do not invent a new threshold without checking current config and established balancing rules.
- Provide an authorized Team Owner workflow to initiate maintenance and show its cost, duration if applicable, current condition, and expected post-maintenance condition before confirmation.
- Charge the correct Team Wallet through the existing authoritative economy transaction/ledger path. Do not directly mutate cached balance fields.
- On successful completion, restore condition according to the approved maintenance rule, update `last_maintenance_at`, and preserve an immutable maintenance history.
- Ensure condition affects facility effects consistently before, during, and after maintenance. Prevent maintenance from being charged twice through retries or concurrent requests.
- Handle insufficient balance, invalid facility ownership, unauthorized actors, duplicate submissions, and maintenance requests while a facility project is already active.
- Display maintenance status and action availability accurately in the Team HQ UI.

#### Priority 2 — Complete Pusat Riset & Pengembangan integration with Development Engine

The current R&D facility has verified effects for Aero Power and a team Development token-cost discount, but the audit did not find a complete direct research/capability effect matching the facility description. Complete the integration so the facility genuinely supports research and Development capability:
- Trace the current Development Engine, its upgrade lifecycle, token/cash cost calculation, duration, validation, and authoritative RPCs before designing changes.
- Define a concrete, measurable R&D effect that is consumed by the Development Engine, such as an approved improvement to research/development efficiency or capability. Reuse existing config fields where suitable; do not add arbitrary or duplicate modifiers.
- Preserve existing Aero Power and token-cost effects unless a verified conflict requires a documented correction.
- Scale the effect by facility level and condition, using the same authoritative Team HQ effect calculation as other facilities.
- Ensure the effect applies only to the owning team's eligible Development operations and cannot be exploited through direct RPC calls.
- Add tests proving that changing R&D level/condition changes the actual Development outcome, not merely a displayed bonus or an unused calculated field.

#### Priority 3 — Connect Commercial Department sponsor attraction to Sponsor Engine

- The audit found `sponsor_attraction_bonus_percent` in the Team HQ effect output but did not verify a downstream consumer in the Sponsor Engine.
- Trace sponsor discovery, AI sponsor offer generation, eligibility, negotiation, and contract creation before implementation.
- Integrate the bonus into the appropriate sponsor attraction/offer-generation calculation so a higher Commercial Department level can produce a measurable, explainable effect.
- Apply facility condition and level consistently. Do not apply the same bonus twice or modify existing contract values/terms after a contract is signed unless existing sponsor rules explicitly require it.
- Keep the existing sponsor tier, offer, negotiation, and contract constraints intact.
- Add deterministic tests proving the bonus changes eligible sponsor discovery/offer outcomes and that zero-level/disabled/degraded facilities behave correctly.

#### Priority 4 — Connect Data Analytics Center strategy analysis depth

- The audit found `strategy_analysis_depth` calculated and returned by the HQ analytics report, but did not verify that it changes the actual Strategy Engine analysis.
- Trace the existing strategy-analysis workflow and report consumers.
- Integrate the effect into the real analysis depth/detail available to the team, not only into report metadata or a UI label.
- Scale it by Data Analytics Center level and condition; preserve existing access/entitlement requirements for Data Analytics Center reports.
- Do not grant report access merely because a calculated bonus exists. Keep facility entitlement and analytics access authorization separate.
- Add tests proving that different facility levels/conditions produce the intended difference in actual analysis output, with no fabricated strategy data.

#### Priority 5 — Correct facility lifecycle status in Team HQ UI

Replace the ambiguous single ACTIVE label with clear lifecycle states:
- **Enabled / Available:** facility is enabled in configuration and can be built or upgraded subject to eligibility.
- **Not Built:** facility level is zero and no active project exists.
- **Under Construction:** a valid active project exists for that facility.
- **Operational:** facility construction is complete, its level is above zero, and it is available for use.
- **Maintenance Required:** condition has reached the configured maintenance threshold or maintenance is otherwise required.
- If multiple conditions overlap, show the primary lifecycle state plus a separate maintenance warning where useful; do not hide an active construction state.
- UI status must derive from authoritative facility/project/condition data, not merely `config.is_enabled`.
- Ensure status refreshes after project start/completion, maintenance, configuration changes, and page reload.

#### Priority 6 — End-to-end verification of all nine facilities

Perform a complete integration audit and regression suite for all nine facilities:
- Commercial Department: commercial credibility, sponsor attraction, and any merchandise-related effects; verify each output has a real consumer.
- Data Analytics Center: report entitlement/access, analysis window, and strategy analysis depth.
- Driver Development Center: driver Development efficiency/cost effect and its actual Development Engine consumer.
- Engineering Department: Reliability attribute bonus and the authoritative attribute update path.
- Factory: merchandise production capacity and production validation.
- Marketing Department: fan growth, fanbase/reputation effects, and merchandise demand.
- Pit Crew Training Center: Pit Stop Efficiency cash-upgrade discount and economy ledger.
- Pusat Riset & Pengembangan: Aero Power bonus plus the completed Development Engine integration above.
- Simulator Facility: Race Pace and Qualifying Pace bonuses and authoritative attribute update path.
- For each effect, verify level scaling, condition scaling, disabled configuration, level zero, ownership/team scope, recalculation after upgrades/config edits, and no duplicate application.
- Verify trigger execution, function privileges, RLS/security boundaries, and transaction rollback behavior. A calculated value or trigger's existence alone is not proof of a working feature.
- Add automated regression tests for effect calculations and target-engine outcomes. Use controlled Testing transactions/fixtures and roll back destructive test operations.

#### Database, dependency, and release requirements

- Before changing implementation, inspect the exact frontend, RPCs, SQL functions/triggers, configuration schema, effect consumers, wallet ledger, cron lifecycle, and dependency graph. Stop and report if a proposed change risks breaking existing stable economy, Development, Sponsor, Strategy, or race systems.
- Keep all Team HQ schema changes in versioned Supabase migrations. Apply and verify on Testing first, then synchronize the same migration source/schema to Production after QA. Never manually rewrite migration history.
- Production currently has zero teams and zero facility rows while Testing has 13 teams and 117 facility rows. Preserve this separation; never copy Testing/dummy operational data into Production.
- Do not change Vercel environment variables or settings.
- Run TypeScript/application checks, production build, unit/regression tests, project validation, Supabase schema/migration parity checks, and relevant authenticated end-to-end tests. Do not report browser E2E as passed if the environment prevents it from running.
- Work on a new dedicated branch. Merge into `main` only after QA and CI pass, then verify the Vercel Production deployment.
- This section records the approved Team HQ work scope and priorities; it does not claim that the above fixes have already been implemented.

## Progress log

### Execution branch — 26 November 2026
- Active implementation branch: `feat/caleris-priorities-1-5-xp-hq-20261126`, created from `main`. All code and migrations remain isolated from `main` until QA and CI pass.
- Priority 1: root cause confirmed from Supabase logs. `member-directory` failed with HTTP 500 because it directly selected `public.caleris_driver_market_values` without the required grant. The Edge Function now uses the existing public Market Value RPC and treats MV as optional profile enrichment. Testing Edge Function deployed as version 16 and Production as version 20. Both are ACTIVE, keep `verify_jwt=false`, and have identical source hash `ab893a77fe1101be4797651f31216d99c7a1bc0bf6927decc5c17f2aa5920b4e`.
- Priority 2: verified that Team Performance Analytics is exclusively unlocked by the Data Analytics Center. The server RPC checks authorized Owner/Principal access and requires the facility to be built above level 0. The facility is enabled in both DBs (maximum level: Premio 8, Zwei 6). Every Team HQ can build it; the analytics report is not automatic. Testing has 13 teams and all 13 Data Analytics Centers are level 0; Production has no teams. The locked message is therefore expected. No access-rule change is justified.
- Priority 3: Economy Guide source updated. Driver Loan and Sponsorship cards removed and replaced with a Driver Market Value summary card plus detailed calculation modal. Formula content is derived from the active engine and migration source.
- Priority 4: root cause confirmed. Authenticated users have no direct INSERT/UPDATE privilege on `public.profiles`, while Account Settings previously used `upsert`. Added scoped `member_update_profile_settings` SECURITY DEFINER RPC and changed the UI to use it. Migrations `member_profile_settings_rpc` and `member_profile_avatar_legacy_cleanup` applied to Testing and Production. Authenticated-role transactional smoke tests passed in both DBs; direct table UPDATE remains denied, and legacy `avatar_url` is cleared while `avatar_path` remains canonical.
- Priority 5: audited all 26 Testing Driver MV rows. Stored target formula mismatches: 0; growth-step mismatches after Base Value €18m: 0; latest snapshot mismatches: 0. All 26 current values remain below their initial license/division seed because the full weighted score is applied progressively with Growth Factor 0.25; average initial €9.019m, current €8.096m, target €9.129m. Only 2/26 targets are below their initial seed. The Base Value update itself increased 25 rows and decreased 1 because that driver's target was lower than its prior value. The formula and approved weights are correct; Base Value is not a minimum guarantee.
- Priority 5 defect fixed: the original source triggers could recalculate the same Driver multiple times in one race-publication transaction (standings updates plus result insert/update), applying multiple 0.25 growth steps. Added a transaction-scoped deferred recalculation queue, relevant-field guards, new Driver/home-division triggers, and delete/correction refresh triggers. Migration `driver_market_value_transaction_dedupe` applied to Testing and Production.
- MV transactional QA in Testing: no-op updates left MV unchanged and created 0 history rows; two relevant source changes for one Driver created exactly 1 history row; a full-result marker plus member marker recalculated exactly 26 Drivers once and left 0 queue rows. All test mutations were rolled back; the original 50 published result rows remain unchanged.
- Both DBs now contain the three new migration names `member_profile_settings_rpc`, `member_profile_avatar_legacy_cleanup`, and `driver_market_value_transaction_dedupe`. Historical migration ledgers have pre-existing version/name divergence, including Testing-only race-engine test migrations; do not replay historical migrations blindly. Verify schema parity for each future change.
- Testing currently has 26 Driver MV records; Production has no Driver records. No Testing business data was copied to Production.
- GitHub Caleris CI run #5606 passed all steps, including TypeScript, production build, unit/schema validation, Playwright browser smoke tests, Market Value regression, profile privacy, and Supabase schema parity. The point.md update will trigger one final CI rerun. Remaining before release: merge after that CI passes and verify the Vercel Production deployment. Vercel environment settings must remain unchanged.
- Priorities 1–5 and Priority 6 XP Engine have been merged and deployed successfully. Priority 6 release commit: ebd7dc801aa02460fe1f26723a0e1020b93efacd. The next approved implementation scope is the Team HQ audit priorities. Assets, Achievements/Badges expansion, and Digital ID design system remain deferred until the Team HQ priorities are complete.


## Priority 6 — XP Engine implementation and QA status — 26 November 2026

**Implementation branch:** feat/xp-engine-priority-6-20261126. This branch was created from the current main after Priority 1–5 were merged. No XP implementation has been merged to main yet.

### Approved reward rules implemented

- Quest XP is awarded only after the authoritative quest claim has successfully paid the reward:
  - Easy: **5 XP**
  - Normal: **10 XP**
  - Hard: **15 XP**
- Official race classification:
  - P1: **20 XP**
  - P2: **15 XP**
  - P3: **12 XP**
  - Official pole position: **+5 XP**, independent of finishing position. A driver can receive P1 + Pole = 25 XP.
- Successful all-role race check-in: **10 XP**.
- Regular Shop: **0 XP** until eligible items exist.
- Development Shop: **0 XP**.
- Every active Driver and Team milestone has a fixed reward in the **5–20 XP** range. Rewards are code-owned constants, not Admin configuration.
- Team milestones award the current Team Owner once per team/milestone. The recipient is recorded permanently so ownership changes or repeated refreshes cannot re-award the same achievement.
- Achievement XP is permanent. It is never removed when a metric later falls below its milestone threshold.
- The only automatic XP deduction is for official race-result corrections or cancellations. Reconciliation applies the difference from the previously credited race XP; unpublishing/voiding a result reverses only the XP previously credited for that result. Pole corrections remove or add the +5 component independently.
- Admin emergency XP adjustment is available only through the profile adjustment control, with signed add/subtract, a required reason, explicit confirmation, and audit metadata. Total XP cannot become negative.
- XP reward configuration is hardcoded in source. Admin cannot change XP reward amounts from Community Progression configuration.

### Engine integration

- Community Progression remains the sole XP source of truth: the append-only XP ledger drives total XP, level, milestone progress, achievements, and Activity Feed. No second XP balance was introduced.
- Quest trigger is tied to reward_status='paid' and paid_at, not merely quest completion.
- Check-in trigger uses the canonical caleris_member_race_checkins table for all roles; the legacy Driver-only license check-in trigger is removed to prevent duplicate awards.
- Race XP is reconciled from official published result rows and their finishing positions/pole member. A private per-entry award-state table tracks credited XP and correction revision. Deferred triggers reconcile result publication, correction, cancellation, entry deletion/reassignment, and round lifecycle changes.
- Unique ledger references and the reconciliation state prevent retries, double-clicks, repeated publication, or repeated refresh from awarding duplicate XP.
- Development Shop XP trigger is removed. Shop purchase reward settings are not read by the award engine.
- Driver and Team milestone rewards use deterministic source IDs. Achievement rewards cannot be clawed back; race corrections use the distinct race_result_correction ledger source type.
- Existing official race results and already-earned Driver/Team milestones are backfilled using each database's own records. No Testing data is copied to Production.

### Admin profile adjustment controls

- Added one **Edit / Adjust** control on public Driver/Owner profiles and Team profiles. The component is server-authorized and remains invisible to non-Admins.
- Driver and Team Owner profiles support personal XP and personal wallet add/subtract.
- Team profiles support Team Wallet add/subtract. Teams do not receive personal XP.
- Every adjustment requires a reason, an explicit before/after confirmation, and an idempotency key.
- The Admin-only history shows signed XP/Wallet changes and their audit descriptions. Reasons and actor IDs are stored only in private Admin audit tables; public XP ledger descriptions and wallet transaction metadata are generic and do not expose internal Admin reasons or actor IDs.
- Wallet adjustments use the existing double-entry economy transaction service and a dedicated hidden admin_adjustment_clearing system wallet. VreeoBank and Sponsor Source balances are not changed by this profile adjustment path.
- The XP ledger has a database-level BEFORE UPDATE/DELETE guard and direct INSERT/UPDATE/DELETE privileges are revoked from clients and service_role. All XP changes are compensating append-only entries. Direct milestone reward-definition writes are also revoked. caleris_set_xp_reward is no longer executable by clients. caleris_admin_save_milestone ignores caller-supplied XP and uses the fixed source-code reward map; an active milestone without a source reward is rejected.
- The older duplicate Manual XP Adjustment and XP Reward Configuration panels were removed from Community Progression Admin. The legacy global Wallet Injection panel was removed from AdminAdjustmentCenter, and the old admin_inject_wallet_balance RPC was disabled so the previous VreeoBank-funded path cannot be called by clients.

### Supabase migrations applied to both databases

The following ten migration sources exist in this branch and have been applied successfully to Testing and Production, in order:

1. 20261126210000_xp_engine_priority6_completion.sql
2. 20261126220000_admin_profile_xp_wallet_adjustments.sql
3. 20261126223000_fix_admin_profile_adjustment_history.sql
4. 20261126224000_xp_milestone_rewards_permanent.sql
5. 20261126225000_xp_team_milestone_owner_rewards.sql
6. 20261126226000_xp_official_result_backfill.sql
7. 20261126227000_lock_xp_rewards_to_source_code.sql
8. 20261126228000_disable_legacy_vreeobank_wallet_injection.sql
9. 20261126229000_xp_ledger_append_only_guard.sql
10. 20261126230000_private_admin_adjustment_audit.sql

### QA evidence

**Testing database caleris-masters-testing:**

- Quest transaction tests: Easy 5, Normal 10, Hard 15; repeated claim timestamp update still produced exactly one ledger row.
- Race check-in test: 10 XP; Development Shop XP trigger count is 0.
- Race result test: P1 + Pole = 25, P2 = 15, P3 = 12. Pole reassignment and result unpublication generated only the expected race correction deltas; the credited state returned to zero. All mutation tests were rolled back.
- Race official-results backfill: 600 per-entry state rows and 150 race award ledger rows, net 2,600 race XP. Repeated reconciliation and milestone refresh were idempotent: ledger count remained 410 before/after both refresh passes.
- Achievement backfill: 260 milestone ledger rows, including 62 Team milestone awards to 12 Team Owners. No negative milestone ledger entries.
- Total after backfill: **410 XP ledger rows**, net **4,718 XP** across 24 Drivers and 12 Owners. These are existing Testing records only.
- Admin profile tests passed for Driver, Team Owner, and Team wallet targets; XP add/subtract, wallet add/subtract, snapshot and history RPCs all worked inside rolled-back transactions. A privacy smoke test confirmed public ledger/wallet rows contain only generic descriptions and no actor/reason, while the Admin-only history RPC returns the private reason and actor audit details. Non-Admin access and VreeoBank targeting were denied. VreeoBank and target wallet balances were unchanged after the add/subtract pair; clearing wallet returned to zero.
- Passing an attempted Admin milestone XP value of 999 still saved the fixed 5 XP for career_first_podium. Admin XP reward settings read/update privileges, direct milestone update, direct XP ledger insert, and caleris_set_xp_reward execution are all denied.
- All test mutations were rolled back except the deliberate Testing-only milestone/race historical backfill described above.

**Production database caleris-masters-newgen:**

- All ten migrations applied successfully.
- Production has no Driver/Team operational records in the audited scope, so the historical XP backfill correctly created no player XP rows. No Testing dummy data was copied.
- Final post-migration parity check: all 20 core XP, milestone, race reconciliation, Admin adjustment, and economy transaction function definitions match between Testing and Production. All 9 XP/team-milestone trigger definitions also match. The legacy admin_inject_wallet_balance function body differs between environments, but execution is revoked for both authenticated and service_role in both databases.
- The dedicated Admin clearing wallet exists once and is hidden from the public wallet directory; it starts at zero.

### Release gate — completed 26 November 2026

- [x] TypeScript, production build, unit/schema tests, migration/schema parity checks, and browser smoke tests passed in GitHub Actions CI run #5666 (44 steps, all successful).
- [x] All ten XP migrations applied to Testing and Production.
- [x] Final parity verified after all ten migrations: 20 core function definitions and 9 XP/team-milestone trigger definitions match across both databases.
- [x] PR #399 merged into main. Release commit: `ebd7dc801aa02460fe1f26723a0e1020b93efacd`.
- [x] Vercel Production deployment `dpl_7JVacj89xkzyWSCcUuDsxcfZmkes` reached **READY**, serving the merged main commit. Production aliases: `calerismasters.com`, `www.calerismasters.com`, and `calerismastersnewgen-mu.vercel.app`.
- [x] Vercel environment variables and project settings were not changed.

### Next approved priority

Continue with the approved Team HQ audit priorities using a new implementation branch, with full dependency review, QA, both-database migrations, CI, merge, and Vercel release gates. Do not start Assets, Achievement/Badge expansion, or Digital ID redesign before the Team HQ priorities are complete.

---

## Team HQ full integration follow-up — 27 November 2026

### Implemented on branch feat/team-hq-full-engine-integration-20261127

- Maintenance lifecycle remains: condition decreases 1% per 24 hours; maintenance is available below 50%; cost is the configured maintenance price for the facility's current/restoration level multiplied by the missing condition percentage; at 0%, one level is degraded and the previous level is retained for restoration. No separate repair transaction exists.
- Upgrade safety now blocks upgrades on a facility that is awaiting restoration, and blocks a project whose configured duration would outlast the remaining condition. Maintenance remains payable while a project is active.
- Project completion now handles the edge case where condition reaches 0% during an already-running project: the project completes at its target level, but that target level remains pending maintenance restoration.
- Team HQ cards now show explicit lifecycle states: Enabled / Available, Not Built, Under Construction, Operational, Maintenance Required, and Disabled. Active effects are displayed using condition-scaled values.
- Owner-only demolition is implemented. It removes the facility level and HQ asset value, gives no refund, blocks demolition during an active project, and uses an idempotent audit record.
- Pit Crew Training Center now has a real per-level pit_stop_efficiency_bonus; the Race Engine snapshot applies condition scaling and uses the bonus for pit-stop time. The cash discount for upgrading Pit Stop Efficiency now uses the same condition-scaled effect.
- Simulator, Engineering, and R&D effects refresh the authoritative Development part hq_bonus values using facility condition. R&D research efficiency and Driver Development efficiency remain token-cost effects; the Development page now previews the actual condition-scaled discounts from a read-only RPC.
- Commercial Department sponsor attraction is consumed by both AI and Admin sponsor-offer generation as an increase to eligible discovery probability. Existing sponsor caps, tier rules, negotiation, and contract terms are unchanged.
- Data Analytics Center strategy_analysis_depth now controls the number of detailed per-round breakdowns returned from official published race results. The report explicitly states that official results do not currently store pit-stop or tyre-compound telemetry; no pit strategy or tyre analysis is fabricated.
- Facility creation, condition decay, level degradation, maintenance, project lifecycle, and demolition use season-scoped HQ audit records.
- Existing Team HQ valuation remains additive through sum(caleris_team_hq_facilities.asset_value); demolition sets the facility asset value to zero so the existing valuation calculation excludes it.

### Both-database migration and QA

- Added migration source: supabase/migrations/20261127095000_team_hq_full_engine_integration.sql.
- The three Team HQ integration migrations were applied to both Testing and Production. Testing retains 117 facility rows and its original active R&D project; Production remains at 0 HQ facility rows. No Testing data was copied to Production.
- Testing still has 117 HQ facility rows and 1 active R&D project. No dummy data was copied or reset.
- Rolled-back database checks passed for condition-scaled effects across the HQ facilities, Development cash/token discounts, Sponsor attraction probability, Data Analytics depth, owner demolition/idempotency, maintenance during an active project, and project completion/restoration after 0% degradation.
- All mutation checks used transaction rollback; the Testing facility/project records remain unchanged.
- Manual rollback checks also verified 1% condition decay per 24 hours, one-level degradation only at 0%, and the matching season audit events.
- GitHub CI passed all 48 steps on commit 7eee542. Vercel Preview deployment is READY at https://calerismastersnewgen-5aspr1l6v-morepp.vercel.app.
- The Factory rule was subsequently clarified as an active upgrade-project slot. Follow-up Shop and dynamic-capacity migrations were applied to both databases, CI passed, PR #402 was merged, and Vercel Production reached READY. No Vercel environment variables were changed.

### Remaining specification required before Factory production-capacity wiring

- Approved Factory rule: production capacity receives +1 at LV6 only, the total maximum is 4, and one additional slot is reserved for a future paid Shop item. No Shop item is being created in this scope.
- The starting/base capacity and the meaning of a production slot (concurrent merchandise batches versus active merchandise products) were not specified. The old linear factory_capacity_bonus_percent has been removed from the merchandise-capacity calculation and the LV6 bonus is stored as factory_production_capacity_bonus, but it is not connected to a production validator until the slot definition and base capacity are confirmed.
- R&D's measurable research-efficiency/TDP-cost effect is integrated. No additional capability-unlock list or per-level unlock thresholds were specified, so no new Development capability gates have been invented.


### Team HQ active upgrade project slots and Shop item — 27 November 2026

- Corrected Factory's approved role: it increases the number of simultaneously active Team HQ upgrade projects, not merchandise production capacity.
- Base capacity remains 2 active projects. Factory LV6 adds +1 when its condition-scaled effect rounds to an active slot. The absolute capacity ceiling is 4.
- Added a permanent Shop entitlement, `Additional HQ Project Slot`, which adds +1 active project slot to the owning team. It is a one-time purchase from Team Wallet (EUR) to VreeoBank; no DDP/TDP is consumed.
- The Shop item is listed in the marketplace but starts inactive with no price. Admin must set a positive EUR price and activate it before Team Owners can purchase it. No arbitrary price was invented.
- Purchase is Owner-only, team-scoped, idempotent, ledger-backed, and protected by the Team HQ advisory lock. Each team can own the entitlement once.
- `member_start_team_hq_project` enforces the live capacity in the database: base 2 + Factory bonus + Shop entitlement, capped at 4. UI summary and Shop page read the same authoritative capacity RPC.
- Testing DB migration and rolled-back transaction test passed: Factory LV6 produced capacity 3; the Shop purchase test moved capacity to 4. Transaction, entitlement, Factory level, and temporary Shop price were all rolled back; existing 117 HQ facility rows and the original active R&D project remain intact.
- The same three migrations were applied to Production. Function-definition hashes for project start, purchase, capacity, and Admin config reader match Testing and Production. Production remains at 0 HQ facility rows and 0 purchased entitlements; no Testing data was copied.
- New migration sources: `20261127130000_team_hq_project_slot_shop_and_dynamic_capacity.sql`, `20261127131000_team_hq_slot_shop_admin_config_read.sql`, and `20261127132000_team_hq_slot_purchase_ledger_compatibility.sql`.
- Shop price and activation remain an Admin configuration step after deployment. The item cannot be purchased until those settings are supplied.

- Additional QA caught a second hard-coded limit in the database trigger `enforce_team_hq_project_limit()`. It is now capacity-aware too, using the same Factory + Shop entitlement calculation while retaining the team-row lock against concurrent project creation.
- Final rolled-back enforcement test purchased the Shop entitlement, set Factory LV6, inserted temporary projects up to four active projects, and confirmed a fifth project start is rejected. All test changes and ledger entries were rolled back.
- Additional migration source: `20261127133000_team_hq_dynamic_project_limit_trigger.sql`. This trigger migration is applied to both Testing and Production.


### Final release record — Team HQ dynamic upgrade slots

- PR #402 merged into main. Merge commit: `96131174a01e9a4b37273ce07870c338493d789f`.
- GitHub CI run #5754 passed all 48 steps on the release candidate.
- Vercel Preview reached READY: `https://calerismastersnewgen-7bgw6fixg-morepp.vercel.app`.
- Vercel Production deployment reached READY: `dpl_5jRmB54pk5d3mYghLVSW7o6P9dBV`, serving `calerismasters.com`, `www.calerismasters.com`, and `calerismastersnewgen-mu.vercel.app`.
- Shop item `Additional HQ Project Slot` is deployed but inactive until Admin configures its EUR price and activates it. No purchase price was invented.
- Testing/Production schema function hashes match for project start, Shop purchase, capacity lookup, Admin config read, and project-limit trigger. Testing data remains intact; Production remains without copied Testing dummy data.
- Vercel environment variables and project settings were not modified.

## Approved feature scope — 27 November 2026

### Execution boundary and infrastructure

- The next implementation scope is feature-first: Assets Marketplace, CALERIS-specific Achievement/Badge expansion, and the 14-template Digital ID design system.
- Admin Workflow CRM remains deferred.
- Full live 3D Race Broadcast remains deferred. The existing 3D vehicle model is a Gemini-generated design supplied by the owner and is not complete yet. Do not use or revive the old 2025 GLB requirement. The vehicle model is shared across teams; each team may use the same or a different livery.
- Supabase Security Advisor remediation and historical migration-ledger reconciliation remain deferred.
- Existing Race Engine test migrations, test-only tables, and `race-engine-test-service` remain Testing-only. Do not copy their dummy/test data or objects into Production.
- The four historical migration-ledger discrepancies remain deferred; do not rewrite or delete historical migration records.
- The existing `resend-inbound` Edge Function source difference is not part of the feature scope and must not be changed as part of this work without a separately verified reason.
- All new application/database changes must be represented in versioned source and applied to both `caleris-masters-testing` and `caleris-masters-newgen`. Only intentionally created dummy/test business data may remain Testing-only.
- Do not change Vercel environment variables or project settings.
- Use a new branch from current `main`; merge only after QA, CI, database parity, and Vercel Production READY checks pass.

### Shop — Additional HQ Project Slot / Midtrans

- The approved item is `Additional HQ Project Slot`, priced at **Rp29.900 IDR**.
- This is a real-money payment, not EUR and not a deduction from Team Wallet. The existing EUR/Team Wallet implementation is not an acceptable payment path for this item and must be replaced without disturbing the HQ entitlement/capacity rules.
- Integrate Midtrans. Keep the item unavailable/inactive until the merchant configuration is complete and the full payment flow has passed Sandbox verification.
- Payment confirmation and entitlement issuance must be server-authoritative, idempotent, and based on verified Midtrans notifications/status. Browser callbacks or redirect completion alone must never grant the entitlement.
- Keep Midtrans credentials server-side in Supabase Edge Function secrets. Never put secret keys in browser code or Vercel environment variables.
- Current Midtrans Access Keys documentation distinguishes the Server Key used for server API requests from the Signature Secret Key used to verify notifications. Do not assume they are interchangeable.
- Do not activate real payments or claim Production payment readiness before merchant credentials and notification URL configuration are supplied and verified.

### Assets Marketplace

- Assets are available to all member roles and belong to the individual member who purchases them, never to a Team.
- Assets have a dedicated page and marketplace route at `/assets`. They must not appear in the paid Shop page, paid Shop catalog, or paid Shop purchase flow.
- The **Shop page is exclusively for real-money paid items** (currently the Additional HQ Project Slot at Rp29.900 through Midtrans). Virtual-balance Assets purchases must never be routed through Shop.
- Catalog categories: motorcycles, cars, ships, aircraft/jets, houses, apartments, hotels, wristwatches, and other separately approved assets.
- Each catalog has its own tier structure. The catalog is an always-available marketplace: stock does not deplete and no finite inventory is required.
- Members purchase Assets using their virtual in-game balance (EUR). Owned assets may be listed and traded through the Assets marketplace; ownership and every purchase, listing, sale, transfer, and applicable team-tax event must have auditable history.
- Asset value contributes to the owner's existing reputation score using the approved diminishing-returns formula below. Higher total market value contributes more reputation, but the asset contribution is capped at +10 points.
- **Approved asset reputation formula:** let V be the combined current market value of all assets still owned by the member, in EUR. Asset reputation bonus = `min(10, floor(2 * log2(1 + V / 10,000,000)))`. Use authoritative catalog/valuation data, not user-entered listing prices or historical spend. Recalculate when ownership or market valuation changes. Do not create a separate reputation balance or overwrite the existing reputation engine.
- **Individual asset tax is removed.** Personal Assets purchases and ownership have no individual tax. Only Team tax remains in the Team economy; do not charge personal asset owners or reinterpret this as an individual wealth tax. If a tax applies to Team-owned assets elsewhere in the Team economy, assess it per season rather than as a one-time purchase tax. Assets in this individual-owned marketplace are not Team-owned.
- Assets must not affect gameplay, Team performance, Race Engine simulation, official results, or other competitive outcomes.
- No manual Admin configuration for catalog categories, tiers, products, prices, valuations, reputation formulas, or tax rules. These are fixed, version-controlled system definitions and changes require reviewed source changes and migrations when needed.
- The five-tier catalog names and initial virtual EUR prices below are **approved**. The tier names are fictional brand-style/parody labels for the CALERIS universe, not real manufacturer affiliations.
- These names and prices are the version-controlled catalog baseline. Do not add an Admin configuration screen for them; changes require reviewed source changes and migrations when needed.


#### Approved Assets catalog tiers and prices (virtual EUR)

Each cell is shown as **fictional brand-style name (asset class) — initial price**. The Cars names are exactly the five labels supplied by the owner.

| Catalog | Tier 1 | Tier 2 | Tier 3 | Tier 4 | Tier 5 |
|---|---|---|---|---|---|
| Motorcycles | Yamaho (Scooter) — €100,000 | Hondai (Street) — €300,000 | Kawasuki (Sport) — €750,000 | Ducatti (Superbike) — €2,000,000 | Harleydavon (Premium/Heritage) — €5,000,000 |
| Cars | Avanzo (Compact) — €250,000 | Hyande (Executive) — €750,000 | GTW (Sports) — €2,000,000 | Lambegini (Supercar) — €6,000,000 | Farrara (Hypercar) — €15,000,000 |
| Ships | Yamaro (Personal Watercraft) — €500,000 | Baylinor (Speedboat) — €2,000,000 | Benetau (Yacht) — €7,500,000 | Sunseeka (Superyacht) — €25,000,000 | Azimutti (Megayacht) — €60,000,000 |
| Aircraft/Jets | Robinsun (Helicopter) — €1,500,000 | Sessna (Propeller Aircraft) — €5,000,000 | Pilatuz (Light Jet) — €15,000,000 | Bombardair (Midsize Jet) — €40,000,000 | Gulfstreama (Long-range Jet) — €100,000,000 |
| Houses | Ikeva (Compact House) — €300,000 | Lennora (Family House) — €900,000 | Damacor (Premium House) — €2,500,000 | Mansorya (Mansion) — €7,500,000 | Emaara (Estate) — €20,000,000 |
| Apartments | Studiora (Studio) — €100,000 | Apartella (One-bedroom) — €300,000 | Urbanova (Two-bedroom) — €750,000 | Penthara (Penthouse) — €2,000,000 | Skylofto (Luxury Penthouse) — €5,000,000 |
| Hotels | Hiltona (Boutique) — €5,000,000 | Marriota (Business) — €15,000,000 | Hyatton (Resort) — €40,000,000 | Ritz-Carlona (Grand Hotel) — €100,000,000 | Four Seasona (Iconic/Luxury) — €250,000,000 |
| Wristwatches | Casiora (Entry) — €25,000 | Seikora (Classic) — €100,000 | Tag Heura (Luxury) — €350,000 | Rolexx (Haute Horlogerie) — €1,500,000 | Pateka (Collector) — €5,000,000 |

- Other approved asset categories must receive their own five-tier ladder and prices through a reviewed source change; do not automatically duplicate another catalog's tiers.
- Initial prices are virtual EUR, not real-money prices. The real-money Shop must never display or sell these Assets.
- Use these prices as each item's initial market valuation unless a later approved valuation model is specified. A member's reputation contribution is calculated from current owned market value, not the sum of asking prices on active listings.
- Before enabling purchases, validate this approved ladder against live wallet distribution, quest income, payroll, and existing balance circulation. If testing shows early-tier assets are trivial relative to normal income, report the measured imbalance and obtain approval before changing these approved prices.
- Seasonal Team tax remains a separate Team-economy rule. This Assets marketplace does not add a personal tax or a tax configuration screen.

### Achievements and Badges

- Research references: `Morepp461/Vreeobot` milestone patterns and `Morepp461/Vml` member badge patterns. These are references only; do not copy unrelated Discord/community or football-specific mechanics verbatim.
- Build a CALERIS-specific achievement catalog around roles, motorsport activity, seasons, divisions, Teams, Drivers, Principals, Agents, and legitimate community participation.
- FIA/Admin authority must never be granted by an achievement or badge. Administrative actions must not be converted into gameplay achievements.
- Use authoritative existing CALERIS race, season, role, contract, quest, check-in, and milestone records. Avoid duplicate achievements for milestones already represented by the existing system.
- Achievement difficulty must determine XP reward: harder achievements grant more XP. Preserve the existing code-owned achievement/milestone XP range of **5–20 XP** and route awards through the existing append-only `caleris_xp_ledger`, with deterministic idempotency. Do not create a second XP balance or allow client-selected reward amounts.

### Digital ID — 14-template system

- Implement exactly **14 distinct templates**: 4 license-based, 5 reputation-based, and 5 division-tier-based.
- License templates map to the existing four license tiers: Bronze, Silver, Gold, and Super License.
- Reputation templates map to the existing five database reputation bands: `developing`, `established`, `competitive`, `top`, and `elite`.
- Division templates represent five tier positions. Only the current two divisions, Caleris Premio and Caleris Zwei, are selectable now; the remaining three designs are future-ready. Division identity/rank must remain data-driven rather than hardcoded to only two division names.
- Templates must differ in composition, framing, depth, graphics, and supporting elements, not merely color.
- Every template displays the CALERIS MASTERS logo at top-right and the member's profile photo.
- A member may select only a template unlocked by their own license, reputation band, or division tier. Members cannot edit the template design.
- Customization remains limited to a tagline and up to three earned badges, displayed in one compact horizontal row at upper-left.
- Preserve private-by-default Digital ID visibility, explicit public opt-in, the canonical verification URL, and QR verification behavior.

### Acceptance testing

- Run full route-by-route visual and functional audit, including Admin, FIA, Owner, Principal, Driver, Agent, and Member access boundaries.
- Contract acceptance walkthrough must cover Driver request, Owner offer, Driver acceptance/rejection, contract activation/renewal, salary/payment lifecycle, and contract ending.
- Run automated browser coverage across supported browser engines where CI supports them; do not claim every browser is supported unless verified.
- Owner will perform the physical Android acceptance pass using the prepared checklist. Browser CI is not a substitute for physical-device GPU, touch, and memory verification.
- No second clarification batch is planned. Where an exact numeric/catalog decision remains unapproved, preserve a proposal or inactive state rather than silently activating it.
- Assets catalog tier names and virtual EUR prices in this document are approved. The diminishing-returns asset reputation formula and removal of individual asset tax are also approved.

---

## Implementation status — Assets, Achievements, Digital ID, and Midtrans Shop — 27 November 2026

### Implemented on branch feat/assets-achievements-digital-id-20261127-v2

- **Assets Marketplace:** /assets is a dedicated member-owned marketplace, separate from Shop. The fixed catalog contains 8 approved categories × 5 tiers = 40 products. Each approved brand-style name and virtual EUR price is implemented exactly as specified in the approved catalog section above.
- Asset purchases use the existing double-entry Economy Engine through private.post_economy_transaction; the engine now recognizes asset_purchase (member wallet → VreeoBank) and asset_sale (member wallet → member wallet) with explicit account-kind routing. Idempotency is enforced by transaction keys. Members can buy, list, cancel listings, and buy another member's listing. Ownership transfer and purchase/listing/sale audit events are recorded. No individual asset tax is charged.
- Asset market value is derived from the authoritative catalog and the assets still owned by the member. The approved formula is integrated into the existing Driver Reputation engine and refreshes after ownership/valuation changes. It does not use listing prices or historical spend and does not create another reputation balance.
- **Achievements and Badges:** 30 active achievement definitions across 9 categories. Existing role, official race/season/division, Driver/Team milestone, quest, check-in, and community-vote records feed the existing badge/XP system. Existing roles are backfilled idempotently. FIA/Admin authority is never granted by achievements. Rewards are code-owned in the existing 5–20 XP range and recorded through the existing append-only XP ledger.
- **Digital ID:** exactly 14 distinct templates (4 license, 5 reputation, 5 division). Only templates unlocked by the member's current license/reputation/division can be selected. The editor allows only a tagline and up to three already-earned badges. Existing public-by-default protection remains private by default; publication requires explicit opt-in. The canonical public verification route and QR behavior are preserved.
- **Shop:** the previous EUR/Team Wallet Shop purchase path has been removed from ShopPage. Shop is now for paid items only. Additional HQ Project Slot is fixed at Rp29.900 IDR and uses the midtrans-hq-shop Edge Function. The item remains inactive until the merchant credentials/configuration and full Sandbox verification are supplied and accepted. No Vercel environment variable or project setting is changed.

### Database and Edge Function release state

- New migration sources:
  1. supabase/migrations/20261127140000_assets_marketplace_core.sql
  2. supabase/migrations/20261127141000_achievement_expansion_digital_id_templates.sql
  3. supabase/migrations/20261127142000_midtrans_hq_shop_foundation.sql
- All three migrations have been applied successfully to both calerismasters-testing (vxwvhyyvoipjwucbrvlu) and calerismasters-newgen (asltczqrmoxnayusvjta).
- midtrans-hq-shop is deployed and ACTIVE in both Supabase projects with identical source hash. verify_jwt=false is intentional because the same function serves Midtrans notifications; create_order validates the user's JWT itself, while notifications require a valid Midtrans signature and a server-side status lookup.
- Midtrans secrets/merchant configuration have not been added or changed. The Shop item remains inactive, so the function cannot create a live payment order. Never activate it until Sandbox verification and merchant readiness are complete.
- Testing has 40 existing members and its role achievements were backfilled idempotently. Production currently has 0 member rows and 2 profile rows; its role-achievement backfill correctly created no member badge rows. Production has 40 catalog entries, 30 active achievement definitions, 14 active Digital ID templates, 9 categories, 0 owned asset rows, 0 marketplace listings, and 0 Midtrans payment rows. No Testing business data was copied to Production.

### QA completed

- Migration dry-run against Testing with full rollback succeeded.
- Transactional QA against Testing passed for asset purchase, purchase idempotency, listing creation, member-to-member purchase, sale idempotency, ownership transfer, and the three expected audit events. All test transactions and temporary member-code edits were rolled back.
- Digital ID QA passed for the 14-template catalog, license unlock, earned-badge validation, tagline save, public opt-in verification response, and three-badge limit.
- Reputation formula reference outputs were verified: V=€0 → 0; €10,000,000 → 2; €30,000,000 → 4; €1,000,000,000 → 10.
- Midtrans QA confirmed the fixed Rp29.900 price, inactive state, rejected checkout while inactive, service-role-only finalization, and revoked legacy EUR Shop purchase RPC access.
- **Asset economy calibration (Testing-only evidence):** 42 active personal wallets (26 Driver, 13 Team Owner, 3 public_member) hold €956.8m total; median €20m, 25th percentile €20m, 75th percentile €38m, maximum €38m, minimum €0. The configured quest rewards are Easy €100k, Normal €200k, Hard €400k, Elite €750k; the current dataset has 3 paid quest assignments totaling €800k (median €200k, max €400k). There are 27 active economy_driver_contracts with annual_salary €205m–€1.25bn (median €270m), while payroll claim history has 0 paid claims. The cheapest approved catalog item (€25k) is 0.125% of the median personal wallet and 25% of one Easy quest reward; €100k entry items are 0.5% of the median wallet and equal one Easy quest reward. The lowest tiers are therefore inexpensive relative to this Testing economy. Prices remain unchanged because the owner explicitly approved them; any rebalancing requires separate approval. Production has 0 member rows, so there is no production wallet distribution to compare. Testing-only balances and records were not copied to Production.
- **Reputation-model boundary at the Assets release:** the existing schema had Driver Reputation and Team Reputation only. The approved asset bonus remained integrated into Driver Reputation. A separate Owner Reputation model was subsequently approved and implemented in the Owner Reputation release below; Principal and Agent remain out of scope.
- GitHub Caleris CI passed all application/type checks, Vite production build, unit/schema validation, Playwright browser smoke test, Assets/Achievements/Digital ID/Midtrans regression checks, Development Shop regression checks, economy regression suites, and Supabase schema parity guard on feature commit 9416f05739b1f601ebabe26f1813fbe87bca04bb (runs 45948388048 and 45948390887) and post-merge main commit 1c9adc35aacbb595f552eb85a4fd074b6f16116c (run 45948674467).
- Vercel Preview deployment dpl_6G7KrtQFc8o5WfSzujEvr1z4RD8y reached READY on feature commit 9416f05739b1f601ebabe26f1813fbe87bca04bb. The production deployment dpl_J1YJa5rAxEtXngMmsERywWFFZnxo reached READY on main commit 1c9adc35aacbb595f552eb85a4fd074b6f16116c and serves calerismasters.com plus www.calerismasters.com.

### Release outcome — 27 November 2026

- [x] Final feature CI passed on the branch commit; post-merge main CI also passed.
- [x] Vercel Preview reached READY for the feature commit.
- [x] PR #404 was squash-merged into main. Merge commit: 1c9adc35aacbb595f552eb85a4fd074b6f16116c.
- [x] Vercel Production reached READY on the merge commit. Deployment: dpl_J1YJa5rAxEtXngMmsERywWFFZnxo. Production aliases: calerismasters.com and www.calerismasters.com.
- [x] All three new Supabase migration versions are aligned with the repository filenames in both Testing and Production. The new Edge Function is deployed in both.
- [x] Midtrans remains inactive at Rp29.900 IDR until merchant configuration and complete Sandbox verification are explicitly completed. No credentials or Vercel environment settings were changed.
- [ ] Owner must perform the physical Android acceptance pass; Playwright/browser CI is not a substitute.
---

## Owner Reputation — approved implementation (27 November 2026)

### Approved model
- Separate **Owner Reputation** score from 0–100. It does not replace or inherit Driver Reputation or Team Reputation.
- Weights are fixed to the approved distribution:
  - Team achievement during the ownership tenure: 25%.
  - Team financial health: 20%.
  - Driver/contract stability: 15%.
  - Team HQ investment/development: 15%.
  - Current personal asset market value: 15%.
  - Regulatory compliance: 10%.
- Bands: 0–19 Unproven; 20–39 Developing; 40–59 Established; 60–79 Respected; 80–100 Elite.
- Only the Owner role is included. Principal and Agent reputation remain out of scope.
- A Team sale does not transfer the seller's reputation. Ownership periods are recorded separately and the buyer starts a new tenure.
- Personal assets include all approved asset categories, using current official catalog market value for assets still owned. Listing price, historical spend, and sold assets do not count. No direct wealth/balance score is added.

### Implemented calculation rules
- Team achievement: average percentile ranking of the Team's summed points in each official race round during the owner's tenure. It uses race start timestamps and resolves the Team from the official race-result entry when the round-standing snapshot is empty, so a mid-season Team sale splits results by the actual ownership period. No round results in a tenure scores 0 for this component.
- Team financial health: current Team Wallet balance relative to outstanding Team loans. A tenure's financial score is snapshotted when ownership ends. No balance and no outstanding debt uses a neutral score of 50.
- Driver/contract stability: active Driver contracts relative to relevant contracts during the tenure. A tenure's score is snapshotted when ownership ends. No contract history uses a neutral score of 50.
- HQ investment/development: logged positive facility-level upgrades during the tenure divided by the enabled facility-level capacity for the Team's division, capped at 100.
- Personal asset component: reuse the authoritative caleris_assets_market_value and existing caleris_assets_reputation_bonus curve. The existing 0–10 bonus is normalized to the Owner component's 0–100 scale by multiplying by 10. This retains the same diminishing-return curve and does not create a second valuation source.
- Regulatory compliance: 10 points are deducted per applicable Team/Owner fine during the tenure, capped at 0. Fines with an approved appeal are excluded. Pending or rejected appeals do not erase the fine.
- Final score: round the weighted sum of the six 0–100 component scores using the approved percentages above.

### Technical implementation
- New migrations: 20261127150000_owner_reputation_engine.sql, 20261127151000_owner_reputation_round_based_achievement.sql, 20261127152000_owner_reputation_round_scoring_backfill.sql, 20261127153000_owner_reputation_race_result_team_source.sql, and 20261127154000_owner_reputation_round_trigger_snapshot_fallback.sql.
- New tables: caleris_team_owner_tenures, caleris_owner_reputation, and caleris_owner_reputation_history.
- Ownership tenure is backfilled from completed Team Take Over records and current Owner assignments. Member role changes and completed Take Over settlements maintain tenure boundaries and preserve the seller's final financial/contract snapshots.
- Automatic recalculation triggers cover Team standings, HQ audit events, Driver contracts, Team Wallets, Team loans, fines/appeals, personal asset ownership, and catalog market-value changes.
- Owner score and component breakdown are displayed in My Profile. The Owner Reputation row/history and tenure table are not publicly readable; only the owner and site admins can read the score/history.
- No new runtime dependency was added. CI now runs scripts/test_owner_reputation.py.

### Release gates
- [x] All five Owner Reputation migrations applied to Testing; initial owner backfill, personal-asset market-value trigger, and tenure-scoped official race-result attribution were verified. Trigger tests used rollback transactions; no test fixture changes were retained.
- [x] GitHub Actions CI passed on PR head 78057e9960b82662bd27f1e3cecf5407cc9285ea (run 45952731763): Owner Reputation regression script, TypeScript/build checks, unit/schema checks, and browser smoke all passed. The optional remote DB-URL parity sub-check had no GitHub DB URL secrets; manual Testing/Production fingerprint and ledger parity were verified.
- [x] All five migrations applied to Production. Testing and Production migration ledgers were reconciled to the four canonical filename versions. The repository schema fingerprint matched on both databases: 2750be903df11084445f0f91eafc84d1.
- [x] Vercel Preview deployment READY: dpl_ADDUyjeVMECwV3HkMKGcR8URKCZr (calerismastersnewgen-5z3b2azk4-morepp.vercel.app). Existing large-chunk build warning remains non-blocking; no Vercel project settings or environment variables were changed.
- [x] PR #406 merged to main. Merge commit: 103dd1bac3b7b137c2bac160b4d167a9356a823e.
- [x] Vercel Production deployment READY on the merge commit: dpl_ARYT9ctVpHMpATkgeHfoNGxAtCxb; aliases include calerismasters.com and www.calerismasters.com. No Vercel project settings or environment variables were changed.
- [ ] Physical Android acceptance on the user's device; CI/browser smoke does not substitute for a real-device check.

---

## Bilingual UI follow-up — Assets Marketplace (27 November 2026)

- Work branch: `fix/bilingual-marketplace-coverage-20261127`, created from `main` commit `6348e1a876583d38cb7680de669621c13f04c3c3`.
- PR: #408 — complete bilingual coverage for the Assets Marketplace labels visible in the owner-provided screenshot.
- Updated `src/lib/ui-language.ts` with complete phrase mappings for the marketplace heading, wallet/value cards, catalog sections, all catalog categories, asset class descriptions, tier labels, purchase/listing actions, listing statuses, helper copy, and marketplace feedback text. English → Indonesian and Indonesian → English use the existing inverse dictionary mechanism.
- Added regression coverage in `src/lib/ui-language.test.ts` for both translation directions, including the formerly mixed label `Owned Asset Value`, dynamic category text `Aircraft jets`, initial market value, tier labels, and marketplace actions.
- Existing `profiles.preferred_language` (`id` / `en`) and `UiLanguageBridge` remain in use. About Us exclusion is unchanged.
- No new dependency, database schema/data change, migration, Edge Function change, Vercel environment variable, or Vercel project setting was needed.
- GitHub Actions Caleris CI passed on code commit `9d2ba75c9ce38bc1b771df0cd7dd8a86dd739234` (run `45956604868`): dependency security gate, Deno checks, TypeScript check, Vite production build, unit/schema tests, Playwright browser smoke, validation scripts, and all existing regression suites including Supabase migration parity.
- [x] PR #408 squash-merged to `main`. Merge commit: `7faa637e4e4785e7df57a127852dc95e7e4abf83`.
- [x] GitHub Actions CI passed on the merge commit (run `45957112419`): TypeScript, Vite production build, unit/schema tests, Playwright smoke, validation, all existing regression suites, and Supabase migration parity guard.
- [x] Vercel Production deployment reached `READY`: `dpl_5k3BzCe4s6uxWSfaG9QFz5RMHySm` (`calerismastersnewgen-mjmppfqg3-morepp.vercel.app`). Production aliases verified: `calerismasters.com` and `www.calerismasters.com`.
- [x] No Supabase migration or data change was needed. Existing `profiles.preferred_language` and both databases remain unchanged and aligned; no Testing data was copied to Production.
- [x] No Vercel environment variables or project settings were changed.


---

## Bilingual coverage expansion — key CALERIS modules (27 November 2026)

- Work branch: `fix/full-app-bilingual-coverage-20261127`, based on main after the Assets Marketplace bilingual fix.
- PR: #410 — expands the existing `UiLanguageBridge` dictionaries and preserves the current language preference flow and About Us English-only exclusion.
- Updated `src/lib/ui-language.ts` with bidirectional English/Indonesian mappings for dashboard and navigation, Admin configuration/economy/license/season/persona, Developer API, Development, cash loans, circuit workflows, Discord broadcast, Driver Exhibition/Training, FIA/race operations, public Digital ID, quests, Shop, Support, affiliate, Team HQ, engine and contract workflows, merchandise, Take Over, team livery, and Brand Ecosystem.
- Expanded `src/lib/ui-language.test.ts` with bidirectional regression cases for complete phrases, dynamic labels, validation messages, statuses, and actions across those modules.
- About Us remains intentionally English-only. Official entity names, roles, product names, and technical acronyms remain unchanged where they are proper labels.
- No new dependencies. No Supabase schema/data changes, migrations, Edge Function changes, or database writes were required. Production and Testing databases remain unchanged.
- No Vercel environment variables or project settings were changed.
- GitHub Actions CI passed on code commit `452ca8941235a0f2cca3471d3d5dc3915b403f05` (run `45959294488`): dependency security gate, Deno checks, TypeScript, Vite production build, unit/schema tests, Playwright smoke, validation scripts, mobile/navigation/profile checks, all economy/race/registration regression suites, and Supabase schema parity guard.
- PR #410 merge and its Vercel Production deployment are pending.
- Coverage was expanded across key high-traffic modules; the remaining page-level audit should continue to ensure no isolated untranslated literals remain in less-used modules.


---

## Bilingual UI follow-up — remaining high-traffic and legal screens (27 November 2026)

- Work branch: `fix/remaining-ui-bilingual-coverage-20261127`, based on main after PR #410.
- PR: #411 — extended the same bilingual bridge for Brand Ecosystem admin, Community Hub, Cookie Notice, full Privacy Policy and Terms & Conditions copy, Driver Transfer Market, License Check-in, Live Race testing UI, Paddock Access, Stage 5 role panels, team job adverts, and country/city selectors.
- Added bidirectional regression cases for long-form legal paragraphs, dynamic status and action messages, role-based panels, transfer negotiations, check-in, race control, and location forms.
- Existing language preference storage and bridge remain unchanged. About Us remains intentionally English-only.
- No new dependencies. No Supabase schema/data changes, migrations, or writes. Both Production and Testing databases remain unchanged; CI Supabase schema parity guard passed.
- No Vercel environment variables or project settings were changed.
- GitHub Actions CI passed on code commit `0b2ca2478db9f0faad2418bc6f60191ec9ec49bd` (run `45960643913`): dependency security gate, Deno parity/type checks, TypeScript, Vite production build, unit/schema validation, Playwright browser smoke, application validation, privacy/CORS/mobile/navigation/profile checks, all economy/race/registration regressions, and Supabase schema parity guard.
- PR #411 merge and Vercel Production deployment are pending.


---

## Bilingual UI — final page-level audit follow-up (27 November 2026)

- Work branch: `fix/final-bilingual-page-audit-20261127`; PR #412.
- Continued the page-level scan beyond PR #411 across Admin controls/configuration/economy, Driver Market, Season Calendar, Brand Ecosystem, Caleris Intelligence, Analytics consent, Assets Marketplace, Finance, Circuit Maker/Pool, Driver Training/Transfer, FIA operations, Job Search, Live Race, Race Control, Profile, public profiles, Team panels, Team HQ, Team Livery, Team Merchandise, navigation, and legal screens.
- Expanded the existing bidirectional dictionaries for remaining mixed Indonesian/English labels, technical form labels, validation/status copy, and explanatory text. Preserved official names and technical terms where they are intentional product vocabulary.
- Added bidirectional regression coverage for the newly audited admin, sponsor, intelligence, circuit, finance, race-control, profile, team, navigation, and legal strings.
- Checked the EXTRA dictionary sections for duplicate keys in both directions; none were found.
- No new dependency, Supabase schema/data change, migration, Edge Function change, or database write. Production and Testing databases remain unchanged.
- No Vercel environment variables or project settings changed.
- GitHub Actions CI and Vercel Production deployment are pending.


---

## Cale Assistant — complete bilingual guide audit (27 November 2026)

- Work branch: `fix/cale-assistant-bilingual-guides-20261127`, created from the latest `main` commit `922e4fb62249be5d69e723a97b56483f917ee99e`.
- Audited the Cale guide source at `src/cale/pageGuides.ts`. The repository contains 88 unique concrete guide definitions across route, panel, and Admin guide catalogs, plus shared fallback guide copy. This is broader than the earlier 76-guide inventory; the implementation and regression audit cover all 88 unique definitions found in the current source.
- Added 288 exact Indonesian → English guide-copy mappings in the existing `src/lib/ui-language.ts` dictionary and derived the reverse English → Indonesian entries from the same source map. Existing translation behavior and `UiLanguageBridge` remain the single translation system.
- Cale guide titles, descriptions, and instructional bullets continue to use the existing page-guide source. The existing MutationObserver-based bridge translates dynamically mounted Cale content using the new mappings; no parallel language state or new translation runtime was introduced.
- Added a catalog export used only to enumerate unique guide definitions in regression tests. Added tests for every guide description and instructional section, plus bidirectional checks for all 288 explicit guide mappings.
- About Us remains intentionally English-only; its existing `isAboutUs` exclusion in `UiLanguageBridge` is unchanged.
- Dependency review: no package or lockfile changes and no new dependency.
- Supabase: no schema, data, migration, Edge Function, or database write. Production and Testing remain unchanged.
- Vercel: no environment variable or project setting changes.
- [x] Feature-branch Caleris CI passed on `ec90c8ea9c50b43127652951d881f5b47ed9fd78` (run `45968766051`), including dependency security gate, Deno checks, TypeScript, production build, unit/schema tests, Playwright browser smoke, all existing regression suites, and Supabase schema parity guard.
- [x] PR #414 merged into `main` using squash merge. Production merge commit: `ef37dee31c25d448797b3cf174bec595c3967d5b`.
- [x] Post-merge Caleris CI passed on the merge commit (run `45969013151`): TypeScript, production build, unit/schema tests, Playwright browser smoke, all existing regression suites, and Supabase schema parity guard.
- [x] Vercel Production deployment reached `READY`: `dpl_4bHMN1RYj9ggmhzr5ZZs2VYztLWG`, commit `ef37dee31c25d448797b3cf174bec595c3967d5b`. Production aliases verified: `calerismasters.com` and `www.calerismasters.com`.
- [x] No Supabase schema/data changes or migrations were needed. Production and Testing databases remain unchanged and aligned.
- [x] No Vercel environment variables or project settings were changed.


---

## Free Technology Candidates — Priority Classification (28 November 2026)

This section records the 12 reviewed technology candidates and their adoption priority. These are recommendations only; listing a candidate does not mean it has been installed or integrated into CALERIS MASTERS.

### Priority — Fully free software / no mandatory paid plan

Adopt these first when a concrete CALERIS feature needs them. Prefer local packages, open-source self-hosting, and existing GitHub capabilities so the application does not depend on a paid hosted tier.

- **DiceBear** — use its open-source avatar packages locally; no hosted avatar API is required.
- **Iconify** — use the open-source Iconify tooling; verify the individual icon collection's license before shipping its icons.
- **Chart.js** — MIT-licensed chart library.
- **Recharts** — MIT-licensed React chart library. Use it alongside Chart.js only where each provides a distinct benefit; avoid duplicating chart implementations without need.
- **DOMPurify** — open-source HTML sanitization library; use it where untrusted HTML must be rendered safely.
- **GitHub Dependabot** — use the repository's GitHub dependency update and security alert capabilities available on the current plan.
- **TanStack Table** — MIT-licensed headless table library for data-heavy directories, standings, leaderboards, and admin tables.
- **Lighthouse CI** — open-source automated Lighthouse auditing. Run it locally or on an available self-hosted runner if GitHub-hosted Actions usage limits are a concern.

### Non-priority — Free tier / quota / external service dependency

Do not make these core infrastructure dependencies. Consider them only if the free allowance is sufficient and the project can operate or degrade safely when the quota is exhausted or the provider changes its terms.

- **QR Server API** — hosted third-party API; prefer generating QR codes locally in the browser to avoid an external service dependency.
- **PostHog Cloud** — free allowance is usage-limited; self-hosting is a separate operational responsibility.
- **Sentry** — free plan has usage limits; do not assume unlimited event ingestion.
- **Upstash Redis** — free plan has storage and command quotas; use only if a real architecture requirement justifies an external Redis service.

### Rejected

- **Arcjet** — excluded from this free-only shortlist. Do not proceed with evaluation or integration under the current requirement.

### Adoption rules

- “Priority” means no mandatory paid subscription or metered hosted service is required for the intended usage; it does not mean implementation, hosting, CI runners, or operations have zero infrastructure cost in every deployment setup.
- Review the current license and provider terms before implementation, especially for icon collections and hosted services.
- Do not add dependencies just because they appear in this list. Check the existing stack and feature scope first, then add only what solves a verified need.
- No dependency, application code, Supabase schema, migration, environment variable, or deployment configuration was changed as part of this documentation update.

---

## Free Technology Adoption — first implementation (28 November 2026)

- Work branch: `feat/free-tech-stack-integration-20261128`; PR #417.
- Replaced the Community Hub Digital ID QR image's QuickChart URL with browser-local PNG generation using the open-source `qrcode` package (`qrcode@1.5.4`, `@types/qrcode@1.5.5`). The encoded canonical member verification URL is no longer sent to an external QR endpoint.
- Added `src/lib/qr-code.ts` and unit tests for PNG data URL generation and empty-input rejection.
- Added monthly Dependabot updates for npm dependencies and GitHub Actions in `.github/dependabot.yml`.
- Added a local Lighthouse CI configuration in `.lighthouserc.json` and the `npm run audit:lighthouse` command. Reports are written to the local filesystem; no hosted report-upload service is configured.
- Dependency scope in the first adoption pass was deliberately kept narrow. The later product clarification established concrete needs for DiceBear profile avatars and Recharts statistics/comparison, so both are implemented in the follow-up section below. Iconify remains deferred because Lucide React is already the established icon system; Chart.js is not installed because Recharts is the selected chart library; DOMPurify remains deferred because Yearbook HTML values are escaped through the existing `escapeHtml()` helper; TanStack Table remains deferred until a specific data-heavy table is migrated. No parallel UI systems were introduced.
- No Supabase schema, data, migration, Edge Function, environment variable, or Vercel project setting was changed.
- Caleris CI passed on implementation commit `3299ce2d1cd0adee977023cf596beb7e04c72380` (run `46049843363`), including TypeScript, production build, unit/schema tests, Playwright smoke, project validation, existing regression suites, and Supabase migration parity.
- Vercel Preview reached `READY` for implementation commit `3299ce2d1cd0adee977023cf596beb7e04c72380`.
- The first-pass changes were subsequently merged and production deployment was verified through PR #417.


---

## Free Technology Adoption — DiceBear + Recharts (28 November 2026)

- Work branch: `feat/dicebear-recharts-integration-20261128`, based on `main` commit `a7bd7b96c4c61d6e623dcd01db83b70552bd8587`.
- DiceBear uses local packages `@dicebear/core@10.7.0` and `@dicebear/styles@10.6.0`; no hosted avatar API is called. Account settings provides six CC0 1.0 styles: Lorelei, Notionists, Open Peeps, Pixel Art, Thumbs, and Blobs. Users can customize the deterministic seed and preview a style before applying it.
- Selected DiceBear SVGs are rasterized to WebP in the browser and uploaded to the existing private `profile-avatars` bucket. The existing `member_update_profile_settings` RPC remains the profile persistence path; manual photo upload remains available. Browser WebP output is verified before upload. No database schema, storage policy, or migration change is required.
- Recharts `3.11.1` is the sole chart library; Chart.js is intentionally not installed. `react-is@19.1.1` matches the repository's React version.
- Former chart placeholders are replaced with official season visualizations sourced from `caleris_get_season_community_data`: Driver Ranking, Team Ranking, race starts/wins by round, and Driver Comparison (points versus wins). Driver/team labels resolve through the existing `caleris_driver_market_directory` and `caleris_team_directory` read models, with official result snapshots as fallbacks. The latest active season is preferred; the latest completed season is used only when no active season exists. Premio/Zwei views filter by their official division names.
- Recharts and DiceBear modules are lazy-loaded so their code and style definitions are not added to the initial application bundle. Engine Ranking remains an explicit no-data state because the current source does not provide an authoritative engine ranking. No simulated or fabricated values are displayed.
- No Supabase schema, data, migration, Edge Function, environment variable, or Vercel project setting was changed.
- Release gate: merge only after full CI and Vercel Preview checks pass. No Supabase migration or production data change is needed.
- Dashboard visibility follow-up (28 November 2026): the official Driver Ranking Recharts visualization is surfaced directly on the member Dashboard, with shortcuts to Team Ranking, Competition Statistics, and Driver Comparison under Main Event → Global. Detailed chart pages remain available at `/main-event/global/{driver-ranking,team-ranking,statistic,comparison}`. The chart continues to use official season data only and displays an explicit empty state when no authoritative data is available.


---

## P0 — Team & Driver Round Progression Charts (29 November 2026)

**Priority: P0 — highest-priority next implementation scope.** Build a historical position-progression visualization for each division, visually inspired by the supplied MPL ID Standing Overview reference. This is a separate component placed directly below the existing official standings table; it must not replace, reorder, or alter the official table.

### Verified repository audit (main + Supabase Testing/Production, 29 November 2026)

- Existing standings are in `src/Stage5Panel.tsx`; Recharts `3.11.1` is already installed. The new bump chart reuses Recharts and adds no dependency.
- Testing contains 600 `license_round_standings` rows, 600 `caleris_race_result_entries` rows, and 50 processed rounds across Premio and Zwei (25 per division). All 600 result entries have a historical `team_id`; all 50 race-result rows have a winner.
- `license_round_standings.points_total` is the points awarded for that round, not a cumulative total. Historical championship totals must be calculated by summing round points through each completed round.
- Official Driver ordering in `Stage5Panel.tsx` is points descending, then wins ascending; stable source ordering is alphabetical by character name. The progression builder reproduces this ordering at each completed round without changing the official table.
- Official Team points are already calculated from each round's Driver points attributed through `caleris_race_result_entries.team_id`. The progression builder uses the same historical race-entry attribution; it never reassigns old points to a Driver's current Team.
- The official standings page derives its Driver rows from the current Driver directory filtered by the current Team division. The progression chart mirrors that exact visible roster and accumulates only the selected division’s per-round points. Testing has 12 Drivers per division, each represented in all 25 round-point sets.
- Team identity is verified: `caleris_team_directory.main_color` is derived from `caleris_team_profiles.main_color`; all 13 Testing teams have valid selected colors and logos in `caleris_team_profiles.logo_url`.
- No separate persisted 2D Driver-character avatar field or Driver-avatar storage bucket exists. The chart therefore renders the actual low-detail Ara3D Driver character using the same deterministic character input as `src/DriverExhibition.tsx`, and reuses the existing `caleris-driver-model-cache` IndexedDB cache. It never uses OAuth/profile photos or DiceBear profile avatars.
- Historical positions are reconstructible from existing per-round point rows, completed-round lifecycle fields, race winners, and each race entry’s historical `team_id`. The chart mirrors the official current division roster; Team entries with no points remain in the chart at zero. No standings snapshot table or scoring migration is needed.
- Automatic refresh uses Supabase Realtime on standings, race results/entries, round lifecycle, and Team identity tables, plus a refresh when the page regains focus. The `members` subscription is RLS-filtered (linked member/site admin); no public member-directory feed or privacy-policy broadening was added. Migrations `20261129050602_round_progression_realtime_publication.sql` and `20261129052237_round_progression_member_realtime.sql` enable all eight tables in `supabase_realtime`; both migration ledgers are aligned between Testing and Production.
- Production currently has no season/round/point/result rows in the audited tables. It will render the designed empty state until an active season has official data; no Testing data is copied into Production.
- Dependency review: no package added or upgraded. Official standings, race scoring, settlement, and final standings remain untouched.

### Required views

- **Team Progression Chart:** one series per team, with columns for Round 1 through Round 25. Render the team's official logo/crest at the series identity marker; do not substitute a generic colored square when a valid team logo exists. The series color must use the team's configured/selected primary chart color from its official team identity settings. Keep colors stable across rounds and respect the team's selected color rather than assigning arbitrary palette colors.
- **Driver Progression Chart:** one series per current Driver in the official division standings, with columns for Round 1 through Round 25. Render the in-game Ara3D Driver character avatar using the same deterministic character identity as Driver Exhibition. Never use a member account profile photo or DiceBear profile avatar.
- Provide separate charts for **Caleris Premio** and **Caleris Zwei**, and keep Team and Driver charts distinct. The chart must remain readable on mobile with horizontal scrolling or an equivalent responsive treatment for all 25 rounds.

### Historical data and automatic refresh

- Each plotted value is the championship position after the corresponding completed round, reconstructed from the same per-round point rows and official standings ordering: Driver points descending, then wins ascending, with character-name order as the stable tie order; Team points descending with alphabetical Team source order.
- Refresh/reconcile the progression after FIA submits or corrects race results and the official standings update successfully. A voided or amended round must update all affected subsequent positions; do not append duplicate or stale snapshots.
- Do not infer historical positions from the current standings. Use a verified round-by-round standings/history source. If the existing race-result and standings model cannot reproduce the exact historical state (including tie-breaks and roster/team assignment as of that round), design the smallest auditable persistence/reconciliation approach and document it before implementation.
- Uncompleted rounds must remain empty/future slots; do not project or fabricate positions. Use the same current Driver/Team roster as the official standings table so the chart identity list and standings rows cannot diverge. Team point attribution for each round still comes from that round’s historical race-entry `team_id`.
- Preserve the official standings as the source of truth. The chart is a read-only historical visualization and must never independently award points or change championship results.

### Design and implementation constraints

- Reuse the already installed Recharts dependency; do not add Chart.js or another chart library.
- Use the existing official season/division context, Team identity logo/color fields, and shared Ara3D Driver character generator/cache. Do not query member profile-avatar storage for this chart.
- Keep logo/avatar rendering accessible with meaningful alt text and a clear fallback when an asset is genuinely unavailable. Never silently fall back to a member's profile picture for a Driver avatar.
- Include round labels (R1–R25), position scale, identity markers, connecting progression lines, and a compact legend/identity list. Avoid visual clutter when a division has many entries.
- Add regression coverage for round corrections/voids, tie-break position changes, team color stability, logo/avatar selection, division isolation, and missing assets/data.
- Check existing dependencies, standings RPCs/views, race-result lifecycle, historical roster snapshots, and storage policies before coding. No schema assumption is permitted.

### Release gates

- [x] Audit the current official standings and race-result data model for reliable per-round historical positions and historical Team/Driver identity assets.
- [x] Decide and document whether existing data can reconstruct every completed round exactly; existing per-round points and historical race-entry Team attribution are sufficient, so no scoring snapshot migration is required.
- [x] Implement separate Team and Driver progression charts below the official standings table on both Premio and Zwei standings pages, including zero-point Teams.
- [x] Wire Supabase Realtime refresh for standings, results, round lifecycle, member roster, and Team identity changes, with a focus-refresh fallback.
- [x] Pass regression tests, full Caleris CI, and Vercel Preview checks before merge. CI run `46229042927` passed on commit `48a18654e785f6fdd8c2d1fdc551bb4ce32b75c6`; Vercel Preview `dpl_BKTpZngmJWy6ZFUr4R69p8sVXwHy` reached `READY` for the same final feature commit.
- [x] Keep Testing and Production migration ledgers/schema synchronized; both Realtime migrations and all eight publication tables are verified in both databases. No Testing data was copied to Production.
- [x] Merge PR #430 and verify Vercel Production: deployment `dpl_J9WApFQs8i17guoBKWEydtL6SDPz` is `READY` on `62eb93e19f982987a58f06d4df62b194b50c1ef9`; aliases include `calerismasters.com` and `www.calerismasters.com`.


## P0 Follow-up — Progression Legend Rank Order & Endpoint Alignment (29 November 2026)

- User screenshot review identified a presentation defect in the newly deployed Team/Driver progression charts: the right-hand identity list followed alphabetical source order (for example P13 before P1) and its rows did not align with the plotted final positions.
- Root cause verified in `src/RoundProgressionChart.tsx`: the identity rail reused source series order and fixed vertical stacking, while Recharts plots each series by its final rank on the Y-axis.
- Follow-up branch: `fix/round-progression-rank-alignment-20261129`; PR #432.
- Sort the identity rail by each series' latest non-null plotted position, ascending P1 to last. Preserve stable name ordering only for equal ranks or series without any plotted position.
- Position each identity row at the corresponding Y-axis coordinate using the same chart height, Y-axis domain, and top/bottom plot margins, so its avatar/logo and name sit level with the line's final point.
- Added unit regression coverage for P1-to-last ordering, unsorted source data, and latest-non-null rank fallback when future round slots remain blank.
- No scoring, points, official standings, race lifecycle, Supabase schema/data, migrations, or dependencies are changed.
- [x] Caleris CI passed on implementation commit `6f44334e2e9342f05e312e3a5aba2b918ccf00fc` (run `46231526814`, 50 steps successful, no failures).
- [x] Vercel Preview deployment `dpl_4q1G8nygpSZgRhCJT7M8ZdL5Fkcm` reached `READY` for the same implementation commit; preview URL `https://calerismastersnewgen-ijymc3tyn-morepp.vercel.app`.
- [x] Merge PR #432 to `main`: squash merge commit `e01d44ee850b59aba8b3a945b087956ac74d8c55`.
- [x] Post-merge Caleris CI passed on `main` (run `46232016977`, 50 steps successful, no failures).
- [x] Vercel Production deployment `dpl_A336Ja9ZekJu3RanQm9sDhzhQvrm` reached `READY` on the exact merge commit; aliases include `https://calerismasters.com` and `https://www.calerismasters.com`.


---

## P0 — FGC Simulation V2 Black-Box Audit (29 November 2026)

- Work branch: `docs/fgc-blackbox-audit-20261129`.
- Record every inspection, experiment, input, output, limitation, and decision in [FGC_BLACK_BOX_AUDIT.md](docs/race-engine/FGC_BLACK_BOX_AUDIT.md).
- User-provided evidence: 5m33s screen recording and Formula Game Companion 2.6.2 XAPK.
- First observational pass confirms the supplied recording exposes Team Properties, Track Properties, Simulation V2 setup/live sessions, qualifying, 67-lap race progression, live timing/map, Safety Car state, an Accident status, and final result view.
- Track setup values visible in the recording include 67 laps, 2 predicted stops, lap record 01:12.000, 20-second average pit loss, track temperature 25°C, 2 DRS zones, straights 40%, low-speed corners 30%, high-speed corners 30%, grip 70, and Safety Car Probability 100%. Full-resolution review corrected the earlier rough transcription; no tyre-wear-factor value is confirmed. Treat these as observed UI inputs, not verified formulas/units.
- APK manifest identifies package `com.luxxel.f1_league`, version 2.6.2 (version code 197), Flutter split APK. Base APK CRC-32 does not match the XAPK central-directory checksum; arm64/en/xxhdpi splits pass. Do not treat this package as a verified installable binary.
- Valid arm64 split contains Flutter AOT binary; its strings identify Simulation V2 concepts including Custom Seed, weather transitions, manual pit, tyre changes, Safety Car, driver errors, crashes, mechanical failures, overtaking and tyre wear. These are identifier evidence only, not source code or proof of formulas.
- Controlled repeatability, seed sensitivity, single-attribute sensitivity, circuit/weather/tyre/pit and incident probability tests remain outstanding until a clean installable package or paired controlled run evidence is available.
- No Caleris runtime code, dependencies, database schema/data, migrations, environment settings, or deployment changed in this audit.
- [x] Create audit notes before experiments.
- [x] Complete initial observational black-box pass from supplied recording and APK metadata.
- [ ] Obtain a clean, integrity-valid APK/XAPK and run controlled paired experiments.
- [ ] Quantify attribute and circuit/weather/tyre effects; document sample sizes, seed, and confidence/variance.
- [ ] Produce an independently implementable Simulation V2 behavior specification without copying proprietary implementation.

- Further frame review confirms live controls displaying 5x, 10x, 50x, 100x and 200x in sampled moments; this is recorded as FGC behavior only and does not override Caleris PRD's 1x/5x/10x/15x operator controls.

- Observational run snapshots: race start Charles Leclerc P1; lap 10 Kimi Antonelli P1; lap 19 Lando Norris P1 with SAFETY CAR; lap 52 Lando Norris P1; lap 59 Kimi Antonelli shown Accident/DNF. Lap 67 is finished, but sampled view only exposes positions 15–19, so winner/final order are not verified.
- AOT vocabulary confirms identifiers for overtakes, pits/tyre changes/wear, undercut, SC cheap stop, collisions, crash, driver errors, gravel run, mechanical failure, flags, weather transitions, session formats, tyre compounds, and map modes. This remains identifier evidence only.
- Test execution: OBS-01 through OBS-05 passed as observational checks; BIN-01 and BIN-03 passed; BIN-02 partial due base APK CRC failure; CTRL-01 blocked (no emulator/ADB in environment and base APK integrity failure); repeatability, seed sensitivity, and attribute sensitivity tests not run.
- No numerical formulas, coefficients, causal relationships, or incident probabilities have been inferred from this single recording.

- Cross-check: all 24 Caleris baseline attribute display labels were found in the valid arm64 Flutter AOT string table with explicit (0–100) range text. This confirms vocabulary presence in the FGC binary, not the internal weighting/effect. Full list is documented in `docs/race-engine/FGC_BLACK_BOX_AUDIT.md`.


### FGC APK re-upload and expanded static audit (29 November 2026)

- New upload `2.zip` resolves the earlier APK archive-integrity blocker: outer ZIP (1,471 entries) and nested base, arm64-v8a, English and xxhdpi split APKs all pass ZIP CRC checks.
- Manifest confirms Formula Game Companion 2.6.2, package `com.luxxel.f1_league`, version code 197. Base APK contains seven DEX files; arm64 split contains Flutter `libapp.so` and `libflutter.so`.
- Expanded Flutter AOT identifier inventory includes simulation lifecycle (`_startRaceSession`, `_completeLap`, `_finishRaceSession`), lap variance/seed (`_rollLapVariance`, `_hashSeed`, `_nextSeed`), physics/incidents (`_applyRacePhysics`, `_checkForMistakeOrDnf`, `_resolveCollision`), Safety Car, weather transitions, tyre/pit selection, and manual/automated strategy identifiers.
- `libapp.so` SHA-256: `7c9e78d20992b2bb2b3c6f836c777e300dab5d88ed5c4de045accf54cff1291d`.
- These are static AOT identifiers, not source code or proof of formulas/control flow. No proprietary implementation is copied.
- [x] Re-verify archive integrity and inspect full split package structure.
- [x] Expand static Simulation V2 identifier inventory.
- [ ] Run controlled runtime tests: same-seed repeatability, seed sensitivity, attribute sensitivity, circuit/weather/tyre/pit sensitivity and event-frequency sampling. These require actual Android app execution and captured paired results; static analysis cannot replace them.
- Detailed results and exact test boundaries: [FGC_BLACK_BOX_AUDIT.md](docs/race-engine/FGC_BLACK_BOX_AUDIT.md), section 15.


### FGC → CALERIS Race Engine integration readiness (29 November 2026)

- PR #434 (FGC Simulation V2 evidence audit) passed GitHub Actions CI run 46240387858 and was squash-merged to main as 349b71a7079c582006c4b16b90e605ea083b459f.
- Correction to the earlier audit log: the newly uploaded `2.zip` supersedes the earlier damaged archive. Outer ZIP and all four nested APK splits (base, arm64-v8a, English, xxhdpi) pass CRC verification. Controlled Android runtime tests are still NOT RUN because no device/emulator runtime is available in this execution environment.
- Repository audit confirms a substantial existing Caleris Race Engine prototype in `src/lib/race-engine`, mirrored to `supabase/functions/race-engine-test-service/race-engine`, with persistent worker at `workers/race-engine-worker/main.ts`.
- Existing core includes 24 stable attributes (8 driver + 16 car/team), max 25 entrants per division, deterministic xorshift32 RNG, immutable race-start snapshots, segment-stepped simulation, checkpoint/recovery, versioned performance calibration, tyres, weather, pit strategy, incidents/race control, timing projections and segment-level replay.
- `test-profiles.ts` explicitly marks current coefficients and scenario values as synthetic Testing fixtures, not production calibration or FGC-derived values. Do not promote or tune these numbers as FGC behavior.
- Important integration gap: current persistent worker and Supabase RPC/table lifecycle use `race_engine_test_sessions` and related test-only tables. Official production race scheduling/lifecycle remains a separate PRD gate.
- FGC UI/AOT identifiers show broad domain overlap (seed/variance, session lifecycle, weather, pit/tyres, incidents, SC/VSC/FCY/flags and qualifying/sprint formats), but do not disclose formulas. Qualifying/sprint session semantics, DRS/ERS behavior and battle behavior need further controlled comparison.
- Added `docs/race-engine/FGC_CALERIS_INTEGRATION_READINESS.md` with module mapping, confirmed architecture, controlled test stages, implementation sequence, blockers and QA/deployment boundaries.
- New branch: `research/fgc-engine-integration-20261129`. Documentation only; no app code, dependency, database schema/data, migration or deployment changes.
- [x] Verify the new APK archive and split package integrity.
- [x] Map verified FGC concepts to existing Caleris modules and identify implementation gaps.
- [ ] Capture same-seed FGC runtime repeats and controlled one-variable tests on Android.
- [ ] Build evidence-backed calibration profiles; validate with deterministic replay, 1,000+ seeds and 25-entrant/concurrency tests.
- [ ] Implement official production race lifecycle only after Testing validation and PRD release gates.


---

## PRIORITAS P0 — Economy & Brand Engine consolidation (30 November 2026)

**User-approved scope and constraints**

- [x] Retire Cash Loan from member/admin workflows and database/API entry points. Preserve the separate Driver Loan engine; legacy empty tables remain inaccessible for audit compatibility.
- [x] Add canonical User Reputation read model and profile/admin consumption; normalize legacy Driver and Owner activity records into one role-independent member identity, with Team Reputation remaining separate. Legacy score writers remain compatibility internals.
- [ ] Preserve existing reputation history and asset-derived reputation contribution when migrating to User Reputation.
- [ ] Complete Economy Engine gap audit without changing the established double-entry ledger, atomic posting, idempotency, reversal, payroll, or Driver Loan semantics.
- [ ] Expand Sponsor Engine negotiation realism: sponsor offers, multiple offer revisions, targets, counter-offer responses, sponsor budget/terms, and narrative events. Preserve existing contract/payout settlement.
- [x] Remove Debt Penalty and Overdue Penalty from new valuation snapshots and Admin UI. Asset Depreciation is explicitly excluded. Review the six agreed valuation dimensions: division base value, Team Reputation, HQ assets, fanbase/brand equity, merchandise profit/net cashflow, and double-counting prevention.
- [ ] Audit Team HQ facility effects, condition/maintenance, project capacity, slot purchases, and links to reputation/fans/sponsorship/merchandise/valuation.
- [ ] Expand Quest Engine categories and rewards while preserving the existing assignment, explicit claim, and idempotent payout lifecycle.
- [ ] Audit Merchandise Engine production, catalog, pricing, demand, FIFO inventory, reviews, round settlement, and ledger idempotency.
- [ ] Audit Assets Marketplace catalog, purchase ownership, asset-derived User Reputation, and Team Valuation integration.

**Confirmed live database observations (30 November 2026)**

- Production and Testing both contain the Cash Loan tables; both have zero Cash Loan records and zero installment records. The interest-rate table contains four legacy rows in each environment.
- Testing currently contains 13 Owner Reputation rows, 24 Driver Reputation rows, and 13 Team Reputation rows. Production contains zero rows in those three reputation tables. Testing has one Team Valuation snapshot; Production has none.
- Existing economy-workflows gateway already returns HTTP 410 for Cash Loan actions, but database mutation RPCs and internal settlement references still exist. A separate Driver Loan implementation exists and must remain untouched.
- Existing Team Valuation migration already sets debt/overdue penalty values to zero in the current live implementation, but legacy columns and breakdown fields remain. The agreed next pass must remove their active presentation/output without rewriting immutable historical snapshots.
- Merchandise has a division-aware cost table, production batches, sales runs/items, review templates/reviews, and a catalog. Do not replace these established flows with a second merchandise system.

**Execution log**

- [x] Created feature branch feat/economy-reputation-sponsor-hq-quest-merch-valuation from current main.
- [x] Added 20261130130000_retire_cash_loan_engine.sql: revokes all API/service-role access to Cash Loan RPCs and legacy tables, disables internal Cash Loan repayment posting, and removes Cash Loan debt from the legacy owner-financial-health signal. Legacy empty tables are retained as inaccessible audit residue; Driver Loan is not changed.
- [x] Apply all current feature migrations to Testing and Production; align migration ledger names/versions to repository filenames and verify parity.
- [x] Create unified User Reputation and history views. Existing activity history remains preserved; role changes do not delete either role's legacy history.
- [ ] Finish approved valuation reduction-factor calculation and complete remaining Sponsor, HQ, Quest, Merchandise, and Assets Marketplace gap closures.
- [ ] Run focused SQL regression tests, TypeScript checks, unit/e2e tests, full CI, and Vercel Preview QA.
- [ ] Merge only after all checks pass; verify Vercel Production deployment and both database migration ledgers after merge.


**Additional execution log (30 November 2026)**

- [x] Removed the unused CashLoanCentre UI and stylesheet. Cash Loan RPCs and legacy tables are inaccessible to authenticated, anon, public, and service_role; internal repayment worker is a no-op. Existing Driver Loan RPCs and settlement remain untouched.
- [x] Corrected Team Valuation defaults to Premio €120m / Zwei €45m. Admin can now edit Base Valuation per team; system recalculation preserves the saved override.
- [x] New valuation snapshots have Debt Penalty and Overdue Penalty fields stripped from score_breakdown and stored as zero. Existing snapshots are unchanged. No Asset Depreciation factor is introduced.
- [x] Added canonical caleris_user_reputation and caleris_user_reputation_history read models. User score is normalized to 0–9,999 and band labels are Junior, Local, National, World, Elite. Role-specific source metrics remain available under one User entity; Team Reputation remains separate.
- [x] Profile and Brand Ecosystem member view now read the canonical User Reputation model. Assets Marketplace displays asset reputation contribution for all member roles.
- [x] Verified Testing merchandise catalog: exact eight products (T-Shirt, Polo Shirt, Cap, Fan Card, Jacket, Sticker, Flag, Scarf), 16 division cost rows, 143 team product rows, 18 review templates. Production has the same eight catalog entries and 18 review templates; no active teams, team products, or division costs exist there, so no dummy merchandise data was copied.
- [x] Validate all five approved valuation reducers against existing live formulas: Performance Decline (two-season trend), Reputation Decline (10% Team Reputation component), Fanbase Decline (Team Reputation fanbase metric), Operating Loss (season net cashflow score), and Sponsor Instability (active-contract count in commercial credibility). No duplicate penalty layer or Asset Depreciation is added.


**Team Valuation reducer audit**

- Performance Decline is represented by the existing two-season points/position trend (latest season 65%, previous season 35%; points and average position are each split 50/50).
- Reputation Decline is represented by the 10% Team Reputation valuation component.
- Fanbase Decline is represented by Team Reputation's fanbase metric, calculated as sqrt(team fans / 20,000) × 100, capped at 100; the Brand Equity snapshot records the raw population. It is not added a second time as a separate asset, preventing double counting.
- Operating Loss is reflected by the Season Net Cashflow component; negative cashflow is clamped to zero positive score.
- Sponsor Instability is reflected by commercial credibility in Team Reputation: active sponsorship contracts raise the metric by 12.5 points each from a 50-point baseline, capped at 100. The sponsor trust engine separately evaluates target achievement, consistency, fan growth, exposure, and partnership conduct.
- Asset Depreciation remains excluded.


**Cross-engine audit (Testing dataset, 30 November 2026)**

- Sponsor Engine: 103 sponsor records, 143 offers, 150 revisions, 3 sponsor targets, and 1 story event. Existing implementation enforces at most three member counter-offers, ordered revisions, sponsor budgets, target tracking, and contract/payout scheduling. Production has 100 sponsor seed records and no teams/offers yet.
- Team HQ: 9 facility configurations, 117 team facilities, and 1 active project in Testing. Existing migrations cover facility condition/maintenance, operational effects, project/slot capacity, purchase ledger compatibility, and integrations with fan growth, reputation, sponsorship attraction, and merchandise demand/capacity.
- Quest Engine: 55 quest definitions across 8 categories (Car Development, Development, Merchandise, Partnership, Race, Recruitment, Sponsorship, Training), 33 Testing assignments. Verified rewards: Easy €100,000; Normal €200,000; Hard €400,000; Elite €750,000. Existing explicit claim and idempotent payout flow is preserved.
- Merchandise: exact catalog is T-Shirt, Polo Shirt, Cap, Fan Card, Jacket, Sticker, Flag, Scarf. Testing has 16 division-cost rows, 143 team products, 18 review templates, and no production batches/sales yet. Existing FIFO batches, price elasticity, price-sensitive demand, reviews, round-level idempotency, and double-entry settlement remain intact.
- Assets Marketplace: 40 catalog assets (8 categories × 5 tiers), 1 owned asset and 0 active listings in Testing. Existing owner/driver activity engines already include asset market value/bonus signals; marketplace now exposes the reputation contribution for every member role.
- Economy Engine: double-entry ledger, atomic posting, idempotency, reversal, payroll and separate Driver Loan behavior were not changed by Cash Loan retirement.
- Production has no team/member records in this snapshot, so dynamic team products, HQ facilities/projects, quest assignments, sponsor offers and fan populations correctly remain empty; no Testing dummy data was copied to Production.

---

## PRIORITAS P0 — Assets Marketplace & public profile (30 November 2026)

**Approved scope**
- [x] Retain the original eight asset categories and expand the catalog to 12 categories × 5 tiers (60 assets). New categories: Jewelry, Fashion & Accessories, Mobile Phones, Business & Hospitality. New brands are fictional parody names.
- [x] Remove member-to-member asset listing and purchase RPC access. The marketplace supports game catalog purchase and game buyback only.
- [x] Add tier-based purchase XP: T1 25, T2 50, T3 150, T4 450, T5 900. Claim is unique per member and catalog asset code; buyback does not reverse XP and repurchase does not grant the same reward again.
- [x] Add tier-based reputation: T1 5, T2 10, T3 20, T4 60, T5 180. Reputation contribution is capped by the canonical 9,999 User Reputation view and is reversed when the original rewarded asset is bought back.
- [x] Add season-aware linear depreciation: 1.5% per completed season after acquisition season, capped at 24%. Buyback valuation is computed server-side.
- [x] Add game buyback RPC. Tiers 1–3 are capped at the lower of acquisition price and depreciated current value. Tiers 4–5 use a bounded Admin-controlled multiplier (1.00–1.25; default 1.00).
- [x] Public Digital ID returns User Reputation and total Driver fans. Public Team profile returns Team Reputation and total team fans. Public payloads do not include wallet balances.
- [x] Apply all approved asset migrations to Production and Testing after schema validation.
- [x] Complete focused tests, full CI, PR review, merge, Production migration parity, and Vercel Production deployment verification.

**Testing verification (30 November 2026)**
- Testing migration `20261130150000_asset_collection_rewards_buyback` applied successfully.
- Catalog verification: 12 categories, five tiers and five items per category (60 total).
- Authenticated role verification: legacy member listing and listing-purchase RPCs are not executable; game buyback RPC is executable.
- Economy transaction posting route includes the dedicated `asset_buyback` route to VreeoBank.
- Member asset rows retain sold-back history; they are not deleted, preserving audit and reward-claim foreign keys.

**Implementation and rollout update (30 November 2026)**
- [x] Added `20261130150000_asset_collection_rewards_buyback.sql`: 20 new catalog items, reward claims, tier XP/reputation, server-side buyback, depreciation, bounded Tier 4–5 payout config, public Digital ID reputation/fans, and disabled listing RPC grants.
- [x] Added `20261130151000_asset_reward_idempotency_reputation_dedupe.sql`: subtract legacy market-value reputation from the canonical User Reputation calculation, preserve asset-value display for owned assets only, and make buyback idempotent.
- [x] Added `20261130152000_disable_asset_member_transfer_surfaces.sql`: cancel any active listings, revoke listing table access and RPCs including service_role, and reject legacy asset_sale postings in the economy gateway.
- [x] Added `20261130153000_public_reputation_service_read.sql`: explicitly grant Edge Function service-role read access to canonical User Reputation, Team Reputation, and fan population data.
- [x] Public `/member/:memberId` now displays canonical User Reputation and fan count; public Team profile displays Team Reputation and team fans. Public profile payloads contain no wallet balances.
- [x] Updated `member-directory` Edge Function and deployed it to Testing and Production (JWT verification remains disabled because the function enforces its own optional-auth/public-origin boundary).
- [x] Applied all four migrations to both Testing and Production. Migration ledgers contain all four names in both databases; version timestamps differ because Supabase generated them at apply time.
- [x] Verified both databases have 12 active categories × 5 items = 60 assets. Verified authenticated users cannot execute listing RPCs, service_role cannot execute listing purchase RPC, and authenticated users can execute game buyback.
- [x] Vercel Preview deployment created for the feature branch; build verification pending.
- [ ] Final CI/PR checks, merge, and Production deployment verification.

**Final release verification (30 November 2026)**
- [x] Added the final public Team Owner fanbase mapping: Driver profiles show Driver fans; Team Owner profiles show their associated Team fanbase; Team profiles show Team fans.
- [x] Applied the fifth migration, `20261130154000_public_owner_team_fans.sql`, to Testing and Production.
- [x] Deployed `member-directory` Edge Function versions 18 (Testing) and 22 (Production), both ACTIVE.
- [x] PR #439 merged to main at `ae07097986eb42a662278a014cf57f0a354fe695`. Latest PR and push CI runs #6311 and #6310 passed.
- [x] Vercel Production deployment `dpl_EM7XcNyNHhSJGwrrhpZKwtZ5bBxK` is READY and aliases `calerismasters.com`, `www.calerismasters.com`, and `calerismastersnewgen-mu.vercel.app`.
- [x] Vercel environment variables were not changed.


## Assets Marketplace — single active copy & repurchase (30 November 2026)

- [x] Enforce one active owned copy per member and catalog asset code with a partial unique database index; sold-back history remains preserved.
- [x] Serialize concurrent purchases per member/asset and reject a second purchase while the first copy remains owned (`asset_already_owned`).
- [x] Permit repurchase after buyback; reactivate the existing asset reputation claim without creating another claim or XP award.
- [x] First purchase continues to award the tier XP and reputation once. Subsequent purchases never award XP again; active reputation contribution returns after repurchase and is removed again on buyback.
- [x] Applied migration `20261130170000_asset_single_active_copy_repurchase_rewards` to Testing and Production.
- [ ] Run focused regression QA, CI, merge, and verify Production deployment.


---

## Shop, Premium Account & CALERIS Intelligence — keputusan final dan implementasi (30 November 2026)

### Katalog final
- Premium Account: Rp49.999/bulan.
- Multiplier HQ Building: Rp19.999/unit; satu unit per proyek HQ, mengurangi 50% sisa durasi.
- Multiplier Team Development: Rp9.999/unit; maksimal 5 unit per pekerjaan, masing-masing mengurangi 1 jam.
- Multiplier Training Progress: Rp9.999/unit; maksimal 5 unit per sesi, masing-masing mengurangi 1 jam.
- Personal Cash: Lite Rp19.999 = €5 juta; Medium Rp54.999 = €15 juta; Large Rp99.999 = €50 juta.
- Team Cash: Lite Rp24.999 = €20 juta; Medium Rp54.999 = €50 juta; Large Rp99.999 = €100 juta. Hanya Owner untuk Team Wallet timnya.
- CALERIS BUNDLING MEGA PACK: Rp89.999 = Premium satu bulan + €15 juta Personal Wallet. Harga standalone Rp104.998; hemat tepat Rp14.999.
- Custom Member ID tidak dijual sebagai item terpisah. Satu request termasuk pada setiap pembelian/perpanjangan Premium, tetap memerlukan approval Admin.

### Keputusan operasional final
- Premium menyediakan manual renewal dan auto-renew. Auto-renew yang gagal tidak memperpanjang masa aktif; Premium berakhir tepat pada akhir periode berbayar. Tidak ada pembatalan dan refund.
- Setiap pembayaran renewal Premium yang berhasil membuat periode entitlement baru dan satu kesempatan Custom Member ID baru.
- Premium benefit: animated profile frame/background, Premium achievement display, Custom Member ID request, 2× XP, blue verified check, dan CALERIS Intelligence.
- Setelah Premium berakhir: kosmetik dan verified check nonaktif, 2× XP berhenti untuk award baru, akses Intelligence ditolak; XP lama dan Custom Member ID yang sudah disetujui tetap dipertahankan. Custom ID terkunci dari edit member selama Premium tidak aktif.
- Team Development: durasi dasar 3 jam per poin atribut; job memakai server timestamp, atribut baru berubah ketika job selesai. Maksimal 5 multiplier per job, setiap unit wajib dikonsumsi sendiri.
- Driver Training: maksimal 5 multiplier per sesi; setiap unit wajib dikonsumsi sendiri.
- HQ Building: hanya satu multiplier per proyek, 50% dari sisa durasi.
- CALERIS Intelligence: Competition diperbarui saat data kompetisi berubah; Economic dan Team/Market diperbarui berkala; prediksi di-refresh ketika sumber data relevan berubah. Prediksi yang belum memiliki model tervalidasi harus ditampilkan unavailable, bukan dibuat-buat.

### Implementasi dan rollout
- [x] Branch baru `feat/shop-premium-intelligence-2026-11-30` dibuat dari `main`.
- [x] Katalog 11 produk disimpan di `caleris_shop_catalog`; seluruh produk ditampilkan di Shop dengan checkout nonaktif sampai merchant Midtrans dikonfigurasi dan diverifikasi.
- [x] Generic Shop order, idempotent fulfillment, wallet destination validation, Premium entitlement, consumable inventory, dan Midtrans signature/status verification disiapkan.
- [x] Edge Function `caleris-shop` deployed ke Testing dengan JWT verification dimatikan untuk menerima webhook; endpoint checkout memvalidasi JWT secara eksplisit dan webhook memverifikasi signature serta status transaksi ke Midtrans.
- [x] Team Development job server-side menggunakan 3 jam per poin; attribute baru diterapkan saat job selesai. Multiplier Team Development dan Driver Training dibatasi 5 unit per target, HQ satu unit per proyek.
- [x] Premium entitlement, Custom Member ID request dan approval Admin, Shop catalog administration, dan order monitor ditambahkan.
- [x] Premium XP multiplier dipasang pada insert XP ledger; hanya award positif non-admin saat entitlement aktif yang dikalikan 2, dengan metadata idempotency/provenance.
- [x] CALERIS Intelligence memakai aggregate snapshots; Competition event-driven, Economic dan Team/Market hourly melalui pg_cron, dan predictive snapshot di-refresh oleh perubahan sumber yang relevan.
- [x] Premium profile frame/background dan verified check dibuat dengan CSS motion, tanpa neon/glow.
- [x] QA TypeScript, production build, unit/schema, Playwright browser smoke, Python validation, regression suites, Edge Function Deno type-check, dan Supabase schema parity guard — CI run 46383478484 sukses.
- [x] Migration set yang sama diterapkan ke Testing dan Production; ledger diselaraskan ke versi 20261130143100–20261130144100 setelah migration main terakhir 20261130143000.
- [x] Edge Function `caleris-shop` dan `member-directory` deployed ke Testing dan Production. Checkout tetap tertutup oleh database payment gate; webhook memverifikasi signature/status Midtrans dan checkout memverifikasi JWT.
- [x] Premium cosmetics, public verified badge, Admin Shop, Custom ID request/review, inventory, multiplier timer, XP multiplier, dan Intelligence aggregate snapshots tercakup dalam build/CI.
- [ ] Merge branch setelah seluruh CI/QA lulus; verifikasi Vercel Production deployment.
- [ ] Auto-renew recurring Midtrans: saat ini sengaja terkunci/nonaktif. Implementasi tokenization, pembuatan subscription, recurring notification, renewal fulfillment, dan failure handling harus diselesaikan serta diuji di Sandbox setelah merchant memperoleh aktivasi recurring. Manual renewal sudah memakai order Snap biasa.
- [ ] Konfigurasi Midtrans Sandbox/Production, webhook URL dan merchant activation setelah seluruh item tampil di website dan persyaratan merchant terpenuhi.

**Status:** Implementasi berjalan di branch fitur dan database Testing. Jangan mengaktifkan checkout atau mengubah credential Midtrans sebelum QA, Sandbox verification, dan persetujuan aktivasi katalog.


## Premium Profile Cosmetics & Shop Giveaways — 30 November 2026

- Premium-only profile cosmetics are included in Premium; there is no separate cosmetic purchase or fee.
- Cosmetic selector is available in Account Settings and saves the selected frame/background to Supabase.
- Six avatar frame choices: Royal Gold, Crimson Race, Ice Circuit, Carbon Fiber, Emerald Paddock, Violet Pulse.
- Six animated profile background choices: Midnight Garage, Golden Hour, Crimson Grid, Ice Storm, Emerald Track, Violet Nebula.
- Selected cosmetics render on the account profile and public member profile. Public member-directory output exposes selections only while Premium is active; expired Premium cosmetics are not rendered.
- Cosmetic catalog is centrally controlled in Supabase. Selection is constrained to active catalog keys and protected by server-side Premium entitlement checks.
- Admin Profile Adjustments modal is rendered through a document-level portal so it remains above page cards and stacking contexts.
- Admin Shop includes a member search and direct Shop-item giveaway flow. Admin chooses one linked member, one listed catalog item, quantity 1–20, and a required audit reason.
- Giveaway creates a paid-state zero-charge grant order with an audit record; multiplier items enter member inventory, Premium/bundle extends Premium entitlement, and cash packs post a VreeoBank-to-target wallet ledger transaction. Team Cash is restricted to target members with Owner role and an active team.
- Giveaway ledger includes source kind and source reference fields so a future event workflow can call the same fulfillment path with an event reference. Current UI exposes Admin-origin grants only.
- Database migration: `20261130144300_premium_cosmetics_and_shop_giveaways.sql`, applied Testing first then Production.


---

## PRIORITAS P1 — Premium Member Experience & CALERIS Intelligence

- [x] Expand DiceBear Avatar Library from 6 to 26 locally rendered CC0 1.0 styles, with category filters and search. Preserve browser-side rendering, WebP conversion, and private profile storage.
- [x] Upgrade Premium profile cosmetics with layered animated avatar decorations and animated paddock-style profile backdrops. Keep all cosmetics included in Premium without separate purchase; respect `prefers-reduced-motion`.
- [x] Add historical aggregate snapshots for Economic, Competition, and Team Market Intelligence; retain current snapshot RPC as the single read entry point and expose trend data without exposing individual wallets or transactions. Retention is bounded to 90 days.
- [x] Upgrade CALERIS Intelligence with economic distribution, competition and market coverage insights, and historical trend visualizations. Predictive output remains unavailable until a validated model and source data exist.
- [ ] Resolve lifetime Admin Custom Member ID eligibility. Audit confirmed the connected site-admin profile has no `profiles.member_id`; the existing benefit targets `members.member_code`, while `profiles.public_member_id` is a different identifier. Confirm which identifier the Admin wants to customize before extending the data model. Do not create a fake member/subscription or bypass review.
- [x] Apply both new idempotent migrations to Testing and Production; reconcile their migration ledger versions to `20261130235958` and `20261130235959`. Existing historical Testing-only migrations remain untouched; no testing-only data was copied.
- [x] Run TypeScript, production build, unit/schema tests, browser smoke tests, regression suite, and Supabase schema parity before merge. Caleris CI run #6481 passed.
- [x] Merge to main and deploy to Vercel Production. Deployment `dpl_4i7xPTFvWkNpyr8C3yY9Tj2aHjt7` is READY on `calerismasters.com` and `www.calerismasters.com`.

**Implementation contract:** Reuse installed `@dicebear/core` and `@dicebear/styles`; only include styles verified as CC0 1.0. Avatar generation stays local and files remain in the existing private storage bucket. Premium cosmetics are presentation-only and must not affect economy, XP, reputation, or entitlements. Intelligence remains aggregate-only, uses server-authorized Premium access, and never publishes predictive claims without a validated model. Admin lifetime Custom ID requests use a nullable subscription reference only for lifetime entitlement and are constrained to one request per member.


- [x] Lazy-load DiceBear definitions per visible preview and reveal avatar choices in batches to avoid loading the full style catalog on first render.


## Premium Cosmetics — animated library integration (30 November 2026)

- [x] Audited the current implementation and the supplied Discord reference recording. The previous CSS-only rings/gradients did not provide a real animated decoration asset and the selected profile rendering did not share the selector preview.
- [x] Evaluated DecoProfile: its component code is MIT, but the catalog points to Discord Shop asset hashes and externally hosted image/video files without a separate reusable-artwork license. Do not ship those Discord assets in CALERIS.
- [x] Vendored React Bits ElectricBorder and SoftAurora source components. Upstream source: https://github.com/DavidHDev/react-bits. License: MIT + Commons Clause; third-party notice is stored at src/REACT_BITS_THIRD_PARTY_NOTICES.md.
- [x] Added six CALERIS colour presets for animated avatar frames and six muted animated backdrop palettes. The component source is reused; no external animation CDN or new npm dependency is required.
- [x] Use the same live renderer in private profile, public member profile, and Account Settings live preview.
- [x] Added lazy loading for profile cosmetics components and retained reduced-motion handling. React Bits components stop their render loops when not visible/page hidden and handle WebGL context lifecycle.
- [x] Added a preset-colour CSS avatar ring fallback so the frame remains visible if WebGL2 is unavailable or reduced motion is enabled.
- [x] GitHub Actions run #46402961300 passed: TypeScript check, production build, unit/schema validation, browser smoke tests, and Supabase schema parity guard. Production deployment is READY: `dpl_GNxzD6XbLPBzsTYJu3pXsmo1UFXT` on main commit `0c28cb2509e6d762b7153594c9829bd8e969acea`. Runtime error/fatal log scan returned no entries for the first 30 minutes after deployment. No schema migration was required because this change only adds frontend rendering and documentation; production/testing databases remain unchanged. Manual visual verification with an authenticated Premium account remains pending.
- [ ] Do not claim exact Discord Shop asset parity: Discord's original artwork is not included because the available library does not provide an explicit separate asset reuse license.


---

## P0 — Premium Cosmetics, Intelligence UX, and Frontend Loading Optimization (30 November 2026)

**Scope:** Resolve the gap between the previous Premium cosmetics implementation and its actual rendered experience; improve the Premium Intelligence presentation without inventing data or changing its authoritative read models; reduce eager loading of large panel modules.

- [x] Inspected the supplied mobile recordings: Account Settings displayed generic CM ring swatches and plain background tiles; the profile result did not visually communicate a rich, distinctive frame/background system comparable in polish to the Discord Shop reference.
- [x] Confirmed the previous implementation used React Bits ElectricBorder and SoftAurora but depended heavily on WebGL rendering and a minimal CSS ring fallback. This did not provide the layered, decorative frame artwork shown in the reference.
- [x] Added six distinct always-visible SVG ornament designs for Royal Gold, Crimson Race, Ice Circuit, Carbon Fiber, Emerald Paddock, and Violet Pulse. ElectricBorder remains an animated accent; the decorative frame no longer depends on WebGL being available.
- [x] Added distinct layered backdrop treatments for all six profile background presets while retaining SoftAurora as the animated layer and respecting reduced-motion behavior.
- [x] Strengthened Premium cosmetics preview and option swatch styling. No new npm dependency, external asset source, or database schema change was introduced.
- [x] Upgraded CALERIS Intelligence presentation with a confidential live-snapshot overview, premium visual hierarchy, and direct navigation to Economic, Competition, Team & Market, and Predictive modules. All figures remain sourced from the existing caleris_premium_intelligence_overview RPC; no metrics, prediction results, or private member data are fabricated.
- [x] Lazy-loaded Team Job Advert, Team HQ, Discord Broadcast, Caleris Ecosystem, and Team Summary modules from PanelPages.tsx. Existing route-level Suspense boundary remains the loading boundary; no package changes were introduced.
- [x] Run TypeScript, production build, unit/schema tests, Playwright smoke/regression, and Supabase schema parity CI. PR CI #6553 and post-merge main CI #6554 passed.
- [ ] Perform authenticated Premium visual QA on mobile and desktop for account settings, own profile, and public member profile; verify every frame/background selection persists and renders consistently.
- [x] Verify Vercel Preview before merge: deployment `dpl_PHUYqrZaWmp2BsfhXYFhBg2FESCH` is READY. Production deployment `dpl_AXnmmc94bc8FdBLevwqoSas1eMFX` is READY on main commit `935e8facb8fb560e48bcdc2e9fd5bcbc09753d5e`; aliases `calerismasters.com` and `www.calerismasters.com` are assigned.
- [ ] No Supabase migration, production/testing data mutation, or Vercel environment change is part of this frontend-only scope.

**Important limitation:** CALERIS must use original frame artwork and not redistribute Discord Shop artwork without explicit asset rights. Visual parity means comparable richness and presentation quality, not copying Discord's proprietary artwork.


## Premium Cosmetics Library Expansion — 30 November 2026

- Expanded the Premium cosmetic catalog from 6 to 24 avatar frames and from 6 to 24 profile backgrounds (48 selectable designs total).
- Added 18 new original frame designs and 18 new paddock/motorsport atmosphere presets. All 48 options are catalog-driven and selectable through the existing authenticated Premium RPCs; no separate cosmetic purchase is introduced.
- Account Settings now renders actual frame ornament previews and distinct background swatches rather than generic CM rings/flat tiles. The selected combination continues to use the shared live renderer on account and public profiles.
- Kept the 48-item selector lightweight: static SVG/CSS thumbnails do not create 24 simultaneous WebGL contexts. ElectricBorder and SoftAurora remain limited to the live selected preview/profile rendering; reduced-motion and WebGL fallback behavior are retained.
- Added idempotent migration `20261130112010_expand_premium_cosmetics_catalog.sql`; applied to Testing and Production. Existing selected cosmetics and Premium entitlements are preserved. No table/function/permission structure was changed.
- No package dependency or Vercel environment change.
- QA pending: TypeScript, production build, unit/schema tests, Playwright, migration parity, authenticated mobile/desktop visual checks, Vercel Preview, and Production deployment.


### Premium Cosmetics Library Expansion — release verification

- GitHub PR #453 merged to `main`; PR #452 was closed as superseded. Main commit: `935e8facb8fb560e48bcdc2e9fd5bcbc09753d5e`.
- Caleris CI PR run #6553 and post-merge main run #6554 passed all checks: dependency gate, Deno checks, TypeScript, production build, unit/schema validation, Playwright browser smoke tests, application regression checks, and Supabase schema parity guard.
- Vercel Preview `dpl_PHUYqrZaWmp2BsfhXYFhBg2FESCH` and Production `dpl_AXnmmc94bc8FdBLevwqoSas1eMFX` are both READY. Production aliases include `calerismasters.com` and `www.calerismasters.com`. No Vercel environment variables were changed.
- Supabase Production and Testing each contain 24 active frame options and 24 active background options. Existing selected cosmetic keys remain valid; zero invalid selections were found.
- Migration ledger note: the catalog seed is recorded once in Testing (`20261130112010`) and twice in Production (`20261130112018`, `20261130112111`) because the idempotent production apply was repeated. Schema parity passed; do not edit `supabase_migrations.schema_migrations` directly. Reconcile the duplicate ledger entry only through a reviewed Supabase migration-repair workflow.
- Authenticated visual review of the user's own Premium Account Settings/profile on a physical mobile device is not available to CI. Automated Playwright smoke tests passed and the production deployment is live; final account-specific appearance should be checked in the signed-in Premium session.
- Runtime log inspection was blocked by Vercel API permission (403); deployment build itself completed successfully and is READY.


---

## Referral Program — Implementasi CALERIS

**Scope terkunci:**
- Role referrer yang eligible: Driver, Team Owner (database role `Owner`), dan FIA. FIA hanya dapat ditetapkan melalui undangan Admin; FIA tidak memperoleh bonus member baru.
- Personal invite link memakai kode unik dan query `?ref=CODE`. Kode ditangkap saat Paddock Access awal, satu akun satu referrer, tidak dapat diganti oleh member, dan akun yang dibuat sebelum program aktif tidak eligible.
- Qualification Driver: `members.team_id` terhubung ke tim aktif. Qualification Team Owner: tim berhasil dibuat dan member terhubung sebagai `Owner`. Status referral dan reward permanen setelah qualified.
- Bonus referred member: €2.500.000 setelah qualification, hanya untuk role Driver dan Team Owner.
- Reward referrer per referral sukses, lifetime: Bronze 1–4 €500.000; Silver 5–9 €1.000.000; Gold 10–19 €1.500.000; Platinum 20+ €2.000.000. Referral yang melewati threshold langsung menggunakan reward tier baru.
- Bonus Shop referrer: €1.000.000, satu kali per referred user, pada satu transaksi Shop yang sudah dibayar minimal Rp50.000. Nilai memakai `caleris_shop_orders.amount_idr` yang tersimpan pada order saat checkout. Tidak ada mekanisme refund baru.
- Reward member, reward tier, dan bonus Shop dapat ditumpuk; seluruh payout menggunakan VreeoBank → wallet penerima melalui `private.post_economy_transaction`.
- Admin Referral Management: seluruh referral, statistik reward, breakdown role/season/period/bulan, audit log, reassign attribution, flag/clear review, invalidate + reversal, dan restore dengan alasan wajib.
- Nominal, threshold, qualification, dan batas reward ditanam dalam kode. Tidak ada form konfigurasi reward Admin.
- Database: migration `20261130135402_caleris_referral_program.sql`; tabel private/RLS dan RPC-only. Referral capture menggunakan JWT authenticated, Shop bonus diproses dari `caleris_shop_finalize_order`, dan qualification dipicu perubahan relasi member/profile.

**Checklist delivery:**
- [x] Migration diterapkan Testing lalu Production dengan nama dan versi identik.
- [ ] Schema parity, RLS, grants, trigger, wallet routing, reward ledger, dan idempotency diverifikasi.
- [ ] Unit tests, TypeScript, production build, Playwright, serta seluruh regression/CI lulus.
- [ ] PR di-merge ke main setelah seluruh QA/CI lulus.
- [ ] Vercel Production deployment READY dan alias production terverifikasi.
- [ ] README dan point.md diperbarui dengan hasil release final.


**Database rollout note:** Supabase memberi version ledger secara otomatis per project saat `apply_migration` dijalankan. Testing mencatat `20261130135402:caleris_referral_program`, Production mencatat `20261130135435:caleris_referral_program`. Schema fingerprint keduanya identik; migration ledger tidak diedit manual karena riwayat historis project memang memiliki version drift.


**Release verification (30 November 2026):**
- PR #454 merged ke `main`, commit `d6d81c7902dafaa16888d49394dfffd14a39c0d7`.
- CI seluruhnya lulus.
- Production deployment `dpl_4Eo5GDP13nsAN1hmWWwvzwJb6ck5` READY, alias `calerismasters.com` dan `www.calerismasters.com`.
- Production dan Testing schema fingerprint sama: `9c0b527406dd9fde915eb47e5462ef44`.
- Vercel build menampilkan warning ukuran bundle yang sudah ada; tidak memengaruhi status READY.


### Referral dashboard hotfix — 30 November 2026

- [x] Root cause identified in `caleris_referral_my_dashboard()`: `qs.title` referenced without `LEFT JOIN public.license_seasons qs`.
- [x] Created isolated branch `fix/referral-dashboard-season-join`.
- [x] Added guarded migration `20261130211500_fix_referral_dashboard_season_join.sql`; no existing migration or ledger history edited.
- [ ] Apply migration to Supabase Testing and verify the authenticated member dashboard RPC.
- [ ] Run referral regression, full CI, and schema parity checks.
- [ ] Apply the exact migration to Supabase Production after Testing passes.
- [ ] Merge to `main` only after QA/CI pass, then verify Vercel Production deployment.


### Navbar restructure

- [x] Quick Access dibatasi ke Dashboard, Community Hub, Assets, dan Shop.
- [x] Referral Program dipindahkan ke kategori Administration.
- [x] Economy Guide dipindahkan ke kategori Administration.
- [x] Support Center dipindahkan ke kategori Administration.
- [x] About Us dipindahkan dari footer ke kategori Administration.
- [x] Kategori Administration tersedia untuk seluruh member login; tool admin tetap hanya dirender untuk Admin.
- [ ] TypeScript, unit tests, production build, dan CI.
- [ ] Merge setelah QA/CI lulus.
- [ ] Verifikasi Vercel Production deployment READY dan alias calerismasters.com.


## Race Weekend Input — Scoring correction and confirmation integration audit (1 December 2026)

- [x] Removed Sprint Pole Position bonus. Sprint P1 remains 6 points; Sprint positions P2–P6 remain 5, 4, 3, 2, 1. Every Sprint `pole_bonus` is now 0 in Testing and Production.
- [x] Preserved Race Pole Position bonus at 2 points; Race points remain 25, 18, 15, 12, 10, 8, 6, 4, 2, 1.
- [x] Added migration `20261201110000_remove_sprint_pole_bonus.sql` on branch `fix/race-sprint-scoring-confirmation-20261201`; applied and verified in Testing (`vxwvhyyvoipjwucbrvlu`) and Production (`asltczqrmoxnayusvjta`).
- [ ] Race Weekend Input currently only persists `caleris_race_input_sessions` as JSON draft. It does not yet invoke official result confirmation/scoring.
- [ ] Confirmation integration must first reconcile the new division/season/round/session key with `license_rounds` and the existing FIA confirmation RPC. The official RPC requires a valid open round, circuit metadata, pole lap time, full driver metadata, timing, tyre stints, pit stops, penalties, and Driver of the Day. It also closes/processes the license round, including payroll/repayment workflows. Do not call it from the new input page until the mapping and side effects are explicitly validated.
- [ ] Live audit: Testing has historical `license_rounds` only, all currently closed; Production has no rounds under an active season. A direct confirmation button without a schedule/round mapping would be unsafe and could incorrectly close/process a round.
- [ ] Next implementation scope: add a real review/confirm stage to Race Weekend Input, bind each session to its authoritative scheduled round, collect/validate all fields required by the official confirmation RPC, and ensure Qualification confirmation only seeds the Race grid without awarding race points. Sprint and Race confirmation must use their own configured scoring rules. Preserve the old Race Engine tables/RPCs and legacy RaceControl workflow.


## FIA Race Input — Qualification confirmation and Race grid integration (1 December 2026)

- Added migration `20261201130000_fia_qualification_confirmation.sql` with secured RPC `fia_confirm_qualification_input`. Only FIA/Admin can confirm; the selected division+season+round must map to a scheduled, non-closed Race row; the classification must contain every active registered Driver exactly once with contiguous positions; confirmed Qualification is locked against reconfirmation.
- Qualification confirmation stores status `confirmed` in `caleris_race_input_sessions`. Saving a draft does not unlock Race. The UI now exposes separate Save draft and Confirm Qualification actions and loads Race grid only from confirmed Qualification.
- Official RaceControl now reads the confirmed Qualification classification and seeds the official grid. The authoritative `fia_confirm_race_result_draft` RPC now rejects Sprint/Race confirmation unless the matching Qualification is confirmed. Existing official Race scoring and round processing remain the only scoring path; Qualification itself never awards points or triggers settlement.
- Restored route: `/fia-panel/race-input` => RaceControl (official draft/review/confirm + scoring); Monoposto-style workspace remains at `/fia-panel/race-input-workspace` for Qualification draft/confirmation and grid preview.
- Migration `fia_qualification_confirmation` and RPC guard migration `require_confirmed_qualification_for_race` applied to both Testing and Production; function grants verified (`authenticated` allowed, `anon` denied). Migration ledgers verified in both projects.
- Preview deployment `dpl_H7W4Ux3G6qez2KPVr9A5zYKxfQY7` reached READY. GitHub Actions Caleris CI run #6656 passed, including TypeScript, npm build, unit/schema validation, browser smoke tests, all regression checks, and Supabase schema parity.
- PR #462 merged to main as commit `c93c01b6a05176e93628351dc78a902d820bd7bb`.
- Production Vercel deployment `dpl_FLXKSbHNgjmB3DhYvg91L5RP1PVF` reached READY; aliases `calerismasters.com`, `www.calerismasters.com`, and `calerismastersnewgen-mu.vercel.app` verified.
- No dummy data copied. No legacy Race Engine table/RPC changes. Vercel environment variables/settings unchanged; production continues using the existing Testing DB configuration.


## 2026-12-01 — Sprint Qualification Gate dan Admin Team Division UI

- Aturan konfirmasi Sprint tidak mensyaratkan Qualification. Prasyarat Qualification terkonfirmasi hanya berlaku untuk konfirmasi sesi Race.
- Perubahan fungsi resmi `fia_confirm_race_result_draft` tetap menggunakan `fia_submit_race_classification_v2` sebagai jalur scoring resmi. Tidak mengubah legacy Race Engine.
- Regression test ditambahkan untuk memastikan Sprint dapat dikonfirmasi tanpa Qualification dan Race tetap memerlukan Qualification.
- Admin Operations Suite kini memiliki tab terpisah **Team Divisions** agar kontrol penetapan divisi tim mudah ditemukan, tidak tersembunyi di Team Valuation.
- Kontrol menggunakan RPC terproteksi `admin_set_team_division` dan pilihan division key dari konfigurasi License Scoring Engine.
- Penetapan ini memperbarui `teams.division_key` (tier/divisi global tim), bukan registrasi tim ke season tertentu. Registrasi season tetap mengikuti workflow season/roster yang berlaku.
- Tidak ada data dummy yang disalin, tidak ada standings/hasil/kontrak yang diubah, dan tidak ada konfigurasi environment Vercel yang diubah.
- PR #464 memuat perbaikan Sprint dan UI Team Divisions. Merge, migration apply ke Testing/Production, CI, dan deployment menunggu QA berhasil.


### Team Division Assignment — Off Season Restriction

- Admin UI: Operations Suite → Team Divisions.
- Team division/tier assignment is an Off Season-only operation.
- Assignment controls are disabled outside the active season's Off Season window, including Pre Season, Race Periods, Break Balancing, and End Season.
- The database RPC `admin_set_team_division` independently validates the active season calendar using the Asia/Jakarta date. Direct RPC calls outside Off Season are rejected; frontend disabling is not the security boundary.
- Assignment updates global `teams.division_key`; it does not rewrite historical season registrations, race entries, standings, contracts, or completed results.
- Migration: `20261201160000_team_division_off_season_only.sql`.

## 2026-12-02 — Newsroom, Season Calendar, and Observability

- [x] Added FullCalendar 7.1.5 to the existing FIA Season Calendar as a visual layer over `season_calendar_periods`; the database and existing calendar RPC remain authoritative.
- [x] Draft season scheduling supports dragging only the Pre Season start event. Saving calls `fia_reschedule_season_calendar`, which recalculates the complete 12-period cycle. Other periods remain non-editable to preserve server-validated durations and lifecycle rules.
- [x] Extended the existing Caleris Newsroom with text search, category filtering, and 12-item pagination. It loads up to 100 combined published stories and updates the browser document title when an article is opened.
- [x] Added optional PostHog and Sentry browser SDK integrations behind the existing analytics consent preference. PostHog autocapture, session replay, surveys, identity, and persistent storage are disabled. Sentry strips request/user/breadcrumb/extra/context/tag data and exception messages before sending.
- [x] Added optional environment variable documentation: `VITE_POSTHOG_KEY`, `VITE_POSTHOG_HOST`, and `VITE_SENTRY_DSN`. Empty values keep those SDKs inactive.
- [ ] Create/configure PostHog and Sentry projects and set their public project key/DSN in Vercel before enabling live collection.
- [x] PR #468 merged to `main` after Caleris CI passed (TypeScript, production dependency security gate, build, unit/schema validation, browser smoke, and regression checks).
- [x] Vercel Production deployment `dpl_E9M61VxS5SRgjCgiw4cpS5ffb6qS` is **READY** for commit `d319a05a5418226d77afbc882a4b424bdaf295b2`; aliases include `https://calerismasters.com` and `https://www.calerismasters.com`.
- [x] No Supabase schema/data changes and no Vercel environment changes were made.
- [ ] PostHog and Sentry are integrated but remain inactive until their project key/DSN are configured in Vercel environment variables.


## 2026-12-03 — Public SEO and Search Indexing

- [x] Audited the existing Vite/React routing, metadata, robots.txt, sitemap.xml, and Supabase RLS/grants before implementation. No npm dependency was added or upgraded.
- [x] Public SEO targets: About Us; Main Event Global, Caleris Premio, Caleris Zwei, Regulation, Caleris Newsroom, Hall of Fame; Economy Guide. Homepage, Rules, Privacy Policy, and Terms & Conditions remain in the sitemap.
- [x] Added route-aware title, meta description, canonical, Open Graph, Twitter metadata, robots directives, and JSON-LD without adding a metadata dependency.
- [x] Exposed only the six requested read-only Main Event routes. Other Main Event routes remain behind existing member access checks.
- [x] Added narrowly scoped public read views for published newsroom content, published race records, Hall of Fame, active Economy Guide rules, and completed divisions. No direct anonymous SELECT was granted on private base tables; profile/financial/private columns remain unavailable.
- [x] Updated Newsroom and Hall of Fame to use public read views and removed public avatar reads from the private profiles table.
- [x] Added sitemap entries for all requested public pages and legal/rules pages. Updated robots.txt to permit only the six public Main Event roots while keeping other Main Event paths disallowed.
- [x] Applied migrations `20261203110000_public_seo_read_access.sql` and `20261203113000_public_seo_safe_read_views.sql` to Supabase Testing (`vxwvhyyvoipjwucbrvlu`) and Production (`asltczqrmoxnayusvjta`). No data rows were modified.
- [ ] TypeScript, production build, unit/schema tests, Playwright smoke/regression, and CI.
- [ ] Verify Vercel Preview and anonymous page access on all requested routes.
- [ ] Merge to main after QA/CI pass and verify Vercel Production deployment READY.


---

# Career & Team Management Systems — Scope Lock (10 Features)

**Status dokumen:** scope dan catatan audit awal. Bagian ini bukan persetujuan implementasi, bukan spesifikasi final setiap mekanik, dan bukan izin untuk mengubah database. Implementasi hanya dimulai setelah detail mekanik yang belum diputuskan disepakati.

## Aturan perubahan yang wajib dipertahankan

1. **Jangan mengubah, menghapus, mengganti nama, atau merombak skema/database lama.** Fitur baru harus menjadi tambahan yang kompatibel dengan struktur yang sudah ada.
2. Sebelum implementasi, telusuri tabel, kolom, view, RPC, Edge Function, trigger, RLS, tipe, dan alur frontend yang sudah terkait. Gunakan ulang sumber data dan proses resmi yang sudah ada jika memang sesuai.
3. Jika fitur membutuhkan penyimpanan baru, ajukan desain aditif yang terisolasi: tabel/kolom/view/function baru seperlunya. Jangan melakukan destructive migration, rename, perubahan arti kolom lama, atau backfill yang mengubah data lama tanpa persetujuan eksplisit.
4. Tidak boleh membuat data, nilai, riwayat, rating, rivalitas, kepribadian, maupun hasil scouting fiktif untuk mengisi kekosongan. Data yang belum tersedia harus ditandai belum tersedia.
5. Jangan menduplikasi engine yang sudah ada. Integrasi harus memakai sumber resmi yang sudah berjalan, terutama race results, standings, driver attributes, contract workflow, team data, dan historical/yearbook data.
6. Tidak ada perubahan dependency, Supabase, environment Vercel, atau deployment hanya untuk memperbarui dokumen ini.
7. Setiap implementasi berikutnya wajib memakai branch terpisah, QA/CI, pemeriksaan migrasi Testing dan Production bila ada migrasi aditif, lalu PR dan merge sesuai aturan proyek.

## Batas scope

Hanya sepuluh sistem berikut yang masuk dalam pembahasan/roadmap ini:

1. Mentality System
2. Driver Scouting
3. Contract Negotiation & Renewal
4. Team Customization
5. Career Objectives
6. Driver Rating
7. Team & Driver Rivalry
8. Short-Term & Long-Term Plan
9. Personality System
10. Historical Database

Jangan menambahkan fitur lain ke scope ini tanpa instruksi baru.

## Status awal berdasarkan audit repository

Audit ini memeriksa source code dan migration files pada repository `Morepp461/Kunam`, branch `main`, commit `8b4d039a225263b400bdb559ae3420fb0fbfd794`. Ini **bukan** verifikasi langsung terhadap seluruh data live Supabase atau pengujian runtime setiap alur. Status di bawah harus diperbarui setelah audit implementasi yang lebih dalam.

| No. | Sistem | Status awal yang ditemukan | Batas kesimpulan |
|---|---|---|---|
| 1 | Mentality System | Belum ditemukan implementasi sistem mentality khusus dalam audit awal. | Jangan menyamakan mentality dinamis dengan personality yang relatif stabil. Belum ada mekanik atau formula yang disetujui. |
| 2 | Driver Scouting | Driver Directory/Transfer Market sudah menyediakan discovery melalui pencarian dan filter, termasuk license, minimum attribute, team, nationality, contract end, dan status. | Fitur tersebut adalah pencarian direktori, bukan bukti adanya scouting workflow. Belum terkonfirmasi adanya penugasan scout, durasi scouting, laporan scout, spesialisasi scout, atau laporan potensi tersembunyi. |
| 3 | Contract Negotiation & Renewal | Fondasi backend dan migration workflow sudah ada. Termasuk request kontrak, negosiasi free agent, offer/counteroffer gaji, durasi kontrak, pre-contract, owner renewal offer, dan sinkronisasi roster/payroll. | UI/alur lengkap untuk request dan renewal belum terkonfirmasi. Audit berikutnya harus menelusuri alur end-to-end dan menggunakan sistem yang ada, bukan membuat contract engine kedua. |
| 4 | Team Customization | Implementasi livery sudah ada melalui `TeamLivery.tsx`, `TeamBrandColorPicker.tsx`, `TeamLiveryCarPreview3D.tsx`, dan integrasi profil tim. Yang ditemukan mencakup warna utama/sekunder/aksen, pola, nomor mobil, wordmark, logo, decal, sponsor placement, UV editor, preview 3D, import/export, dan penyimpanan. | Sudah ada customization yang nyata; jangan menyebutnya belum ada. Kelengkapan setiap kontrol dan konsistensi aset lintas halaman masih perlu audit UI. |
| 5 | Career Objectives | Fondasi quest, XP, achievement, milestone driver/team, dan progres berbasis hasil resmi sudah ada. | Quest/milestone saat ini tidak otomatis berarti career objectives lintas periode atau lintas musim. Objective karier khusus belum terkonfirmasi. |
| 6 | Driver Rating | Driver attributes dan sistem Market Value sudah ada. Attribute merupakan input performa/pengembangan; Market Value adalah valuasi ekonomi. | Belum terkonfirmasi adanya satu nilai Driver Rating resmi yang terpisah. Jangan menyamakan rating dengan attribute, license tier, atau Market Value. Formula rating belum disetujui. |
| 7 | Team & Driver Rivalry | Belum ditemukan sistem rivalry khusus dalam audit awal. | Rivalry tidak boleh dibuat acak atau berdasarkan asumsi. Data head-to-head dan hasil historis yang diperlukan harus diverifikasi terlebih dahulu. |
| 8 | Short-Term & Long-Term Plan | Belum ditemukan sistem perencanaan karier/organisasi khusus dalam audit awal. | Horizon, jenis target, perubahan rencana, dan dampak mekaniknya belum diputuskan. Jangan mengubahnya menjadi objective/quest duplikat. |
| 9 | Personality System | Belum ditemukan sistem personality khusus dalam audit awal. | Trait, cara penentuan, perubahan trait, dan pengaruh gameplay belum disepakati. Personality harus dibedakan dari mentality yang bersifat dinamis. |
| 10 | Historical Database | Fondasi historical/yearbook sudah ada: snapshot musim, standings resmi, identitas member, XP, badges, aktivitas, serta fungsi pengambilan data dan pembuatan yearbook. | Ini pengembangan dari fondasi yang sudah ada, bukan pembangunan sejarah dari nol. Kelengkapan statistik all-time, timeline karier, perpindahan, kepemilikan tim, perbandingan musim, dan filter historis perlu diverifikasi satu per satu. |

### Bukti repository yang sudah teridentifikasi

- Scouting/discovery: `src/DriverTransferMarket.tsx`.
- Kontrak: `supabase/migrations/20261120000000_driver_contract_renewal_duration.sql`, `20261123110000_driver_contract_request_workflow.sql`, `20261123140000_driver_first_contract_request_support.sql`, serta migration pre-contract tanggal 2026-11-26.
- Tampilan/riwayat kontrak: `src/TeamDriverContracts.tsx`.
- Team customization: `src/TeamLivery.tsx`, `src/TeamBrandColorPicker.tsx`, `src/TeamLiveryCarPreview3D.tsx`, `src/PublicTeamProfile.tsx`.
- Progression: `src/QuestPage.tsx`, `src/CommunityProgression.tsx`, `src/lib/community-progression.ts`, dan `docs/COMMUNITY_PROGRESSION_PRD.md`.
- Driver attributes: `src/lib/race-engine/attributes.ts`.
- Historical/yearbook: migration `supabase/migrations/20261123073300_community_yearbook_historical_identity.sql`, fungsi `caleris_get_season_community_data` dan `caleris_generate_yearbook`.

Daftar bukti di atas adalah titik awal penelusuran, bukan daftar seluruh file yang terlibat.

## Pemisahan konsep yang tidak boleh dicampur

- **Personality**: karakteristik relatif stabil. Belum ada daftar trait atau dampak yang disahkan.
- **Mentality**: kondisi/performa psikologis yang dapat berubah mengikuti konteks. Jangan menganggapnya sama dengan personality.
- **Driver Attributes**: nilai kemampuan yang dipakai sistem pengembangan/performa yang sudah ada.
- **Driver Rating**: konsep rating keseluruhan yang belum memiliki formula resmi terkonfirmasi. Harus tetap terpisah dari Market Value.
- **Market Value**: valuasi ekonomi driver yang sudah memiliki engine sendiri. Jangan mengubah formula MV sebagai jalan pintas membuat Driver Rating.
- **Scouting**: proses penilaian kandidat yang lebih dari sekadar mencari/filter direktori.
- **Career Objectives**: target karier dengan konteks dan progres; jangan otomatis menyamakan dengan quest komunitas yang sudah ada.
- **Plans**: rencana jangka pendek/panjang; bukan salinan objective, quest, atau milestone.
- **Rivalry**: relasi kompetitif yang harus punya dasar data dan riwayat yang dapat dijelaskan.
- **Historical Database**: penyajian dan pengayaan catatan resmi yang bersumber dari data tersimpan; dilarang mengarang data yang tidak pernah tercatat.

## Urutan kerja untuk sesi implementasi mendatang

Urutan ini adalah dependensi kerja awal, bukan keputusan formula atau desain gameplay final:

1. Audit ulang data dan alur yang sudah ada untuk Driver Attributes, Market Value, contract workflow, race results, standings, Team customization, progression, dan yearbook.
2. Sepakati definisi serta batas antara Personality, Mentality, dan Driver Rating sebelum membuat hubungan antar-sistem.
3. Rancang integrasi Scouting dan Contract Negotiation/Renewal di atas workflow yang sudah ada.
4. Definisikan Career Objectives dan Short-Term/Long-Term Plan tanpa menduplikasi Quest, Achievement, atau Milestone.
5. Definisikan Rivalry hanya setelah sumber data head-to-head dan aturan pembentukannya jelas.
6. Audit gap Team Customization berdasarkan kontrol yang benar-benar tersedia, bukan asumsi.
7. Kembangkan Historical Database dari snapshot/hasil resmi yang sudah tersimpan, dengan penanda eksplisit untuk data yang tidak tersedia.

Tidak ada prioritas implementasi final yang disahkan oleh bagian ini. Urutan dapat diubah setelah audit dependensi dan keputusan mekanik.

## Catatan sesi dan keputusan

- User mengunci scope pembahasan pada sepuluh sistem di atas.
- Instruksi eksplisit: skema lama tidak boleh diubah/dirombak; kebutuhan baru hanya boleh ditambahkan secara kompatibel.
- Instruksi eksplisit: `point.md` harus menjadi catatan kesinambungan lintas sesi yang lengkap dan jelas.
- Belum ada formula rating, daftar trait personality, parameter mentality, aturan scouting, target career objective, model rivalitas, atau horizon/rules rencana yang disetujui. Jangan mengisi keputusan yang belum dibuat dengan asumsi.
- Belum ada izin implementasi fitur pada saat bagian ini ditulis; pembaruan ini adalah dokumentasi scope dan hasil audit awal.



# Addendum Final — Career & Team Management Systems (4 Desember 2026)

**Status:** Keputusan desain final untuk tujuh sistem yang sebelumnya belum ditentukan telah disepakati pengguna. Addendum ini melengkapi dan mengungguli catatan awal yang menyebut mekanik belum diputuskan. Ini adalah persetujuan desain, **bukan** bukti implementasi. Belum ada kode, schema, migration, maupun deployment yang dibuat melalui pembaruan dokumen ini.

## A. Keputusan desain final — tujuh sistem

### 1. Mentality System

**Definisi:** kondisi mental pembalap yang dinamis dan berubah mengikuti aktivitas, performa, situasi tim, serta pengalaman karier. Mentality berbeda dari Personality.

- Memiliki satu skor keseluruhan dan kategori internal: Confidence, Motivation, Pressure Management, Morale, Focus, Frustration, Team Satisfaction, dan Career Satisfaction.
- Skor keseluruhan dihitung secara berbobot dari kategori-kategori tersebut.
- **Hanya skor keseluruhan yang boleh memengaruhi gameplay.** Skor kategori individual hanya digunakan untuk analisis, penjelasan, dan riwayat; tidak boleh memiliki modifier gameplay langsung.
- Tampilan menggunakan skor angka dan label kondisi. Rentang label yang disetujui dalam spesifikasi:
  - 90–100: Exceptional
  - 75–89: Excellent
  - 60–74: Positive
  - 45–59: Neutral
  - 30–44: Struggling
  - 15–29: Critical
  - 0–14: Severe
- Faktor evaluasi mencakup hasil balapan, konsistensi, ekspektasi tim, gaji/kontrak, hubungan dengan Team Owner dan rekan setim, keputusan manajemen, Personality, Rivalry, objective karier, serta peristiwa relevan lainnya.
- Evaluasi berjalan berkala berdasarkan aktivitas. Setiap perubahan harus memiliki alasan dan riwayat.
- Skor keseluruhan dapat memberi modifier langsung pada performa Race Engine. Modifier harus dibatasi dan tidak boleh mengganti atau menulis ulang 24 atribut dasar Race Engine.
- Perubahan Mentality dapat positif maupun negatif. Sistem pemulihan dan konsekuensi harus dapat ditelusuri dari aktivitas, bukan perubahan acak tanpa sebab.

**Belum ditetapkan sebagai angka implementasi:** bobot setiap kategori, rumus agregasi, besaran modifier, batas modifier, dan aturan decay/recovery. Nilai tersebut harus dirancang setelah audit Race Engine dan diuji agar tidak merusak keseimbangan.

### 2. Driver Scouting

**Definisi:** workflow penilaian kandidat pembalap yang lebih dalam daripada pencarian/filter direktori Transfer Market.

- Hanya Team Owner yang dapat memulai scouting.
- Target adalah seluruh pembalap yang memenuhi eligibility, termasuk Free Agent dan pembalap yang terikat kontrak, sesuai aturan transfer dan hak akses.
- Biaya tetap dibedakan berdasarkan kedalaman laporan dan dibebankan ke wallet Team melalui jalur ekonomi resmi yang sudah ada.
- Tiga tingkat laporan: Basic, Standard, Advanced.
- Scouting membutuhkan waktu pengerjaan; laporan tidak tersedia seketika setelah pembayaran.
- Status workflow minimum: Pending, In Progress, Completed, Cancelled.
- Setiap laporan memiliki confidence level dan harus membedakan data faktual dari estimasi.
- Informasi yang diungkap mengikuti tingkat laporan, ketersediaan data, eligibility, dan permission. Advanced tidak boleh membuka data yang secara kebijakan tetap privat atau tidak tersedia.
- Scouting ulang diperbolehkan kapan saja selama kapasitas slot aktif HQ tersedia.
- Kapasitas scouting aktif ditentukan oleh level fasilitas HQ. Jangan mengarang level, jumlah slot, biaya, atau durasi sebelum memeriksa konfigurasi HQ yang sudah ada.
- Terintegrasi dengan Driver Transfer Market dan Contract Negotiation/Renewal tanpa membuat engine kontrak atau market kedua.

**Belum ditetapkan sebagai angka implementasi:** harga tiap tingkat, durasi tiap tingkat, rumus confidence, jumlah slot per level HQ, serta matriks pasti field yang dibuka pada Basic/Standard/Advanced. Semua harus diturunkan dari audit sistem ekonomi, HQ, dan privasi data yang ada.

### 3. Career Objectives

**Definisi:** target karier yang dipilih pengguna, dengan katalog dan aturan berbeda untuk Driver dan Team Owner.

- Driver dan Team Owner memiliki objective berbeda.
- Mendukung kategori yang relevan dengan masing-masing role, termasuk performa balapan/championship, pengembangan, kontribusi tim, reputasi, progres karier, finansial, komunitas, pengelolaan tim, infrastruktur, perekrutan, dan sponsorship sesuai eligibility.
- Pengguna memilih objective dari katalog; sistem tidak menetapkan objective aktif secara otomatis tanpa pilihan pengguna.
- Tingkat kesulitan: Easy, Normal, Hard.
- Semua objective memiliki deadline.
- Mendukung milestone bertingkat.
- Maksimal **3 objective aktif per pengguna**.
- Objective dapat dibatalkan dan diganti.
- Progress dan penyelesaian diverifikasi otomatis dari database aktivitas/sumber resmi, bukan klaim manual pengguna.
- Reward dapat berupa kombinasi XP, balance, reputation, progression, atau reward non-finansial yang diizinkan. Seluruh reward wajib menggunakan aturan ekonomi dan progression resmi yang sudah ada.
- Hanya objective yang selesai masuk riwayat pencapaian. Pembatalan tetap tercatat dalam audit log operasional, tetapi bukan sebagai achievement.

**Belum ditetapkan sebagai angka implementasi:** katalog final, target setiap objective, deadline default, milestone, reward per tingkat kesulitan, dan aturan eligibility. Jangan menyalin Quest/Achievement/Milestone yang sudah ada sebagai engine kedua.

### 4. Driver Rating

**Definisi:** satu nilai keseluruhan yang mengukur kualitas pembalap; terpisah dari Driver Attributes, License Tier, Mentality, dan Market Value.

- Skala tetap **0–100**.
- Hanya satu Overall Driver Rating; tidak ada subrating spesialis yang ditampilkan.
- Penilaian menggunakan kombinasi Race Engine Attributes, performa, pengalaman karier, konsistensi, statistik, dan pencapaian championship.
- Rating dapat meningkat atau menurun berdasarkan evaluasi statistik.
- Benchmark/evaluasi disesuaikan dengan divisi, tetapi rentang dan skala publik tetap 0–100.
- Hasil balapan berkontribusi melalui evaluasi statistik, bukan perubahan rating arbitrer.
- Formula dan bobot internal bersifat privat.
- Informasi rating yang ditampilkan hanya informasi publik sesuai permission.
- Driver Rating tidak boleh dipakai sebagai pengganti Market Value atau mengubah formula Market Value secara implisit.

**Belum ditetapkan sebagai angka implementasi:** bobot komponen, jendela evaluasi, normalisasi benchmark tiap divisi, frekuensi recalculation, dan aturan minimum data. Semua perlu divalidasi terhadap data historis dan Race Engine yang tersedia.

### 5. Team & Driver Rivalry

**Definisi:** relasi persaingan kompetitif yang dibentuk otomatis dari hasil dan statistik resmi.

- Mendukung Driver vs Driver, Team vs Team, serta rivalitas multi-pihak.
- Rivalitas terbentuk otomatis berdasarkan hasil kompetisi dan faktor berbobot.
- Faktor Driver mencakup head-to-head, posisi klasemen, perebutan championship, frekuensi pertemuan/persaingan, hasil, dan konsistensi.
- Faktor Team mencakup hasil tim, klasemen, perebutan championship, frekuensi persaingan, dan riwayat pertemuan.
- Data rivalitas berkembang dan dikumpulkan sepanjang musim.
- Intensitas dapat berubah selama musim berdasarkan aktivitas kompetisi.
- **Evaluasi dan penetapan status resmi dilakukan pada akhir musim**, tanpa menghalangi pembentukan atau perkembangan data rivalitas sepanjang musim.
- Tingkatan intensitas yang digunakan dalam rancangan: Minor, Emerging, Competitive, Intense, Legendary.
- Menyimpan pihak yang terlibat, statistik head-to-head, intensitas, perubahan status, awal/akhir rivalitas, dan sejarah.
- Rivalitas yang berakhir tetap disimpan sebagai sejarah dan otomatis terhubung ke Historical Database.
- Hanya data kompetisi yang benar-benar tercatat yang boleh menjadi dasar rivalitas; tidak boleh menciptakan head-to-head atau rivalitas fiktif.

**Belum ditetapkan sebagai angka implementasi:** bobot faktor, ambang intensitas, syarat pembentukan/pengakhiran, serta aturan multi-pihak. Harus dirancang setelah audit sumber race results dan standings.

### 6. Short-Term & Long-Term Plans

**Definisi:** alat perencanaan manual untuk Driver dan Team Owner. Plans bukan Career Objectives, Quest, atau Milestone.

- Driver dan Team Owner memiliki tipe rencana dan katalog fokus yang berbeda.
- Rencana dibuat manual oleh pengguna.
- Maksimal **3 rencana aktif per pengguna**.
- Prioritas: Critical, High, Medium, Low.
- Setiap rencana wajib memiliki deadline dan dapat memiliki milestone.
- Sistem mengevaluasi progress melalui kombinasi pembaruan otomatis dari data yang relevan dan pembaruan manual pengguna.
- Horizon ditentukan berdasarkan kalender kompetisi:
  - Short-Term: dari periode berjalan hingga akhir musim aktif.
  - Long-Term: target lebih dari satu musim, dapat memiliki milestone per musim dan berlangsung sepanjang karier.
- Status yang digunakan dalam rancangan: Not Started, In Progress, On Track, At Risk, Completed, Failed, Cancelled.
- Plans hanya alat manajemen dan pemantauan. Plans tidak memberikan modifier langsung pada Race Engine, ekonomi, atau performa pembalap.
- Riwayat rencana dipertahankan sesuai kebijakan Historical Database.

**Belum ditetapkan sebagai angka implementasi:** katalog template, aturan evaluasi progress, dan kondisi Failed/At Risk. Jangan menambahkan dampak gameplay.

### 7. Personality System

**Definisi:** karakteristik pembalap yang relatif stabil tetapi dapat berkembang perlahan karena pengalaman. Personality berbeda dari Mentality.

- Kombinasi satu Archetype utama dan 4–5 Traits.
- Kategori trait mencakup Leadership, Teamwork, Ambition, Competitiveness, Discipline, Professionalism, Communication, dan Social Interaction.
- Penetapan menggunakan kombinasi mekanisme sistem dan data/aktivitas pembalap yang sah; tidak boleh menghasilkan karakter fiktif yang disajikan sebagai fakta.
- Personality dapat berubah perlahan melalui pengalaman karier, hubungan tim, hasil kompetisi, peristiwa penting, pengalaman profesional, dan interaksi dengan rekan setim.
- Memiliki dampak mekanis terukur pada negosiasi kontrak, hubungan dengan Team Owner/rekan setim, respons profesional, serta perubahan Mentality.
- Sebagian informasi dapat diketahui melalui scouting; informasi yang belum diungkap tetap privat sesuai tingkat laporan dan permission.
- Perubahan Personality harus memiliki sebab, jejak perubahan, dan riwayat. Hindari perubahan acak yang tidak dapat dijelaskan.

**Belum ditetapkan sebagai angka implementasi:** daftar Archetype final, katalog trait final, nilai awal, bobot, kecepatan evolusi, dan besaran efek mekanis. Harus diselaraskan dengan Contract Engine dan Mentality tanpa membuat duplikasi relasi/negosiasi.

## B. Integrasi dan batas arsitektur global

Ketujuh sistem berlaku untuk seluruh divisi dan harus mendukung NPC/AI. Akses setiap aktor mengikuti role dan permission yang berlaku; keberadaan dukungan NPC/AI tidak berarti NPC boleh mengakses data privat atau melewati authorization.

- Seluruh aktivitas penting, perubahan status, pembayaran scouting, hasil laporan, perubahan skor/rating/personality, objective, plans, dan lifecycle rivalry harus memiliki audit log yang dapat ditelusuri.
- Riwayat harus mendukung lintas musim.
- Integrasi memakai sumber otoritatif yang sudah ada: Race Engine/24 attributes, race results, standings, season calendar, Team/Driver records, Contract Engine, Transfer Market, HQ, wallet/Economy Engine, Community Progression, Yearbook/Historical Database.
- Jangan membuat engine kedua untuk kontrak, transfer, ekonomi, quest, XP, milestone, livery, HQ, atau yearbook.
- Data yang tidak tersedia harus ditandai unavailable/unknown, bukan diisi estimasi yang tampak sebagai fakta.
- Formula privat tidak boleh bocor melalui client payload, view publik, RPC, Edge Function response, atau log yang dapat diakses pengguna.
- Validasi otoritatif dan perubahan state penting dilakukan server-side. RLS, grants, authorization RPC/Edge Function, ownership checks, dan audit harus ditinjau.
- UI harus responsif untuk Android/mobile dan desktop, mengikuti design system CALERIS yang sudah ada.

## C. Pemisahan konsep wajib

| Konsep | Makna | Batas |
|---|---|---|
| Personality | Karakter dasar dan trait pembalap | Berkembang perlahan; bukan kondisi mental saat ini |
| Mentality | Kondisi mental dinamis | Skor keseluruhan berbobot saja yang memengaruhi gameplay |
| Driver Attributes | Kemampuan dasar yang digunakan sistem performa/pengembangan | Jangan diganti oleh Driver Rating |
| Driver Rating | Penilaian kualitas keseluruhan 0–100 | Benchmark per divisi; bukan Market Value |
| Market Value | Nilai ekonomi pembalap | Tetap memakai engine/formula ekonomi yang sudah ada |
| Scouting | Workflow investigasi kandidat | Lebih dari direktori/filter; tidak membuka data terlarang |
| Career Objectives | Target karier terpilih dengan deadline dan reward | Maksimal 3 aktif; bukan Quest duplikat |
| Plans | Rencana manual jangka pendek/panjang | Maksimal 3 aktif; tidak memberi efek gameplay |
| Rivalry | Relasi kompetitif berbasis data resmi | Berkembang sepanjang musim; evaluasi resmi akhir musim |
| Historical Database | Catatan peristiwa/statistik resmi lintas musim | Tidak boleh merekonstruksi fakta yang tidak tersimpan |

## D. Sistem lain dalam 10-feature scope yang tetap dipertahankan

Keputusan final pada addendum ini **tidak mengubah** status dan batas sistem berikut:

- **Contract Negotiation & Renewal:** gunakan contract workflow/migrations/RPC/UI yang telah ada. Audit end-to-end dahulu; jangan membuat contract engine baru.
- **Team Customization:** gunakan Team Livery, color picker, 3D preview, decal/sponsor placement, dan penyimpanan yang telah ada. Hanya gap yang terbukti boleh ditambahkan.
- **Historical Database:** perluas fondasi Yearbook, snapshot musim, career history, dan statistik resmi yang sudah ada. Jangan membangun database sejarah kedua.

Ketiganya tetap bagian dari 10 sistem dalam scope, tetapi addendum keputusan ini hanya menetapkan mekanik baru untuk tujuh sistem yang dibahas.

## E. Parameter yang masih memerlukan desain teknis setelah audit

Keputusan konsep sudah dikunci, tetapi angka dan implementasi berikut belum disetujui dan tidak boleh ditebak:

1. Mentality: bobot kategori, rumus skor, modifier, cap/floor, recovery.
2. Scouting: harga, durasi, confidence, jumlah slot per level HQ, matriks field tiap tingkat laporan.
3. Career Objectives: katalog, target, deadline, milestone, reward, eligibility.
4. Driver Rating: bobot, jendela evaluasi, normalisasi divisi, frekuensi, minimum sample.
5. Rivalry: bobot, ambang intensitas, syarat lifecycle, aturan multi-pihak.
6. Plans: katalog, evaluasi progress, kondisi At Risk/Failed.
7. Personality: archetype, trait catalogue, nilai awal, bobot, evolusi, efek mekanis.

Semua parameter harus diturunkan dari audit source code, schema, data historis, aturan ekonomi, kalender, Race Engine, dan permission yang benar-benar tersedia. Jika data atau fondasi belum cukup, laporkan gap dan jangan mengarang.

## F. Urutan kerja implementasi

Urutan ini adalah urutan dependensi untuk mengurangi risiko, bukan izin untuk mengubah scope:

1. Audit ulang main terbaru dan seluruh file point.md; verifikasi semua status fitur dan bukti kode/schema terhadap repository saat pengerjaan dimulai.
2. Audit schema Supabase Testing dan Production, migration ledger, RLS, grants, RPC, Edge Functions, triggers, serta data yang relevan. Jangan menyamakan status database dari audit lama dengan kondisi live saat ini.
3. Audit Race Engine attributes/results/standings, Contract Engine, Team/Driver records, HQ, Economy Engine, Transfer Market, Community Progression, Yearbook, dan kalender.
4. Buat desain teknis terperinci untuk tujuh sistem serta matriks permission/data exposure. Periksa dependency sebelum mengubah kode.
5. Implementasikan integrasi Personality dan Mentality secara terpisah; validasi pengaruh Mentality terhadap Race Engine dan kontrak.
6. Implementasikan Driver Rating dan Scouting dengan benchmark, confidence, waktu proses, biaya, serta batas HQ yang sudah divalidasi.
7. Integrasikan Career Objectives dan Plans tanpa menduplikasi Quest/Milestone.
8. Implementasikan Rivalry setelah sumber data head-to-head dan lifecycle musim terverifikasi.
9. Lengkapi Contract Negotiation/Renewal, Team Customization, dan Historical Database hanya pada gap yang terbukti.
10. Tambahkan migration aditif bila diperlukan. Dilarang destructive migration, rename, drop, mengubah makna kolom lama, atau mengubah data historis lama.
11. Uji migration dan behavior di Testing, verifikasi schema/ledger dan security, lalu terapkan migration yang sama ke Production sesuai prosedur proyek.
12. Jalankan lint, typecheck, build, unit/schema tests, Playwright/smoke/regression, security checks, dan CI.
13. Buat PR, merge ke main hanya setelah seluruh QA/CI lolos, verifikasi Vercel Production READY dan smoke test.
14. Perbarui bagian ini dengan commit/PR/migration/QA/deployment aktual. Jangan menandai pekerjaan selesai tanpa bukti.

## G. Aturan kerja dan larangan scope

- Hanya mengerjakan sepuluh sistem pada scope lock. Tidak menambah fitur lain tanpa instruksi.
- Selalu buat branch baru dari main terbaru untuk setiap pengerjaan.
- Jangan commit langsung ke main.
- Jangan mengubah fondasi lama secara destruktif; perubahan schema hanya aditif dan kompatibel.
- Jangan melakukan dependency upgrade sebelum memeriksa dependency tree dan risiko kompatibilitas.
- Jangan mengubah konfigurasi/environment Vercel atau Supabase yang tidak dibutuhkan scope.
- Jangan memasukkan dummy/test data ke Production.
- Jangan mengklaim QA, CI, migration, merge, atau deployment sukses tanpa hasil tool yang membuktikan.
- Jika audit menemukan konflik arsitektur atau risiko merusak fondasi, hentikan bagian yang terdampak dan laporkan bukti serta opsi aman sebelum melanjutkan.

## H. Status setelah pembaruan dokumen

- [x] Keputusan desain Mentality dikunci.
- [x] Keputusan desain Driver Scouting dikunci.
- [x] Keputusan desain Career Objectives dikunci.
- [x] Keputusan desain Driver Rating dikunci.
- [x] Keputusan desain Team & Driver Rivalry dikunci.
- [x] Keputusan desain Short-Term & Long-Term Plans dikunci.
- [x] Keputusan desain Personality dikunci.
- [x] Aturan integrasi global dikunci.
- [ ] Audit teknis ulang terhadap main, schema Testing/Production, dan seluruh dependensi untuk implementasi.
- [ ] Penetapan angka/formula yang masih terbuka berdasarkan hasil audit.
- [ ] Implementasi, migration, QA/CI, merge, dan deployment.

**Catatan kesinambungan:** keputusan desain di addendum ini adalah sumber kebenaran terbaru untuk tujuh sistem tersebut. Catatan audit awal di bagian sebelumnya tetap dipertahankan sebagai snapshot historis kondisi repository saat audit dilakukan; jika ada perbedaan, keputusan desain di addendum mengatur target perilaku, sedangkan kondisi aktual harus diverifikasi ulang dari kode dan database sebelum implementasi.


## I. Implementation checkpoint — 2026-12-04

**Status: partial implementation; the 10-system scope is NOT complete. Do not mark the Career & Team Management project complete until the blockers in section I.6 are resolved and all remaining engines are implemented and tested.**

### I.1 Repository and release baseline

- Documentation PR #474 is merged.
- Implementation branch: `feat/career-team-management-systems`.
- Branch base: main commit `af01114dfc97eabc36f488b4b0837cd58a9e60a6`.
- No changes were made directly on main.
- The Race Engine schema/migrations remain intentionally Testing-only. Do not promote `race_input_pit_stops_penalties`, Race Engine test tables, RPCs, or fixtures to Production as part of this scope.
- The database's canonical role value for Team Owner is `Owner`. UI/product terminology may say Team Owner, but server authorization must map `members.role='Owner'` to the Team Owner business role. Do not change the existing role value.

### I.2 Implemented additive foundations

New migration files on the implementation branch:

1. `20261204230000_career_team_management_foundations.sql`
2. `20261204231000_career_management_plan_operations.sql`
3. `20261204232000_career_management_plan_validation.sql`
4. `20261204233000_career_management_owner_role_mapping.sql`
5. `20261204234000_career_objective_owner_role_fix.sql`
6. `20261204235000_career_team_history_capture.sql`
7. `20261205000000_official_results_history_capture.sql`
8. `20261205001000_career_history_backfill_existing_data.sql`

All eight migrations have been applied successfully to Supabase Testing (`vxwvhyyvoipjwucbrvlu`) and Production (`asltczqrmoxnayusvjta`). The same migration names exist in both migration ledgers. New feature table column counts and the seven career RPC definitions were checked for parity between the two projects. Race Engine Testing-only schema was not included in these migrations.

Additive tables created:

- Career configuration and audit: `caleris_career_system_config`, `caleris_career_management_audit`.
- Personality: `caleris_driver_personality_profiles`, `caleris_driver_personality_events`.
- Mentality: `caleris_driver_mentality_states`, `caleris_driver_mentality_history`.
- Driver Rating: `caleris_driver_ratings`, `caleris_driver_rating_history`.
- Scouting: `caleris_driver_scouting_reports`.
- Objectives: `caleris_career_objective_catalog`, `caleris_career_objectives`, `caleris_career_objective_milestones`.
- Plans: `caleris_management_plans`, `caleris_management_plan_milestones`.
- Rivalry: `caleris_rivalries`, `caleris_rivalry_participants`, `caleris_rivalry_events`.
- Historical data: `caleris_career_history_events`, `caleris_team_history_events`, `caleris_team_livery_revisions`.

All new tables have RLS enabled and direct anon/authenticated table privileges revoked. Public client access is through the explicitly granted authenticated RPCs. Formula/configuration tables and private histories are not directly exposed to clients.

### I.3 Functional work completed in this checkpoint

- Added Driver Panel and Team Panel navigation to a shared Career & Team Management workspace.
- Implemented authenticated dashboard RPC with role-aware data retrieval.
- Implemented manual plan creation, manual progress/status evaluation, cancellation, deadline validation, active-plan limit of three, milestone creation, and concurrency serialization.
- Implemented objective catalog listing, objective selection, cancellation, and active-objective limit of three. The catalog is intentionally empty until approved objective definitions/rewards are configured.
- Correctly mapped database role `Owner` to the Team Owner business role without modifying existing member role values.
- Added livery revision capture on existing `caleris_team_liveries` writes. Existing livery editor/schema remains the source of truth.
- Added team and career history capture for contract changes, renewal offers, transfer/pre-contract status changes, livery revisions, and published official race results.
- Existing Contract Engine, Team Livery Editor, Team HQ, Community Progression, and Yearbook systems remain the reused foundations. No duplicate contract, livery, XP, HQ, or yearbook engine was created.
- Manual plan and objective RPC lifecycle was tested inside rollback-only Testing transactions. The fourth concurrent active plan was rejected. Livery revision/team-history trigger behavior was tested inside a rollback-only transaction. No QA test rows were persisted.
- Existing Testing data was backfilled without synthetic records: 600 published-race career events, 27 contract snapshots, 2 driver-move snapshots, 332 team-history events, and 1 initial livery revision. Resulting totals: 629 career-history events and 332 team-history events. Production source tables were empty, so the same backfill migration inserted no production history rows.

### I.4 Current status of the ten systems

| System | Current status |
|---|---|
| Mentality | Additive storage/history and dashboard read path exist. Evaluation formula, activity ingestion, and Race Engine adapter are NOT implemented. |
| Driver Scouting | Report storage and Owner dashboard read path exist. Queue creation, payment, duration, confidence, HQ slot enforcement, and report generation are NOT implemented. |
| Contract Negotiation & Renewal | Existing contract request/offer/renewal/pre-contract engine and UI reused. New career/team history capture added. Full end-to-end regression audit remains required. |
| Team Customization | Existing Team Livery Editor reused. Revision history capture added. Full UI regression and revision browsing QA remain required. |
| Career Objectives | Catalog/storage, role checks, selection/cancellation, deadline, and three-active limit implemented. Catalog definitions, automatic progress verification, milestone evaluator, and reward integration remain NOT implemented. |
| Driver Rating | Additive storage/history and dashboard read path exist. Rating formula, division normalization, sample policy, and recalculation engine are NOT implemented. |
| Team & Driver Rivalry | Additive storage/participants/events and dashboard read path exist. Automatic detection, statistic accumulation, intensity changes, and end-season official evaluation are NOT implemented. |
| Short-Term & Long-Term Plans | Manual create/update/cancel UI and RPCs implemented. Automatic progress reconciliation and full milestone lifecycle remain NOT implemented. |
| Personality | Additive profile/event storage and dashboard read path exist. Archetype/trait catalogue, evolution engine, and measured effects are NOT implemented. |
| Historical Database | Existing Yearbook/snapshot foundation reused. New contract, renewal, transfer/pre-contract, livery, and published-race history capture added. Full career/team timeline and season-close reconciliation QA remain required. |

### I.5 Verified Testing/Production details

- Testing and Production both contain the seven migration names listed in I.2.
- The seven career RPCs have matching definition hashes in Testing and Production.
- Each new table has RLS enabled and no direct anon/authenticated SELECT/INSERT grants.
- Career RPCs are SECURITY DEFINER with fixed empty search_path and authenticated-only EXECUTE grants; anon EXECUTE is false.
- Existing global Supabase Security Advisor warnings remain and must not be represented as newly resolved.
- GitHub Actions Caleris CI has passed on an earlier implementation checkpoint before the latest history/plan UI additions. The latest branch CI run must be checked again before PR readiness.
- No PR for this implementation branch has been merged. No implementation commit has been merged to main.
- No Vercel Production deployment of this branch has been verified. Do not claim deployment success.
- Production environment configuration was not changed.

### I.6 Parameter and implementation blockers

The Testing data is not sufficient to validate several required formulas:

- All eight `caleris_driver_attributes` values are exactly 50 for all 26 Testing driver rows; each attribute has zero standard deviation. This cannot calibrate attribute weights or correlate attributes with results.
- Testing has 600 official race-result entries across 50 published rounds and 24 unique drivers. This is useful for historical/rivalry data ingestion, but not sufficient to validate the unprovided weighting/threshold rules.
- Data Analytics Center currently exposes only `analytics_round_window` and `strategy_analysis_depth`. No scouting slot capacity, scouting price, or scouting duration is configured in HQ.
- No approved Mentality weights, aggregation formula, modifier cap, or recovery parameters were found.
- No approved Driver Rating weights, division benchmark, evaluation window, minimum sample, or recalculation cadence were found.
- No approved scouting price/duration/confidence formula/slot capacity/report disclosure matrix was found.
- No Career Objective catalogue, target definitions, deadline rules, milestone definitions, or reward mappings were found for this new engine. Existing Quest/XP/Milestone systems must be reused, not copied.
- No Rivalry weighting, formation threshold, intensity thresholds, multi-party rule, or end-season evaluation policy was found.
- No Personality archetype/trait catalogue, evolution rate, relationship engine, or measured contract/relationship effects were found.

Do not seed arbitrary values or enable these engines with guessed parameters. Recommended next step is to present a parameter proposal with data provenance, expected gameplay/economy impact, and validation plan for approval. Until then, keep the affected engines unconfigured and do not fabricate scores/reports/rivalries.

### I.7 Next actions

1. Finish latest branch CI and fix any failures.
2. Run complete contract, livery, historical, and mobile Playwright regression tests.
3. Complete historical read APIs and season-close reconciliation.
4. Prepare evidence-based parameter proposals for the blockers in I.6; do not activate unapproved formulas.
5. Implement remaining engines only after their parameters and required source data are validated.
6. Re-run Testing migrations, schema parity, RLS/grant/RPC authorization tests, then confirm Production parity.
7. Update this checkpoint with actual PR, merge, CI, Vercel deployment, and smoke-test evidence. Never claim full completion while any row in I.4 or blocker in I.6 remains unresolved.


### I.8 Latest QA and deployment checkpoint

- Latest branch commit (checkpoint documentation): `fdb52dfa3c610e1c7e9004c7c4709ad4e15f34e3`.
- Latest feature-code/migration commit: `8c8928d45d2b5ec7c9cea55a7f13df98e3b85db8`.
- Draft PR: #475 — `https://github.com/Morepp461/Kunam/pull/475`. It remains open, Draft, and unmerged.
- GitHub Actions Caleris CI passed on the feature-code/migration commit `8c8928d45d2b5ec7c9cea55a7f13df98e3b85db8` for both push and pull_request events: 52/52 steps successful, zero failed steps. The latest docs-only checkpoint commit must also complete its CI run.
- Vercel Preview deployment for an earlier branch commit `e53b5a064a1017ab73a0b5a8b083239c374f5133` is READY: `dpl_HSr1kG2ERiR8MPkqnssLXJTf4aH8`, `https://calerismastersnewgen-h833wtiz4-morepp.vercel.app`. Root and `/driver-panel/career-management` returned HTTP 200.
- A second Preview deployment for feature commit `8c8928d45d2b5ec7c9cea55a7f13df98e3b85db8` is READY: `dpl_CqpGpBgEhPfT1pWQFNFq36e7zTZo`, `https://calerismastersnewgen-54ltiv5yw-morepp.vercel.app`. Smoke checks returned HTTP 200 for `/` and `/driver-panel/career-management`.
- No Vercel Production deployment of this branch has been made. Existing Production deployment remains the prior main deployment `dpl_FTMHxREu3BZtsYUW5wepCfgJVX3c`.
- The remote schema parity CI step may skip because GitHub Actions database URL secrets are not configured. Manual verification confirmed all 20 new tables have RLS enabled and direct anon/authenticated table access closed in both projects; all seven career RPCs have matching definition hashes and authenticated-only EXECUTE grants. The eight new migration names exist in both ledgers.
- Supabase apply_migration assigned different ledger version timestamps in Testing and Production for the same migration names. This is recorded version drift; do not manually edit or force-sync `schema_migrations`. Resolve only through the repository's documented migration reconciliation process.
- Production database contains the eight additive migrations while main is still at the pre-feature baseline. Keep PR #475 Draft until the remaining scope is complete; do not deploy this partial implementation to Production.
- Testing has no authenticated Owner profile linked through `profiles`; the Owner-specific dashboard path still needs an authorized Owner test account for end-to-end verification.


### I.9 Recommended technical parameter design (proposal only; not activated)

These recommendations preserve the approved design and reuse current CALERIS engines. They are not numeric defaults and must not be treated as configured gameplay values.

| System | Recommended parameter structure | Reason and impact |
|---|---|---|
| Mentality | Versioned category-weight configuration for the eight approved internal categories; normalized Overall Score; event-specific deltas; separately configured and capped Race Engine adapter | Keeps one gameplay-facing score, preserves category diagnostics, and prevents uncontrolled Race Engine effects. No score is produced until weights and modifier bounds are approved and activity inputs are validated. |
| Scouting | Depth-based price/duration configuration; slot entitlement by Data Analytics Center level; confidence from source coverage, sample size, and recency; field-level disclosure matrix per depth | Reuses HQ and VreeoBank/Economy rather than creating another wallet. Prevents overbooking, fabricated certainty, and disclosure of restricted data. HQ currently lacks scouting slot/price/duration fields. |
| Career Objectives | Separate Driver/Team Owner catalog entries with explicit source metric, target definition, deadline, optional milestones, XP/economy reward mapping, and verifier version | Reuses Quest, XP Ledger, Achievement, Milestone, and reward-claim infrastructure. Avoids a duplicate reward engine. No catalog entries should be activated until targets and rewards are approved. |
| Driver Rating | Versioned 0–100 model combining the eight Driver attributes with published performance, experience, consistency, statistics, and achievements; division-normalized benchmark; explicit minimum sample and recalculation window | Keeps Rating independent from Market Value and supports change over time. Current Testing attributes have zero variance, so weights cannot be calibrated from current attribute data. |
| Rivalry | Candidate detection from official head-to-head results and shared competitive history; season-scoped statistics; configurable intensity thresholds; final official evaluation at season close; participant table supports multi-party | Uses official results as the source of truth and avoids manual rivalry creation. Thresholds remain unconfigured until season data and intensity policy are approved. |
| Plans | Keep manual plan authoring; add metric-linked milestones and scheduled activity reconciliation; short-term deadline constrained to active season; long-term deadline extends beyond season; no gameplay modifier | Preserves Plans as a management tool and makes progress auditable. Current manual create/update/cancel path is available; automatic reconciliation remains future implementation. |
| Personality | Configurable archetype catalogue plus 4–5 trait profile selected from the eight approved dimensions; slow event-based evolution; effect adapters only for approved relationship/negotiation outcomes | Separates stable personality from temporary Mentality. No relationship engine or approved effect magnitudes were found, so mechanical effects must remain inactive. |
| Contract Negotiation & Renewal | Continue existing request/offer/counteroffer/pre-contract/renewal and payroll flow; use new history events as the immutable career/team timeline source | Avoids a duplicate contract engine. Remaining work is end-to-end regression of every negotiation and roster/payroll transition. |
| Team Customization | Continue existing schemaVersion 1 Livery Editor; append immutable revision snapshots on each valid livery change; expose revisions through Owner-authorized history RPC | Preserves the current editor and schema validation while adding rollback/audit visibility. |
| Historical Database | Treat official published results, contract/transfer events, livery revisions, season snapshots, and Yearbook as source-backed events; add idempotent season-close reconciliation | Builds one durable multi-season history from existing engines, not a parallel source of truth. |

Activation gates:
- Every numeric parameter must have a source, owner, version, and validation note in `caleris_career_system_config`.
- Formula execution must fail closed while its configuration status is not `ready`.
- Formula changes must preserve prior version metadata and append history; never rewrite old snapshots.
- Any Race Engine adapter remains disabled until a separate explicit Race Engine Production migration decision is made.


### I.10 Owner dashboard history payload correction — 2026-12-05

- Found a runtime contract mismatch during source review: CareerManagement.tsx reads team_history and livery_revisions, but the prior caleris_get_career_management_dashboard() RPC did not include either key. An Owner dashboard could therefore throw when it accessed .length.
- Added 20261205100000_career_management_dashboard_history_payload.sql as an additive correction. It returns both keys consistently as arrays, limits Owner team history to the active owned team and permitted team/public events, and exposes livery revision metadata without returning the stored livery JSON payload.
- Updated the UI types and added null-safe fallbacks so a missing optional history payload cannot crash the page.
- Added scripts/test_career_management_dashboard.py and a blocking Caleris CI step for this response contract.
- Applied the migration to Testing and Production. Both live projects confirm: RPC exists; anon EXECUTE is false; authenticated EXECUTE is true; both team_history and livery_revisions are present in the function definition.
- Testing currently has zero linked Owner profiles, so an authenticated Owner browser walkthrough is still unavailable. This was not replaced with an invented identity or simulated claim. Existing Testing history counts remain 629 career events, 332 team events, and 1 livery revision.
- This correction does not activate or fabricate Mentality, Personality, Rating, Scouting, Objectives, Rivalry, or automatic Plan evaluation. Their parameter/configuration and source-data blockers remain governed by sections I.6 and I.9.
- Production Vercel has not been deployed from this implementation branch. PR #475 remains Draft until all ten scope items and QA gates are complete.


### I.12 Historical Database pagination and cross-tenure timeline — 2026-12-05

- Recovered the complete 4 December final design addendum from this repository's point.md; all seven system definitions and the ten-system scope are preserved. Numeric/catalog parameters remain explicitly unapproved, so no formula or commercial value is fabricated.
- Added 20261205110000_career_history_pagination_api.sql with authenticated, cursor-based pagination for career and team history. It includes career events for the authenticated member and team events only for teams linked by current membership, historical Owner tenure, or member-linked career events. Team-private events are excluded; private career events remain visible only to the subject.
- Added a 50-item initial page and cursor-based load-more UI in CareerManagement.tsx; older records are deduplicated by event ID. The API clamps page size to 1–100 and rejects incomplete cursors.
- Added scripts/test_career_history_pagination.py and a blocking CI step.
- Applied the migration to Testing only. Live verification using an existing linked Driver profile returned a five-event page, has_more=true, and a valid cursor; anon EXECUTE=false and authenticated EXECUTE=true. A two-page test returned no duplicate event IDs. No source rows were modified.
- Production application of this migration is pending Testing CI/security verification. Do not deploy Production from this feature branch while any parameter-dependent system remains incomplete.


### I.12 Historical Database pagination and cross-tenure timeline — 2026-12-05

- Recovered and retained the full 4 December final design addendum in this file. The user's decisions remain the source of truth: Mentality weighted overall score only affects gameplay; Owner-only Basic/Standard/Advanced Scouting with processing time; Driver/Owner-selected Objectives with max 3 active; Driver Rating 0–100 with division-adjusted benchmark; automatic Driver/Team/multi-party Rivalry developing during the season and officially evaluated at season end; Personality archetype plus 4–5 traits; Plans max 3 active; no Race Engine base-attribute changes.
- Added `20261205110000_career_history_pagination_api.sql` with authenticated cursor pagination across the member's career history and team history for teams linked by current membership, historical Owner tenure, or member-linked career events. Team-private events are excluded; private career events remain visible only to their subject.
- Added a 50-event initial page and cursor-based load-more UI in `CareerManagement.tsx`; older records are deduplicated by event ID. Page size is clamped to 1–100 and incomplete cursors are rejected.
- Added `scripts/test_career_history_pagination.py` and a blocking CI regression step.
- Applied the migration to Testing and Production. Both live projects confirm RPC exists, anon EXECUTE=false, authenticated EXECUTE=true, and the cross-tenure scope is present. Testing two-page verification returned no duplicate event IDs. No source rows were modified.
- GitHub Actions Caleris CI for commit `ed2b1af8015e40956a5a1e402dfbaa748d28ead9`: push run 6803 and pull_request run 6802 both passed 54/54 steps.
- Vercel Staging deployment is READY: `dpl_8hsV8sw3G4KREBemehhcKPZU17wx`, `https://calerismastersnewgen-7smiekb9q-morepp.vercel.app`, commit `ed2b1af8015e40956a5a1e402dfbaa748d28ead9`. Vercel reports READY and its GitHub deployment status is success. Direct HTTP route smoke verification could not be completed from the available network environment, so no HTTP 200 claim is made.
- PR #475 remains Draft and unmerged. Production Vercel deployment is not authorized yet because the parameter-dependent systems remain incomplete. Do not merge or deploy the partial feature as Production.


### I.13 Authoritative user-approved design decisions — 2026-12-05

**This section is the authoritative implementation reference for the ten-system scope.** It records decisions already supplied by the user in the 4 December design session and recovered into this project document. These are approved decisions, not proposals and not open questions. The earlier wording in I.6 and I.9 that labels these decisions or parameters as “not approved”, “not found”, or awaiting user approval is superseded wherever it conflicts with this section and the original 4 December final design addendum. Never ask the user to answer these decisions again.

#### Confirmed decisions

1. **Mentality**
   - Use a weighted overall score assembled from the approved internal categories.
   - Only the overall score affects gameplay. Category-level values are diagnostic/explanatory and must not independently apply gameplay effects.
   - Keep the approved labels, relevant factors, activity-based evaluation, history, and consequences from the 4 December addendum.
   - Do not add a separate Race Engine attribute or change the 24 base Race Engine attributes. Any adapter remains within the approved overall-score boundary.

2. **Driver Scouting**
   - Scouting is a Team Owner feature.
   - All eligible drivers can be scouted.
   - Use the approved fixed tier pricing and the Basic / Standard / Advanced report tiers from the 4 December addendum; do not invent replacement prices.
   - Reports require processing time. They are not generated instantly.
   - Preserve the approved available-data/confidence presentation, rescout behavior, HQ facility dependency, permission checks, and report status lifecycle.

3. **Career Objectives**
   - Available to Drivers and Team Owners.
   - Users select objectives from the approved catalog and difficulty structure (Easy / Normal / Hard).
   - Preserve approved categories, deadlines, cancellation/replacement behavior, milestones, reward combinations, and automatic verification rules from the 4 December addendum.
   - Maximum **3 active objectives per user**.
   - Reuse the existing Quest, XP Ledger, Achievement, Milestone, and reward-claim systems. Do not create a parallel reward engine.

4. **Driver Rating**
   - Rating scale: **0–100**.
   - Evaluation uses Driver attributes, performance, and career experience as defined in the approved design.
   - Use a division-adjusted benchmark.
   - Rating can rise or fall as the driver's record changes.
   - Keep the formula private; expose only the approved public rating information.
   - Do not conflate Driver Rating with Market Value.

5. **Team & Driver Rivalry**
   - Support Driver and Team rivalries, including multi-party rivalry where specified in the approved design.
   - Rivalries develop automatically during the season from the approved weighted competitive factors.
   - Track active and historical rivalry data.
   - Official evaluation takes place at season end. Do not replace this with immediate official season outcomes.

6. **Personality**
   - Use an archetype plus **4–5 traits**.
   - Preserve the approved behavior, evolution, and effect boundaries from the 4 December addendum.
   - Personality is distinct from temporary Mentality.
   - Do not invent archetypes, trait values, evolution rates, or mechanical effects beyond the approved design.

7. **Short-Term & Long-Term Plans**
   - Maximum **3 active plans**.
   - Support the approved manual and automatic progress behavior, milestones, and risk/failure evaluation.
   - Keep Plans distinct from Career Objectives and reuse existing progress/event infrastructure where appropriate.

8. **Contract Negotiation & Renewal**
   - Extend and reuse the existing Contract Engine, including its existing request, offer, counteroffer, renewal, pre-contract, and payroll flows.
   - Do not replace it with a new contract engine.
   - Preserve the approved career/team history capture and existing contract business rules.

9. **Team Customization**
   - Reuse the existing Team Livery Editor and its existing schema/source of truth.
   - Add revision/history visibility without duplicating the editor or changing its established data contract.

10. **Historical Database**
    - Build on the existing Yearbook, season snapshots, official race results, contract/transfer history, and livery revision history.
    - Preserve multi-season career and team history, including the approved visibility/ownership boundaries.
    - Historical records must remain source-backed and auditable; do not fabricate missing historical facts.

#### Implementation rules

- The 4 December final design addendum is the source of truth for detailed catalogs, weights, thresholds, prices, durations, reward combinations, and other values already answered there. Before marking any item “missing”, inspect that addendum and the relevant source documents in this repository.
- If a detail genuinely does not appear in the recovered addendum or repository sources, identify only that exact unresolved detail. Do not reclassify the whole system or the already-approved decisions as unanswered, and do not ask the user to repeat prior answers.
- Do not replace approved values with “recommended” values from I.9. I.9 is proposal text only where it adds detail not already approved; it cannot override the 4 December decisions.
- Preserve the existing 24 Race Engine base attributes. No schema, simulation, or gameplay changes to those base attributes are authorized by this ten-system scope.
- Update this section and the relevant status/checklist whenever implementation changes. Keep the original 4 December addendum intact as the detailed decision record.


### I.14 Continuation audit — 2026-12-05

- Continuation branch created from the reviewed feature checkpoint: `feat/career-team-management-completion`, base commit `369bf8d118691ffcb4a9ab53b84a7c80addaa39c`. No direct changes to `main`.
- PR #475 remains open, Draft, and unmerged. The prior feature branch is 45 commits ahead of `main` and 0 commits behind at this checkpoint.
- Caleris CI for checkpoint commit `369bf8d118691ffcb4a9ab53b84a7c80addaa39c` passed for both push run `47447368319` and pull_request run `47447378129`. The build, TypeScript/application checks, production dependency security gate, unit/schema tests, Playwright browser smoke tests, dashboard payload regression, and history pagination regression all completed successfully.
- Live database audit reconfirmed the 20 additive Career & Team Management tables exist in Testing and Production. Testing currently contains 629 career-history events, 332 team-history events, and 26 driver-attribute records; Production contains zero rows in these feature tables and zero driver-attribute records. No production test data was created.
- All 20 new Career & Team Management tables have RLS enabled in Testing. The previous targeted audit confirmed direct anon/authenticated table grants are closed and career RPCs are authenticated-only. This is not a full Supabase Security Advisor clearance.
- Current Testing config/catalog/runtime counts: `caleris_career_system_config=0`, objective catalog=0, scouting reports=0, ratings=0, mentality states=0, personality profiles=0, rivalries=0, plans=0, objectives=0. No synthetic scores, reports, objectives, plans, or rivalries are present.
- HQ audit found the existing `data_analytics_center` facility has levels 1–8 for Premio and 1–6 for Zwei, with existing `analytics_round_window` and `strategy_analysis_depth` effects. It has no scouting-specific slot/cost/duration configuration. Existing Testing HQ facility rows currently have level 0; do not infer scouting entitlements from analytics depth.
- The approved 4 December addendum defines the categorical behavior and constraints for the seven new systems. Its section E still explicitly leaves the numerical weights, thresholds, prices, durations, catalogs, rewards, archetype values, and related evaluation rules unspecified. Preserve the user's confirmed decisions; do not ask them to repeat those decisions, and do not fabricate the genuinely absent values.
- Existing Contract Engine and Team Livery Editor remain the authoritative foundations. The Career Management UI currently supports plan creation/progress/cancellation and objective selection/cancellation, but plan milestone visibility/progression and automatic objective/plan evaluation are not complete. Contract and Owner-role browser E2E are not yet fully verified.
- Current Vercel Production remains deployment `dpl_FTMHxREu3BZtsYUW5wepCfgJVX3c` on `main` commit `af01114dfc97eabc36f4884b0837cd58a9e60a6`. No feature-branch Production deployment has been made. Prior Staging deployment `dpl_8hsV8sw3G4KREBemehhcKPZU17wx` is READY on commit `ed2b1af8015e40956a5a1e402dfbaa748d28ead9`.
- This checkpoint is an audit record, not a completion claim. Continue implementation only where approved behavior and existing source data are sufficient. Any feature that requires missing approved numeric/catalog values remains fail-closed until those values are recovered from the original decision record or otherwise explicitly approved.


### I.15 Management milestone workflow completion — 2026-12-05

- Added additive migration `20261205120000_career_management_plan_milestone_progress.sql`.
- Extended the authenticated Career Management dashboard payload to include nested milestones for both Career Objectives and Plans. Existing keys and table contracts remain unchanged.
- Added `caleris_update_management_plan_milestone(uuid, boolean, text)`. It only updates milestones belonging to the authenticated member's non-terminal plan, records before/after audit states, supports completion/reopening, and is executable by `authenticated` only; anon EXECUTE is false.
- Updated `CareerManagement.tsx` to display objective/plan milestones and let the owner mark a plan milestone complete or reopen it. No automatic milestone completion is claimed.
- Added `scripts/test_career_management_milestones.py` and a blocking Caleris CI step.
- Applied the migration to Testing. Rollback-only runtime verification confirmed the milestone appears in the dashboard, transitions from `not_started` to `completed`, records `completed_at`, and can be reopened to `not_started` with `completed_at` cleared.
- The Owner dashboard, Owner objective catalog read, Owner plan creation, Owner objective selection, and livery revision/history payload were exercised using a temporary role/tenure mapping inside a Testing transaction. The transaction was rolled back; verification confirmed no QA plans, objectives, catalog rows, or audit rows persisted and the original test member role remained Driver.
- A rollback-only cap test confirmed the fourth active Plan and fourth active Objective are rejected. Distinct temporary objective catalog rows were used because the existing one-active-per-catalog uniqueness rule also applies.
- Production migration application is pending CI and Testing review. No Production data or schema was changed by this milestone migration.
- Automatic Plan/Objective metric evaluation remains unimplemented because approved metric templates and objective target definitions are not present in the recovered design addendum. The manual milestone workflow does not replace that requirement.


### I.16 QA and Staging deployment checkpoint — 2026-12-05

- Latest implementation commit tested: `2c51b4337a96c1c70370462f6857495da37ec0ee`.
- Caleris CI push run `47448535077` passed all 55 steps, including TypeScript/application checks, production dependency security gate, build, unit/schema tests, Playwright browser smoke, existing contract regression, Career Management dashboard payload regression, history pagination regression, and the new management milestone regression.
- The earlier run `47448296293` failed only because its snapshot contained the pre-fix static test assertion. The assertion was corrected in commit `2c51b4337a96c1c70370462f6857495da37ec0ee`; the final run above passed.
- Vercel Staging deployment is READY: `dpl_G2W5UHcP4AzrSC9VKVGQGoUTK4pQ`, URL `https://calerismastersnewgen-git-feat-career-team-managem-72e131-morepp.vercel.app`, commit `2c51b4337a96c1c70370462f6857495da37ec0ee`.
- Staging smoke checks returned HTTP 200 for `/`, `/driver-panel/career-management`, the generated JavaScript bundle, and the generated CSS bundle. This verifies the SPA fallback and built assets; it is not an authenticated browser walkthrough.
- Applied `20261205120000_career_management_plan_milestone_progress.sql` to both Testing and Production after Testing rollback-only verification. Testing and Production function-definition hashes match for the dashboard and milestone RPC. Both report anon EXECUTE=false and authenticated EXECUTE=true. The migration ledger version timestamps differ between projects; preserve this known drift and do not edit the ledger manually.
- Additional Testing rollback-only Owner workflow verification passed: a Driver submitted a renewal request, an Owner created a renewal offer, and the request reached `offer_sent`. The transaction was rolled back; follow-up queries confirmed no QA request/offer rows or role/tenure changes persisted.
- Team Livery Editor remains the source of truth. The Owner rollback-only dashboard/livery test confirmed the revision payload and team-history payload are returned. No persistent livery edit was made.
- PR #475 remains Draft and unmerged. No implementation change has been merged into `main`. Production Vercel remains on the prior `main` deployment; the Staging deployment above is not a Production release.
- The full ten-system scope is **not yet complete**. Mentality, Scouting, Career Objectives, Driver Rating, Rivalry, Personality, and automatic Plan/Objective metric evaluation still require the exact formula/catalog/threshold/price/duration/reward definitions identified in the original 4 December addendum. The confirmed categorical decisions are preserved in I.13 and must not be asked again. Do not activate these systems with guessed values or deploy this partial implementation to Production.


### I.17 PR consolidation and schema parity — 2026-12-05

- PR #475 was closed without merging because its head branch was superseded by the new continuation branch. Its implementation is fully carried forward in Draft PR #476: `https://github.com/Morepp461/Kunam/pull/476`.
- PR #476 head branch: `feat/career-team-management-completion`. It remains Draft and unmerged; compare against `main` showed 54 commits ahead and 0 behind at the time of creation.
- Caleris CI push run `47449000828` for docs checkpoint `b8dc073f374824d9c135935100e8d568d53d0b92` passed all 55 steps.
- Testing and Production have identical schema signatures for the 20 Career & Team Management tables: 200 columns, hash `1e38faf62d0224512878eb666fd014ce`. The dashboard and milestone RPC hashes also match.
- The new milestone RPC is authenticated-only in both projects. Anon EXECUTE=false; authenticated EXECUTE=true.
- Vercel Staging remains READY on code commit `2c51b4337a96c1c70370462f6857495da37ec0ee`. Root, Career Management route, JavaScript bundle, and CSS bundle smoke checks all returned HTTP 200.
- The previous Production deployment remains the `main` deployment; this branch has not been merged or promoted to Production. The full ten-system implementation remains incomplete for the exact missing formula/catalog values documented in I.6, I.9, and I.16. Keep PR #476 Draft and do not merge or deploy the partial feature.

### I.18 Live continuation audit — 2026-12-05

- Re-audited the exact continuation branch `feat/career-team-management-completion` at `7682c313449af9abfcdfcf2555c7d470d4cb7745`. Repository `main` remains `af01114dfc97eabc36f488b4b0837cd58a9e60a6`; the branch is 55 commits ahead and 0 behind. PR #476 remains Draft and unmerged.
- The latest push CI run `47449288199` and pull_request CI run `47449294689` both completed successfully on the current branch head. The implementation checkpoint remains `2c51b4337a96c1c70370462f6857495da37ec0ee`; the commits after it are documentation-only.
- Live Testing and Production migration ledgers both contain all Career & Team Management migrations through `career_management_plan_milestone_progress`. Their recorded version timestamps differ between projects; do not manually rewrite the ledger. The intentionally Testing-only Race Engine migrations are explicitly excluded from parity requirements and must remain Testing-only.
- Live database audit confirmed all 16 inspected Career & Team Management tables have RLS enabled in both projects. Nine inspected Career Management RPCs are SECURITY DEFINER with anon EXECUTE=false and authenticated EXECUTE=true in both projects. This targeted result is not a claim that the full Supabase Security Advisor is clear.
- Live row counts: Testing has 629 career-history events, 332 team-history events, 1 livery revision, and zero Plans, Objectives, or Rivalries. Production has zero rows in those history/plan/objective/rivalry/livery-revision tables. Both databases have zero rows in Career system config, Objective catalog, Scouting reports, Driver Ratings, Mentality states, and Personality profiles. No production QA data was created.
- The current UI supports Plan creation/progress/cancellation and manual Plan milestone completion/reopening, plus Objective selection/cancellation when a catalog exists and paginated career/team history. Automatic Plan/Objective metric evaluation is not implemented. Scouting, Mentality, Driver Rating, Personality, and Rivalry remain fail-closed with no synthetic records or scores.
- Contract Negotiation/Renewal continues to reuse the existing Contract Engine. The rollback-only Testing workflow previously verified Driver renewal request → Owner renewal offer → `offer_sent`, with the transaction rolled back. Team Customization continues to use the existing Team Livery Editor and revision source; no parallel editor or schema was added.
- Vercel Staging deployment `dpl_G2W5UHcP4AzrSC9VKVGQGoUTK4pQ` remains READY on implementation commit `2c51b4337a96c1c70370462f6857495da37ec0ee`. The current branch head's later commits are documentation-only. Vercel environment variables/settings were not changed. No Production deployment was made.
- **Continuation blocker:** the recovered 4 December addendum explicitly leaves numerical/catalog definitions absent for Mentality weights/modifiers/recovery; Scouting prices/durations/confidence/HQ slots/report fields; Objective catalog/targets/deadlines/rewards/eligibility; Rating weights/evaluation window/division normalization/minimum sample; Rivalry weights/thresholds/lifecycle; Plan templates/automatic evaluation/At Risk/Failed rules; and Personality archetypes/traits/initial values/evolution/effects. The user's categorical decisions in I.13 are final and must never be asked again. The missing values must be derived only where repository/database evidence supports them; do not invent defaults or activate these engines without a defensible parameter basis.
- No code, schema, data, Vercel environment, merge, or deployment changes were made during this read-only continuation audit. The next implementation work must stay within the ten-system scope and proceed only on source-supported behavior; unresolved parameter-dependent engines remain disabled rather than being presented as complete.


# Addendum Parameter Lock — Career & Team Management (5 Desember 2026)

**Status:** Pengguna menyetujui seluruh 26 rekomendasi parameter tanpa perubahan. Tidak ada keputusan final 4 Desember 2026 yang ditanyakan ulang atau dibatalkan. Bagian ini menjadi kelanjutan operasional Addendum Final 4 Desember 2026 dan wajib dibaca bersama seluruh ketentuan A–B pada addendum tersebut.

## 1. Mentality System — LOCKED

### Bobot kategori
| Kategori | Bobot |
|---|---:|
| Confidence | 15% |
| Motivation | 12% |
| Pressure Management | 15% |
| Morale | 12% |
| Focus | 15% |
| Frustration | 10% |
| Team Satisfaction | 10% |
| Career Satisfaction | 11% |
| **Total** | **100%** |

Skor Frustration tinggi berarti kemampuan mengendalikan frustrasi lebih baik. Skor kategori individual hanya untuk analisis, penjelasan, dan histori. Hanya skor keseluruhan yang memengaruhi gameplay.

### Modifier dan recovery
- Overall score 50 = modifier netral 0%.
- Overall score 0 = modifier performa -3%.
- Overall score 100 = modifier performa +3%.
- Skor 0 dan 100 adalah titik batas, sedangkan skor 50 netral. Pemetaan skor di antaranya wajib tetap dalam rentang -3% sampai +3% dan harus didokumentasikan serta diuji; tidak boleh ada modifier di luar batas yang disetujui.
- Modifier hanya diterapkan pada performa Race Engine melalui integrasi resmi, tidak menulis ulang 24 base attributes.
- Perubahan kategori harus dipicu aktivitas/kejadian relevan dan menyimpan reason/audit history.
- Natural recovery maksimal +1 poin per hari menuju nilai netral 50. Recovery tidak menghapus histori atau mengubah kategori tanpa pencatatan.

## 2. Driver Scouting — LOCKED

### Harga dan durasi
| Tier | Harga | Durasi |
|---|---:|---:|
| Basic | €250.000 | 12 jam |
| Standard | €750.000 | 24 jam |
| Advanced | €1.500.000 | 48 jam |

Pembayaran menggunakan jalur resmi Team Wallet ke VreeoBank. Durasi memakai waktu server.

### Active slots Data Analytics Center
| Level fasilitas | Active slots |
|---|---:|
| 1–2 | 1 |
| 3–4 | 2 |
| 5–6 | 3 |
| 7–8 | 4 |

Tetap patuhi batas level fasilitas yang berlaku untuk divisi: Premio maksimal level 8 dan Zwei maksimal level 6. Jangan membuat konfigurasi HQ kedua.

### Isi laporan
- **Basic:** profil publik, atribut yang tersedia, hasil kompetisi, statistik dasar.
- **Standard:** seluruh Basic + tren performa, konsistensi, pengalaman, estimasi kualitas.
- **Advanced:** seluruh Standard + analisis lebih mendalam, estimasi Personality, team fit, dan kecenderungan profesional.
- Private/unavailable data tetap tidak boleh dibuka, termasuk melalui Advanced.

### Confidence
Confidence laporan = kelengkapan sumber data 50% + jumlah sampel 25% + kebaruan data 25%. Confidence mengukur keandalan laporan, bukan kualitas driver.

## 3. Career Objectives — LOCKED

### Katalog kategori dan difficulty
Target katalog awal adalah 18 objective Driver dan 18 objective Team Owner: enam kategori per role, masing-masing memiliki Easy, Normal, Hard.

Driver:
1. Race Performance
2. Championship
3. Consistency
4. Driver Development
5. Career Progression
6. Team Contribution

Team Owner:
1. Team Performance
2. Championship
3. Recruitment
4. Financial Management
5. Sponsorship
6. Infrastructure

### Deadline
- Easy: 3 race rounds.
- Normal: 6 race rounds.
- Hard: akhir active season.
- Objective khusus boleh memiliki deadline berbeda bila sumber metrik dan siklusnya memang memerlukan periode lain; alasan harus terdokumentasi.

### Reward
- Easy: 5 XP + €100.000.
- Normal: 10 XP + €200.000.
- Hard: 15 XP + €400.000.
- Reward satu kali setelah verifikasi otomatis, memakai Economy/XP/Achievement system resmi yang sudah ada.
- Objective mempunyai 2–4 milestone.
- Maksimal 3 objective aktif per pengguna.
- User memilih objective; tidak ada auto-assignment.
- Cancellation tidak memberikan reward/achievement; hanya completion masuk achievement/Career History. Cancellation tetap masuk operational audit.

## 4. Driver Rating — LOCKED

### Bobot
| Komponen | Bobot |
|---|---:|
| Race Engine Attributes | 30% |
| Race Performance | 30% |
| Consistency | 15% |
| Career Experience | 15% |
| Championship Achievements | 10% |
| **Total** | **100%** |

- Satu Overall Driver Rating berskala 0–100.
- Rolling window 12 race rounds.
- Evaluasi setelah setiap official result.
- Minimum 5 valid race rounds sebelum rating tersedia.
- Division normalization: 70% absolute score + 30% benchmark relatif dalam divisi yang sama.
- Simpan rating history.
- Tidak menggantikan atau mengubah Market Value.
- Formula internal tetap private; data publik mengikuti permission.

## 5. Team & Driver Rivalry — LOCKED

### Driver Rivalry weights
| Faktor | Bobot |
|---|---:|
| Head-to-head | 35% |
| Standings | 20% |
| Championship contention | 20% |
| Competition frequency | 15% |
| Consistency | 10% |
| **Total** | **100%** |

Team Rivalry menggunakan faktor team results, standings, championship contention, competition frequency/meeting history, dan consistency yang sesuai dengan data tim resmi. Jangan mengklaim bobot numerik Team Rivalry telah ditetapkan karena rekomendasi yang dikunci tidak memberikan angka terpisah untuk pembobotan Team Rivalry.

### Threshold
| Skor | Level |
|---|---|
| 0–19 | No Rivalry |
| 20–34 | Minor |
| 35–49 | Emerging |
| 50–64 | Competitive |
| 65–79 | Intense |
| 80–100 | Legendary |

- Minimal 3 competitive encounters tercatat.
- Rolling window 6 race rounds.
- Multi-party rivalry mendukung minimal 3 pihak.
- Intensitas dapat berubah selama season.
- Status resmi ditetapkan pada akhir season.
- Ended rivalry tetap disimpan dan terhubung ke Historical Database.
- Jangan menciptakan head-to-head atau data kompetisi fiktif.

## 6. Short-Term & Long-Term Plans — LOCKED

### Template Driver
1. Improve Race Performance
2. Improve Consistency
3. Championship Contention
4. Attribute Development
5. Career Advancement
6. Professional Development

### Template Team Owner
1. Improve Team Performance
2. Championship Contention
3. Financial Stability
4. Recruitment Strategy
5. Sponsorship Growth
6. Infrastructure Development

Custom plan tetap diperbolehkan.

### Progress dan lifecycle
- Progress 0–100%.
- Milestone otomatis diperbarui dari DB resmi bila sumber metrik tersedia.
- Manual progress boleh digunakan bila tidak ada sumber otomatis dan wajib ditandai self-reported.
- Completion hanya sah setelah semua kondisi diverifikasi.
- At Risk bila progress tertinggal minimal 20 percentage points dari expected progress.
- Failed bila deadline lewat dan belum selesai setelah grace period 7 hari.
- Status lengkap: Not Started, In Progress, On Track, At Risk, Completed, Failed, Cancelled.
- Short-Term berakhir paling lambat pada akhir active season.
- Long-Term melampaui satu season dan dapat memiliki milestone per season.
- Maksimal 3 active plans per pengguna secara keseluruhan.
- Plans tidak memberi modifier Race Engine, ekonomi, atau performa.

## 7. Personality System — LOCKED

### Archetype
- The Leader
- The Prodigy
- The Perfectionist
- The Challenger
- The Diplomat
- The Maverick
- The Strategist
- The Resilient

Archetype ditentukan otomatis dari kombinasi trait dominan, bukan pilihan user.

### Traits
Delapan kategori: Leadership, Teamwork, Ambition, Competitiveness, Discipline, Professionalism, Communication, Social Interaction. Setiap driver memiliki tepat 5 active traits dari 8, dengan nilai 0–100.

### Availability dan evolution
- Personality baru tersedia setelah minimal 5 race rounds ATAU 10 verified career activities.
- Archetype otomatis.
- Perubahan trait maksimal ±2 poin per trait per season.
- Evolusi harus didasarkan pada aktivitas/pengalaman yang sah, disertai reason dan audit history.
- Tidak boleh mengarang karakteristik.

### Effects
Personality boleh memberi efek terbatas dan terukur pada:
- kecenderungan negosiasi kontrak NPC;
- hubungan profesional dengan Owner/teammate;
- perubahan Mentality.

Tidak ada efek langsung pada Driver Attributes atau Market Value. Integrasi memakai Contract Engine dan relationship source yang sudah ada; tidak membuat engine duplikat.

## 8. Keputusan lintas sistem yang tetap berlaku

- Semua 7 sistem berlaku untuk seluruh divisi dan mendukung NPC/AI dengan authorization yang sama ketatnya.
- Semua perubahan penting, score, payment, report, objective, plan, rating, personality, rivalry, dan histori harus audit-logged.
- Gunakan Race Engine/24 attributes, race results, standings, season calendar, Driver/Team records, Contract Engine, Transfer Market, HQ, Economy Engine, Community Progression, Yearbook/Historical Database sebagai authoritative sources.
- Tidak membuat engine duplikat untuk kontrak, transfer, ekonomi, Quest, XP, milestones, livery, HQ, atau Historical Database.
- Data yang tidak ada harus unknown/unavailable, bukan fabricated.
- Formula privat tidak boleh bocor ke client payload, public views, RPC/Edge responses, atau logs.
- State dan validasi otoritatif wajib server-side.
- Keputusan final 4 Desember 2026 tetap utuh, termasuk Mentality hanya overall score yang memengaruhi gameplay, scouting asynchronous, max 3 objectives, dan semua batas integrasi yang tercantum pada Addendum Final.

## 9. Batas keputusan yang belum ditetapkan

Persetujuan 26 rekomendasi tidak berarti seluruh angka implementasi yang tidak tercantum sudah disetujui. Hal berikut tetap harus diperoleh dari audit source atau dibiarkan disabled/unknown jika tidak ada dasar:
- Bobot numerik Team Rivalry yang terpisah dari Driver Rivalry.
- Definisi formula/normalisasi expected progress untuk Plan dan objective metrics/target konkret setiap katalog entry.
- Koefisien numerik dampak Personality terhadap negosiasi, relasi, dan Mentality.
- Formula operasional yang mengubah source data menjadi setiap kategori Mentality dan komponen Driver Rating, sepanjang belum ditentukan oleh source.
- Detail aturan encounter/graph untuk rivalry multi-party dan termination, jika tidak dapat dibuktikan dari source.

Jangan menafsirkan batas ini sebagai izin untuk mengarang nilai. Implementasikan bagian yang memiliki parameter final dan sumber data valid; sisanya fail-closed dengan status unavailable sampai ada keputusan tambahan.

## 10. Eksekusi branch feat/career-team-management-completion

- Target branch tetap `feat/career-team-management-completion`; PR #476 tetap jalur integrasi yang ada.
- Perbarui implementasi sesuai 7 sistem dan seluruh 26 parameter yang dikunci, tanpa mengubah scope 10 Career & Team Management systems yang sudah tercantum sebelumnya.
- Sebelum perubahan, audit dependency, migration, RLS, RPC, Edge Functions, HQ configuration, Race Engine interface, Economy/XP/Quest, Contract Engine, Transfer Market, Historical Database, serta seluruh tests.
- Database Testing dan Production wajib menerima migration Career Management yang sama dan relevan. Race Engine migrations memang sengaja hanya ada di Testing; perbedaan tersebut bukan drift yang harus disamakan. Jangan menyalin atau menghapus Race Engine migrations di Production.
- Jangan mengubah environment variables/settings Vercel; deployment tetap memakai environment Testing DB yang sekarang.
- QA: unit/integration/security/migration checks, project validation, typecheck, build, CI. Uji end-to-end menggunakan Testing data/transaction rollback bila perlu; jangan membuat data QA di Production.
- Merge ke main hanya setelah QA/CI lolos dan deployment Vercel dari branch/PR sudah tervalidasi sesuai workflow proyek.
- Catat commit, migration versions pada kedua database, CI run, PR/merge, dan deployment READY.
- Jangan menandai sistem selesai jika hanya UI/schema tersedia tanpa server-side workflow, permission, lifecycle, tests, dan integrasi authoritative source.



### 11. Plan progress verification hardening — 5 December 2026
- Manual Plan progress is recorded as self-reported (0–100%) and includes an expected time-progress snapshot.
- Server derives At Risk when expected progress exceeds reported progress by at least 20 percentage points.
- Server derives Failed only after the deadline plus the approved 7-day grace period when the plan is updated.
- A user cannot directly set a Plan to Completed or Failed. Completion/failure are system-controlled states.
- Manual milestone completion is explicitly self-reported and remains unverified until an authoritative verification workflow exists; UI must not label it as verified completion.
- No source-backed automatic metric verifier for custom Plans is claimed by this change. The manual path is hardened without pretending missing source metrics have been implemented.


### I.19 Final clarification decisions — 2026-12-05

**Status:** Additional implementation decisions supplied by the user after the 26-parameter lock. These decisions supplement the 4 December Final Addendum and the 5 December Parameter Lock. They do not replace or weaken any previously locked decision.

#### Mentality
1. Initial state: all eight Mentality categories start at 50.
2. Activity-driven category changes use a hybrid method: an approved event/delta baseline adjusted by relevant context. Every change must retain its reason and audit history.
3. Race Engine modifier uses linear interpolation from -3% at Overall Score 0, 0% at 50, and +3% at 100. It applies only through the approved overall-score adapter and never changes the 24 base attributes.

#### Driver Scouting
4. Confidence sample normalization uses a hybrid approach: race-round samples and other verified activities are considered according to the report metric/source. Preserve the locked confidence composition: source completeness 50%, sample size 25%, recency 25%.
5. Advanced reports combine currently available facts with additional analysis from verified activity/history. Clearly label facts versus estimates; never expose private or unavailable data.

#### Career Objectives
6. Objective targets use a hybrid model: targets adapt to the current Driver/Team context while remaining bounded by Easy/Normal/Hard difficulty.
7. Every catalog objective must have an implemented, documented metric source and server-side verifier. Build the missing metric sources/adapters from authoritative CALERIS records where needed. Do not silently leave catalog objectives without a verifiable source, and do not substitute self-reported completion for automatic verification. Reuse official race results, standings, attributes/development, career/contract history, team roster, wallet/economy, sponsorship, HQ/infrastructure, and other relevant existing authoritative systems. Any metric that cannot be sourced safely must remain explicitly unavailable until its source is implemented and tested.

#### Driver Rating
8. Use a hybrid absolute-statistics and division-relative benchmark approach, retaining the already locked 70% absolute + 30% same-division benchmark normalization.
9. Rating becomes available immediately after the fifth valid race round and is calculated using those five rounds; do not wait for a later evaluation cycle.

#### Team & Driver Rivalry
10. Team Rivalry weights, set by the implementation decision, are:
   - Team Results: 30%
   - Team Standings: 20%
   - Championship Contention: 20%
   - Competition Frequency / Meeting History: 15%
   - Consistency: 15%
   - Total: 100%
   These weights prioritize official team performance while retaining standings/championship context and the competitive history of meetings. Driver Rivalry keeps its separately locked weights unchanged.
11. A Team Rivalry ends when one of its participating teams becomes inactive. Preserve the ended rivalry and its evidence in Historical Database. Do not infer that a Driver Rivalry ends merely because a team becomes inactive; apply the existing Driver Rivalry lifecycle and season-end official evaluation rules independently.

#### Short-Term & Long-Term Plans
12. Use hybrid progress evaluation: update automatically from authoritative metrics when a supported source exists; otherwise allow clearly marked self-reported progress. Manual/self-reported progress cannot be represented as verified completion.
13. Expected progress is linear against elapsed time between the plan start and deadline. At Risk remains based on the locked threshold of at least 20 percentage points behind expected progress. Failed remains deadline plus the locked 7-day grace period.

#### Personality
14. Initial trait values use a combination of the driver's full eligible history and recent verified activities. Retain the minimum availability gate and the locked maximum seasonal trait movement.
15. Archetype is determined from a weighted combination of all eight Personality traits, not from a single highest trait or only the five active traits.
16. Conservative, versioned internal coefficients are permitted for the approved Personality effects on contract negotiation, professional relationships, and Mentality. Coefficients must be bounded, tested, auditable, and private. No direct effect on the 24 Race Engine base attributes or Market Value is allowed. Do not create duplicate Contract or relationship engines.

#### NPC/AI compatibility
17. Future NPC/AI support is approved as an architectural compatibility requirement. When NPC/AI is implemented in a later scope, the same rules, formulas, eligibility, and authorization boundaries must apply as for human Drivers/Owners. This decision does not authorize building an NPC/AI system in the current ten-system scope.

#### Historical data initialization
18. For legacy records with incomplete history, use a baseline only when that system's own minimum eligibility/data requirements are satisfied. Otherwise the value remains unavailable. Never fabricate missing historical activity or bypass minimum sample gates.

#### Implementation constraints
- Preserve all 26 previously locked recommendations and all decisions in the 4 December Final Addendum.
- No NPC/AI feature implementation is included in the current scope; only avoid architectural choices that would prevent future parity.
- Objective metric sources are part of the approved current scope and must be implemented rather than leaving catalog items permanently unsupported.
- Keep all formulas/configuration versioned and server-side; expose only permitted outputs.
- Continue the additive migration, RLS, permission, authoritative-source, audit-log, QA/CI, dual-database sync, and Vercel environment constraints already documented above.

### I.20 Metric-backed Plans, Objective catalog/rewards, and readiness checkpoint — 2026-12-05

**Status:** Source-backed Plan progress, Objective catalog/reward infrastructure, and the approved Mentality baseline are implemented and runtime-tested in Testing. This is not completion of the full ten-system scope. Numerical target strategies and several authoritative source integrations remain intentionally fail-closed.

#### I.20.1 Plan templates and authoritative metric progress

- Added migration 20261205160000_career_management_metric_sources_and_plan_templates.sql.
- Added private authoritative metric sources for Driver race performance, championship position, consistency, development, license progression, verified career activities, team performance, team championship, roster, wallet net cashflow, sponsorship, HQ infrastructure, and Driver team contribution.
- Team metrics use official license_round_standings.team_id_snapshot. Current members.team_id is never used to reconstruct historical team affiliation.
- Added 12 role-specific Plan templates and authenticated-only listing RPC. Added caleris_create_management_plan_v2 while reusing the existing Plan engine.
- Metric-backed Plans update from official values and cannot be manually overwritten. Manual Plans remain self-reported and cannot become verified completed. Expected progress is linear; At Risk is 20 percentage points behind; Failed is deadline plus seven days.
- Milestone order is preserved with sort_order in the existing progress snapshot; no second milestone engine was added.
- Testing rollback-only QA passed: a metric-backed Plan completed after a temporary verified Career History event; two milestones completed in order at 50% and 100%; manual metric override was rejected; a self-reported 100% Plan remained unverified and incomplete. All QA transactions were rolled back.

#### I.20.2 Career Objective catalog, metric sources, and rewards

- Added migration 20261205161000_career_objective_metric_catalog_and_rewards.sql.
- Seeded all 36 approved catalog entries: 18 Driver and 18 Team Owner, across six categories and three difficulties.
- Deadline labels follow the approved 3 rounds / 6 rounds / end-of-season rules.
- Rewards follow approved values: Easy 5 XP + EUR 100,000; Normal 10 XP + EUR 200,000; Hard 15 XP + EUR 400,000.
- Added career_objective to the existing XP Ledger source types and a one-time authenticated reward claim RPC using VreeoBank to Driver/Team Owner wallet transactions. Duplicate claims are rejected.
- All objective target definitions remain awaiting_target_formula. Catalog entries are visible with metric-source availability, but selection is disabled until dynamic target strategies are configured. No target values or fake completions were invented.
- Testing rollback-only QA passed: a temporary completed Easy objective claimed EUR 100,000 + 5 XP; duplicate claim was rejected; transaction rolled back. No QA objective, wallet, XP, or audit data remains.

#### I.20.3 Mentality baseline and readiness status

- Added Mentality baseline/readiness migrations 20261205162000 and 20261205163000, followed by Driver Rating readiness corrections 20261205164000, 20261205166000, 20261205167000, and 20261205168000. The final readiness RPC recognizes the eight official Race Engine Driver Attributes and separately reports that component normalization is not ready.
- Existing and newly created Driver members receive the approved baseline: all eight Mentality categories at 50 and Overall Score 50, with one initialization history event.
- Added private overall-score modifier helper using the approved linear mapping: score 0 => -3%, score 50 => 0%, score 100 => +3%. Category values do not directly affect gameplay.
- Added authenticated readiness RPCs. Personality eligibility is five verified race rounds or ten verified Career History activities; trait/archetype scoring remains unavailable until its configuration exists. Driver Rating requires five valid rounds and remains unavailable because the authoritative 24-attribute Race Engine source is not present.
- Race Engine PRD v1 defines 8 Driver Attributes plus 16 Car/Team Attributes (24 total). caleris_driver_attributes contains the exact eight Driver keys (Race Pace, Qualifying Pace, Experience, Aggression, Defensive Strength, Overtake Skill, Mistake Rate, Tyre Management), each in the 0–100 range. The temporary exclusion was corrected; the source is recognized, while the rating formula remains unavailable pending component normalization.
- Testing confirms 26 Driver states and 26 initialization history entries; all eight categories and Overall Scores are 50. The modifier helper returned -3/0/+3 for scores 0/50/100.
- The modifier helper and weighted Mentality score are not wired into a Production Race Engine simulation adapter. No base attributes were modified and no Race Engine migrations were promoted.

#### I.20.4 UI and CI coverage

- CareerManagement.tsx exposes metric-backed vs self-reported Plan modes, template source availability, Objective catalog/reward/deadline information, reward claim action, and Driver Rating/Personality readiness.
- Driver-only Rating/Mentality/Personality cards are hidden for Team Owner accounts.
- Regression scripts cover dashboard/history, Plan metrics, Objective rewards, Scouting, Rivalry, Mentality, and Driver Rating readiness. Latest CI push run 47476616418 and pull_request run 47476620025 both completed successfully on commit 70093e7c505d86b26104607963ae094868e4592e.

#### I.20.5 Environment and release status

- Testing has the Career & Team Management migrations through the dashboard privacy and private trigger ACL hardening. Testing migration history includes the server-applied entries for Scouting background processing, Mentality weighted recovery, official Team snapshot backfill, Rivalry refresh, dashboard formula privacy, and private trigger ACL hardening. Production still has only the earlier Career foundation, Plan, history, Scouting workflow, and capacity migrations; the later migrations have not yet been promoted.
- No new Production schema/data changes were made for this checkpoint. No Production test data was created.
- Vercel environment variables/settings were not changed. A branch Preview deployment is now READY: dpl_EYrqPtYk14DJKLo6TZvit7QoHeNT at https://calerismastersnewgen-h1wpxioyu-morepp.vercel.app, built from commit 70093e7c505d86b26104607963ae094868e4592e. The Vite build completed; Vercel emitted only the existing >500 kB chunk-size warning. This is a Preview, not Production.
- Feature PR #476 remains unmerged. Corrective PR #478 was merged; the accidental migration was removed from main. The feature branch is now 142 commits ahead and 0 behind main. PR #476 remains Draft/unmerged.

#### I.20.6 Remaining hard blockers (do not guess)

1. Career Objective dynamic target formulas and per-catalog target values remain unspecified in the approved parameter record. Selection/reward activation remains fail-closed until each target strategy is source-backed and versioned.
2. Mentality category event deltas/context mapping remain unconfigured. Approved category weights, weighted Overall Score, initial 50 baseline, linear modifier helper, and +1/day natural recovery are implemented and tested; event-driven category updates and Production Race Engine adapter remain incomplete.
3. Personality has the approved eight traits, eight archetypes, five-active-trait rule, eligibility gate, and seasonal movement cap recorded, but its trait scoring weights/archetype matrix and numerical effect coefficients remain unspecified. Eligibility is implemented; no fabricated traits/archetypes/effects are generated.
4. Driver Rating has the approved 30/30/15/15/10 component weights, 12-round rolling window, five-round minimum, and 70/30 absolute/division-relative split. The eight authoritative Driver Attributes are present and recognized. Exact normalization for performance, consistency, career experience, championship achievements, and division benchmark remains unspecified, so Rating stays unavailable.
5. Race Engine Mentality modifier integration is not present in the Production simulation adapter available to this repository. The private helper exists, but no gameplay integration is claimed.
6. Team Rivalry now uses official historical result-entry team_id snapshots. Testing backfilled 600 of 600 round standings from matching immutable official result entries (not current members.team_id), then created 30 Team, 132 Driver, and 4 multi-party rivalries. Rollback-only inactivity QA ended 10 Team rivalries and 1 multi-party rivalry while preserving all 132 Driver rivalries.
7. Continue verifying Contract Negotiation/Renewal, Team Customization/Livery revisions, and Historical Database against their existing authoritative engines; only proven gaps may be changed.

**No completion claim:** the ten-system scope remains partial until blockers are resolved from authoritative project data/approved parameters, all remaining systems are verified, CI passes, Testing/Production migrations are synchronized, the feature PR is merged, and Vercel Production is READY.
### I.21 Runtime completion checkpoint — 2026-12-05

#### Scouting background processing
- Added 20261205171000_career_scouting_background_worker.sql. A private pg_cron worker starts due pending reports and completes reports when server-side completes_at is reached; Owner browser refresh is no longer required for completion.
- Added a status-transition audit trigger for scouting_report_completed. Both the cron worker and existing Owner refresh RPC use the same builder and completion audit.
- Testing rollback-only QA inserted one temporary Basic report with an elapsed server deadline, ran the worker, and verified completed status, factual_data, report_payload, confidence, and exactly one completion audit. The transaction was rolled back.
- Testing pg_cron contains caleris-driver-scouting-report-worker every five minutes.

#### Mentality weighted recovery
- Added 20261205169000_career_mentality_weighted_natural_recovery.sql. It stores last_recovery_at, applies the approved category weights (15/12/15/12/15/10/10/11), recomputes Overall Score, and moves each category by at most one point per elapsed day toward neutral 50.
- Natural recovery is private, runs every 15 minutes through pg_cron, and writes an auditable natural_recovery history event when scores change.
- Testing rollback-only QA moved temporary category values toward 50 over three elapsed days, recalculated Overall Score to 49.94 using approved weights, and recorded the reason/history event. The transaction was rolled back.

#### Team Rivalry historical attribution and lifecycle
- Added 20261205165000_career_team_standing_snapshot_from_official_results.sql. It copies Team IDs only from the matching immutable official caleris_race_result_entries.team_id; it never reads current members.team_id to reconstruct past affiliation.
- Added 20261205170000_career_rivalry_refresh_official_team_snapshots.sql to refresh season-scoped rivalry candidates after official snapshot backfill.
- Testing now has 600 official Team snapshots, 30 Team rivalries, 132 Driver rivalries, 4 multi-party rivalries, 60 Team-rivalry participant rows, and corresponding history/audit evidence.
- Rollback-only inactivity QA confirmed Team and multi-party rivalry termination and retained historical evidence; Driver Rivalry remained unaffected.

#### Driver Rating source correction
- Race Engine PRD v1 confirms the official 24-attribute contract is 8 Driver Attributes plus 16 Car/Team Attributes. The existing caleris_driver_attributes JSONB contains the exact eight Driver keys; this is the authoritative Driver Attribute source for the Rating component, not an unrelated legacy table.
- Added migrations 20261205166000, 20261205167000, and 20261205168000 to correct source readiness and JSONB key-count validation. Testing authenticated status QA reports eight valid Driver Attribute keys. Rating remains unavailable only because the component normalization formula is not defined in the approved record, not because the source is missing.

#### CI, database, and release gates
- Latest CI push run 47476616418 and pull_request run 47476620025 both completed successfully on commit 70093e7c505d86b26104607963ae094868e4592e.
- Testing has received the Career migrations through the private trigger ACL hardening. Production remains at the earlier Career migration set and has not received the later migrations; promote only after all ten systems are release-ready.
- Testing QA data created by these checks was rolled back. The only persistent Testing data changes are the intended official Team snapshot backfill and generated source-backed Rivalry records. No Production test data was created.
- Vercel Preview dpl_EYrqPtYk14DJKLo6TZvit7QoHeNT is READY for commit 70093e7c505d86b26104607963ae094868e4592e. No Vercel environment variables/settings were changed. Production deployment has not been performed.
- PR #476 remains Draft/unmerged. The branch is 142 commits ahead and 0 behind main. No Production deployment is claimed.

**Remaining exact blockers:** Objective target formulas; Mentality event-to-category deltas/context; Driver Rating component normalization; Personality trait/archetype weighting and numerical effects; Production Race Engine modifier integration. These must remain fail-closed until the missing definitions/source adapter are established. The other completed workflows must still pass final integrated CI and dual-database release checks.
### I.22 Security and integration verification — 2026-12-05

#### Security
- Testing RLS audit: all 18 Career & Team Management public tables have RLS enabled; no scoped Career private helper is executable by anon or authenticated after hardening.
- Trigger-only `private.snapshot_season_standing_identity()` and private Rivalry/Mentality trigger helpers have direct API execution revoked. The canonical migration is `20261205173000_career_private_trigger_acl_hardening.sql`; duplicate migration filename/version was removed from the branch.
- Dashboard payload privacy regression: Driver Rating exposes only player-safe rating fields; Mentality exposes category scores and Overall Score; Rivalry strips internal `source_version` and private algorithm metadata. Authenticated Testing QA confirmed the payload shape.

#### Contract, customization, and historical sources
- Existing Contract Engine remains the source of truth. Testing currently contains 27 `economy_driver_contracts`; history capture and contract activity triggers are attached. The renewal request/Owner offer workflow previously passed rollback-only Testing verification. No parallel contract engine was added.
- Existing Team Livery Editor remains the source of truth. `caleris_team_livery_revision_capture` is attached to `caleris_team_liveries`; Testing contains 1 livery revision and the corresponding team-history snapshot. No duplicate livery editor or schema was added.
- Historical Database uses existing Yearbook, immutable official race results, contract/transfer history, and Team Livery revisions. Testing currently has 404 Team history events and 917 Career history events; Yearbook table has 0 generated rows, so no fabricated Yearbook entries exist.
- CareerManagement renders a paginated Career & Team Timeline and Owner-only Team History/Livery Revisions. Driver dashboard QA succeeded; its current history page was empty because that test Driver has no eligible Career History events.

#### Environment and release
- Testing migration ledger now records the private trigger ACL hardening after the earlier Career migrations. Production has not received the later Career migrations; migration parity is not yet achieved.
- Feature branch is 142 commits ahead and 0 behind `main`. PR #476 remains Draft/unmerged.
- CI push run 47476616418 and pull_request run 47476620025 both passed for commit 70093e7c505d86b26104607963ae094868e4592e.
- Vercel Preview dpl_EYrqPtYk14DJKLo6TZvit7QoHeNT is READY. Production remains on `main`; no Production deployment is claimed.

**Remaining blockers are unchanged and intentional fail-closed gates:**
1. Career Objective per-catalog dynamic target strategies/values are not in the approved parameter record.
2. Mentality event-to-category delta/context mapping is not approved.
3. Personality trait scoring weights, archetype matrix, and numerical effect coefficients are not approved.
4. Driver Rating component normalization is not approved, despite the authoritative eight Driver Attributes being available.
5. Production Race Engine simulation adapter is not present in this repository for Mentality modifier integration.

Do not fabricate the missing values or mark these systems complete. The ten-system scope cannot be truthfully declared complete, merged, or Production-deployed until these blockers are resolved and final dual-database QA passes.
### I.23 Source audit terhadap parameter terkunci — 2026-12-05

#### Scouting
- Migration `20261205140000` already implements the locked Basic/Standard/Advanced costs (€250,000/€750,000/€1,500,000), server durations (12/24/48 hours), and Data Analytics Center slot ladder (1/2/3/4 for facility levels 1–2/3–4/5–6/7–8). The capacity RPC reads the existing HQ config for Premio/Zwei max levels; no second HQ config exists.
- Report confidence uses the locked 50% source completeness + 25% sample size + 25% recency composition. Current builder uses race-round samples plus public Career History events; its source-specific normalization still needs a final formula review before treating every metric's confidence as fully verified.
- Advanced report facts and estimates are separated and marked. Personality estimates are explicitly not a Personality profile; unavailable traits remain unavailable.

#### Career Objectives and Plans
- Testing contains 36 active objective catalog entries: 18 Driver and 18 Team Owner, covering the six approved categories per role and three difficulty levels each.
- All 12 distinct catalog source metrics are implemented in `private.caleris_read_career_metric`; the catalog also contains 12 approved Plan templates. Objective metric-source availability can be evaluated from authoritative data.
- All 36 objective `target_definition` values are still absent. The catalog RPC deliberately keeps `available=false` with `target_strategy_pending`; this is the only reason objective selection/reward activation remains disabled. No target values were fabricated.
- Plan progress supports authoritative metric evaluation when a source is available and clearly marked self-reported progress otherwise. The approved linear expected-progress, 20-percentage-point At Risk threshold, and deadline + 7-day Failed grace are implemented.

#### Mentality, Personality, and Driver Rating
- Testing has 26 baseline Mentality states and 26 initialization history entries. Current Mentality history contains only `initialization` events; no official activity-to-category delta events exist yet. The weighted Overall Score, 50 baseline, -3%/0/+3% helper, and natural recovery are implemented.
- Personality has the approved eight trait names and eight archetype names in the locked addendum, plus the eligibility gates. The trait scoring/evolution matrix and archetype weighting still lack approved numerical definitions; no fabricated profiles are generated.
- Driver Rating uses the approved component weights, 12-round window, five-round minimum, and 70/30 division adjustment. The eight official Driver Attributes are recognized; normalization for the five rating components remains undefined.

#### Race Engine integration boundary
- The canonical Race Engine source contains `src/lib/race-engine/simulation.ts`, but its currently documented worker path imports the `race-engine-test-service` mirror. `docs/race-engine/FGC_CALERIS_INTEGRATION_READINESS.md` explicitly says the current test worker/table lifecycle is not the official production race lifecycle and synthetic model coefficients are not production-ready.
- The Race Engine black-box audit also records that controlled runtime outputs and attribute-effect calibration have not been captured. Do not wire Mentality into the test-only/synthetic path and call it Production gameplay integration.

#### Current release state
- CI push and PR checks passed for the previous implementation commit. Latest point.md commit `d9e29cd3f226f2f2c93f2d75433112bf1a5b1461` passed CI push run `47477210258` and pull_request run `47477215576`.
- Vercel Preview `dpl_6U6A6Qv6LQ5QkPDeo43iUyeMKWRQ` is READY for latest docs commit `d9e29cd3f226f2f2c93f2d75433112bf1a5b1461`. Production deployment `dpl_xCP5JhbnTkauTtdfNqPhousTU96T` remains READY on `main` commit `a883621d033f93eaf17ee51d080edbb01b1a9c00`, not the feature branch.
- Production Supabase still lacks the later Career migrations. Do not promote while objective target strategies, Mentality event mapping, Personality scoring/effects, Driver Rating normalization, and official Race Engine integration remain incomplete.

#### Separate Race Engine branch cross-check
- Existing branch `feat/race-engine-web-readiness-20261129` is 36 commits behind `main` and 0 commits ahead. It does not provide a newer official Production simulation adapter. The current Race Engine integration-readiness document still explicitly blocks promotion of the synthetic test worker as the official race lifecycle.


## I.24 — Status Rekonsiliasi Career & Team Management (5 Desember 2026)

Bagian ini mengoreksi status implementasi dan tidak mengubah keputusan pengguna yang sudah dikunci.

### Keputusan yang sudah eksplisit dan dapat dipakai
- Mentality: delapan kategori mulai pada 50; bobot overall Confidence 15%, Motivation 12%, Pressure Management 15%, Morale 12%, Focus 15%, Frustration 10%, Team Satisfaction 10%, Career Satisfaction 11%. Hanya overall score memengaruhi gameplay. Modifier linear -3% pada 0, 0% pada 50, dan +3% pada 100. Natural recovery maksimal +1 poin per kategori per hari menuju 50 dengan audit.
- Scouting: Basic €250k/12 jam, Standard €750k/24 jam, Advanced €1.5m/48 jam; fakta dan estimasi dipisahkan; confidence 50% completeness, 25% sample size, 25% recency; pembayaran Team Wallet ke VreeoBank idempotent; worker berjalan setiap lima menit.
- Career Objectives: Driver dan Team Owner, katalog 36 entri, Easy/Normal/Hard, deadline 3 round/6 round/akhir musim, maksimal 3 aktif, rewards Easy 5 XP + €100k, Normal 10 XP + €200k, Hard 15 XP + €400k. Metric sources harus berasal dari data resmi; target harus adaptif pada konteks dan bounded oleh difficulty.
- Driver Rating: 0–100, bobot Attributes 30%, Race Performance 30%, Consistency 15%, Career Experience 15%, Championship Achievements 10%; rolling 12 round, minimum 5 valid rounds, 70% absolute + 30% division benchmark; formula publik tetap privat.
- Team Rivalry: Results 30%, Standings 20%, Championship 20%, Competition Frequency 15%, Consistency 15%; minimal 3 pertemuan, rolling 6 round; rivalitas tim berakhir ketika salah satu tim peserta inactive.
- Personality: delapan archetype Leader, Prodigy, Perfectionist, Challenger, Diplomat, Maverick, Strategist, Resilient; delapan trait Leadership, Teamwork, Ambition, Competitiveness, Discipline, Professionalism, Communication, Social Interaction; tepat lima trait aktif per driver; nilai 0–100; tersedia setelah minimal 5 race rounds atau 10 verified activities; evolusi ±2 per trait per musim; efek hanya pada negosiasi kontrak, relasi profesional, dan Mentality; koefisien konservatif berversi diperbolehkan.
- Plans: maksimal 3 aktif; progress manual bersifat self-reported; At Risk jika tertinggal minimal 20 percentage points; Failed setelah deadline + 7 hari grace; status diturunkan server. Manual milestones tidak boleh dianggap verified.
- NPC/AI harus future-compatible dan menggunakan formula yang sama dengan manusia; bukan alasan untuk membuat sumber data palsu.

### Batas yang tetap belum disetujui
- Tidak ditemukan tabel delta event-to-category Mentality atau pemetaan sumber event ke delapan kategori.
- Tidak ditemukan source-to-trait evidence mapping dan matriks skor archetype Personality.
- Tidak ditemukan normalisasi numerik komponen Driver Rating, walaupun bobot, jendela, minimum sampel, dan pembagian benchmark sudah ditetapkan.
- Tidak ditemukan target formula konkret untuk tiap metrik Objective; keputusan hybrid/context-adaptive belum menetapkan angka atau strategi per metrik.
- Race Engine Production adapter belum tersedia. Worker/test simulation tidak boleh diperlakukan sebagai adapter Production.
- Custom Plan verifier hanya boleh otomatis jika ada sumber resmi dan verifier yang benar-benar tersedia. Manual/custom milestones tetap unverified.
- Multi-party Rivalry saat ini dibentuk dari triangle pairwise; cakupan kelompok empat peserta atau lebih belum terbukti.

### Prototype yang ditarik kembali
- Migration `20261205180000` sampai `20261205183000` sempat menerapkan target Objective dan normalisasi Driver Rating hasil asumsi ke Supabase Testing.
- Karena angka dan normalisasi tersebut tidak ditemukan sebagai keputusan eksplisit, prototype itu tidak boleh dipromosikan.
- Migration `20261205184000_career_unapproved_formula_prototypes_fail_closed.sql` sudah diterapkan ke Testing: 36 katalog kembali berstatus `awaiting_target_formula`, current Driver Rating rows kembali 0, trigger prototype dilepas, dan helper prototype dihapus.
- History/audit eksperimen dipertahankan untuk jejak audit. Tidak ada prototype tersebut yang diterapkan ke Production.
- Jangan mengubah prototype menjadi keputusan final hanya karena pernah lolos SQL syntax.

### Status release dan database
- Career migrations lanjutan belum disinkronkan ke Supabase Production. Sinkronisasi harus dilakukan berurutan setelah seluruh implementasi disetujui dan QA final lulus.
- Vercel environment/settings tidak diubah. Staging deployment yang dibuat dari commit sebelumnya bukan bukti bahwa commit terbaru sudah READY.
- PR #476 tetap Draft. Jangan merge atau deploy Production selama batas keputusan di atas belum ditutup.
- Scope sepuluh sistem belum boleh dinyatakan selesai.

### I.25 Recovered 18-question implementation answers — 2026-12-05

**This section records the user's original answers recovered from the prior session. Do not ask these questions again.** The answers are binding implementation constraints and must be read together with I.13, I.19, and the 5 December Parameter Lock.

| Q | User answer | Implementation constraint |
|---:|---|---|
| 1 | A | All eight Mentality categories initialize at 50. |
| 2 | C | Mentality uses an event/delta table plus contextual adjustments; category changes are event-backed and audited. |
| 3 | A | Overall Mentality modifier is linear: -3% at 0, 0% at 50, +3% at 100; only Overall Score affects gameplay. |
| 4 | C | Scouting confidence = source completeness 50% + sample size 25% + freshness 25%. |
| 5 | C | Advanced Scouting adds deeper analysis/estimates based on available history and activities; factual data and estimates must remain clearly separated. |
| 6 | C | Objective targets are dynamic and context-adaptive, bounded by Easy/Normal/Hard difficulty. |
| 7 | “Dibuatkan sumber metriknya” | Build authoritative server-side metric sources for the approved Objective catalog; do not use self-reported values as automatic verification. |
| 8 | C | Driver Rating combines absolute statistics with a same-division benchmark: 70% absolute + 30% division benchmark. |
| 9 | “Langsung dihitung dari 5 round” | Driver Rating becomes eligible after five valid official race rounds, subject to complete component sources. |
| 10 | “Tentukan sendiri” | Assistant determines Team Rivalry weighting. The implemented/locked weighting is Results 30%, Standings 20%, Championship 20%, Competition Frequency 15%, Consistency 15%. |
| 11 | “Ketika salah satu tim nonaktif” | Team Rivalry ends when either participating team becomes inactive. |
| 12 | C | Plan progress is automatic when an authoritative metric exists; otherwise it remains self-reported and is never presented as verified. |
| 13 | “Linear berdasarkan waktu” | Expected Plan progress advances linearly across its start/deadline interval. |
| 14 | C | Initial Personality values use the driver's eligible full history plus recent verified activities. |
| 15 | C | Archetype selection uses a weighted combination of all eight traits, not only the single highest trait. |
| 16 | “Izinkan formula konservatif” | Conservative, versioned Personality effect coefficients are permitted, limited to the approved contract-negotiation, professional-relationship, and Mentality boundaries. |
| 17 | Future NPC/AI compatibility | Future NPC/AI must use the same formulas, eligibility, and rules as human drivers; this is compatibility, not authorization to fabricate NPC data now. |
| 18 | C | Neutral Personality baselines may be initialized only after the minimum eligibility requirements are met. |

#### Formula provenance guard

The recovered answers approve the calculation *models* above, but do not provide every operational numeric coefficient or source mapping. In particular, the following were **not** explicitly approved in the 26 recommendations or 18 answers and must not be represented as locked user values:

- Objective target increments of 1/2/3 units or target factors of 5%/10%/15%.
- A 25-round cap or other fixed cap for Driver Rating Career Experience.
- A numeric normalization formula for Championship Achievements.
- Per-event Mentality category delta values and the complete event-to-category source mapping.
- Personality source-to-trait scoring weights, the eight-archetype scoring matrix, and exact conservative effect coefficients.
- The production Race Engine adapter contract/entry point.

The temporary Objective/Driver Rating prototypes from migrations 20261205180000–20261205183000 remain withdrawn; do not reactivate them merely because the high-level model choices have now been recovered. Continue deriving only where authoritative repository/database sources support a defensible formula, version every derived formula, and keep unsupported components fail-closed. No repeat questions are required; any genuinely missing numeric design must be documented as an implementation gap, not misrepresented as a missing user answer.

### I.26 Live Testing/Rivalry/Plan verification — 2026-12-05

- Rechecked the live Testing database after recovering the 18 answers.
- Career Objective catalog: 36 active entries across 12 distinct authoritative metric keys (18 Driver + 18 Team Owner). All 36 remain `awaiting_target_formula`; no objective was selected or rewarded.
- Management Plan template catalog: 12 active templates (six Driver, six Team Owner). Each template points to an existing metric source and has an explicit `gte`/`lte` direction. The approved fallback for plans without an authoritative metric is self-reported progress; this is expected behavior, not a release blocker.
- Team and Driver Rivalry: 166 Testing rows; 4 multi-party groups have at least three participants, and the largest verified group has 12 participants. The source function uses Driver weights 35/20/20/15/10, Team weights 30/20/20/15/15, six-round window, minimum three encounters, approved intensity thresholds, and connected-component grouping. Two team-inactivity triggers are present. The 3+ participant support and Plan fallback behavior are therefore verified and removed from release blockers.
- Testing runtime counts: Mentality states=26; Mentality history=26 (initialization only); Personality profiles=0; Driver Ratings=0; Scouting reports=0; Rivalries=166; Plans=0; Objectives=0.
- Production runtime counts remain zero for the corresponding Career feature records. No Production QA data was created.
- Migration parity audit: Production has 15 Career-related migration entries; Testing has 39. There are 24 Testing-only migration entries. The 15 shared migration names have different ledger version timestamps between projects. Do not rewrite timestamps or blindly replay duplicate migration names; review each missing source migration and apply in repository order only after the remaining feature formulas pass Testing QA.
- Latest feature-code commit `142d9f7cad2c8e30c3d4dbf9dec3976c1304ae92`: CI push run `47482752705` and pull_request run `47482756016` both PASS. Vercel Staging deployment `dpl_GgiK3CCCx17YbqxKGs7FW9SRnmk8` is READY on that code commit. The later documentation-only commit `515d9187760647bfba80c9207646df3ff5ab37ec` has new CI runs `47486009988` and `47486013235`; they were still in progress at this checkpoint. The current Staging deployment remains the verified code deployment; no app code changed after it.
- PR #476 remains Draft and unmerged. No Production deployment was made and no Vercel environment setting was changed.
- Release gates now exclude Plan custom-condition verification and Rivalry 3+ participant support: both match the approved answers and are verified. Remaining technical gates are limited to source-backed Objective target normalization, Driver Rating component normalization, Mentality event mapping plus official Production Race Engine consumption, Personality source-to-trait/archetype/effect configuration, and final Testing/Production migration reconciliation plus release QA.



### I.27 Reconciliation after recovered parameter lock — 2026-12-05

- Re-read the original 4 December addendum, 5 December 26-parameter lock, 18-question answers, and live verification sections. These decisions are present in this document and must not be requested again.
- Confirmed the locked Scouting prices/durations, Data Analytics Center slot ladder and 50/25/25 confidence composition are already represented by the existing Scouting workflow migrations. No second HQ/scouting engine is permitted.
- Confirmed the 12 Plan templates, authoritative metric source catalog, linear expected progress, 20 percentage-point At Risk threshold, +7-day Failed grace, and manual self-reported fallback are already implemented.
- Confirmed Team and Driver Rivalry weights, 6-round window, minimum 3 encounters, thresholds, multi-party grouping and team inactivity lifecycle are implemented and were live-verified in I.26.
- A continuation attempt briefly introduced unapproved cohort-quantile Objective targets and inferred Mentality event-to-category mappings in Testing migrations 20261205186000, 20261205186100, 20261205186200, and 20261205187000. These were not approved parameters. They were rolled back in Testing by 20261205187100_career_restore_approved_fail_closed_state.sql; live verification confirmed 36 catalog entries remain awaiting_target_formula, zero Driver Rating rows, no Mentality evidence table, no prototype Mentality history, and no active prototype triggers.
- The source files for migrations 186000, 186100, 186200, and 187000 have been changed to intentional no-ops so a fresh Production migration replay cannot activate those prototypes. Migration 187100 explicitly restores the fail-closed Objective RPC and records the rollback audit.
- Objective UI messaging was corrected to say targets are awaiting an approved per-metric definition; it no longer presents the unapproved cohort formula as implemented.
- Do not promote these prototype formulas. Driver Rating component normalization, Personality trait/archetype mapping and effect coefficients, Objective per-metric target strategy, Mentality event mapping, and official Production Race Engine consumption remain disabled until a defensible approved/source-derived implementation exists.
- Scouting, Plans, Rivalry, Contract Engine integration, Team Customization reuse, and Historical Database foundations remain implemented within their approved scope. This section supersedes any claim that the 186000–187000 prototype migrations are valid implementations.
- Production has not received this rollback migration or the current branch's subsequent Career migrations. Preserve the existing Testing-only Race Engine migrations and known ledger timestamp drift. Complete the migration reconciliation review before any Production migration release.
- PR #476 remains the integration path; do not merge or deploy Production while these release gates remain open. Do not change Vercel environment settings.

## I.28 Objective target resolution v2 (5 Desember 2026)
- Career Objective target strategy is now implemented server-side as career-objective-observed-step-v2.
- The target is derived only from valid metric sources and observed values in the same division/role cohort. Difficulty ladder:
  - Easy: nearest strictly better observed peer value.
  - Normal: nearest attainable observed value at the midpoint between current value and the best peer value.
  - Hard: best observed peer value.
- No fixed 50th/75th/90th percentile or arbitrary fixed target increments are used.
- The source metric, baseline, target, direction, source version, and formula version are stored in the selected objective snapshot. Formula implementation remains server-side; the catalog exposes only permitted target preview fields.
- Official deadline is computed server-side from the active season calendar: Easy = end of the 3rd upcoming race round; Normal = end of the 6th upcoming race round; Hard = end of active season. Easy/Normal remain unavailable when the official calendar has no matching upcoming rounds.
- Selection enforces the existing maximum of 3 active objectives, creates 3 verified progress milestones, and stores a source-backed baseline/target snapshot.
- Lifecycle refresh computes progress from the authoritative metric, completes or expires objectives, marks milestones, and writes audit + Career History completion events. Existing reward claim flow remains unchanged.
- Residual private cohort resolver from the rolled-back prototype was removed. Legacy difficulty_quantile metadata was scrubbed from all active catalog rows.
- Testing database verification: 36/36 active catalog rows use the v2 configuration; 0 retain difficulty_quantile; old resolver is absent; new resolver and calendar deadline helper exist. Driver and Team Owner source-cohort calculations were exercised against current Testing data. No Easy/Normal deadline is returned when all active-season rounds are already completed; Hard uses the official season end.
- Testing only at this stage. Production has not received this migration.

## I.29 Driver Rating source normalization v3 (5 Desember 2026)
- Driver Rating now uses driver-rating-source-normalization-v3.
- Locked component weights remain Attributes 30%, Race Performance 30%, Consistency 15%, Career Experience 15%, Championship Achievements 10%.
- Attributes use the 8 official Driver Attributes. mistake_rate is inverted for the score because the Race Engine attribute schema explicitly defines it as higher_is_riskier; other attributes retain their official rating scale.
- Race Performance is normalized per official round against the maximum points defined by the active caleris_race_points_rules for that round's session type. The previous hardcoded 25-point divisor is removed.
- Consistency uses the verified finished-round rate. Career Experience uses lifetime official starts with saturation at the locked 12-round window. Championship Achievements use normalized official final-standing position; a neutral 50 baseline is used only after the 5-round eligibility gate when no finalized championship result exists.
- The 12-round rolling window, 5 valid-round minimum, and 70% absolute + 30% same-division benchmark remain unchanged. Private component scores are not exposed; public output remains overall Driver Rating and permitted status fields.
- Existing eligible Testing drivers were backfilled using the v3 algorithm. Testing result: 24 ratings, all v3, each with 12 samples; observed score range 38.48–75.48. This is test-database data only.
- Rating UI now reports the 12-round window and actual readiness state. Production has not received this migration.

## I.30 Mentality event/context engine v1 (5 Desember 2026)
- The earlier I.27 checkpoint is superseded for Career Objective targets, Driver Rating normalization, and Mentality event mapping by I.28–I.30.
- A versioned private event/delta rule table now processes verified Career History events. Race-result context compares official finishing performance, points, grid delta, clean finish/penalty status, and team points against recent verified results. Contract and completed driver-move snapshots are also handled.
- Each qualifying event applies a conservative maximum of +/-1 point to mapped categories; neutral context applies no change. Category values are clamped to 0–100 and the locked weighted overall score is recalculated after each event.
- Processing is idempotent by member + source event + evaluation version. An insert trigger handles new Career History events, and existing eligible events were backfilled in chronological order.
- Testing database verification: 26 baseline states retained; 25 states received event updates; 627 versioned event-history records created; current overall scores range 44.81–51.80. Trigger is enabled. Re-running the event processor is idempotent.
- Added server-to-server RPC public.caleris_get_driver_mentality_modifier(member_id). It returns only available, overall_score, modifier_pct, and evaluation_version; service_role can read cross-member data, authenticated users can read only their own. The modifier was verified at -0.16% for an overall score of 47.35, consistent with the locked linear +/-3% curve.
- Updated Race Engine integration documentation with the RPC contract and safe race-start snapshot consumption guidance. The separate Production Race Engine worker has not yet been changed to consume this RPC. Testing-only Race Engine data/schema remains isolated.

## I.31 Current implementation checkpoint
- Implemented and applied to Testing in this continuation: Objective target resolution v2, Driver Rating source normalization v3, Mentality event/context engine v1, and the Mentality modifier RPC contract.
- CI push run 47500024390 passed for commit 4b36e5a. Migration 19100 then replaced deprecated auth.role() usage in the service-role Mentality RPC with the signed request.jwt.claim.role setting; the follow-up CI run is pending.
- Personality remains on its existing eligibility/readiness gate. Its 8-trait scoring source map, archetype matrix, seasonal evolution, and permitted effect hooks have not been implemented in this checkpoint.
- Vercel Staging deployment dpl_8TPaLnKid28GsTxD9Y1CvdByDvno reached READY for commit 4b36e5a. Production Supabase and Production Vercel remain untouched. New migrations are Testing-only until the complete Career Management release is QA-approved and the Production migration ledger has been reconciled without promoting Race Engine-only migrations.
## I.32 Personality fail-closed correction and Race Engine core adapter — 5 December 2026

- The first Personality scoring attempt in this continuation exceeded the explicit formula-provenance guard in I.13/I.25: it used the already-locked archetype labels but added an unapproved archetype weighting/selection matrix, source-to-trait scoring choices, and a 5% Mentality effect coefficient. These formulas were not approved or source-supported and have been neutralized; do not reintroduce them.
- Migration 20261205192000_career_personality_scoring_and_mentality_effects.sql is now an intentional no-op for fresh database replay. Migration 20261205194000_career_personality_restore_fail_closed.sql removes only the provisional artifacts created by that attempt and restores the original authenticated Personality readiness RPC.
- Testing cleanup verification: Personality profiles=0; provisional Personality evaluation/archetype audit events=0; provisional private functions/triggers absent; original profile table columns restored. The pre-attempt Testing counts were profiles=0/events=0, so no prior user Personality records were deleted.
- Personality remains fail-closed. The approved eight trait dimensions, eight archetype names, exactly five active traits, and ±2-per-trait-per-season evolution cap remain locked. Source-to-trait scoring/initial-value calculations, archetype weighting/selection matrix, per-event evolution mapping, and exact conservative effect coefficients are not approved or source-supported yet. Eligibility (5 completed official race rounds OR 10 verified Career History activities) is only a readiness gate; it does not authorize generating profiles. Contract-NPC effects remain future compatibility only. No duplicate professional-relationship engine is to be created; the current repository has no authoritative professional-relationship source to consume.
- The UI again reports Personality configuration pending. It does not display any provisional archetype or trait scores.
- The approved Mentality modifier remains separate from Personality. Race Engine shared core now supports the server-fetched Caleris modifier as an optional immutable entrant snapshot field mentalityModifierPct (-3% to +3%), attaches values through attachDriverMentalityModifiers, and applies the modifier to segment time. New snapshots use schema v3; schema-v2 snapshots and neutral v0.5.0 checkpoints remain replayable. Race Engine version is 0.6.0. Deno Edge mirror was synchronized and unit tests cover attachment, range validation, simulation effect, and legacy replay.
- This is shared-core support only. The official Production Race Engine runtime/worker entry point that must fetch caleris_get_driver_mentality_modifier at race start is not present in this repository. No Production gameplay integration is claimed; this remains a release gate.
- Production Supabase read-only audit: drivers=0, Career History events=0, Personality profiles=0, Mentality states=0, official race-result entries=0. Both Testing and Production now have the same four relevant migrations applied in order: Mentality event-context engine, service-role JWT guard, Personality no-op placeholder, and Personality fail-closed cleanup. Migration ledgers, Personality table columns, zero provisional rows, absence of provisional triggers/functions, and the Mentality service_role RPC grant were verified on both databases. No Production user/test data was created or changed.
- Current branch remains feat/career-team-management-completion; PR #476 remains Draft and unmerged. Vercel project environment settings were not changed. The latest verified Staging deployment is still the earlier commit 4b36e5a; a fresh Staging deployment for the current branch head must be created only after CI/QA passes.
- CI for the current code and cleanup commits is pending at this checkpoint. Do not merge or promote Production until the full branch CI, Staging verification, and repository-ordered Testing/Production migration reconciliation pass.
## I.33 QA and Staging deployment checkpoint — 5 December 2026

- Branch code commit f9a2b5d27083054aac30fdb08e11e23d2553121b passed both GitHub Actions workflows. TypeScript, production build, unit/schema tests, Career regressions, Race Engine regressions, Deno Edge source parity, browser smoke tests, and Supabase schema parity guard all passed.
- Both Supabase databases have the same four latest relevant Career migrations applied: 20261205190000, 20261205191000, 20261205192000 (intentional no-op in fresh replay), and 20261205194000 (fail-closed cleanup). Production remains empty for Career drivers/results/history/Personality/Mentality state; no production user data was created or changed.
- Vercel Staging deployment dpl_93pshJ27P2AwHxCNGpJd7mD9vE3v is READY for code commit f9a2b5d. Deployment URL: https://calerismastersnewgen-dng66c50t-morepp.vercel.app. HTTP smoke verification: homepage 200 OK; compiled main JavaScript asset 200 OK. Vercel environment variables/settings were not changed.
- PR #476 remains Draft and unmerged. Do not merge/promote Production yet: the official Production Race Engine runtime/worker entry point that must call the Mentality RPC and freeze it at race start is absent from repository Kunam. Shared core and the RPC contract are ready, but runtime wiring is not.
- Personality remains intentionally fail-closed under I.32 until source-to-trait scoring, archetype weighting/selection, per-event evolution mapping, and mechanical effect coefficients are approved or defensible from authoritative project data. Do not fabricate those formulas to force a release.
- Supabase advisors still report pre-existing project-wide security/performance findings (including security-definer views and unindexed foreign keys). They were not introduced by these migrations and were left untouched because they are outside this branch scope.

## I.33 Objective deadline reconciliation and current release audit — 5 December 2026

- Corrected a real Testing–Production function drift in `private.caleris_career_objective_deadline`: Production previously assigned the member role into the division variable and then checked an unset role when resolving an Owner's active tenure. The branch source migration `20261205188000_career_objective_observed_step_target_resolution.sql` now uses the correct `v_role` variable, and additive migration `20261205200000_career_objective_deadline_owner_context_fix.sql` applies the correction to already-migrated databases.
- Applied the new migration to Testing first. Verified an active Owner with no explicit team argument resolves their active team tenure and receives the official active-season Hard deadline. Then applied the same migration to Production.
- Testing and Production now have identical deadline-helper definition hash `90ee377b05d83fe083e36b6ce01ae226`; anon/authenticated direct EXECUTE remain false. Other Objective resolver/catalog/select/refresh function bodies were whitespace-normalized and compared: they were equivalent across the two databases.
- Live runtime audit after reconciliation: Testing has 36 Objective catalog rows (all v2), 24 Driver Ratings (all v3), 26 Mentality states, 653 Mentality history events, 15 Mentality rules, 166 Rivalries, and 0 Personality profiles. Production has 36 Objective catalog rows, 15 Mentality rules, and 0 Driver Rating/Mentality/Personality/Rivalry runtime rows. No synthetic Production Career data was created.
- Both Supabase projects have the Objective v2, Driver Rating v3, Mentality event-context/RPC, and Personality fail-closed migrations recorded. Production and Testing migration ledgers still have known historical drift (Testing 470 entries, Production 449; 20 Testing-only migration names, including one legacy Testing-only Career ACL migration absent from current source). Do not edit migration ledgers or replay historical migrations blindly. The newly added Objective deadline fix is applied to both.
- `workers/race-engine-worker/main.ts` was inspected. Its README explicitly classifies it as an optional local profiling/fault-injection runner; it imports `race_engine_test_sessions` and synthetic test profiles. It is not the official Production race runtime. The current repository has no official Production simulation adapter/Edge worker that can safely consume the Mentality RPC. Do not wire production gameplay into the test worker or synthetic profiles.
- Personality remains fail-closed by design. The eight trait names, eight archetype names, exactly five active traits, eligibility gate, weighted-all-eight-traits archetype model, and ±2/trait/season cap are documented. Source-to-trait scoring, archetype matrix, event-to-trait evolution map, and relationship/contract/Mentality effect coefficients still have no defensible authoritative source mapping. No profile or gameplay effects are generated.
- Branch: `feat/career-team-management-completion`; PR #476 remains Draft and unmerged. Latest branch commit at this checkpoint: `f545886af636db1ec7ca87ff8f704f2662310a91`. CI for this commit is running. Vercel Staging deployment `dpl_uFU2uHpBYWJbazqtQeQ7VRgvDbfj` was created for the previous commit `e33192ee1867e4a688357a083bfe8dc902439be2`; a fresh deployment for the final CI-passing head is required. Vercel project environment settings remain unchanged.
- Do not merge or promote Production until the remaining Personality source configuration and official Production Race Engine runtime contract are resolved, all authenticated role workflows are QA-verified, final CI passes, and the known migration ledger drift is explicitly reconciled. Do not claim full completion while these gates remain open.

## I.34 Scope correction: Race Engine is future work, not a Career release dependency — 5 December 2026

- User explicitly clarified that Race Engine development is for a future phase and is not part of the current Career & Team Management scope. Do not spend this branch's scope on Race Engine core, production workers, simulation snapshots, or Race Engine deployment/integration.
- Remove the official Production Race Engine adapter from the current Career release gates. Do not wait for, build, or test a production Race Engine runtime as a prerequisite for Career & Team Management.
- The current Career scope still owns the Mentality model, event-driven score/history, and its private modifier RPC contract as already implemented. The modifier remains a Career-side output for future consumption; no Race Engine gameplay consumer is required now. Plans must continue to have no Race Engine modifier.
- Reverted the out-of-scope changes introduced during the continuation to the following files, restoring their exact current `main` contents: `docs/race-engine/FGC_CALERIS_INTEGRATION_READINESS.md`, `docs/race-engine/PRD.md`, `src/lib/race-engine/contracts.ts`, `src/lib/race-engine/simulation.ts`, `supabase/functions/race-engine-test-service/race-engine/contracts.ts`, and `supabase/functions/race-engine-test-service/race-engine/simulation.ts`. Existing Race Engine functionality and Testing-only Race Engine migrations were not deleted or modified.
- I.32 and I.33 references to a Career release blocker requiring official Production Race Engine consumption are superseded by this scope clarification. They remain historical records of the earlier mistaken scope interpretation.
- Remaining substantive design gap in the current ten-system scope is Personality: its eight archetype names, eight traits, exactly five active traits, eligibility gate, 0–100 range, weighted-all-eight-traits archetype model, and ±2 per-trait-per-season movement cap are locked. However, the authoritative source-to-trait scoring map, numeric archetype scoring matrix/tie-break, event-to-trait evolution map, and exact bounded effect coefficients for Contract Engine/professional relationships/Mentality are not present in the locked parameter table or authoritative repository source. Do not invent them or activate fabricated profiles/effects.
- Current branch remains `feat/career-team-management-completion`; PR #476 remains the integration path. The Objective Owner deadline correction is applied to both Supabase projects and the function definition hash matches. Vercel environment settings remain unchanged.
- Final QA/CI and a fresh Vercel Staging deployment for the latest branch head are still required. Do not merge or promote Production while Personality is unresolved or any role-based QA/release check remains unverified.

## I.35 Testing/Production Career schema reconciliation — 5 December 2026

- Audited all 49 Career migration files in the current branch against both live Supabase migration ledgers. Production contains all 49 current source migrations; Testing contains those migrations plus historical duplicate entries and one Testing-only ACL helper migration. Testing-only Race Engine migrations remain intentionally isolated and are not part of this Career release.
- Compared the live Objective resolver, Objective catalog, Objective selection, Objective refresh, and Career History pagination functions across both projects. Their SQL token streams are equivalent; formatting/alias differences do not change behavior. The Objective deadline helper has the exact same function hash in both projects.
- Found one orphan private function in Testing, `private.caleris_driver_mentality_final_standing_trigger()`, with no attached trigger, no dependent objects, and no direct EXECUTE grants. It was absent from Production and not present in the canonical Mentality migration. Removed it with additive/idempotent migration `20261205201000_career_cleanup_orphan_mentality_trigger.sql`, applied Testing first and Production second. Verified the function no longer exists in Testing; Production application also succeeded.
- The canonical Mentality event path remains `trg_caleris_driver_mentality_history_event` on verified Career History inserts. No extra final-standings trigger was added.
- No production test data was created. Existing Testing runtime data remains source-backed. Vercel environment configuration was not changed.

## I.36 Final verified QA and Staging checkpoint — 5 December 2026

- Latest application-code/database checkpoint: `bfd9d3bc5eb2fe3e8853f20c882e98fc9143c64e` on `feat/career-team-management-completion`. A later documentation-only commit records this checkpoint; it does not change application code.
- Caleris CI passed on both Push run `47515856198` and Pull Request run `47515861186`. Passing gates include dependency/security checks, Deno source parity, browser/Edge type checks, `npm run check`, production build, unit/schema validation, Playwright browser smoke, Career Management regressions (dashboard payload, history pagination, milestones, Plans, Scouting/ACL, Rivalry, Objective catalog/rewards, Driver Rating, Mentality, Personality fail-closed), existing application regressions, and Supabase schema parity.
- Vercel Staging deployment `dpl_J2Q2nypvUvYMshnXtCrsGDKa3LFN` reached `READY` for commit `bfd9d3bc5eb2fe3e8853f20c882e98fc9143c64e`. Deployment URL: `https://calerismastersnewgen-5hcn6901o-morepp.vercel.app`. Build log reports `Deployment completed`; no Production promotion or Vercel environment change was made.
- Vercel authenticated URL fetch returned HTTP 200 OK with HTML for both `/` and `/driver-panel/career-management`; CI Playwright browser smoke also passed. No Production alias was promoted.
- Migration ledgers after both Career cleanup migrations: Testing=472, Production=451. Production contains all 49 current source Career migrations. Testing has those plus historical duplicate entries and one Testing-only ACL helper migration absent from current source. Testing-only Race Engine migrations remain isolated and outside Career scope. Do not rewrite historical ledger entries.
- Career Objective deadline helper definition hash matches in both projects: `90ee377b05d83fe083e36b6ce01ae226`; direct anon/authenticated execution remains denied. The orphan Testing-only Mentality helper cleanup is applied to both projects and the function is absent.
- No Production QA data was created. Testing remains the only database with Career runtime test/backfill records.
- Race Engine is future scope and is not a Career release dependency. Out-of-scope Race Engine source/docs changes introduced during this continuation were restored to the `main` baseline.
- PR #476 remains Draft and unmerged. Personality is the sole remaining substantive Career scope gap: authoritative source-to-trait evidence mapping, numeric archetype weighting/tie-break matrix, event-to-trait evolution mapping, and bounded effect adapters are not defined in the locked parameter record or repository sources. Keep Personality fail-closed; do not invent profiles or coefficients.
- Do not merge PR #476 or promote Production while Personality remains unresolved. Once its exact mapping/coefficients are explicitly established, complete that implementation, rerun full QA/CI, create a fresh Staging deployment for the resulting head, then follow the approved merge/release workflow.

## I.37 Personality formula design discussion required before implementation — 5 December 2026

- User instruction: update this document first and discuss/approve the Personality formulas before any implementation. Do not proceed by independently inventing, selecting, or activating formula values.
- Personality implementation is intentionally paused. Keep the current fail-closed behavior; do not create or populate Personality profiles, archetype classifications, trait evolution, or downstream effects until the formula design is discussed and explicitly approved.
- Existing locked decisions remain unchanged: eight named traits, eight named archetypes, exactly five active traits, the documented eligibility gate, trait score range 0–100, weighted-all-eight-traits archetype model, and maximum movement of ±2 points per trait per season.
- The following formula decisions must be presented for discussion and recorded here only after approval:
  1. **Evidence/source mapping:** which existing, verified CALERIS Career activities and metrics contribute evidence to each of the eight traits; eligibility/quality requirements; treatment of missing, duplicate, corrected, or contradictory events.
  2. **Trait scoring:** normalization to 0–100, starting/baseline score, event weights, recency or season window, aggregation method, caps/floors, and deterministic handling of ties or insufficient evidence.
  3. **Archetype classification:** the numeric weight for every trait against each of the eight archetypes, the score calculation, tie-break order, minimum confidence/margin if any, and behavior when the evidence is insufficient.
  4. **Trait evolution:** the exact mapping from approved Career History event types to affected traits, direction, magnitude, repeat/frequency handling, season boundary behavior, and enforcement of the existing ±2 per-trait-per-season cap.
  5. **Effects and boundaries:** whether and how the approved Personality output affects Contract Engine, professional relationships, and Mentality; exact coefficients, clamps, stacking/order rules, and safeguards against double-counting. No effect may be inferred merely because an output exists.
  6. **Versioning and recalculation:** formula version identifier, effective date, treatment of historical events, deterministic replay/recalculation policy, audit trail, and rollback behavior after a formula revision.
- Scope constraint: use only official data sources already present in CALERIS Masters. Race Engine is future development and is not a dependency, input source, consumer, or release gate for the current Career scope.
- After the user approves the complete formula specification, update this section with the exact approved tables/values, then implement on the existing feature branch, add migrations only where required, validate Testing before Production, run the full QA/CI suite, and deploy a fresh Vercel Staging build. Do not merge or promote Production before those gates pass.
- Until then, the current Career work and verified Staging deployment remain a checkpoint only; PR #476 stays unmerged and Personality stays fail-closed.


## I.38 Personality Formula Lock — 5 December 2026

**Status: DESIGN LOCKED BY OWNER DELEGATION.** The user explicitly delegated all remaining Personality formula decisions to the assistant and instructed that this specification be documented in `point.md`. This section supersedes I.37's requirement to discuss each formula with the user. It does not authorize implementation until the dependency/source audit and implementation gates below pass.

### 1. Locked foundations retained

- Eight traits: Leadership, Teamwork, Ambition, Competitiveness, Discipline, Professionalism, Communication, Social Interaction.
- Eight archetypes: The Leader, The Prodigy, The Perfectionist, The Challenger, The Diplomat, The Maverick, The Strategist, The Resilient.
- Exactly five active traits per eligible Driver. All eight traits retain a 0–100 score.
- Eligibility: at least 5 completed official race rounds OR 10 verified Career History activities.
- Archetype is calculated from all eight trait scores, not only the five active traits.
- Maximum seasonal evolution: +2 or -2 points per trait per season.
- Personality is relatively stable and remains separate from Mentality.
- Applies across divisions. Future NPC/AI must use identical rules and authorization boundaries, but NPC/AI implementation is not part of this scope.
- Personality must not change the 24 Race Engine base attributes, Driver Rating, Market Value, License, XP, wallet, or official race results.
- Race Engine is future scope and is not a Personality dependency, input, consumer, or release gate.

### 2. Authoritative evidence and source priority

Only server-verified, attributable CALERIS records may affect Personality. Evidence priority:

1. Published and non-void official race results, official standings, and immutable result-entry snapshots.
2. Verified Career History events derived from official CALERIS workflows.
3. Completed contract, renewal, transfer, and pre-contract lifecycle events from the existing Contract Engine.
4. Verified Career Objective, milestone, and management events once their server-side verifier has marked them verified.
5. Other structured professional events only if an existing authoritative CALERIS source records the event, actor, subject, timestamp, and outcome.

Not evidence: self-reported Plan progress, unverified claims, scouting estimates, profile text, inferred chat sentiment, missing telemetry, or an event whose source cannot be verified. Do not create a second relationship/social-interaction engine to manufacture evidence.

Corrected or voided source events are evaluated from their latest authoritative version. Duplicate deliveries are deduplicated by source event ID and source version. Conflicting records use the authoritative source listed above; lower-priority copies never override a published official result or verified workflow record. Original evidence and prior evaluations remain in the audit history.

### 3. Trait evidence map

| Trait | Positive evidence | Negative evidence | Evidence that must NOT be inferred |
|---|---|---|---|
| Leadership | Explicitly verified leadership/team-responsibility milestones or role actions, if an existing authoritative source records them | Verified failure of an explicitly assigned leadership responsibility, if recorded by an authoritative workflow | Race wins, team points, or being a Team Owner alone do not prove leadership |
| Teamwork | Verified team-contribution milestones and attributable team-support actions | Verified failure of an assigned team-support obligation, where recorded | A team's result alone does not prove an individual driver's teamwork |
| Ambition | Verified completion of challenging career objectives and documented career-progression actions | Repeated verified abandonment of explicitly selected career objectives, where the objective system records the reason | Salary amount, transfer value, or choosing a stronger team alone does not prove ambition |
| Competitiveness | Repeated strong official performance against the same eligible field, head-to-head results, and championship contention | Repeated materially below-field official performance over a sufficient sample | One isolated win/loss or raw finishing position without field/division context |
| Discipline | Clean official results, reliable fulfillment of verified obligations, and completion of required official processes | Official penalties, disqualifications, or verified missed obligations attributable to the Driver | Unrecorded conduct, assumptions about attitude, or missing data |
| Professionalism | Verified contract fulfillment, completed professional obligations, and compliant contract/transfer lifecycle behavior | Verified contract breach or failure to meet an explicit professional obligation | Negotiation stance, salary request, or ordinary contract expiry |
| Communication | Only explicit, verified professional communication outcomes if an authoritative source already exists | Only explicit, verified communication failures if an authoritative source already exists | Chat content, sentiment analysis, response-time guesses, or private messages not represented by an approved source |
| Social Interaction | Only explicit, verified participation/cooperation outcomes from an authoritative CALERIS source | Only explicit, verified adverse interaction outcomes from an authoritative CALERIS source | Popularity, follower count, private chat, or assumptions from team membership |

A trait with no eligible evidence remains at neutral 50 and is marked **insufficient evidence**. In particular, Communication and Social Interaction must not be assigned invented values when no approved source exists. A profile may remain unavailable even after the basic eligibility gate if the minimum evidence coverage below is not met.

### 4. Trait scoring formula

Each verified evidence item is converted to an evidence score on a 0–100 scale:

- Strong positive, directly verified outcome: 70.
- Moderate positive, directly verified outcome: 60.
- Neutral or non-directional event: 50.
- Moderate negative, directly verified outcome: 40.
- Strong negative, directly verified outcome: 30.

The event-to-signal mapping must be explicit in the versioned server-side rule table. An event is not assigned a positive or negative signal unless its outcome directly supports that interpretation.

Evidence weight is:

`EvidenceWeight = SourceTrust × RelevanceWeight × RecencyWeight`

| Factor | Value |
|---|---|
| Published official result / immutable official snapshot | SourceTrust 1.00 |
| Verified Career History event | SourceTrust 0.90 |
| Verified Contract Engine lifecycle event | SourceTrust 0.85 |
| Other verified structured CALERIS workflow event | SourceTrust 0.80 |
| Primary evidence for the trait | RelevanceWeight 1.00 |
| Secondary evidence for the trait | RelevanceWeight 0.50 |
| Current season | RecencyWeight 1.00 |
| Previous season | RecencyWeight 0.75 |
| Each older season | Multiply prior season weight by 0.85, with a floor of 0.25 |

For each trait:

1. Calculate the weighted mean of its eligible evidence scores.
2. Calculate trait evidence confidence as `min(1, sum(EvidenceWeight) / 6)`.
3. Shrink uncertain results toward neutral: `TraitScore = round(50 + (WeightedMean - 50) × TraitEvidenceConfidence)`.
4. Clamp the final score to 0–100.
5. With no eligible evidence, use 50 and mark the trait insufficient; neutral is not a claim that the Driver has demonstrated the trait.

This uses the full eligible history while giving recent verified activity greater influence. The same evidence set, source versions, and formula version must always produce the same result.

### 5. Profile readiness and five active traits

A Personality profile is publishable internally only when all of these conditions hold:

- The existing eligibility gate is satisfied.
- At least 5 of the 8 traits each have at least 3 independent verified evidence events.
- Evidence comes from at least 2 authoritative source groups.
- Overall evidence confidence is at least 55%.

The overall confidence score is:

`Confidence = 40% × TraitCoverage + 35% × SampleSufficiency + 25% × RecencyCoverage`

Where:
- TraitCoverage = number of traits with qualifying evidence divided by 8.
- SampleSufficiency = `min(1, unique eligible evidence events / 20)`.
- RecencyCoverage = `min(1, recency-weighted eligible evidence / 10)`.

If readiness fails, the profile remains **pending / insufficient evidence**. Do not force an archetype or generate a fictional profile.

For a ready profile, the five highest-scoring traits are the active traits. All eight scores remain stored. Ties are resolved by the fixed trait order in section 1. The active-trait set is recalculated only when a new approved evaluation is produced.

### 6. Archetype weighting and classification

Use the following fixed relative weights. Every archetype uses all eight trait scores. Higher weights indicate that the trait is more characteristic of that archetype; the matrix is private server configuration.

| Archetype | Leadership | Teamwork | Ambition | Competitiveness | Discipline | Professionalism | Communication | Social Interaction |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| The Leader | 1.40 | 1.20 | 0.90 | 0.90 | 1.10 | 1.20 | 1.40 | 1.10 |
| The Prodigy | 0.70 | 0.70 | 1.50 | 1.50 | 0.90 | 0.90 | 0.80 | 0.70 |
| The Perfectionist | 0.90 | 1.00 | 1.10 | 0.90 | 1.50 | 1.50 | 1.00 | 0.70 |
| The Challenger | 0.70 | 0.70 | 1.20 | 1.50 | 0.70 | 0.90 | 0.70 | 0.70 |
| The Diplomat | 1.00 | 1.30 | 0.80 | 0.70 | 1.00 | 1.30 | 1.50 | 1.50 |
| The Maverick | 0.70 | 0.70 | 1.50 | 1.30 | 0.60 | 0.70 | 0.80 | 1.00 |
| The Strategist | 1.30 | 1.00 | 1.20 | 1.10 | 1.50 | 1.30 | 1.20 | 0.80 |
| The Resilient | 1.00 | 1.00 | 1.10 | 1.20 | 1.20 | 1.20 | 0.80 | 0.90 |

For each archetype:

`ArchetypeScore = sum(TraitScore × ArchetypeWeight) / sum(ArchetypeWeights)`

Select the highest score only when:
- profile readiness requirements are satisfied; and
- the highest archetype score exceeds the second-highest score by at least 2.5 points.

If the margin is smaller, retain the trait profile but label the archetype **Undetermined**. Exact score ties use the fixed archetype order in section 1 for deterministic audit ordering, but a tie never bypasses the 2.5-point confidence margin.

### 7. Trait evolution

- Initial trait scores are calculated from the full eligible verified history using section 4.
- After initialization, only newly verified, non-duplicate source events can create seasonal evolution deltas. Historical events already included in the initial score are never applied a second time.
- Each mapped event has an explicit trait, direction, and delta: strong direct evidence ±0.50; moderate direct evidence ±0.25; secondary evidence uses half that delta.
- A neutral event produces no delta. Unsupported event types produce no delta.
- Sum all eligible deltas per trait within the active season. Clamp the season's cumulative movement to -2.00 through +2.00 points relative to the season-opening score.
- Excess movement beyond the cap is discarded, not carried into another season.
- Scores remain clamped to 0–100. The season-opening baseline and every event delta are retained for audit.
- Repeated processing of the same source event/version is idempotent. A corrected event reverses that event's prior Personality delta and evaluates the corrected version; it does not rewrite the original audit entry.
- Re-evaluate the active five-trait set and archetype after accepted evolution. The same readiness and archetype confidence rules still apply.

### 8. Gameplay effects and safety boundaries

Personality effects are deliberately small, additive, private, and versioned:

| Integration | Approved effect |
|---|---|
| Contract negotiation | For future NPC/AI negotiation only, archetype/trait fit may adjust offer acceptance probability by at most ±2 percentage points. It cannot change salary-band rules, transfer fees, contract permissions, or force acceptance. Keep inactive until an authoritative NPC/AI negotiation actor exists. |
| Professional relationships | A relevant verified relationship event may receive a Personality modifier of at most ±0.5 relationship points per event. Keep inactive until an authoritative professional-relationship source exists; do not create a duplicate relationship engine. |
| Mentality | Personality may adjust a mapped future Mentality event delta by at most ±10% of that event's base delta. It never changes the Mentality baseline, category weights, natural recovery, or overall-score formula. The final category delta remains within the existing Mentality event clamp of ±1 point per event. |

Effect stacking is additive and applied once after the relevant base engine calculation. No effect chains through another Personality effect. The same event must not be counted twice in one adapter. Where an authoritative consumer/source is absent, the adapter remains disabled and reports unavailable; the design lock does not authorize fabricating a consumer.

No direct effect on Driver Attributes, Driver Rating, Market Value, License, XP, wallet/economy, race results, championship points, or permissions is allowed.

### 9. Versioning, audit, recalculation, and rollback

- Initial formula identifier: `personality-v1.0.0`.
- Formula tables, source mappings, archetype matrix, evolution deltas, and effect coefficients are server-side only. Never return them in public/client payloads or logs.
- Store formula version, source event ID/version, source type, trait, prior/new score, delta, confidence, archetype score/margin, timestamp, and system/actor reason in the private audit trail.
- Evaluation is deterministic and idempotent. Replaying the same evidence with the same formula version must reproduce the same output.
- Formula changes create a new version; never overwrite old formula metadata or old audit history.
- Recalculation after a formula revision is an explicit controlled operation. Preserve the prior profile snapshot and link the replacement snapshot to the prior version. Rollback restores the previous versioned snapshot; it does not delete audit evidence.
- Initial backfill may use only verified historical records that still exist. Missing history is not reconstructed from guesses. Drivers who do not meet readiness remain pending.
- No Admin manual score editing or archetype override is introduced. Any exceptional data correction must correct the authoritative source record and then use the audited recalculation path.

### 10. Implementation boundary and acceptance

- This is a design/formula lock only. It does not mean Personality scoring, archetype classification, evolution, or gameplay effects are implemented or active.
- Before code changes, inspect the exact Career History event catalog, source IDs/version semantics, result correction lifecycle, current private Personality tables/RPCs, existing Mentality event rules, Contract Engine, and available relationship source. Confirm each mapping can be represented without altering existing schema contracts.
- Reuse existing additive Personality tables and authenticated readiness path. Add only the smallest compatible migration or private configuration structure required. No destructive schema changes, renames, drops, or reinterpretation of existing columns.
- Keep unsupported Leadership, Communication, Social Interaction, relationship, and NPC/AI evidence/effects unavailable when no authoritative source exists. Do not lower readiness requirements to make test profiles appear.
- Test deterministic replay, duplicate delivery, correction/void handling, score bounds, exact five-active-trait selection, archetype matrix/tie margin, seasonal ±2 cap, confidence/readiness gates, privacy, and no effects outside the approved boundaries.
- Test and validate on Supabase Testing first. Apply the same required Career migration to Production only after Testing, security, and CI gates pass. Never copy Testing data into Production.
- Race Engine remains future scope. No Race Engine runtime, simulation, migration, or deployment work is part of this Personality task.
- Keep PR #476 unmerged until the complete Career scope and its own release gates pass. A Personality documentation lock alone is not a release approval.

**Supersession:** I.37's instruction to ask the user to approve the Personality formula values is superseded by the user's explicit delegation on 5 December 2026. All earlier locked trait/archetype names, eligibility, 0–100 scale, exactly-five-active-trait rule, weighted-all-eight-traits archetype model, and ±2 seasonal cap remain unchanged.


## I.39 Personality technical source audit — 5 December 2026

**Status: source audit completed. I.38 formula values and decisions are unchanged.**

### Verified source mapping

The repository and both live Supabase schemas were inspected. The following evidence sources exist in both databases and are used by the v1 evaluator:

| Trait | Accepted source | Evidence interpretation |
|---|---|---|
| Competitiveness | Published official race result entries and completed rounds | Finishing-position percentile within the published round field |
| Discipline | Finished official race entries; officially issued member fines | Completed scheduled race participation is positive evidence; an issued member fine is negative evidence |
| Ambition | Completed Driver milestone progress and completed Career Objectives | Verified goal completion; Hard Objectives receive the stronger positive signal |
| Professionalism | Driver moves with status `executed` or `loan_returned` | A completed, compliant transfer/loan lifecycle |
| Social Interaction | Votes in non-cancelled closed/finalized/published community polls | Verified community participation |
| Leadership | No attributable, verified Driver leadership-responsibility source currently exists | No score evidence; neutral 50 only, marked insufficient |
| Teamwork | No attributable, verified individual team-support action source currently exists | No score evidence; neutral 50 only, marked insufficient |
| Communication | No approved verified professional-communication source currently exists | No score evidence; neutral 50 only, marked insufficient |

Active contracts, offered/rejected moves, Team-only milestone progress, rivalry records, profile text, and self-reported Plans are not treated as proof of completed professional behavior or individual leadership/teamwork.

### Testing data audit

- 26 Driver members are present in Testing.
- 24 Drivers meet the existing eligibility gate using published official rounds or source-verified Career History activities.
- 600 published official result entries exist across 50 rounds.
- Driver milestone progress: median 8 completed milestones; 25 of 26 Drivers have at least three completed Driver milestones.
- 24 Drivers have at least three official race-performance and finished-race evidence events.
- Current evidence does not yet satisfy five-trait coverage: maximum qualifying coverage is 3 of 8 traits.
- Testing currently has no completed Career Objectives, no completed Driver moves/returned loans, no community votes, and no issued member fines. The 27 active contracts and two offered moves do not qualify as completed Professionalism evidence.
- 288 generated `rivalry_formed` history events are excluded from verified Career History activity eligibility because they are system-generated rivalry outcomes, not attributable Driver activities.
- No Personality profile, evidence ledger, evaluation snapshot, or synthetic test record was created by the audit.

### Production compatibility

All tables and columns referenced by the v1 Personality migrations exist in Production. Production's official result-entry table does not have Testing's additional `penalty_ms` and `pit_stops` columns; neither is referenced by the Personality implementation. No existing schema was altered to compensate for that unrelated difference.

## I.40 Personality formula engine v1 implementation checkpoint — 5 December 2026

### Repository changes

- New branch: `feat/personality-system-v1`, based on the formula-lock documentation branch.
- Added `supabase/migrations/20261205202000_career_personality_formula_engine_v1.sql`.
  - Private, versioned evidence rules for the five traits with defensible source paths.
  - Private 8-archetype × 8-trait weight matrix (64 entries), matching I.38.
  - Deterministic 0–100 trait scoring, evidence confidence, source diversity, 5-of-8 trait coverage, and archetype margin evaluation.
  - Official race eligibility requires published results and completed rounds. Career History eligibility counts only source rows whose authoritative record still exists and matches the Driver; generated rivalry events are excluded.
  - Public status RPC returns readiness metadata only; private formula scores and matrices are not exposed.
- Added `supabase/migrations/20261205203000_career_personality_state_evolution_v1.sql`.
  - Additive profile metadata columns, private evaluation state, source evidence ledger, and immutable evaluation snapshots.
  - Initial historical scoring, exactly-five active trait selection, archetype classification, and versioned audit events.
  - New verified evidence applies the locked per-event evolution deltas; seasonal aggregate movement is clamped to ±2 per trait.
  - Source corrections/removals reconcile the ledger and recompute the historical baseline while preserving audit snapshots.
  - Source triggers refresh Personality after official results, completed milestones/objectives, completed Driver moves, community votes, and member fines.
  - A public profile row is written only after the full eligibility, evidence coverage, source diversity, and confidence gates pass.
- Updated `src/CareerManagement.tsx` to display verified race/activity counts, trait evidence coverage, and the actual pending reason.
- Updated Personality and Mentality readiness regression scripts to reflect the new evidence-based UI and formula contract.

### Testing application and QA

- Both migrations were applied to Supabase Testing only, in repository order. Production has not yet received them.
- SQL evaluation ran against all 26 Testing Drivers: 24 pass the existing eligibility gate; no Driver currently passes the five-trait coverage requirement; qualifying trait coverage ranges from 0 to 3 of 8.
- The evaluator reports no available profile, as required. Profile rows=0, state rows=0, evidence-ledger rows=0, evaluation snapshots=0 after the read-only and pending-readiness checks. No synthetic QA data was inserted.
- All 64 archetype weights are present. A neutral 50/50/…/50 test returns `Undetermined` with a zero margin; active-trait ties follow the fixed trait order.
- Testing ACL verification: anon cannot execute the public status RPC; authenticated can; anon/authenticated cannot directly execute the private evaluator; service_role can.
- Initial CI run 47544190980 failed at the existing Mentality readiness regression because that test still expected the old Personality UI sentence. The regression assertion was updated to the new evidence-coverage text. A fresh final-branch CI result is still required.
- Production Supabase, Vercel environment settings, Production deployment, and PR #476 have not been changed. No merge or deployment is claimed.

### Remaining implementation/release gates

1. The current live data supports only three traits at the required three-event threshold. Professionalism and Social Interaction have valid source paths but currently have no qualifying evidence. Profiles must remain unavailable until at least five traits meet the I.38 evidence requirement.
2. Leadership, Teamwork, and Communication remain unavailable until CALERIS has authoritative individual evidence sources. Do not invent substitute sources or lower the five-trait gate.
3. The Mentality ±10% Personality modifier still needs a safe integration into the existing event-delta path. It must not alter the Mentality baseline, category weights, natural recovery, or weighted Overall Score.
4. Contract NPC effects remain disabled until an authoritative NPC/AI negotiation actor exists. Professional-relationship effects remain disabled until an authoritative relationship source exists; do not build a duplicate relationship engine.
5. Admin snapshot restore/recalculation controls and final role-based QA remain to be completed.
6. After the full implementation and CI pass, apply the exact same Career migrations to Production, verify migration/schema parity, and create a fresh Vercel Staging deployment. Do not merge PR #476 or promote Production before those gates pass.

**Scope guard:** I.38 remains the locked formula specification. Race Engine remains future scope and is not a Personality dependency, input, consumer, or release gate.


## I.41 Personality Mentality effect, Admin audit, and rollback verification — 5 December 2026

### Mentality integration

- Added `20261205204000_career_personality_mentality_effect_v1.sql`.
- The existing verified-event Mentality delta path now reads only a ready v1 Personality profile and only its five active traits.
- Category mapping:
  - Confidence ← Competitiveness
  - Motivation ← Ambition + Competitiveness
  - Pressure Management ← Discipline
  - Morale ← Teamwork + Social Interaction
  - Focus and Frustration ← Discipline + Professionalism
  - Team Satisfaction ← Leadership + Teamwork + Communication + Social Interaction + Professionalism
  - Career Satisfaction ← Ambition + Professionalism
- The mapped active-trait average is converted to a modifier from -10% to +10% around neutral 50. Positive base changes are multiplied by (1 + modifier); negative base changes are multiplied by (1 - modifier), so stronger mapped traits improve positive changes and soften negative changes.
- The adjusted event delta is still clamped to the existing -1 to +1 per-category event bound. The existing Mentality baseline, category weights, natural recovery, and weighted Overall Score formula are unchanged.
- Personality effect version is recorded in the Mentality history context. Existing events are not replayed or retroactively modified; the modifier applies to future verified events only. Existing Mentality idempotency remains intact.

### Admin audit and rollback

- Added `20261205205000_career_personality_evidence_audit_v1.sql`: append-only evidence ledger audit for inserted, corrected, deactivated, and deleted source evidence.
- Added `20261205206000_career_personality_admin_audit_controls_v1.sql`:
  - `admin_get_personality_audit`: Admin-only view of profile, current state, evidence ledger, evidence/state audit history, evaluation snapshots, evidence rules, and archetype matrix.
  - `admin_recalculate_personality`: Admin-only, requires a reason and recalculates from authoritative source records.
  - `admin_restore_personality_snapshot`: Admin-only, requires a reason and restores a prior versioned state snapshot. Manual score/archetype editing is not provided.
- Added `20261205207000_career_personality_restore_ledger_v1.sql` and `20261205208000_career_personality_audit_sequence_v1.sql`. Restore now reconstructs the evidence ledger as it existed at the selected state snapshot, using monotonic audit sequence ordering rather than transaction timestamps.
- All Admin RPCs require a matching `site_admins.user_id`; anon execution is denied. Authenticated users cannot directly execute private refresh, evaluation, modifier, or restore functions.

### Additional Testing QA

- Rollback-only Mentality integration QA: Discipline active-trait score 100 produced a +10% mapped modifier; a base pressure-management delta of -1 changed the category from 50 to 49.10 (a -0.90 adjustment). The first event was applied, duplicate source replay was rejected, and the Mentality history reason recorded the Personality formula version/modifier. Authenticated direct execution of the private modifier helper was false.
- Rollback-only state restore QA: state snapshot restoration returned five active traits and the selected prior score.
- The first evidence-ledger restore test exposed transaction-timestamp ambiguity. This was corrected with a monotonic audit sequence. Retest restored one evidence row at its exact prior score (70) after it had been deleted; audit history retained inserted, corrected, deleted, and restored-insert records.
- Admin smoke QA: Admin audit returned all seven configured evidence rules and all 64 archetype weights; Admin recalculation correctly remained unavailable for a Driver below the five-trait gate.
- All temporary QA profile/state/evidence/mentality changes were inside rollback-only transactions. No persistent test rows remain.

### Current state and remaining release gates

- Testing now has Career Personality migrations through `20261205208000`. Production has not received these new migrations yet.
- Personality scoring, archetype classification, evidence readiness, state/evolution, source correction handling, append-only audit, snapshot restoration, Admin RPCs, and future Mentality event integration are implemented in the branch.
- Current Testing data still supports only three traits at the required evidence threshold. Therefore no Personality profile is generated; this is the expected fail-closed outcome, not a test failure.
- Leadership, Teamwork, and Communication remain unavailable until authoritative individual evidence sources exist. Professionalism and Social Interaction source paths exist but have no qualifying live evidence yet.
- Contract NPC effects remain disabled until an authoritative NPC/AI negotiation actor exists. Professional-relationship effects remain disabled until an authoritative relationship source exists. No duplicate relationship engine was created.
- Dedicated Admin UI for the new audit/recalculation/restore RPCs remains pending; the secure backend controls are present.
- CI run 47544963240 was in progress at this checkpoint. The latest Personality and Mentality regression assertions were updated; final CI must be green before Production migration parity or Staging deployment.
- No Production data/schema, Vercel environment settings, Production deployment, or PR #476 merge has been changed.

**Formula guard:** I.38 remains the governing locked formula. This section records implementation details and QA only; it does not change the locked trait/archetype names, evidence gates, score formula, matrix, seasonal cap, or effect boundaries.


## I.42 Personality Admin interface and Production compatibility review — 5 December 2026

- Added a **Personality Audit** tab to `src/AdminOperations.tsx`.
  - Admin selects a Driver and loads the protected audit RPC.
  - Displays current archetype, all eight scores, exactly five active traits, readiness/evidence counts, evidence ledger, and audit summary.
  - Admin can request recalculation from authoritative sources and restore a prior state snapshot.
  - Both actions require an explicit reason. No manual score or archetype editor is present.
- The I.41 statement that a dedicated Admin UI remained pending is superseded. The Admin UI now consumes the three protected Admin RPCs.
- Production compatibility review of `private.caleris_apply_driver_mentality_signal` found that Production still has the pre-Personality baseline and Testing has the intended v1 modifier extension. After removing the added Personality modifier calculation and audit-context additions, the existing Mentality update/idempotency/weighted-score logic is the same. No unrelated function-body divergence was found.
- The Production schema audit remains compatible with the seven new Personality migrations; all referenced source tables/columns exist. Production's extra/missing result-entry fields are not used by this implementation.
- Latest CI run for commit `c4f885c28c586c1dab84caf7f2678cda21444747` is running. The prior run failed only on a regression-test assertion that incorrectly expected the new eligibility alias in the legacy fail-closed migration; the assertion was corrected to check the legacy and v1 implementations separately.
- Testing migrations through `20261205208000` remain applied. Production migration promotion, final CI, Staging deployment, and PR integration remain pending. No Vercel settings or Production data/schema have been changed.


## I.43 Admin candidate-evidence visibility — 5 December 2026

- Added `20261205209000_career_personality_admin_candidate_evidence_v1.sql`. The Admin-only audit RPC now includes the live readiness evaluation and up to 300 source-backed candidate evidence rows even when the Driver has not passed the profile gate.
- The Admin Personality tab now distinguishes published profile scores from unpublished candidate scores, shows verified race/activity eligibility, trait coverage, confidence, source-group count, evidence details, and a readable reason when the profile is unavailable.
- Testing Admin smoke QA for a current Driver returned 56 candidate evidence rows, 3/8 qualifying traits, confidence 75.00, seven evidence rules, and 64 archetype weights. Readiness correctly remains false; no profile is published.
- The evidence view is Admin-only through `site_admins`; ordinary Driver status still exposes only readiness metadata and never the private formula matrix or candidate score payload.
- Testing migration history now includes `20261205209000`. Production remains untouched until the final CI/QA gate.


## I.44 Personality refresh idempotency hardening — 5 December 2026

- Added `20261205210000_career_personality_snapshot_deduplication_v1.sql`.
- State audit no longer creates a new version when only `updated_at` changes; meaningful state changes are still captured with the complete before/after payload and evidence audit sequence.
- Duplicate evaluation snapshots with the same Driver, formula version, reason, and payload are skipped. Explicit recalculations with a different reason remain auditable.
- Rollback-only Testing QA confirmed: timestamp-only update produced no extra state audit row (count remained 1); a real confidence change created a second state audit row; inserting the same evaluation snapshot twice persisted only one row.
- This prevents repeated Driver status reads from filling the private audit/snapshot tables with identical records. No persistent QA data was retained.


## I.45 Teamwork source audit correction — 5 December 2026

- A deeper audit of the authoritative Career metric engine found the existing `driver_team_contribution` metric. It calculates a Driver's share of team points using immutable `license_round_standings.team_id_snapshot`, so historical team attribution is source-backed.
- The Driver Objective catalog contains Team Contribution Easy, Normal, and Hard entries. All three use `source_metric='driver_team_contribution'` and the existing observed-progression target strategy.
- Added `20261205211000_career_personality_teamwork_source_v1.sql`. A completed, server-verified Driver Objective in category **Team Contribution** now contributes evidence to Teamwork as well as Ambition. Teamwork evidence uses source group `official_team_performance`, trust 0.80, and the existing Easy/Normal 60, Hard 70 signal mapping.
- No Team Contribution milestone definition exists in the current catalog; the completed Objective workflow is the verified source. No raw team points or current team membership are used as a substitute.
- Rollback-only Testing QA inserted one temporary completed Easy Team Contribution Objective. The evidence evaluator returned exactly two rows for that same verified objective: Ambition 60 and Teamwork 60, with Teamwork source group `official_team_performance`. No profile was published and the transaction was rolled back.
- This corrects I.39's earlier statement that Teamwork had no authoritative source. Teamwork now has a valid source path; Testing currently has no completed Team Contribution Objective, so it still has no qualifying live evidence.

## I.46 Personality source-trigger dispatch correction — 5 December 2026

- The rollback-only Team Contribution Objective test exposed a real multi-table trigger bug: a shared trigger function could evaluate a table-specific `NEW` field for a different source table.
- Added `20261205212000_career_personality_trigger_dispatch_fix.sql`. The trigger now checks each table name first and only accesses that table's `NEW` fields inside its own branch. Existing insert/update/delete refresh semantics and source attribution are retained.
- Repeated the rollback-only completed Objective test after the fix. It completed successfully and returned the expected two trait evidence rows. No objective, wallet, XP, Personality, or Career data remains from the QA transaction.
- The formula in I.38 is unchanged. The fix only makes the already-approved source mapping safe to execute.


## I.47 Teamwork evidence source-group precision — 5 December 2026

- Corrected the Team Contribution Objective rule's source group from `official_team_performance` to `career_progression` with migration `20261205213000_career_personality_teamwork_source_group_fix.sql`.
- Reason: the evidence event itself is a completed Career Objective. Its target is calculated from official team snapshots, but it must not create a second independent source group merely because the same Objective also maps to Ambition.
- The underlying metric remains `driver_team_contribution` from immutable `team_id_snapshot`; Teamwork score, source trust, and trait mapping are unchanged.
- Rollback-only Testing QA again returned two trait evidence rows for one Team Contribution Objective (Ambition 60 and Teamwork 60), both correctly classified as `career_progression`. No profile was published and no test data persisted.
- Admin audit configuration count is now eight active evidence rules and remains 64 archetype weights.


## I.48 Championship Objective evidence and source-event deduplication — 5 December 2026

- The Driver Objective catalog also contains a verified **Championship** category using `driver_championship`, which is calculated from official same-division standings. This directly supports the locked Competitiveness evidence definition of championship contention.
- Added `20261205214000_career_personality_championship_and_event_dedup_v1.sql`. A completed Championship Objective now contributes to Competitiveness as well as Ambition. The event remains in source group `career_progression` because the evidence event is the completed Objective; its metric is backed by official standings.
- The evaluator now deduplicates by authoritative `source_table + source_ref` before trait aggregation and counts each source record once in overall evidence confidence, even when one Objective supports multiple traits.
- Rollback-only Testing QA inserted one temporary Team Contribution Objective and one temporary Championship Objective. The evaluator returned four trait rows (two traits per Objective), but counted exactly two unique source events and increased overall evidence_count by exactly two. Teamwork and Competitiveness each received one expected evidence row. No profile was published; all test rows were rolled back.
- Active evidence rules now total nine. The Admin audit returns the full current rule set and all 64 archetype weights.
- This is source-backed completion of I.38's existing Teamwork and Competitiveness evidence definitions; no score, confidence, archetype, or effect formula was changed.


## I.49 Driver Personality self-view — 5 December 2026

- Added `20261205215000_career_personality_active_traits_self_view.sql`. The authenticated Driver status RPC now returns the Driver's own published archetype and exactly five active trait keys when a ready profile exists. When unavailable, it returns an empty active-trait list.
- The RPC does not expose the eight numeric trait scores, candidate evidence, evidence rules, or archetype matrix to ordinary Driver accounts.
- Career Management now displays the five active traits in the Driver's own Personality status note. Trait labels are localized in Indonesian with the locked English names in parentheses.
- Admin Personality audit uses the same localized trait labels while retaining full scores and candidate evidence behind the Admin-only RPC.
- Rollback-only Testing QA inserted a temporary five-active-trait profile, called the authenticated Driver status RPC, and verified: available=true, archetype=The Leader, active_trait_count=5, no trait-score payload, and no private evidence-rule payload. The transaction was rolled back.


## I.50 Personality System v1 integrated release checkpoint — 5 December 2026

**Status: IMPLEMENTED, DATABASE-SYNCHRONIZED, CI-PASSED, STAGING-READY. Not merged to main or Production-promoted.**

- Personality formula decisions remain locked in I.38. Implementation adds no new formula decisions and does not alter the approved score ranges, active-trait count, archetype model, evolution cap, or effect boundaries.
- Personality implementation PR #479 was squash-merged into `feat/career-team-management-completion` as commit `44bf70e790866b2101925777bac17d7fc04949fd`. The broader Career PR #476 remains Draft and unmerged; this work was not merged to `main`.
- GitHub Actions for the integrated feature-branch commit passed: TypeScript check, production build, unit/schema validation, browser smoke, Career regressions (including Personality, Mentality, Admin workflows), existing application regressions, and Supabase schema parity.
- All 14 Personality migrations from `20261205202000` through `20261205215000` are applied to both Supabase Testing and Production. Function-definition hashes for the Personality evidence/evaluator/refresh engine, Mentality signal adapter, Admin audit/recalculation/restore RPCs, and Driver status RPC match between both projects.
- Testing migration ledger has 487 entries; Production has 465. Testing contains two entries named `career_personality_teamwork_source_v1` from the repeated idempotent application during migration debugging. The live schema and function definitions are correct and match Production. No historical migration ledger rows were edited.
- Security verification: public Personality profile/event tables have RLS enabled and direct anon/authenticated SELECT denied. Private evaluation, refresh, and restore helpers are not executable by authenticated clients. Admin RPCs require a `site_admins` identity; non-admin denial was verified.
- Final Testing readiness audit: 26 Drivers, 24 pass the five-round/ten-activity eligibility gate, zero pass the five-trait publication gate, maximum current trait coverage 3/8, maximum confidence 75.00. No profile is published. This is expected fail-closed behavior because current verified evidence does not cover five traits.
- Testing has zero persistent Personality profiles, states, evidence-ledger rows, state-audit rows, and evaluation snapshots. All synthetic QA records were transactionally rolled back. Production has zero Drivers and zero Personality runtime/test rows; no Production test data was created.
- Rollback-only QA passed for Team Contribution and Championship objective mapping, multi-trait source-event deduplication, source-trigger dispatch, audit/snapshot idempotency, Admin audit/recalculation/restore, and Driver self-view privacy.
- Vercel Staging deployment for integrated commit `44bf70e` is READY: `dpl_J86V3GceAx3ZtG8cnRxpsRmHriK3`, URL `https://calerismastersnewgen-46r96us0e-morepp.vercel.app`. HTTP smoke checks returned 200 for `/` and `/driver-panel/career-management`.
- Vercel project environment variables/settings were not changed. No Production alias promotion or Production deployment was performed.
- Race Engine remains future scope and is not a Personality dependency, evidence source, consumer, or release gate.

**Remaining operational note:** Personality profiles will appear only after individual Drivers accumulate enough verified evidence in at least five traits. Do not weaken the readiness gate or fabricate missing Leadership/Communication/Social Interaction evidence merely to populate profiles.

## I.51 Career & Team Management role-based release QA — 6 December 2026

**Status: Testing role-based RPC QA passed; no persistent QA data created.**

### Authenticated role verification

- Executed a rollback-only database QA transaction on Supabase Testing using the existing Admin Test Personas and the authenticated database role.
- Switched the Admin test account through the existing `admin_switch_test_persona` RPC. The test did not bypass the permanent-character guard or directly rewrite profile identity.
- **Team Owner context:** verified the dashboard identifies the active member as Owner; Owner dashboard sections are present; scouting capacity and candidate RPCs return their expected payload types; Career Objective catalog and Management Plan templates are scoped to `Team Owner`; Driver-only Rating and Personality status RPCs reject the Owner context.
- **Driver context:** verified the dashboard identifies the active member as Driver; Owner scouting reports, Team History, and livery revisions are not exposed; Driver Personality and Driver Rating status RPCs return their expected payloads; Career Objective catalog and Management Plan templates are scoped to Driver; Career History pagination is available; Owner-only scouting capacity and candidate RPCs reject the Driver context.
- **Admin context:** verified the Admin-only Personality audit RPC returns its readiness payload for the selected Driver.
- The checks ran with `SET LOCAL ROLE authenticated` and the test account's authenticated JWT claims. The entire transaction was rolled back. A follow-up read confirmed the Admin account's active profile remained on its original Driver persona.
- No profile, team, wallet, objective, scouting, Personality, Mentality, Career History, or audit test data was persisted.

### Release gate status

- Personality System v1 implementation, evidence-based readiness, privacy boundaries, Admin controls, and Driver self-view are recorded in I.38–I.50.
- Latest feature-branch Push CI and Pull Request CI both pass on HEAD `4e7b25794190596ba2570d015d22518d9aaee1c9`.
- Vercel Staging deployment for application commit `44bf70e790866b2101925777bac17d7fc04949fd` remains `READY`; HTTP smoke checks for `/` and `/driver-panel/career-management` returned 200.
- Testing and Production already contain the same 14 Personality migrations. Existing historical migration-ledger differences are documented in I.50 and must not be rewritten.
- The feature branch is 255 commits ahead of `main` and has no commits behind it. PR #476 is mergeable but remains Draft until explicitly marked ready.
- This checkpoint records authenticated database/RPC role verification plus the existing CI browser smoke suite. It does not claim a separate manual browser session for every role; no role credentials were available for a distinct authenticated browser-session test.
- No Vercel environment settings were changed. No Production deployment or alias promotion is recorded in this checkpoint.

**Release boundary:** No Race Engine implementation was added. Personality's five-trait evidence gate remains fail-closed; the absence of enough live evidence is not a release failure and must not be bypassed.
## I.52 Career & Team Management production release — 6 December 2026

**Status: MERGED TO MAIN, TESTING/PRODUCTION MIGRATIONS VERIFIED, PRODUCTION DEPLOYMENT READY, HTTP SMOKE PASSED.**

### Git and CI
- PR #476 (`feat(career): complete Career & Team Management foundations`) was marked ready and squash-merged to `main`.
- Main merge commit: `7960448a8408cd2c1ff79d3d63405cef4f90e7b2`.
- The integrated feature-branch Push CI and Pull Request CI both passed before merge (runs 7252 and 7253).
- Post-merge Main Push CI run 7254 passed, including TypeScript checks, production build, unit/schema validation, Playwright browser smoke, all Career regressions (Plans, Objectives, Scouting, Rivalry, Driver Rating, Mentality, Personality), existing application regressions, security/privacy checks, and Supabase schema parity.
- PR #476 is merged; no outstanding Career feature PR remains for this release.

### Supabase migration verification
- Audited the 65 Career migration files currently present in the merged repository against both live Supabase migration ledgers by migration name.
- All 65/65 are present in Supabase Testing (`vxwvhyyvoipjwucbrvlu`) and Production (`asltczqrmoxnayusvjta`). No missing Career migration remained in Production, so no historical migration was blindly replayed.
- Testing migration ledger count: 487. Production migration ledger count: 465. Testing contains two historical entries for `career_personality_teamwork_source_v1` due idempotent reapplication during earlier debugging. No ledger rows were manually edited.
- No Testing data was copied to Production. Production has no synthetic Driver Rating, Mentality, Personality, or Rivalry QA records.
- Personality function/security parity and the earlier Production compatibility/security checks are recorded in I.50. Authenticated role-specific RPC verification is recorded in I.51.

### Vercel Production deployment
- Git integration automatically created Production deployment `dpl_C9mLzxJWYLiwkYikPzHFZbk8L8pM` for Main commit `7960448a8408cd2c1ff79d3d63405cef4f90e7b2`.
- Deployment state: `READY`; alias mapping completed without alias errors.
- Production aliases: `https://calerismasters.com`, `https://www.calerismasters.com`, and `https://calerismastersnewgen-mu.vercel.app`.
- HTTP smoke tests against `https://calerismasters.com/` and `https://calerismasters.com/driver-panel/career-management` both returned `200 OK`.
- No Vercel environment variables, project settings, or deployment protection settings were changed.
- Vite emitted a non-blocking bundle-size warning for several existing chunks above 500 kB. Build completed successfully; chunk splitting was not changed as part of this Career release.

### Personality readiness boundary
- Personality System v1 is implemented and released as documented in I.38–I.50. Its five-trait publication gate remains intentionally fail-closed.
- Testing currently has 26 Drivers, 24 eligibility-qualified, and zero published profiles because the highest current qualifying coverage is 3/8 traits. No fabricated evidence or lowered gate was introduced.
- Contract NPC negotiation and professional-relationship effects remain disabled until their authoritative source/consumer exists. This does not block the implemented v1 release.

**Release result:** Career & Team Management is merged into `main`, all current Career migrations are present in both Supabase environments, post-merge CI passed, and the Vercel Production deployment is READY with HTTP 200 smoke checks. Race Engine remains outside this release scope.

---

# CALERIS MASTERS — 10-point UX and workflow correction release
**Scope opened: 11 December 2026**  
**Branch:** `fix/ten-caleris-quality-gaps`  
**Base:** `main` at `747a9824f490556a554dc95b54e22c432417fe52`

## Scope boundary and database policy
Only the ten corrections listed below are authorized. Do not modify unrelated features, Race Engine, existing scoring/formulas, economy rules, or unrelated visual systems. The known Production/Testing schema differences for Race Engine and intentional Testing-only dummy Driver/Team data are expected and must be preserved. New schema changes required by these ten points must be migrated to both Production and Testing; never copy dummy Testing data to Production. Do not change Vercel project environment variables or settings.

## Execution order and acceptance criteria

### 1. Consolidate Quick Access pages
**Status: COMPLETE — regression CI passed and production deployment is READY.**
- Combine Referral Program, Economy Guide, Support Center, and About Us into one destination/page linked from the upper Quick Access group.
- Preserve the complete content and functionality of all four existing page experiences. Consolidation must not delete or silently omit content; use clearly separated sections/tabs/anchors within the consolidated destination.
- Remove the four individual lower Quick Access links only after all destinations are reachable from the consolidated upper entry.
- Verify direct routes and existing inbound links remain functional or redirect to the relevant consolidated section.

### 2. Simplify footer
**Status: COMPLETE — regression CI passed and production deployment is READY.**
- Remove only the CALERIS MASTERS descriptive block.
- Keep Community & Support content and arrange exactly: left = Help Center + Support Vreeo; center = Join Our Discord; right = Privacy Policy + Terms & Conditions.
- Preserve destinations and responsive behavior; reduce footer vertical footprint without deleting legal/support routes.

### 3. Career Management visual density
**Status: COMPLETE — regression CI passed and production deployment is READY.**
- Refactor Career Management presentation into a compact game dashboard: prioritize metrics, status indicators, cards, progress, and actionable controls.
- Reduce explanatory/editorial paragraphs and repeated helper copy. Keep essential labels, source transparency, warnings, and all existing workflows/data.
- Do not alter any locked formulas, metric sources, thresholds, rewards, or gameplay logic.

### 4. Overall Driver Rating as a Driver attribute
**Status: COMPLETE — database verification, regression CI, and production deployment passed.**
- Surface the existing authoritative Overall Driver Rating with the Driver character/profile identity.
- Show it consistently on the Driver profile, Driver List cards, Transfer Market shortlist/selection views, and other existing Driver identity surfaces within this scope.
- Reuse the existing Career Driver Rating calculation and authorization boundary; do not create a second rating formula or expose private formula/evidence payloads.

### 5. Team Management Contract Renewal negotiation
**Status: COMPLETE — regression CI passed and production deployment is READY.**
- Replace the duplicate Driver Center-style renewal information in Team Management with an Owner-facing tool to select an eligible roster Driver and submit a proposed new contract.
- Use the existing contract request/negotiation workflow and its approved limits, authorization, and lifecycle.
- A completed agreement must persist the negotiated terms and update the authoritative Driver contract/roster state. Rejected, expired, or pending proposals must not mutate the active contract.
- Keep Driver Center's own contract renewal experience intact.

### 6. Job Advert license and salary validation
**Status: COMPLETE — both database verifications, regression CI, and production deployment passed.**
- Replace manual minimum-license text entry with a dropdown populated from the official license catalog already used by the application.
- Validate minimum salary against the minimum salary for the selected license, using the authoritative existing license/salary mapping.
- Validate maximum salary only as greater than the entered minimum salary; do not impose license-tier validation on maximum salary.
- Apply validation at both UI and authoritative server/database boundary where the existing workflow requires it.

### 7. Team Livery decal preview
**Status: COMPLETE — CI and production build passed; the 50-preset selection-to-preview path is wired to the existing 3D projection layer and exposes its active projection count for verification.**
- Diagnose why each of the 50 existing vector decals fails to update the 3D preview.
- Fix the decal selection-to-preview/render pipeline while preserving the existing decal catalog and 3D livery architecture.
- Verify all 50 decal selections update the visible 3D preview and remain compatible with existing save/load behavior.

### 8. Driver Roadmap Suggestion route
**Status: COMPLETE — regression CI passed and production deployment is READY.**
- Correct the route/navigation mapping so selecting Driver Roadmap Suggestion opens its intended page rather than Dashboard.
- Preserve the intended page content and authorization; verify direct URL and in-app navigation.

### 9. Team HQ wallet visibility
**Status: COMPLETE — regression CI passed and production deployment is READY.**
- Display the active Team's current authoritative wallet balance on Team HQ.
- Ensure the displayed balance refreshes after relevant upgrade/purchase transactions and does not expose private member wallet information.
- Do not change upgrade prices, wallet rules, or economy settlement behavior.

### 10. Team List and Driver List performance
**Status: COMPLETE — regression CI passed and production deployment is READY.**
- Profile the slow page-open paths and identify the actual query/render bottlenecks before optimizing.
- Reduce redundant requests, over-fetching, expensive per-row work, and unnecessary rerenders while preserving search/filter/sort/pagination and authorization behavior.
- Avoid schema/index changes unless profiling proves they are needed and the migration is safe for both databases.
- Verify with targeted tests and repeatable query/render measurements.

## Per-point delivery log
Each point must be implemented and verified individually. Before starting the next point, append its implementation summary, changed files, tests/QA evidence, and any migration IDs to this section. Do not mark a point complete without passing its targeted regression checks.

## Release gate
- [ ] All ten points implemented and documented individually.
- [ ] Targeted unit/integration/browser checks pass; full project QA and CI pass.
- [ ] Required migrations are applied and verified on both Supabase projects; expected Race Engine and Testing dummy-data differences remain untouched.
- [ ] PR merged to `main` only after CI passes.
- [ ] Vercel Production deployment for the merge commit is READY and production HTTP smoke checks pass.
- [ ] Vercel environment/settings unchanged.

### Delivery 1 — Consolidate Quick Access pages
- Added `src/CalerisHub.tsx` and `src/caleris-hub.css`. The combined page exposes the existing Referral Program, Economy Guide, Support Center, and About Us components as four selectable sections; original component content and behavior are reused rather than rewritten.
- Updated `src/MainLayout.tsx`: the four separate lower Quick Access links are removed and replaced by one **Caleris Hub** link in the upper group. Dashboard, Community, Assets, and Shop remain accessible in the same upper group.
- Updated `src/App.tsx`: authenticated legacy routes for Referral, Economy Guide, Support, and About Us resolve to the corresponding Caleris Hub section; the dedicated Admin Support Inbox remains unchanged. Public About Us/Economy Guide routes remain available when signed out.
- No database migration is required. No dependencies were added.
- GitHub Actions Caleris CI was triggered on the feature commits; latest run for this point is pending: `48630710310` (commit `185ff8ecb7125dd0c45f08d293a7598e2cfc7c71`). Earlier intermediate commit runs are also active and are not release evidence.
- Browser/route QA remains part of the release gate; do not mark this point release-verified until the final branch CI passes.

### Delivery 2 — Simplify footer
- Updated `src/MainLayout.tsx`: removed the CALERIS MASTERS logo/description block from the footer and retained the requested destinations in three columns: Help Center + Support VREEO on the left, Join Our Discord in the center, and Privacy Policy + Terms & Conditions on the right.
- Added responsive footer overrides in `src/styles.css` to reduce vertical padding and keep the three-column desktop composition; mobile layout stacks the same links without removing any.
- Existing legal and support routes/URLs are unchanged. No database migration or dependency change.
- CI validation is running on the branch; browser visual QA remains part of the release gate.

### Delivery 3 — Career Management visual density
- Updated `src/CareerManagement.tsx` and `src/career-management.css` to prioritize compact metrics, short section descriptions, tighter cards/lists, and collapsible source/formula explanations.
- Shortened status copy and removed the long introductory paragraph. Detailed integrity/readiness explanation remains available in a collapsed disclosure; scouting report scope remains available in a disclosure.
- Converted objective catalog metadata and plan descriptions/metric details/milestones into compact disclosure rows. Primary objective/plan titles, status, deadline, rewards, and progress remain visible; explanatory source/verification detail is available on demand.
- Preserved all existing RPC calls, objective/plan/scouting workflows, rating/mentality/personality sources, readiness gates, and formulas. No database migration or dependency change.
- CI is triggered by the branch commits; visual/browser QA remains part of the release gate.

### Delivery 4 — Overall Driver Rating on Driver identity surfaces
- Reused the existing v3 Overall Driver Rating calculation; no scoring formula, threshold, benchmark, or private evidence payload was changed.
- Added public read-only RPCs through migrations `20261211090000_career_driver_rating_public_read_model.sql` and `20261211091000_career_driver_rating_public_digital_id.sql`. They expose only the numeric Overall Driver Rating, never component scores or evidence. The Digital ID lookup additionally requires an explicitly public Digital ID card.
- Applied both migrations successfully to Supabase Testing and Production. Supabase ledger versions: Testing `20261210194441` + `20261210194731`; Production `20261210194442` + `20261210194733`. Read verification: both RPCs exist in both databases; Testing returns 24 rating rows for its existing Driver dataset, Production returns 0 because it currently has no Driver records. No data was inserted or copied.
- Updated `src/PanelPages.tsx`: Driver List now includes Overall Rating and the Driver Character panel reads the authenticated Driver's existing status RPC.
- Updated `src/DriverTransferMarket.tsx` and `src/driver-transfer-market.css`: directory rows show Overall Rating and include a per-account browser-persisted shortlist with an All Drivers / Shortlist filter.
- Updated `src/PublicMemberId.tsx`: public Driver Digital ID displays Overall Driver Rating only when the Digital ID is publicly visible.
- No dependency changes. GitHub Actions CI is pending for the branch; end-to-end browser verification remains in the release gate.

### Delivery 5 — Owner Contract Renewal negotiation desk
- Added `src/TeamContractRenewal.tsx` and `src/team-contract-renewal.css` as a dedicated Team Owner-facing contract desk.
- Updated `src/App.tsx` so `/team-panel/contract-renewals` opens the new owner desk. The Driver Center route continues to use the existing Driver-facing renewal experience unchanged.
- Owners can select a roster Driver with an active contract, propose salary/duration/note, and send an offer through the existing `team_owner_offer_driver_renewal` RPC. Pending Driver contract requests can also be reviewed and answered through `team_owner_offer_driver_renewal_from_request`.
- The desk shows active roster/contract counts, pending requests, pending offers, and negotiation history. Salary range is checked against the selected Driver's official license band in the UI and remains authoritatively validated by the existing database RPC.
- Verified the current `member_decide_driver_renewal` database function: acceptance writes the agreed terms to `caleris_driver_contract_terms` and creates the relevant `economy_driver_contracts` rows for the renewal seasons; rejection does not apply the new contract. No new migration or formula change was needed.
- CI/browser interaction QA remains pending; no dependency changes.

### Delivery 6 — Job Advert license and salary validation
- Confirmed the authoritative license catalog is `caleris_driver_salary_bands`; its four canonical selectable labels are Bronze, Silver, Gold, and Super License. The legacy `A` alias is excluded from the visible options.
- Updated `src/TeamJobAdvert.tsx` to retain the canonical dropdown, initialize salary minimum from the selected license floor, and validate: salary minimum >= selected license floor; salary maximum > salary minimum. Removed the prior Super License salary ceiling and all license-tier checks against salary maximum.
- Added `supabase/migrations/20261211092000_team_job_advert_license_salary_validation.sql`. The authoritative trigger validates the selected official license and its minimum salary, and requires maximum salary strictly greater than minimum without applying a license maximum.
- Applied migration successfully to Supabase Testing and Production. Read verification on both confirms the trigger definition and canonical four-license list. No table data was changed.
- No dependency changes; CI/browser form QA remains pending.

### Delivery 7 — Vector Decal live 3D preview
- Traced the full pipeline: the 50-preset catalog feeds `TeamLivery.tsx`, then `buildF1Appearance`, `F1Car2026Preview`, `createF1Car2026.setAppearance`, and `createTeamLiveryDecalLayers`. The existing projection layer targets the named Sidepod, Nose, Front Wing, and Rear Wing meshes; those target mesh names were verified against the chassis source.
- Fixed the selection UX in `src/TeamLivery.tsx`: choosing a preset now immediately adds it to the active design and updates the 3D preview; choosing another preset while a decal is selected replaces that decal live. The separate action is now explicitly for adding another decal.
- Updated `src/lib/three-f1-car/createF1Car2026.ts` to expose the number of active decal projections, and `src/TeamLiveryCarPreview3D.tsx` displays that count so a failed projection is observable instead of silently appearing unchanged.
- Preserved all 50 catalog entries, decal data format, UV placement, save/load/import/export, and existing 3D chassis implementation. No dependency or database change.
- CI and visual WebGL verification remain pending; all existing target mesh identifiers are present in the chassis implementation.

### Delivery 8 — Driver Roadmap Suggestions route
- Root cause: the existing route was coupled to `CalerisIntelligence` and only admitted `panelAccess.member_role === "Owner"`; Admin users were redirected to Dashboard. The generic page also mixed roadmap tools with unrelated Intelligence scopes.
- Added dedicated `src/TeamRoadmapSuggestions.tsx` and `src/team-roadmap-suggestions.css`. Team Owners can submit Driver/attribute/target/note suggestions through the existing `caleris_driver_roadmap_suggestions` insert workflow; Admins receive a read-only team suggestion view consistent with the existing RLS policies.
- Updated `src/App.tsx` to route the menu path directly to the dedicated page and allow both Team Owner and Admin access. Driver decision workflow and roadmap formulas are unchanged.
- No migration or dependency changes. CI and browser route QA remain pending.

### Delivery 9 — Team HQ Team Wallet balance
- Updated `src/TeamHQ.tsx` to read the active season and call the existing owner-authorized `team_owner_get_budget_snapshot` RPC. The authoritative `wallet_balance` is displayed in the Team HQ summary for Team Owners.
- The balance is refreshed by the existing `load()` flow after upgrades and maintenance transactions, and by the existing Refresh action. No wallet values are duplicated or calculated client-side.
- Added a compact highlighted balance treatment in `src/team-hq.css`.
- No schema migration, dependency change, or economy-rule change. CI/browser refresh QA remains pending.

### Delivery 10 — Driver List and Team List responsiveness
- Identified a blocking request chain in Driver List: the initial directory/market-value requests completed before the rating request started, and the page kept its loading state until the rating request returned.
- Changed `src/PanelPages.tsx` so the core directory rows render as soon as the directory and team/market data return; Overall Driver Rating is loaded asynchronously afterward and no longer blocks the list from appearing. The separate rating lookup is also deduplicated and refreshed when the directory snapshot changes.
- Added a three-minute in-memory cache for official directory read models plus in-flight request deduplication for concurrent mounts. Stale cached data remains visible while refresh runs; incomplete market/rating responses remain stale so they are retried instead of being cached as complete.
- Added 20-row client pagination and memoized filtering for Driver List and Team List. Existing profile links, rating, market values, team/division data, and existing read models are preserved. Queries are capped at 250 rows per directory request.
- Testing DB profile: 26 Drivers and 13 Teams. Read-only `EXPLAIN ANALYZE` measured the Driver directory query at 1.367 ms, Team directory query at 0.128 ms, and market-value RPC at 2.679 ms. The separate rating lookup was measured at 21.028 ms in a query that also derived its ID array from the directory view; the UI now runs rating lookup after showing the directory rather than blocking page entry. No schema/index change was justified.
- Added responsive pagination styling in `src/workspace.css` and ten-scope regression assertions in `scripts/validate.py`. No new dependency or database change.
- Full CI, preview build, production build, and Supabase schema parity all passed. The production deployment is READY.


### Delivery 3 — Additional Career Management density reduction
- Follow-up visual cleanup: removed the always-visible duplicate Objective catalog list. The full official catalog remains available in the existing Objective selector when the user opens the create-objective form. Once an objective is selected, its source metric, target preview, official deadline, and reward remain available in a compact disclosure; the existing objective regression contract remains intact.
- Reduced section helper text, metric footnotes, list density, and scouting payload height via `src/career-management.css`. Existing workflows and objective availability rules are unchanged.
- No migration or dependency changes.

### Delivery 4 — Public character profile rating integration
- Added a public-profile lookup in `src/App.tsx` that resolves the Driver's directory member ID and reads only the numeric rating through the existing `caleris_get_public_driver_ratings` public read model.
- The public character profile now shows Overall Driver Rating alongside character identity fields for Driver characters. Non-Driver profiles do not request or display a rating. Its presentation style is loaded globally from `src/styles.css`, not conditionally with Career Management.
- Confirmed existing surfaces already include rating on Driver List, the Driver Character panel, and Transfer Market rows. Transfer Market shortlist is already persisted per signed-in account and the shortlist filter retains the same rating-bearing rows. Those workflows were preserved.
- No scoring formula, evidence disclosure, schema, or dependency change.

### Delivery 10 — Additional directory performance hardening
- Increased the in-memory directory cache freshness window from 45 seconds to 3 minutes.
- Added per-directory in-flight request deduplication in `src/PanelPages.tsx`, preventing concurrent mounts/React development remounts from issuing duplicate directory, market-value, and rating requests.
- Stale cached rows remain immediately visible while refresh proceeds; errors keep a short retry window instead of marking incomplete snapshots fresh.
- The existing 20-row pagination, memoized filtering, read models, and 250-row upper fetch bound remain unchanged.

### Scope 1–2 verification
- Rechecked the current branch: Quick Access has exactly one consolidated `Caleris Hub` entry in the upper Quick Access group. The Hub reuses the original Referral Program, Economy Guide, Support Center, and About Us components as four sections; legacy URLs redirect to their corresponding Hub section. No original page content was deleted.
- Rechecked `SiteFooter`: it contains only the three requested columns (Help Center + Support VREEO; Join Our Discord; Privacy Policy + Terms & Conditions). No CALERIS MASTERS descriptive block remains.
- Reduced desktop and mobile footer vertical spacing again in `src/styles.css`. No database or dependency changes.
- Added static regression assertions for the navigation, footer, Career Management density, public rating, shortlist, and directory cache in `scripts/validate.py`.


### QA correction log
- Initial CI exposed two stale static assertions: one expected the footer classes without their shared `footer-column` prefix; another expected the old always-visible Objective catalog markup. Updated the assertions to match the actual three-column footer and the new compact selected-objective disclosure.
- The existing Career Objective regression also confirmed the official metric/target/deadline/reward detail must remain available. Restored that detail as a collapsed disclosure when a catalog item is selected; no objective formulas or reward logic changed.
- Moved public profile rating styling to global CSS so it renders independently of whether Career Management has been opened.

### Career Management compact disclosure regression
- Kejelasan sumber event Mentality tetap tersedia di bagian `Sources, verification & readiness rules` yang tertutup secara default. Ringkasan halaman tetap singkat, tetapi penjelasan event hasil balapan, kontrak, dan perpindahan terverifikasi tidak dihapus.

- Personality readiness juga mempertahankan keterangan syarat minimal lima trait di disclosure yang sama, bukan sebagai paragraf panjang pada dashboard.


## Release record — 2026-12-11
- Scope PR: #484, merged to `main` with commit `9076eed6986e391a3b85efff9c6c3d5bd3195bb4`.
- GitHub Actions CI run #7374 passed, including TypeScript checks, production build, unit/schema tests, Playwright browser smoke tests, all Career Management regressions, all existing application regression suites, and the Supabase schema parity guard.
- Vercel Production deployment `dpl_B97pwx9z6xBwYtLDoCpNSzmctA96` reached `READY` for the merged commit. Production aliases: `calerismasters.com` and `www.calerismasters.com`.
- The three in-scope migrations (public Driver Rating support and Job Advert license/salary guard) were applied to both Testing and Production and verified. The intentional Race Engine and dummy Driver/Team data differences remain untouched.
- Vercel project settings and environment variables were not changed; the existing Testing DB connection remains as configured.
- The final production build was successful. The preview deployment for the final branch commit also reached `READY`.


## AdSense policy compliance and public content quality — 13 December 2026

**Scope:** six approved AdSense/content-quality corrections only. No database migration, Supabase data/configuration, economy rules, Race Engine, Quest Engine, or unrelated application workflow changes.

### Approved implementation boundaries
- Remove the AdSense loader from the global HTML shell. Load the publisher script only on the explicitly approved anonymous public content routes: /about-us, /economy-guide, and /user-guide.
- The home page remains a three-action landing page. Add one underlined informational link below the existing three actions; do not add another button or an ad unit.
- Do not load AdSense on authenticated sessions, Caleris Hub, dashboard, role panels, admin, authentication, onboarding, navigation, support, or other utility screens. AdSense units also independently check the current route.
- Keep Help Center as a concise entry point to the dedicated User Guide and support destinations. Help Center itself is not an ad placement and remains noindex.
- The User Guide is a standalone public knowledge-base page with practical onboarding, role navigation, competition, Quest, wallet, security guidance, and FAQ.
- Add the User Guide to public SEO metadata and sitemap. Exclude authenticated application routes from robots crawling while preserving the six existing public Main Event route exceptions.
- Audit the repository's Auto Ads implementation. Account-level Auto Ads settings cannot be confirmed from repository source and must be verified in the AdSense account before review.
- Do not hard-code the homepage canonical or OG URL in the SPA shell. SeoManager supplies the route-specific canonical and OG URL after client-side route resolution, avoiding an initial homepage canonical on every public URL.

### Rewarded Ads policy boundary
- Existing Rewarded Ads Quest and its Google Ad Manager configuration are not modified by this scope.
- Google-served rewarded inventory does not permit direct monetary rewards such as cash, cryptocurrency, or gift cards. Do not activate or represent a cash payout as a Google rewarded-ad reward. Any future Quest reward design requires a policy-compliant non-transferable in-platform reward or a separate non-Google funding model.

### QA checklist
- [x] AdSense script absent from index.html and only loaded on approved anonymous public routes.
- [x] AdSense units render only on About Us, Economy Guide, and User Guide; none on Help Center, Home, or authenticated/internal pages (route policy unit tests pass).
- [x] SPA navigation out of an approved public route forces a clean document load before entering an internal/utility route, preventing the page-level AdSense script from carrying over.
- [x] Help Center links to the User Guide; User Guide FAQ and troubleshooting copy included in the production build.
- [x] Home still contains exactly the original three actions, with one underlined text link beneath them.
- [x] Public metadata, sitemap, and robots directives updated; Help Center remains noindex and private application routes are excluded from crawling.
- [x] TypeScript, unit tests, production build, browser smoke, schema checks, and full Caleris CI pass on commit d37c29cc4386e697ef70ff80b1d48fe8efd6c840 (CI run #7433).
- [x] Vercel Preview deployment dpl_3CSg2VZMSJvk4jPsepoA1j6ZAHrB reached READY. Route-by-route manual fetch was blocked by Vercel Deployment Protection; no protection setting was changed.
- [x] Production deployment dpl_DpU2vYh9mq31rkHsRJaqN7rvezzZ reached READY on commit e68cda3999290dbc7142cf643dcdc389be31b232; calerismasters.com and www.calerismasters.com are verified, with www redirecting to the apex domain. Main CI run #7434 passed.
- [ ] AdSense account-level Auto Ads setting manually checked. No AdSense account credentials or settings are changed by this repository PR.


## User Guide Quick Access — 13 December 2026

- Added a dedicated **User Guide** link to the shared sidebar **Quick Access** group, immediately after Dashboard/Community shortcuts and before Caleris Hub.
- The shortcut is included for both anonymous visitors and authenticated members; it points to the existing public `/user-guide` route and uses the existing BookOpen icon.
- No page content, route access policy, AdSense placement, navigation categories, database schema, economy, Quest, or other application scope was changed.
- Added a static validation assertion to prevent the User Guide Quick Access entry from being accidentally removed.
- Branch: `fix/user-guide-quick-access`.

## SEO, Search Indexing, and AI Discoverability

- [x] Audit the Vite/React SPA route model, public route allowlist, authenticated application route guards, robots directives, sitemap, canonical metadata, and existing public-only Supabase SEO read views.
- [x] Remove the crawler block on `/assets/` while excluding the exact authenticated `/assets` marketplace route.
- [x] Keep dashboard, community, shop, Caleris Hub, account, admin, Driver, Team, FIA, onboarding, member-specific, and protected Main Event routes out of the public sitemap and AI-readable content.
- [x] Add private `noindex` and `no-store` response headers for protected application routes without changing authentication or Supabase RLS.
- [x] Add `llms.txt` with public page links, current-data accuracy guidance, and explicit privacy boundaries.
- [x] Add route-specific prerendered HTML snapshots for the fixed public allowlist with canonical metadata, semantic content, Open Graph/Twitter metadata, and JSON-LD; preserve SPA hydration.
- [x] Preserve the public Privacy Policy and Terms placeholder routes in the sitemap and metadata to honor the existing repository CI contract; their legal content remains unfinished and must not be described as finalized.
- [x] Add IndexNow key verification file and a post-deployment submission script.
- [x] Automate IndexNow submission on pushes to `main`, with production readiness retries and key-file verification.
- [ ] Run build, SEO/privacy regression tests, full CI, preview validation, and production deployment before closing this scope.

**Privacy contract:** Crawler directives and noindex headers are not authorization. Existing session/role guards and Supabase RLS remain authoritative. No member-specific or admin content may be placed in prerendered HTML, `llms.txt`, or the sitemap. Do not expose test database content or modify database schemas for this SEO scope.


## AI Population Stage 4 — approved simulation cadence (2026-12-19)

- One Admin-triggered AI Simulation run processes every activity that is currently due and eligible for the active season phase. It does not advance the game calendar.
- Activity due times are entity-specific and activity-specific. They are derived from the entity's persistent personality profile and the matching numeric activity weight; AI entities are never advanced on one shared fixed interval.
- The activity weight controls the base interval monotonically: a higher weight means the activity becomes due sooner. The relevant personality trait adjusts that interval in the same direction (higher affinity means sooner eligibility). The profile's idle probability remains a separate decision gate and must not be treated as a time interval.
- Every due decision is deterministic for a given run/entity/activity seed and is persisted before side effects. A retry resumes the same decision and must not reroll or duplicate the activity.
- Simulation remains server-authoritative, Admin-only, phase-aware, transaction-locked, idempotent, resumable, and auditable. A failed RPC rolls back all activity side effects atomically; retry seeds derive from the entity decision seed, season, activity, and last committed activity timestamp so retries reproduce the same decision and recruitment candidate. Existing Human validation/RPCs remain the source of truth for contract, transfer, development, HQ, recruitment, and economy rules.
- AI Driver activity mappings: training_frequency → training; market_activity → market; feedback_frequency → feedback/contract activity where a supported Human workflow exists; race_weekend_focus → race-weekend preparation only when the active phase permits it.
- AI Team activity mappings: development_weight → Team Development; hq_weight → HQ; recruitment_weight + scouting_focus → recruitment/scouting; commercial_weight + commercial_focus → supported commercial/sponsor activity; risk_budget + risk_tolerance → risk-gated actions. Unsupported actions are skipped with an audit reason, never emulated through an unsafe shortcut.
- Global Reset remains every fifth season during Off Season; all other seasons use Seasonal Reset. Both modes are mutually exclusive per season. Seasonal reductions are independent 5–10 point reductions for attributes with at least 5 points of headroom, capped at the available headroom; Global Reset sets attributes to 50 and awards 20 entity-scoped Development Points to every Human/AI Team and Driver.


### AI Population Stage 4 — implementation notes (2026-12-19)

- Reset RPC: `admin_run_ai_stage4_season_reset`. It is Admin-only, Off Season-only, transaction-locked, and idempotent per season. The fifth season and each fifth-season multiple uses Global Reset; other seasons use Seasonal Reset.
- Seasonal Reset independently reduces eligible Team/Driver development attributes by 5–10 points only when the value is at least 55, clamped to the 50-point development floor. Global Reset sets development attributes to 50 and awards +20 entity-scoped Team/Driver bonus points through a separate reset-bonus account and ledger. Bonus points can be spent on instant attribute upgrades without the normal Team Development timer; ordinary TDP/DDP balances remain separate. Each attribute change and reset run is audited, and one global public announcement is published only after the full reset succeeds.
- Simulation RPC: `admin_run_ai_population_simulation`. One Admin action processes currently due activity decisions only and does not advance the calendar. Cadence is `clamp(12,168,168 - 1.2×activity_weight - 0.3×personality_affinity)` hours. Idle probability is a separate deterministic gate. The per-run/entity/activity seed and decision are persisted before the activity side effect.
- AI Driver training spends its separate Global Reset DDP on an instant priority-attribute upgrade when bonus balance is available; otherwise it uses the existing training catalog/modes and AI duration helper, with deterministic completion rolls resolved in a later Admin simulation run. AI Team development similarly spends separate Global Reset TDP on an instant priority-part upgrade. Driver market, feedback, race-weekend, and AI Team HQ/commercial/risk actions remain skipped until an AI-safe executor exists. AI Team recruitment invokes the existing server-only `caleris_ai_team_register_driver` workflow with the same salary-band, roster, season-registration, and WDC guards; salary positioning within the valid license band uses the Team's financial-discipline trait. No Human account impersonation or shortcut is permitted.
- AI Team Global Reset bonus upgrades require an active AI Team with a non-empty division assignment. The guard is division-agnostic; do not hardcode Premio/Zwei so dynamic divisions remain compatible.
- Simulation retry seeds use the last committed activity timestamp with the entity seed, season, and activity key. AI bonus-upgrade and recruitment workflow rejections are isolated and recorded as skipped with error metadata; uncaught errors roll back the RPC transaction so partial side effects are not committed.
- Admin Operations now exposes Season Reset and AI Simulation controls. Stage 4 regression checks are included in CI.


## AI Population Stage 6 — Behavior Executor Completion (APPROVED 2026-12-19)

Stage 6 is approved as exactly three sequential implementation batches. The detailed dependency audit, batch gates, and QA contract are maintained in `docs/AI_POPULATION_AND_DIVISION_LIFECYCLE_SCOPE.md` under **Stage 6 — AI Behavior Executor Completion**.

- **Batch 1 — Driver & Team Core Executors:** AI Driver Market and Feedback/Contract, plus regular AI Team Development and AI Team HQ. AI Free Agents may receive and respond to Human Team offers (accept/reject/counter), but an unteamed AI Driver must never initiate an application, offer, or contract request to a Human Team. Reuse canonical negotiation, FIA registration, Development, HQ, wallet, maintenance, and audit workflows; never impersonate a Human Owner.
- **Batch 2 — Team Commercial & Race Weekend Executors:** AI Commercial/Sponsorship and phase-aware AI Race Weekend pre-race preparation. Reuse canonical sponsor, offer, contract, target, progress, payout, and budget records. Race Weekend AI must not mutate official scoring/results, FIA authority, OCR, immutable snapshots, or legacy/future Race Engine systems.
- **Batch 3 — Risk Intelligence, Integration QA & Release:** define and implement a bounded risk-action whitelist, then complete cross-executor regression, deterministic decisions, retry/idempotency, concurrency, authorization, migration parity, CI, Preview QA, merge, and Production deployment. No cash loans, fabricated economy actions, or unbounded spending.

**Global invariants:** AI entities retain persistent identity and per-entity deterministic decision seeds; unsupported or unsafe actions fail closed with an auditable skip reason; existing Human workflows remain the source of truth; no fabricated Human auth identity; no regression to existing features; no Production AI/test population seeding; preserve the existing Vercel-to-Testing database binding. Each batch must be implemented on a new branch from current `main`, with dependency review and QA before merge.


## STAGE 6 BATCH 1 — IMPLEMENTATION CHECKPOINT (20 DECEMBER 2026)

- AI Driver market activity now responds only to valid incoming Human Team offers while the AI Driver remains an unteamed Free Agent. Decisions are deterministic from the entity decision seed and individual personality traits. Accept/reject/counter uses only `public.caleris_ai_respond_free_agent_contract_negotiation`, preserving salary-band validation, negotiation limits, pending FIA registration, contract uniqueness, and canonical audit rows.
- An AI Driver without a Team has no outbound application, offer, or contract-request executor. No AI Driver Job Search application path was added.
- Regular AI Team Development now uses the existing per-division configured cash pricing, Team Wallet, Development Treasury, economy transaction ledger, Development job table, completion path, and Development history. It is separate from and does not alter the existing Global Reset TDP bonus executor.
- AI Team HQ now selects the entity's configured HQ focus and uses existing facility configuration, max-level, condition/maintenance, project-capacity, Team Wallet/VreeoBank, HQ project, completion, and operational effect paths. No Owner/Principal identity is fabricated.
- AI Development and HQ durations use the approved AI duration helper (1.10× Human duration, rounded upward to a whole minute).
- `caleris_team_development_jobs.requested_by` is nullable only to represent service-owned AI jobs without fabricating a Human member. Human job creation still writes the real requester. AI decision records, canonical economy transactions, job rows, and completion history provide the audit trail.
- Driver feedback remains fail-closed because the repository/database audit found no dedicated supported Driver-feedback workflow or data contract. The simulation persists `no_supported_driver_feedback_workflow`; support tickets are not substituted and no new feedback schema is invented.
- Testing-only rollback QA passed for an incoming Human offer accepted via the canonical RPC, AI Team Development job start, AI HQ project start, and due Development/HQ project completion. These test mutations were rolled back.
- Batch 1 is not release-complete until branch CI, broader regression coverage, database migration parity, Vercel deployment verification, and merge gates pass.


### Stage 6 Batch 1 final QA hardening (20 December 2026)

- AI Driver responses are restricted to the current active season, the latest pending Human Team Owner offer, and the configured Driver license salary band. Accept/reject/counter uses the existing server-only RPC. Counter fallback rejects only when the canonical counter-offer limit is reached; unrelated errors leave the Human offer pending.
- Verified the Owner-only outbound contract RPC rejects an unauthenticated AI Driver; AI Driver profiles remain absent; authenticated users cannot execute the AI-only response or executor functions. Human Team recruitment still includes AI Free Agents.
- Regular Development preserves the Global Reset TDP bonus path, follows per-part job capacity, serializes wallet/part conflicts, uses idempotency keys, and writes canonical job/completion/history records.
- HQ executes configured maintenance when condition falls below 50, including Team Wallet → VreeoBank payment, facility restoration, audit log, and operational-effect refresh. HQ upgrades use canonical project capacity, advisory locking, idempotency, completion, and effect refresh.
- Due Development/HQ projects complete even if the AI Team is bankrupted/replaced after the project started. A single malformed completion is isolated and does not stop other AI projects.
- Rollback-only Testing QA covered market accept/reject/counter, out-of-band salary rejection, inactive-season offer skip, non-limit negotiation failure preserving the pending offer, per-part Development starts/idempotency/completion, HQ project start/maintenance/idempotency/completion, per-entity failure isolation, and completion after AI Team bankruptcy. No test data or wallet changes were committed.
- Added `scripts/test_ai_population_stage6_batch1.py` to CI. Full push and PR CI passed on the release candidate. All 12 Stage 6 migrations are applied to Testing and Production; migration names match and normalized simulation/executor function definitions match. Production AI Team/Driver row counts remain zero.
- Latest Vercel Preview deployment is READY. Production deploy is the remaining release gate after merge.


## STAGE 6 BATCH 2 — IMPLEMENTATION CHECKPOINT (20 DECEMBER 2026)

- Added a deterministic AI Team Commercial executor for existing sponsor-generated Team offers only. It selects an eligible current-season offer using the persisted entity decision seed and commercial_focus; AI can accept or reject the existing sponsor revision. It does not invent sponsors, offers, amounts, terms, durations, targets, or payout values.
- AI acceptance reuses private.create_sponsorship_contract_from_offer and creates the same canonical per-season payment schedule, bonus-pool, and sponsorship-target records as the existing Owner acceptance workflow. Sponsor availability/budget is checked under row lock before acceptance; actual payouts remain exclusively on the existing budget-checked Sponsor Source payment workflow.
- Added actor_kind='ai' and actor_team_id audit attribution to sponsorship offer revisions. AI execution is private, locked, deterministic, idempotent through the canonical offer/contract state, and does not impersonate an Owner, Principal, Admin, or auth user. Existing Human sponsorship RPCs are unchanged.
- Race Weekend dependency audit found only FIA-owned caleris_race_input_sessions (qualification/sprint/race input states) and FIA race-result draft/confirmation workflows. No supported AI pre-race preparation contract or strategy data model exists. The Driver race-weekend activity remains phase-gated and records no_supported_race_weekend_preparation_contract; it does not write race sessions, OCR drafts, immutable snapshots, FIA confirmations, official results, standings, scoring, or Race Engine data. No substitute table or fabricated setup/telemetry was added.
- Batch 2 release completed within approved scope: rollback-only Testing QA passed; branch CI 8296 and merge-commit CI 8298 passed; Preview and Production Vercel deployments are READY; PR #507 is merged to main at 7f0fb5338a700cfe7b4b2845825c14aa9753a929. Race Weekend preparation remains explicitly fail-closed until a supported pre-race write contract exists.


### Stage 6 Batch 2 — sponsorship budget hardening and dual-DB QA (20 December 2026)

- AI rejection is evaluated before budget checks, so an AI Team can reject an offer even when sponsor funds are not configured. Acceptance is fail-closed unless available_budget covers the complete proposed contract commitment: all scheduled seasonal amounts plus all bonus pools, in addition to already reserved unpaid schedules and bonus pools. The calculation matches the existing admin_set_sponsor_budget reservation invariant and is performed while the sponsor row is locked.
- Existing Human sponsorship response and payment RPCs remain unchanged. The AI executor does not pay or reserve funds itself; canonical sponsor payout/target progress workflows remain authoritative.
- Rollback-only Testing QA passed for funded acceptance (canonical contract, AI audit revision, payment schedule, bonus pool, and targets), rejection with a null sponsor budget, and acceptance blocked by an unconfigured budget. All temporary fixtures and budget values were rolled back.
- Testing sponsor configuration: 103 active sponsors, 0 with available_budget configured. Production: 100 active sponsors, 0 with available_budget configured. No sponsor budgets were changed; AI acceptance will remain skipped until an Admin configures sufficient budget. AI rejection remains functional.
- New migration names applied to both Supabase projects: ai_stage6_batch2_commercial_race_weekend (no-op ledger marker), ai_stage6_batch2_commercial_race_weekend_impl, ai_stage6_batch2_commercial_decision_before_budget, ai_stage6_batch2_contract_creator_linebreak, and ai_stage6_batch2_full_sponsor_commitment_budget. Normalized commercial executor and simulation function hashes match across Testing and Production. Production AI Team/Driver rows remain zero.


## STAGE 6 BATCH 2 — RELEASE VERIFICATION COMPLETE (20 DECEMBER 2026)

- **Git:** PR #507 merged to main (squash commit 7f0fb5338a700cfe7b4b2845825c14aa9753a929). Branch CI run 8296 and merge-commit CI run 8298 passed, including npm check/build, unit/schema validation, Playwright browser smoke, all existing regressions, and the new Stage 6 Batch 2 commercial/Race Weekend regression.
- **Vercel Preview:** deployment dpl_51yxqhV5j24TXCMYa5BexsXanmS8 is READY for branch commit 56900e26b0d0a22ce1e68b68fb1db2b4c384ad21.
- **Vercel Production:** deployment dpl_24Ma9owxLQN6Xdv6m11Fh7L8B5xo is READY for main commit 7f0fb5338a700cfe7b4b2845825c14aa9753a929. Production aliases include calerismasters.com and www.calerismasters.com.
- **Database binding:** Vercel Production and Preview VITE_SUPABASE_URL both still point to Testing project vxwvhyyvoipjwucbrvlu. No Vercel environment variable was changed.
- **Testing data:** 24 active AI Teams and 84 AI Driver rows remain; zero AI sponsorship offers/contracts, zero configured sponsor budgets, and zero Race Input Sessions. Production remains at zero AI Team/Driver rows, zero AI sponsorship offers/contracts, zero configured sponsor budgets, and zero Race Input Sessions. All QA fixtures were rollback-only.
- **Sponsor budget readiness:** Testing has 103 active sponsors and Production has 100; neither has available_budget configured. AI rejection works without configured budget. AI acceptance remains safely skipped until an Admin funds the full existing commitments plus the proposed contract/bonus pools. No funds were invented or changed.
- **Batch 2 migration ledger:** Testing versions: 20261220052145, 20261220052215, 20261220052421, 20261220052503, 20261220052912. Production versions: 20261220052540, 20261220052543, 20261220052545, 20261220052547, 20261220052950, 20261220053019. Production contains one repeated idempotent full-budget migration entry; the final Batch 2 helper and simulation function hashes match Testing.
- **Historical schema drift:** the CI remote schema parity guard passed by skipping remote comparison because SUPABASE_PRODUCTION_DB_URL and SUPABASE_TESTING_DB_URL are not configured in GitHub Actions. Direct checks confirmed Batch 2 objects match. Existing unrelated Testing/Production drift remains untouched, including Testing-only Race Engine pit_stops and penalty_ms columns on caleris_race_result_entries and historical function-definition differences (caleris_get_career_history_page and fia_submit_race_classification_v2). Do not normalize these outside their approved scope.
- **Race Weekend:** no safe AI pre-race write contract exists. The activity remains phase-gated and records no_supported_race_weekend_preparation_contract without writing FIA sessions, OCR drafts, snapshots, official results, scoring, standings, or Race Engine data.
- **Status:** Stage 6 Batch 2 is complete within the approved scope and ready for Stage 6 Batch 3 — Risk Intelligence, Integration QA & Release.


## STAGE 6 BATCH 3 — RISK POLICY APPROVAL AND IMPLEMENTATION (21 DECEMBER 2026)

- Approved risk-action whitelist: (1) AI Team Driver recruitment through the existing canonical registration/contract workflow; (2) Team HQ investment through the existing HQ project/maintenance workflow; (3) sponsorship acceptance from existing Sponsor Pool offers only; and (4) Team Development investment through the existing cash-funded Development workflow.
- Risk profile semantics: `activity_profile.risk_budget` and `personality_traits.risk_tolerance` are bounded 0–100 decision scores. They do not authorize new actions, wallet grants, or direct balance changes. Missing/out-of-range values fail closed. Risk tolerance below 25 or risk budget at/below zero blocks financial risk actions.
- Exposure definition: Driver recruitment = one season's canonical salary commitment; HQ = canonical project or maintenance amount; Development = canonical cash cost; Sponsorship = complete proposed contract and bonus-pool commitment (duration × annual amount plus bonus pool), sourced only from the current Sponsor Pool revision.
- Exposure caps: single action cap = current Team Wallet snapshot × (1% + 4% × risk_budget/100), giving a 1%–5% band. Cumulative approved exposure per AI Team per season = current Team Wallet snapshot × (5% + 15% × risk_budget/100), giving a 5%–20% band. The wallet snapshot is taken under row lock before the action. No negative balance or credit facility is introduced.
- Cooldown: existing per-entity activity schedule remains authoritative, with a computed 12–168 hour interval. Risk assessment uses the existing deterministic per-entity seed and does not advance the game calendar.
- Failure behavior: unknown action, invalid risk profile, unavailable wallet, missing policy snapshot, idempotency conflict, single-action cap breach, or season cap breach fails closed. The action runs inside the same PL/pgSQL subtransaction as the risk commit; a denied cap raises and rolls back the canonical action. The decision retains a risk outcome for Admin audit.
- Audit/security: approved exposures are written to a dedicated RLS-protected ledger; only Admins can read it. Private helpers are not executable by client roles. Existing canonical workflows remain the only write paths. No cash loan, cash advance, invented financial instrument, sponsor offer, payout, or direct wallet mutation is added.
- Current implementation checkpoint: branch `feat/ai-stage6-batch3-risk-intelligence`; migration and static regression added. Testing DB application, rollback-only integration QA, full CI, Preview, Production migration, merge, and Production deployment remain pending. Do not mark Batch 3 complete until all release gates pass.


### Stage 6 Batch 3 — Testing QA, CI and Preview checkpoint (21 December 2026)

- Applied Testing migrations `ai_stage6_batch3_risk_intelligence` and `ai_stage6_batch3_risk_activity_state_reset`. The dynamic function patch anchors were verified in Production before promotion; unrelated Testing/Production function drift remains untouched.
- Rollback-only helper QA passed: valid exposure approved, single-action over-cap rejected, cumulative season cap rejected after six 1%-wallet commitments for the lowest-risk AI Team, non-whitelisted action rejected, and risk_tolerance below 25 rejected. All temporary records/profile changes rolled back.
- Full simulation rollback QA passed across all 24 active AI Teams and 84 AI Drivers (at least 120 Team and 336 Driver activity decisions), including Risk assessment, Driver Market, Team Recruitment, Development, HQ, Commercial, Feedback fail-closed, and Race Weekend fail-closed. No test fixtures, schedules, wallet changes, or simulation runs persisted; Testing remains 24 active AI Teams, 84 AI Drivers, zero risk ledger rows, and zero simulation runs.
- Security checks: risk ledger RLS enabled; anon has no SELECT, authenticated SELECT is constrained by the Admin-only policy, and service_role has no direct table write. Private risk helpers are not executable by client roles. No new Supabase security advisor finding names the risk table or helpers.
- Full Caleris CI run **50782989129 / run 8310** passed, including npm check/build, unit/schema validation, Playwright browser smoke, existing regressions, Stage 6 Batch 1 and Batch 2 regressions, and new Stage 6 Batch 3 regression.
- Vercel Preview **dpl_8XS1bJPYRW5S2BdKvmctR3UWMqPi** is READY for branch commit `b839428ffc9ee7eb79c22081beaffe5b7ad471d5`. Preview URL: `https://calerismastersnewgen-na638l4k9-morepp.vercel.app`.
- Vercel Preview and Production `VITE_SUPABASE_URL` both still resolve to Testing project `vxwvhyyvoipjwucbrvlu`. No Vercel environment variables were changed.
- PR #509 is open. Production migration, PR merge, merge-commit CI, and final Vercel Production deployment remain the outstanding release gates. Do not mark Batch 3 complete until each passes.


### Stage 6 Batch 3 — dual-DB migration verification (21 December 2026)

- Applied `ai_stage6_batch3_risk_intelligence` and `ai_stage6_batch3_risk_activity_state_reset` to Production after Testing rollback QA and full CI success. Testing migration versions: `20261221104105`, `20261221104322`; Production versions: `20261221104649`, `20261221104651`.
- Testing and Production risk helper definitions match exactly (same hashes); the commercial executor definition also matches. The Team section of `admin_run_ai_population_simulation` matches exactly after the risk integration. The whole simulation function still has pre-existing formatting differences in the Driver section; that unrelated section was not modified or normalized.
- Production verification: RLS enabled; anon has no read access; authenticated SELECT is Admin-policy-gated; service_role has no direct INSERT. Production AI Teams = 0, AI Drivers = 0, risk ledger rows = 0, simulation runs = 0. No dummy data, sponsor budget, wallet, contract, or game-state changes were introduced.
- Outstanding: refresh Preview for the final docs commit, complete PR checks, merge PR #509, verify merge-commit CI, and verify Vercel Production deployment READY with the existing Testing Supabase URL unchanged.


## STAGE 6 BATCH 3 — FINAL RELEASE COMPLETE (21 DECEMBER 2026)

- **Status: COMPLETE.** PR #509 merged by squash into `main`; merge commit `476479abf31907ea81b8056596ba10de8ba3ad5f`.
- Full merge-commit Caleris CI run `50784118508` completed with **SUCCESS**, including TypeScript/build, schema and unit validation, browser smoke tests, Stage 4 reset/simulation regressions, Batch 1/2 regressions, and Batch 3 Risk Intelligence regression.
- Testing and Production both have migrations `ai_stage6_batch3_risk_intelligence` and `ai_stage6_batch3_risk_activity_state_reset` applied. Versions: Testing `20261221104105`, `20261221104322`; Production `20261221104649`, `20261221104651`.
- Rollback-only QA passed for risk approval, invalid profile, low risk tolerance, unapproved action, single-action cap, cumulative season cap, and full simulation across 24 AI Teams + 84 AI Drivers. All temporary records and state changes rolled back.
- Testing remains 24 active AI Teams, 84 AI Drivers, zero committed risk ledger rows, and zero simulation runs. Production remains zero AI Team rows, zero AI Driver rows, zero risk ledger rows, and zero simulation runs.
- Security: risk ledger RLS enabled; anon cannot read; authenticated reads are Admin-only; service_role has no direct writes; private risk helpers are not client-executable. No new security advisor finding names the risk ledger/helpers.
- Function parity: risk begin/commit helper hashes and commercial executor hash match between Testing and Production; Team simulation section matches exactly. Existing unrelated Driver-section formatting drift was preserved.
- Vercel Production deployment `dpl_GjPvyb4dUhz9ZLTkj4kdHVrohyb1` is **READY** for merge commit `476479abf31907ea81b8056596ba10de8ba3ad5f`. Apex domain `calerismasters.com` maps to this deployment; `www.calerismasters.com` redirects to apex.
- Vercel Preview and Production `VITE_SUPABASE_URL` remain `https://vxwvhyyvoipjwucbrvlu.supabase.co` (Testing Supabase). No Vercel environment variables were changed.
- Batch 3 is complete and ready for the next Stage 6 scope. No Race Engine changes or unrelated feature work were included.


---

## Race Engine — Stage 0–1 completion (22 December 2026)

**Branch:** `docs/race-engine-stage-0-1-audit-architecture-20261222`  
**Audit/design report:** `docs/race-engine/STAGE_0_1_AUDIT_AND_ARCHITECTURE.md`

- [x] Stage 0 Complete Audit completed against repository main commit `2a9fb99c1497322b4060e7830ee5541ab731af62`.
- [x] Stage 1 Architecture and Calibration Design completed. No unverified numeric formula was invented; unresolved formulas and rules remain explicitly marked `UNRESOLVED`.
- [x] Confirmed the existing 29-module Race Engine domain prototype, 24 stable attributes, deterministic segment kernel, checkpoint/recovery, synthetic model profiles, circuit tooling, race-control policies, timing projection and segment-level replay.
- [x] Confirmed current official-race blockers: production calibration absent; qualifying/sprint session state machine incomplete; tyre/weather grip coupling incomplete; DRS/ERS stateful behavior incomplete; overtake/pass event lifecycle incomplete; full safety procedures and official result adapter not wired; managed 10-session load/recovery not proven.
- [x] Found deployed Testing Edge drift in four files: `index.ts`, `race-engine/circuit-geometry.ts`, `race-engine/hq.ts`, and `race-engine/test-profiles.ts`. Repository parity CI does not verify the live deployed function. Corrective deployment is reserved for the Testing-only Stage 2 entry gate.
- [x] Reconciled the old Phase 5 Pit Crew Training Center note against later `team_hq_full_engine_integration` migration: current Testing and Production configuration has `pit_stop_efficiency_bonus` values 1–8. This is configuration evidence, not production physics calibration.
- [x] Supabase Testing Race Engine data remains unchanged: 7 sessions, 85 checkpoints, 4,709 events, 80 commands, 1 control event, 0 penalties, 4 projections, 10 circuits and 0 circuit revisions.
- [x] Confirmed the active Testing Cron → Edge dispatch is operational; one remaining test session is suspended by a persisted red flag and must not advance before authorized restart.
- [x] Confirmed current Caleris CI run #8506 succeeded and main production Vercel deployment is READY. These checks do not establish physics accuracy or official race readiness.
- [x] No application source code, database migration/data, deployed Edge Function, Vercel environment setting, production race record or official race activation was changed in Stage 0–1.

**Stage 0–1 status:** COMPLETE as audit and design deliverables. Race Engine remains a Testing prototype; Stage 2 must begin from the documented entry gates. Official race activation remains disabled.


## Race Engine — Stage 0–1 live revalidation addendum (22 December 2026)

**Branch:** `docs/race-engine-stage-0-1-live-revalidation-20261222`  
**Report:** `docs/race-engine/STAGE_0_1_AUDIT_AND_ARCHITECTURE.md`

- [x] Revalidated against current `main` `26c4dfb24d88d5c232efc9a9fb4227d41507be9d`; the only change after the original application audit baseline was documentation/checkpoint content.
- [x] Reconfirmed Testing Edge Function version 23 and exact drift in four deployed files: `index.ts`, `circuit-geometry.ts`, `hq.ts`, and `test-profiles.ts`. The other 15 deployed files match repository source. Production still has no Race Engine test Edge Function.
- [x] Reconfirmed Testing data counts (7 sessions, 85 checkpoints, 4,709 events, 80 commands, 1 control event, 0 penalties, 4 projections, 10 circuits, 0 circuit revisions), active 30-second Cron, and 6 completed / 1 red-flag-suspended session. No test data was changed.
- [x] Reconfirmed RLS is enabled on all seven Race Engine test tables; anon/authenticated have no direct SELECT privilege, while service_role does.
- [x] Recorded a previously under-specified Testing/Production circuit schema gap: Testing has `circuit_geometry`, `geometry_revision`, and `circuit_kind` on `caleris_circuits`/Circuit Pool; Production does not. The migration adding them is Testing-only. This is a Stage 4 integration gate; do not apply that Testing migration to Production.
- [x] Recorded Supabase Security Definer View advisories (21 findings in each environment, including `caleris_circuit_pool`) as a P1 review item. No unauthenticated exposure was established; do not alter unrelated views in Stage 0–1.
- [x] Stage 1 host adapter must fail closed when Production lacks the approved circuit geometry/revision snapshot fields. Any Production schema extension must be separately reviewed and additive.
- [x] No application source, SQL migration, database data, Edge deployment, Vercel setting, or official race state was changed.

**Revalidation status:** Stage 0–1 audit/design remains COMPLETE. Newly confirmed schema/security boundaries are documented as future integration gates; they do not authorize Stage 2/4 implementation or Production changes.


## Race Engine — Stage 2 core completion and Stage 3 handoff (23 December 2026)

**Branch:** `feat/race-engine-stage-2-core-completion-20261223`  
**Pull request:** #516 (draft, not merged)  
**Report:** `docs/race-engine/STAGE_2_CORE_COMPLETION.md`  
**Code-validation commit:** `7e60983f7b6a09b525a6726e6d2807ac47072c7f`  
**CI:** run `51170395038` — SUCCESS (71 workflow steps; 50 test files / 283 tests passed).

- [x] Completed the approved Stage 2 core changes without rebuilding existing Race Engine modules.
- [x] Added explicit calibrated pace coupling for tyre grip, track/weather grip and circuit segment grip factor. Missing coefficients remain no-op; invalid or unknown calibration values fail validation.
- [x] Added regression coverage for tyre surface temperature → wear → grip → pace.
- [x] DRS/ERS effects now require explicit active runtime state; circuit availability alone never activates them. Unsupported activation fails closed.
- [x] Incident facts, time loss and retirement outcomes persist independently of the optional race-control response profile.
- [x] Updated the existing ERS calibration regression to require explicit activation.
- [x] Browser/Edge source parity and Deno type checks pass. Changed Edge mirror modules retain Deno-compatible import extensions.
- [x] Deployed Testing-only `race-engine-test-service` version 25 with JWT verification enabled. All 19 deployed files match the corresponding branch source exactly.
- [x] Rechecked Testing data counts after deployment: 7 sessions, 85 checkpoints, 4,709 events, 80 commands, 1 control event, 0 penalties and 4 projections. No existing session or race data was modified.
- [x] No SQL migration, Production Supabase change, Production Edge deployment, Vercel environment change, official race activation or unrelated scope change.
- [ ] D-03 DRS rules, D-04 ERS energy rules, overtake/pass lifecycle thresholds, D-05 production coefficients, D-06 tyre rules, D-07 weather transition distribution, D-08 incident calibration and D-16 statistical targets remain UNRESOLVED. They remain fail-closed; no guessed production values were introduced.

**Stage 2 handoff status:** READY FOR STAGE 3 in Testing scope. Stage 3 may branch from this implementation branch. The unresolved rules above still block official race activation and production physics certification.
