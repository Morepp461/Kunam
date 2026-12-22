/**
 * AdSense is restricted to named, public editorial/reference pages.
 * Keep this allowlist exact: all game, panel, marketplace, competition and
 * authenticated workspaces remain ineligible by default.
 */
const ADSENSE_APPROVED_PUBLIC_PATHS = new Set([
  "/about-us",
  "/economy-guide",
  "/help-center",
  "/privacy-policy",
  "/rules",
  "/terms-and-conditions",
  "/user-guide",
]);

export function isAdSenseEligiblePage(pathname: string, isAuthenticated: boolean): boolean {
  if (isAuthenticated) return false;
  const normalized = pathname.replace(/\\/+$/, "") || "/";
  return ADSENSE_APPROVED_PUBLIC_PATHS.has(normalized);
}
