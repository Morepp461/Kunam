import { useEffect } from "react";
import { useLocation } from "react-router-dom";

type PageMetadata = { title: string; description: string };

const PUBLIC_PAGES: Record<string, PageMetadata> = {
  "/": {
    title: "CALERIS MASTERS | Motorsport Roleplay Championship",
    description: "CALERIS MASTERS is a community-driven motorsport roleplay platform for drivers, teams, race events, standings, careers and competition.",
  },
  "/about-us": {
    title: "About Us | CALERIS MASTERS",
    description: "Discover the story behind CALERIS MASTERS and VREEO.ID, the founding team, and the community-led motorsport roleplay project.",
  },
  "/main-event/global": {
    title: "Global Championship Overview | CALERIS MASTERS",
    description: "Explore the CALERIS MASTERS global championship overview, competition rankings, driver and team directories, and season statistics.",
  },
  "/main-event/caleris-premio": {
    title: "Caleris Premio Division | CALERIS MASTERS",
    description: "Explore the CALERIS MASTERS Premio division, including its competition calendar, race results, driver rankings, team standings and statistics.",
  },
  "/main-event/caleris-zwei": {
    title: "Caleris Zwei Division | CALERIS MASTERS",
    description: "Explore the CALERIS MASTERS Zwei division, including its competition calendar, race results, driver rankings, team standings and statistics.",
  },
  "/main-event/regulation": {
    title: "Competition Regulations | CALERIS MASTERS",
    description: "Visit the CALERIS MASTERS regulation hub for official sporting rules and competition regulations organised by season and division.",
  },
  "/main-event/newsroom": {
    title: "Caleris Newsroom | CALERIS MASTERS",
    description: "Read official CALERIS MASTERS announcements, published race results, paddock updates and public team stories.",
  },
  "/main-event/hall-of-fame": {
    title: "Hall of Fame | CALERIS MASTERS",
    description: "Explore CALERIS MASTERS champions, achievements, season winners and historical racing records.",
  },
  "/economy-guide": {
    title: "Economy Guide | CALERIS MASTERS",
    description: "Understand the CALERIS MASTERS in-game economy, wallets, race rewards, operating costs, wealth tax and team valuation.",
  },
  "/user-guide": {
    title: "User Guide | CALERIS MASTERS",
    description: "A practical guide to joining CALERIS MASTERS, setting up Paddock Access, using member features, quests, and getting support.",
  },
  "/help-center": {
    title: "Help Center | CALERIS MASTERS",
    description: "Find public help articles and guidance for using CALERIS MASTERS, understanding platform features, and getting support.",
  },
  "/privacy-policy": {
    title: "Privacy Policy | CALERIS MASTERS",
    description: "Learn how CALERIS MASTERS handles account information, public profiles, platform activity, cookies and third-party services.",
  },
  "/terms-and-conditions": {
    title: "Terms and Conditions | CALERIS MASTERS",
    description: "Review the terms for using CALERIS MASTERS, including accounts, membership, competition conduct and virtual assets.",
  },
  "/rules": {
    title: "Official Rules | CALERIS MASTERS",
    description: "Read the official rules and sporting regulations governing CALERIS MASTERS competitions.",
  },
};

const SITE_URL = "https://calerismasters.com";
const OG_IMAGE = SITE_URL + "/og/og-image.jpg?v=2";

function setMeta(attribute: "name" | "property", key: string, content: string) {
  let element = document.head.querySelector<HTMLMetaElement>(`meta[${attribute}="${key}"]`);
  if (!element) {
    element = document.createElement("meta");
    element.setAttribute(attribute, key);
    document.head.appendChild(element);
  }
  element.content = content;
}

export default function SeoManager() {
  const location = useLocation();

  useEffect(() => {
    const path = location.pathname.replace(/\/+$/, "") || "/";
    const page = PUBLIC_PAGES[path];
    const title = page?.title ?? "CALERIS MASTERS";
    const description = page?.description ?? "Official CALERIS MASTERS platform.";
    const canonical = SITE_URL + path;
    const robots = page
      ? "index,follow,max-image-preview:large,max-snippet:-1,max-video-preview:-1"
      : "noindex,nofollow";

    document.title = title;
    setMeta("name", "description", description);
    setMeta("name", "robots", robots);
    setMeta("property", "og:type", "website");
    setMeta("property", "og:site_name", "CALERIS MASTERS");
    setMeta("property", "og:title", title);
    setMeta("property", "og:description", description);
    setMeta("property", "og:url", canonical);
    setMeta("property", "og:image", OG_IMAGE);
    setMeta("name", "twitter:card", "summary_large_image");
    setMeta("name", "twitter:title", title);
    setMeta("name", "twitter:description", description);
    setMeta("name", "twitter:image", OG_IMAGE);

    let canonicalLink = document.head.querySelector<HTMLLinkElement>('link[rel="canonical"]');
    if (!canonicalLink) {
      canonicalLink = document.createElement("link");
      canonicalLink.rel = "canonical";
      document.head.appendChild(canonicalLink);
    }
    canonicalLink.href = canonical;

    let structuredData = document.getElementById("caleris-seo-jsonld");
    if (!structuredData) {
      structuredData = document.createElement("script");
      structuredData.id = "caleris-seo-jsonld";
      structuredData.setAttribute("type", "application/ld+json");
      document.head.appendChild(structuredData);
    }
    structuredData.textContent = JSON.stringify({
      "@context": "https://schema.org",
      "@type": path === "/" ? "WebSite" : "WebPage",
      name: title,
      description,
      url: canonical,
      isPartOf: { "@type": "WebSite", name: "CALERIS MASTERS", url: SITE_URL },
      ...(path === "/" ? { publisher: { "@type": "Organization", name: "CALERIS MASTERS", url: SITE_URL } } : {}),
    });
  }, [location.pathname]);

  return null;
}
