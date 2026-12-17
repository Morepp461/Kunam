import { mkdir, readFile, writeFile } from "node:fs/promises";
import { dirname, join } from "node:path";

const dist = join(process.cwd(), "dist");
const template = await readFile(join(dist, "index.html"), "utf8");
const site = "https://calerismasters.com";
const pages = [
  { path: "/", title: "CALERIS MASTERS | Motorsport Roleplay Championship", description: "CALERIS MASTERS is a community-driven motorsport roleplay platform for drivers, teams, race events, standings, careers and competition.", heading: "CALERIS MASTERS", paragraphs: ["A community-driven motorsport roleplay championship where drivers build careers, teams develop their organizations, and members take part in organized competition.", "Explore public championship information, division overviews, regulations, published news, historical achievements, and guides to the platform."], links: [["Global Championship", "/main-event/global"], ["Caleris Premio", "/main-event/caleris-premio"], ["Caleris Zwei", "/main-event/caleris-zwei"], ["Official Rules", "/rules"]] },
  { path: "/about-us", title: "About Us | CALERIS MASTERS", description: "Discover the story behind CALERIS MASTERS and VREEO.ID, the founding team, and the community-led motorsport roleplay project.", heading: "About CALERIS MASTERS", paragraphs: ["CALERIS MASTERS is a community-led motorsport roleplay project focused on driver careers, team management, championship competition, and an active motorsport community.", "The platform brings competition information, member progression, team operations, and community experiences together in one motorsport environment."], links: [["Global Championship", "/main-event/global"], ["User Guide", "/user-guide"]] },
  { path: "/main-event/global", title: "Global Championship Overview | CALERIS MASTERS", description: "Explore the CALERIS MASTERS global championship overview, competition rankings, driver and team directories, and season statistics.", heading: "Global Championship", paragraphs: ["The global championship overview brings together public competition information, driver and team rankings, season context, and published statistics.", "Current standings and results are dynamic. Consult the live championship page for the latest officially published information."], links: [["Caleris Premio", "/main-event/caleris-premio"], ["Caleris Zwei", "/main-event/caleris-zwei"], ["Hall of Fame", "/main-event/hall-of-fame"]] },
  { path: "/main-event/caleris-premio", title: "Caleris Premio Division | CALERIS MASTERS", description: "Explore the CALERIS MASTERS Premio division, including its competition calendar, race results, driver rankings, team standings and statistics.", heading: "Caleris Premio", paragraphs: ["Caleris Premio is a public championship division within CALERIS MASTERS. Its page presents division competition information, driver and team standings, schedules, and published results.", "Standings and event information may change as official data is published. Use the live division page as the current source."], links: [["Global Championship", "/main-event/global"], ["Caleris Zwei", "/main-event/caleris-zwei"]] },
  { path: "/main-event/caleris-zwei", title: "Caleris Zwei Division | CALERIS MASTERS", description: "Explore the CALERIS MASTERS Zwei division, including its competition calendar, race results, driver rankings, team standings and statistics.", heading: "Caleris Zwei", paragraphs: ["Caleris Zwei is a public championship division within CALERIS MASTERS. Its page presents division competition information, driver and team standings, schedules, and published results.", "Standings and event information may change as official data is published. Use the live division page as the current source."], links: [["Global Championship", "/main-event/global"], ["Caleris Premio", "/main-event/caleris-premio"]] },
  { path: "/main-event/regulation", title: "Competition Regulations | CALERIS MASTERS", description: "Visit the CALERIS MASTERS regulation hub for official sporting rules and competition regulations organised by season and division.", heading: "Competition Regulations", paragraphs: ["The regulation hub provides public sporting rules and competition regulations for CALERIS MASTERS.", "Always refer to the latest published regulation for the applicable season and division."], links: [["Official Rules", "/rules"], ["Global Championship", "/main-event/global"]] },
  { path: "/main-event/newsroom", title: "Caleris Newsroom | CALERIS MASTERS", description: "Read official CALERIS MASTERS announcements, published race results, paddock updates and public team stories.", heading: "CALERIS MASTERS Newsroom", paragraphs: ["The newsroom publishes official platform announcements, race and paddock updates, and public stories.", "Only published items are intended as public information. Unpublished drafts and internal administration content are not public."], links: [["Global Championship", "/main-event/global"], ["Hall of Fame", "/main-event/hall-of-fame"]] },
  { path: "/main-event/hall-of-fame", title: "Hall of Fame | CALERIS MASTERS", description: "Explore CALERIS MASTERS champions, achievements, season winners and historical racing records.", heading: "Hall of Fame", paragraphs: ["The Hall of Fame highlights published championship winners, achievements, and historical CALERIS MASTERS records.", "Historical records are based on officially published competition data."], links: [["Global Championship", "/main-event/global"], ["Newsroom", "/main-event/newsroom"]] },
  { path: "/economy-guide", title: "Economy Guide | CALERIS MASTERS", description: "Understand the CALERIS MASTERS in-game economy, wallets, race rewards, operating costs, wealth tax and team valuation.", heading: "In-game Economy Guide", paragraphs: ["This guide explains the virtual economy used by CALERIS MASTERS, including game balances, rewards, operating costs, and team valuation concepts.", "All balances, rewards, costs, and valuations described by the platform are game systems. They are not real-world cash, financial accounts, or investment products."], links: [["User Guide", "/user-guide"], ["Official Rules", "/rules"]] },
  { path: "/user-guide", title: "User Guide | CALERIS MASTERS", description: "A practical guide to joining CALERIS MASTERS, setting up Paddock Access, using member features, quests, and getting support.", heading: "User Guide", paragraphs: ["The User Guide explains how to join CALERIS MASTERS, complete Paddock Access, navigate platform features, and understand member workflows.", "Some features require an authenticated account, an approved membership, or a specific platform role. Public documentation does not grant access to those features."], links: [["About Us", "/about-us"], ["Help Center", "/help-center"], ["Official Rules", "/rules"]] },
  { path: "/help-center", title: "Help Center | CALERIS MASTERS", description: "Find public help articles and guidance for using CALERIS MASTERS, understanding platform features, and getting support.", heading: "Help Center", paragraphs: ["The Help Center provides general guidance for using CALERIS MASTERS and understanding public platform features.", "Account-specific support and member services may require signing in. Do not share passwords, authentication codes, or private account information in public channels."], links: [["User Guide", "/user-guide"], ["About Us", "/about-us"]] },
  { path: "/rules", title: "Official Rules | CALERIS MASTERS", description: "Read the official rules and sporting regulations governing CALERIS MASTERS competitions.", heading: "Official Rules", paragraphs: ["The official rules describe the standards and competition conduct applicable to CALERIS MASTERS.", "The latest published rules and competition regulations on the website take precedence over summaries or third-party descriptions."], links: [["Competition Regulations", "/main-event/regulation"], ["User Guide", "/user-guide"]] }
];

function escapeHtml(value) {
  const entities = { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" };
  return String(value).replace(/[&<>"']/g, (char) => entities[char]);
}
function makeJsonLd(page) {
  const url = site + (page.path === "/" ? "/" : page.path);
  const graph = [
    { "@type": "Organization", "@id": site + "/#organization", name: "CALERIS MASTERS", url: site + "/", description: "Community-driven motorsport roleplay championship." },
    { "@type": "WebSite", "@id": site + "/#website", name: "CALERIS MASTERS", url: site + "/", publisher: { "@id": site + "/#organization" }, inLanguage: ["id", "en"] },
    { "@type": "WebPage", "@id": url + "#webpage", name: page.title, description: page.description, url, isPartOf: { "@id": site + "/#website" }, about: { "@id": site + "/#organization" }, inLanguage: "en" }
  ];
  if (page.path !== "/") graph.push({ "@type": "BreadcrumbList", itemListElement: [{ "@type": "ListItem", position: 1, name: "Home", item: site + "/" }, { "@type": "ListItem", position: 2, name: page.heading, item: url }] });
  return JSON.stringify({ "@context": "https://schema.org", "@graph": graph }).replace(/</g, "\\u003c");
}
function render(page) {
  const canonical = site + (page.path === "/" ? "/" : page.path);
  let html = template;
  html = html.replace(/<title>[\s\S]*?<\/title>/i, "");
  html = html.replace(/<meta\s+name=["']description["'][^>]*>/i, "");
  html = html.replace(/<meta\s+name=["']robots["'][^>]*>/i, "");
  html = html.replace(/<meta\s+property=["']og:(?:type|site_name|title|description|url)["'][^>]*>/gi, "");
  html = html.replace(/<meta\s+name=["']twitter:(?:card|title|description)["'][^>]*>/gi, "");
  html = html.replace(/<link\s+rel=["']canonical["'][^>]*>/i, "");
  const tags = [
    '<title>' + escapeHtml(page.title) + '</title>',
    '<meta name="description" content="' + escapeHtml(page.description) + '">',
    '<meta name="robots" content="index,follow,max-image-preview:large,max-snippet:-1,max-video-preview:-1">',
    '<link rel="canonical" href="' + canonical + '">',
    '<meta property="og:type" content="website"><meta property="og:site_name" content="CALERIS MASTERS"><meta property="og:title" content="' + escapeHtml(page.title) + '"><meta property="og:description" content="' + escapeHtml(page.description) + '"><meta property="og:url" content="' + canonical + '">',
    '<meta name="twitter:card" content="summary_large_image"><meta name="twitter:title" content="' + escapeHtml(page.title) + '"><meta name="twitter:description" content="' + escapeHtml(page.description) + '">',
    '<script type="application/ld+json">' + makeJsonLd(page) + '</script>'
  ].join("\n");
  html = html.replace(/<head>/i, "<head>\n" + tags + "\n");
  const body = '<main id="public-seo-content" class="public-seo-content" aria-label="' + escapeHtml(page.heading) + '"><nav aria-label="Breadcrumb"><a href="/">Home</a>' + (page.path === "/" ? "" : " / <span>" + escapeHtml(page.heading) + "</span>") + '</nav><article><h1>' + escapeHtml(page.heading) + '</h1>' + page.paragraphs.map((p) => "<p>" + escapeHtml(p) + "</p>").join("") + '<nav aria-label="Related public pages"><h2>Explore CALERIS MASTERS</h2><ul>' + page.links.map((entry) => '<li><a href="' + entry[1] + '">' + escapeHtml(entry[0]) + "</a></li>").join("") + "</ul></nav></article></main>";
  html = html.replace('<div id="root"></div>', '<div id="root">' + body + "</div>");
  return html;
}
for (const page of pages) {
  const relative = page.path === "/" ? "index.html" : join(page.path.slice(1), "index.html");
  const output = join(dist, relative);
  await mkdir(dirname(output), { recursive: true });
  await writeFile(output, render(page), "utf8");
}
console.log("Prerendered " + pages.length + " public SEO pages; private and member-specific routes were excluded.");
