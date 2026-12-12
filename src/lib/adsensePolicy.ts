const ADSENSE_APPROVED_PUBLIC_PATHS = new Set([
  "/about-us",
  "/economy-guide",
  "/user-guide",
]);

export function isAdSenseEligiblePage(pathname: string, isAuthenticated: boolean): boolean {
  if (isAuthenticated) return false;
  const normalizedPath = pathname.replace(/\/+$/, "") || "/";
  return ADSENSE_APPROVED_PUBLIC_PATHS.has(normalizedPath);
}
