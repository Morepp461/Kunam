import { expect, test } from "@playwright/test";

test("all 50 vector decal presets create visible 3D projection layers on supported chassis surfaces", async ({ page }) => {
  await page.goto("/");
  const results = await page.evaluate(async () => {
    const harness = await import("/tests/e2e/team-livery-decals.harness.ts");
    return harness.inspectAllTeamLiveryDecals();
  });
  expect(results.catalogCount).toBe(50);
  expect(results.output).toHaveLength(200);
  expect(results.output.filter((item) => item.count === 0)).toEqual([]);
});
