import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";
import { isAdSenseEligiblePage } from "../../src/lib/adsensePolicy";

describe("AdSense page eligibility", () => {
  it("allows only the approved public editorial and reference pages", () => {
    for (const path of [
      "/about-us",
      "/economy-guide",
      "/help-center",
      "/user-guide",
    ]) {
      expect(isAdSenseEligiblePage(path, false), path).toBe(true);
    }
  });

  it("never allows ads in the game, competition, role centres, or utility routes", () => {
    for (const path of [
      "/",
      "/main-event",
      "/main-event/global",
      "/main-event/caleris-premio",
      "/main-event/caleris-zwei",
      "/main-event/newsroom",
      "/driver-center",
      "/driver-panel",
      "/driver-panel/quest",
      "/team-center",
      "/team-panel",
      "/team-panel/quest",
      "/fia",
      "/fia-panel",
      "/dashboard",
      "/caleris-hub",
      "/admin",
      "/login",
      "/privacy-policy",
      "/terms-and-conditions",
      "/rules",
      "/not-a-real-page",
    ]) {
      expect(isAdSenseEligiblePage(path, false), path).toBe(false);
    }
  });

  it("allows authenticated visitors on approved public pages", () => {
    for (const path of [
      "/about-us",
      "/economy-guide",
      "/help-center",
      "/user-guide",
    ]) {
      expect(isAdSenseEligiblePage(path, true), path).toBe(true);
    }
  });

  it("keeps authenticated visitors excluded from game and private routes", () => {
    for (const path of [
      "/main-event",
      "/driver-center",
      "/team-center",
      "/fia",
      "/dashboard",
      "/admin",
    ]) {
      expect(isAdSenseEligiblePage(path, true), path).toBe(false);
    }
  });

  it("normalizes trailing slashes without broadening route access", () => {
    expect(isAdSenseEligiblePage("/about-us/", false)).toBe(true);
    expect(isAdSenseEligiblePage("/user-guide///", false)).toBe(true);
    expect(isAdSenseEligiblePage("/driver-panel/quest/", false)).toBe(false);
    expect(isAdSenseEligiblePage("/main-event/global/", false)).toBe(false);
  });
});

describe("SPA route metadata source", () => {
  it("does not ship a homepage canonical or OG URL for every route", () => {
    const html = readFileSync(new URL("../../index.html", import.meta.url), "utf8");
    expect(html).not.toContain('rel="canonical"');
    expect(html).not.toContain('property="og:url"');
    const seo = readFileSync(new URL("../../src/SeoManager.tsx", import.meta.url), "utf8");
    const prerender = readFileSync(new URL("../../scripts/prerender-public-seo.mjs", import.meta.url), "utf8");
    expect(seo).not.toContain('"/rules": {');
    expect(seo).not.toContain('"/main-event/regulation": {');
    expect(prerender).not.toContain('path: "/rules"');
    expect(prerender).not.toContain('path: "/main-event/regulation"');
    expect(prerender).not.toContain('["Official Rules", "/rules"]');
  });
});
