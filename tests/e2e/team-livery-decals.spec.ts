import { expect, test } from "@playwright/test";

test("all 50 vector decal presets create visible 3D projection layers on supported chassis surfaces", async ({ page }) => {
  await page.goto("/");
  const results = await page.evaluate(async () => {
    const [{ createTeamLiveryDecalLayers }, { TEAM_LIVERY_DECAL_CATALOG }, THREE] = await Promise.all([
      import("/src/lib/three-f1-car/teamLiveryDecalLayers.ts"),
      import("/src/lib/team-livery-decals.ts"),
      import("three"),
    ]);
    const root = new THREE.Group();
    const meshNames = ["sidepod_L", "sidepod_R", "monocoque_nosecone", "front_flap_main_L", "front_flap_main_R", "rear_wing_mainplane"];
    for (const name of meshNames) {
      const mesh = new THREE.Mesh(
        new THREE.BoxGeometry(1, 1, 1),
        new THREE.MeshBasicMaterial(),
      );
      mesh.name = name;
      root.add(mesh);
    }
    root.updateWorldMatrix(true, true);
    const surfaces = ["sidepod", "nose", "frontWing", "rearWing"] as const;
    const output: Array<{ id: string; surface: string; count: number }> = [];
    for (const preset of TEAM_LIVERY_DECAL_CATALOG) {
      for (const surface of surfaces) {
        const projection = createTeamLiveryDecalLayers(root, [{
          id: preset.id,
          color: "#e2c15a",
          scale: 1,
          rotation: 0,
          x: 50,
          y: 50,
          surface,
        }]);
        output.push({ id: preset.id, surface, count: projection.count });
        projection.dispose();
      }
    }
    return { catalogCount: TEAM_LIVERY_DECAL_CATALOG.length, output };
  });
  expect(results.catalogCount).toBe(50);
  expect(results.output).toHaveLength(200);
  expect(results.output.filter((item) => item.count === 0)).toEqual([]);
});
