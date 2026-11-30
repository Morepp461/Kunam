export type ReferralTier = "None" | "Bronze" | "Silver" | "Gold" | "Platinum";

export const REFERRAL_TIER_RULES = [
  { tier: "Bronze" as const, minimum: 1, maximum: 4, reward: 500_000 },
  { tier: "Silver" as const, minimum: 5, maximum: 9, reward: 1_000_000 },
  { tier: "Gold" as const, minimum: 10, maximum: 19, reward: 1_500_000 },
  { tier: "Platinum" as const, minimum: 20, maximum: Number.POSITIVE_INFINITY, reward: 2_000_000 },
];

export function getReferralTier(qualifiedCount: number): ReferralTier {
  if (!Number.isFinite(qualifiedCount) || qualifiedCount <= 0) return "None";
  return REFERRAL_TIER_RULES.find((rule) => qualifiedCount >= rule.minimum && qualifiedCount <= rule.maximum)?.tier ?? "None";
}

export function getReferralRewardForNextSuccess(existingQualifiedCount: number): number {
  const nextCount = Math.max(0, Math.floor(existingQualifiedCount)) + 1;
  return REFERRAL_TIER_RULES.find((rule) => nextCount >= rule.minimum && nextCount <= rule.maximum)?.reward ?? 500_000;
}

export function getNextReferralMilestone(qualifiedCount: number): { tier: string; target: number } | null {
  if (qualifiedCount >= 20) return null;
  const next = REFERRAL_TIER_RULES.find((rule) => qualifiedCount < rule.minimum);
  return next ? { tier: next.tier, target: next.minimum } : null;
}
