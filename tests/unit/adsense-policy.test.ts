import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";
import { isAdSenseEligiblePage } from "../../src/lib/adsensePolicy";

describe("AdSense page eligibility", () => {
  it("allows only approved public content pages", () => {
    expect(isAdSenseEligiblePage("/about-us", false)).toBe(true);
    expect(isAdSenseEligiblePage("/economy-guide", false)).toBe(true);
    expect(isAdSenseEligiblePage("/user-guide", false)).toBe(true);
  });

  it("does not allow ads on app, navigation, utility, or thin entry pages", () => {
    for (const path of [
      "/",
      "/help-center",
      "/dashboard",
      "/caleris-hub",
      "/driver-panel/quest",
      "/team-panel/quest",
      "/admin",
      "/login",
      "/privacy-policy",
      "/rules",
      "/not-a-real-page",
    ]) {
      expect(isAdSenseEligiblePage(path, false)).toBe(false);
    }
  });

  it("never allows AdSense on authenticated sessions", () => {
    for (const path of ["/about-us", "/economy-guide", "/user-guide"]) {
      expect(isAdSenseEligiblePage(path, true)).toBe(false);
    }
  });

  it("normalizes trailing slashes", () => {
    expect(isAdSenseEligiblePage("/about-us/", false)).toBe(true);
    expect(isAdSenseEligiblePage("/user-guide///", false)).toBe(true);
  });
});

describe("SPA route metadata source", () => {
  it("does not ship a homepage canonical or OG URL for every route", () => {
    const html = readFileSync(new URL("../../index.html", import.meta.url), "utf8");
    expect(html).not.toContain('rel="canonical"');
    expect(html).not.toContain('property="og:url"');
  });
});
