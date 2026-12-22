/**
 * AdSense is restricted to named, public editorial/reference pages.
 * Keep this allowlist exact: all game, panel, marketplace, competition and
 * authenticated workspaces remain ineligible by default.
 */
const ADSENSE_APPROVED_PUBLIC_PATHS = new Set([
  "/about-us",
  "/economy-guide",
  "/help-center",
  "/user-guide",
]);

export function isAdSenseEligiblePage(pathname: string, _isAuthenticated?: boolean): boolean {
  // Authentication does not change eligibility: approved public pages may
  // display ads to signed-in and signed-out visitors alike.
  const normalized = pathname.replace(/\/+$/, "") || "/";
  return ADSENSE_APPROVED_PUBLIC_PATHS.has(normalized);
}
