import assert from "node:assert/strict";
import { test } from "node:test";
import { mkdtempSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { loadElm, shapeKey } from "../cad/model.mjs";
import { openPool } from "../cad/pool.mjs";

test("every Kit shape is a valid solid in one body", async (t) => {
  const samples = await loadElm("KitExport");
  const dir = mkdtempSync(join(tmpdir(), "kit-"));
  const pool = openPool();
  t.after(async () => {
    await pool.close();
    rmSync(dir, { recursive: true });
  });
  const problems = await Promise.all(
    Object.entries(samples).map(async ([name, solid]) => {
      const entry = await pool.run({
        kind: "build",
        solid,
        path: join(dir, shapeKey(solid)),
      });
      return entry.problems.map((problem) => `${name}: ${problem}`);
    }),
  );
  assert.deepEqual(problems.flat(), []);
});
