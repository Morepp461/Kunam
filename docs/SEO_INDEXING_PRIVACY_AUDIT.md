# CALERIS MASTERS SEO, Indexing, and Privacy Audit

## Canonical public host

- Canonical host: https://calerismasters.com
- www host: redirects to the apex host with HTTP 308.
- Vercel project: caleris_masters_newgen.

## Public indexable routes

These finalized public routes are included in both the sitemap and the prerender allowlist:

- /
- /about-us
- /main-event/global
- /main-event/caleris-premio
- /main-event/caleris-zwei
- /main-event/newsroom
- /main-event/hall-of-fame
- /economy-guide
- /user-guide
- /help-center

The public `/privacy-policy` and `/terms-and-conditions` routes remain in the sitemap and now receive dedicated prerendered legal content and route metadata. These legal pages are crawlable but intentionally excluded from AdSense inventory.

Privacy Policy and Terms and Conditions contain public legal information. They are not advertising landing pages and must remain ad-free.

## Private and non-indexable routes

Authenticated routes include dashboard, community, shop, assets marketplace, Caleris Hub, referrals, intelligence, financial centre, race check-in, transactions, support, admin, Driver panel, Team panel, FIA panel, Paddock Access, profile, account settings, and auth callback. Main Event circuit pool, job search, takeover, transfer market, and registration routes are access-controlled. The `/transfer-market` compatibility redirect is also excluded. Member profile and Digital ID routes are excluded from the indexable sitemap because they may contain member-specific information and/or depend on explicit publication settings.

These paths receive X-Robots-Tag noindex headers and private no-store cache headers. robots.txt excludes them from routine crawler discovery. These directives are defense-in-depth only; application authorization and Supabase RLS remain the actual security boundary.

## SEO implementation

- Vite build emits route-specific HTML snapshots for the fixed public routes with unique title, description, canonical URL, Open Graph metadata, Twitter metadata, visible semantic text, and JSON-LD. About Us, User Guide, Economy Guide, and Help Center prerender page-specific explanatory copy rather than generic two-paragraph placeholders. The `/rules` and `/main-event/regulation` routes remain noindex and are excluded from the sitemap and prerender output until their actual FIA-approved content is published.
- The React application continues to hydrate into the same root element for normal browser use.
- Organization and WebSite entities use CALERIS MASTERS as the primary public identity. Per-page WebPage and BreadcrumbList data is included where applicable.
- Sitemap contains the fixed public route list plus the two established public legal routes. The unpublished `/rules` placeholder is intentionally excluded. Dynamic member/team identifiers are intentionally not enumerated.
- robots.txt permits /assets/ because Vite serves JS/CSS and media from that directory. The application route /assets is excluded as an exact route without blocking /assets/ resources.
- llms.txt describes only public pages and explicitly states the privacy boundary.
- An IndexNow key file and submission script are included. A dedicated GitHub Actions workflow runs after pushes to main, waits until the production sitemap and key file are available, verifies the public key, and submits only sitemap URLs to IndexNow.

## External verification requiring account ownership

Google Search Console and Bing Webmaster Tools ownership cannot be established from repository code alone. A verified owner must add the domain property, complete DNS/HTML verification, submit https://calerismasters.com/sitemap.xml, and inspect representative public and private URLs. Do not claim indexing or webmaster verification until provider dashboards confirm it.

## Performance validation

The repository already includes Lighthouse CI configuration. Run the production build and Lighthouse against the deployed canonical host. Record field Core Web Vitals (LCP, INP, CLS) from Search Console or CrUX when data becomes available; Lighthouse lab scores are not field Core Web Vitals.

## Security validation checklist

- [ ] Anonymous requests to protected routes do not return protected member/admin data.
- [ ] Authenticated requests remain governed by existing role checks and Supabase RLS.
- [ ] No private routes appear in sitemap or llms.txt.
- [ ] Private route responses carry noindex and no-store headers.
- [ ] Static /assets/ JS/CSS resources remain crawl-accessible.
- [ ] Public route HTML contains unique metadata and public-only text before JavaScript execution.
- [ ] Production robots.txt, sitemap.xml, llms.txt, and IndexNow key file return HTTP 200.
- [ ] Google and Bing verification and sitemap submission are completed by an account owner.
