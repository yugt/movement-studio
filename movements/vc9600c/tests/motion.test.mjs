// Every third state of the whole-watch motion check; `npm run check:motion` runs all.
import assert from "node:assert/strict";
import { test } from "node:test";
import { cache, check, report, watch } from "../cad/motion.mjs";
import { collisions, loadMeshes } from "../cad/section.mjs";

test("no two parts of the watch collide as it runs and is worked", async () => {
  const result = await check({ stride: 3 });
  assert.equal(result.collisions.length, 0, report(result));
});

test("two wheels set half a tooth out are caught", async () => {
  const data = await watch();
  const { x, y, teeth } = data.wheels.find((w) => w.id === "ratchet");
  const angle = Math.PI / teeth;
  const [c, s] = [Math.cos(angle), Math.sin(angle)];
  const ids = ["ratchet_wheel", "crown_idler"];
  const parts = data.parts.filter((p) => ids.includes(p.id));
  const meshes = loadMeshes(parts, cache);
  const turned = [angle, x - x * c + y * s, y - x * s - y * c, 0, 0, ""];
  const sample = { label: "planted", poses: new Map([[ids[0], turned]]) };
  assert.equal(collisions(meshes, [sample]).filter((f) => f.worst).length, 1);
});
