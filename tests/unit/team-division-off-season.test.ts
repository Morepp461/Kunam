import { describe, expect, it } from "vitest";
import { readFileSync } from "node:fs";
import { resolve } from "node:path";

describe("Admin team division assignment season restriction", () => {
  const migration = readFileSync(
    resolve(process.cwd(), "supabase/migrations/20261201160000_team_division_off_season_only.sql"),
    "utf8"
  );

  it("allows the protected RPC only during an active season Off Season window", () => {
    expect(migration).toMatch(/s\.status\s*=\s*'active'/i);
    expect(migration).toMatch(/p\.period_type\s*=\s*'off_season'/i);
    expect(migration).toMatch(/timezone\('Asia\/Jakarta',\s*now\(\)\)/i);
    expect(migration).toMatch(/Penetapan divisi tim hanya dapat dilakukan selama Off Season/i);
  });

  it("keeps the RPC admin-only and validates team and division key", () => {
    expect(migration).toMatch(/public\.site_admins[\s\S]*auth\.uid\(\)/i);
    expect(migration).toMatch(/public\.teams where id=p_team_id/i);
    expect(migration).toMatch(/public\.license_season_divisions where division_key=p_division_key/i);
    expect(migration).toMatch(/grant execute on function public\.admin_set_team_division\(uuid,text\) to authenticated/i);
    expect(migration).toMatch(/from public,anon,service_role/i);
  });
});
