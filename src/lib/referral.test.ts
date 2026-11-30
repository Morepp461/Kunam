import { describe, expect, it } from "vitest";
import { getNextReferralMilestone, getReferralRewardForNextSuccess, getReferralTier } from "./referral";

describe("CALERIS referral tiers", () => {
  it("keeps lifetime tier thresholds exact", () => {
    expect(getReferralTier(0)).toBe("None");
    expect(getReferralTier(1)).toBe("Bronze");
    expect(getReferralTier(4)).toBe("Bronze");
    expect(getReferralTier(5)).toBe("Silver");
    expect(getReferralTier(9)).toBe("Silver");
    expect(getReferralTier(10)).toBe("Gold");
    expect(getReferralTier(19)).toBe("Gold");
    expect(getReferralTier(20)).toBe("Platinum");
    expect(getReferralTier(500)).toBe("Platinum");
  });

  it("applies the new tier reward to the referral that crosses the threshold", () => {
    expect(getReferralRewardForNextSuccess(0)).toBe(500_000);
    expect(getReferralRewardForNextSuccess(3)).toBe(500_000);
    expect(getReferralRewardForNextSuccess(4)).toBe(1_000_000);
    expect(getReferralRewardForNextSuccess(9)).toBe(1_500_000);
    expect(getReferralRewardForNextSuccess(19)).toBe(2_000_000);
    expect(getReferralRewardForNextSuccess(20)).toBe(2_000_000);
  });

  it("returns the next lifetime milestone", () => {
    expect(getNextReferralMilestone(0)).toEqual({ tier: "Bronze", target: 1 });
    expect(getNextReferralMilestone(4)).toEqual({ tier: "Silver", target: 5 });
    expect(getNextReferralMilestone(9)).toEqual({ tier: "Gold", target: 10 });
    expect(getNextReferralMilestone(19)).toEqual({ tier: "Platinum", target: 20 });
    expect(getNextReferralMilestone(20)).toBeNull();
  });
});
