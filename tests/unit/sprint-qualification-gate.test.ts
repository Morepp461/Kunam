import { describe, expect, it } from "vitest";
import { readFileSync } from "node:fs";
import { resolve } from "node:path";

describe("official Sprint and Race Qualification prerequisite", () => {
  const migration = readFileSync(
    resolve(process.cwd(), "supabase/migrations/20261201150000_sprint_without_qualification_gate.sql"),
    "utf8"
  );

  it("requires confirmed Qualification only for Race sessions", () => {
    expect(migration).toMatch(/if\s+v_round\.session_type\s*=\s*'race'\s+then/i);
    expect(migration).toMatch(/q\.session_type\s*=\s*'qualification'\s+and\s+q\.status\s*=\s*'confirmed'/i);
    expect(migration).toMatch(/Qualification wajib dikonfirmasi sebelum hasil Race\./);
    expect(migration).not.toMatch(/hasil Sprint atau Race/i);
  });

  it("keeps the existing official scoring function as the sole confirmation path", () => {
    expect(migration).toMatch(/public\.fia_submit_race_classification_v2\(/);
    expect(migration).toMatch(/grant execute on function public\.fia_confirm_race_result_draft[\s\S]*to authenticated/i);
  });
});
