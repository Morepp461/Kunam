# AdSense Readiness Remediation

## Approved placement scope

AdSense display inventory is restricted to public editorial/reference pages:
- `/about-us`
- `/economy-guide`
- `/help-center`
- `/user-guide`

The exact allowlist in `src/lib/adsensePolicy.ts` is the source of truth. Privacy Policy and Terms & Conditions remain crawlable reference/legal pages but are intentionally excluded from ad inventory. Every other route is ineligible by default. In particular, no AdSense code or unit may appear in:
- Main Event / competition routes
- Driver Center / Driver Panel routes
- Team Center / Team Panel routes
- FIA routes
- Dashboard, Admin, member workspaces, marketplace, account, and utility routes

Authentication does not affect ad eligibility on the four approved public pages: signed-in and signed-out visitors may both see AdSense there. All game, role, competition, dashboard, admin, and private routes remain excluded regardless of authentication state.

## Remediation completed in this change

1. Replaced broad/partial eligibility checks with an exact public-page allowlist.
2. Added regression tests for permitted pages, game/role route exclusions, trailing slashes, and signed-in/signed-out parity.
3. Expanded the Help Center with original task-focused troubleshooting topics and FAQs. The ad slot is separated from reference links and support actions.
4. Expanded public SEO prerender content for About Us, User Guide, Economy Guide, Help Center, and Official Rules.
5. Added dedicated prerender output for Privacy Policy and Terms & Conditions; these legal pages remain ad-free. The Official Rules route is currently unpublished in both Supabase environments, so it is excluded from ads, indexing, and the sitemap until FIA publishes the actual regulations. The `/main-event/regulation` placeholder is also noindex and omitted from sitemap/prerender for the same reason.
6. Kept the sitemap's public reference pages and existing legal routes aligned with the prerendered route set.
7. Did not change game features, economy, race engine, Supabase schema/data, or role workflows.

## ads.txt and crawler checks

- Root `public/ads.txt` contains the publisher record `google.com, pub-9534343314074858, DIRECT, f08c47fec0942fa0`, matching the AdSense client ID used by the site.
- `robots.txt` allows root crawling and does not disallow `/ads.txt` or Googlebot.
- Vercel confirms `calerismasters.com` and `www.calerismasters.com` are verified project domains; `www` is configured to redirect to the apex host with HTTP 308. Domain DNS configuration reports no conflicts or misconfiguration.
- The public HTTP response for `/ads.txt` (HTTP 200), apex HTTP-to-HTTPS redirect, and crawler fetch could not be independently observed through the available remote inspection surface. Confirm those three from a normal browser or Google AdSense's ads.txt status before pressing Request review. Google notes that ads.txt re-crawling can take days, and up to a month on low-traffic sites. <https://support.google.com/adsense/answer/7679060>

## Rewarded video Quest distinction

The Rewarded Ads Quest UI currently reads its board from `member_get_rewarded_ads_board` and displays readiness/progress. It does not itself invoke a Google rewarded-ad SDK or render a Google ad. Do not describe it as a working Google rewarded-ad integration until the actual provider flow, server-side completion callback, reward grant, opt-out behavior, and eligibility are verified.

Any Google rewarded inventory must be optional, skippable/dismissible, and must not block ordinary game use when skipped. Rewards must meet Google's non-transferable reward requirements and must not be direct monetary items. Validate whether the in-game reward can be transferred or exchanged before enabling Google rewarded ads.

## Release acceptance checklist

- [ ] CI typecheck, build, unit tests, browser tests, and SEO regression tests pass.
- [ ] Vercel preview is READY and the rendered public routes are inspected on mobile and desktop.
- [ ] Inspect page source / rendered HTML for substantive page-specific content before JavaScript runs.
- [ ] Verify AdSense script and units appear only on the approved public routes for both signed-out and signed-in visitors.
- [ ] Verify no AdSense script/unit appears on Main Event, Driver, Team, FIA, Dashboard, or Admin routes, whether signed in or signed out.
- [ ] Verify no ad placement overlaps navigation, links, buttons, video controls, or game interactions.
- [ ] Verify sitemap and robots.txt expose intended public pages and do not expose private routes. Confirm `/rules` and `/main-event/regulation` stay noindex and absent until their actual content is published.
- [ ] Inspect the live production deployment after merge before requesting another AdSense review.

## Important limitation

Passing repository tests and deployment checks does not guarantee AdSense approval. Google evaluates the live site, its content, traffic, and policy compliance at review time.
