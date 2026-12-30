import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { test } from "node:test";
import { build } from "../tools/parts.mjs";

const { parts, bytes } = await build();
const source = JSON.parse(
  readFileSync(join(import.meta.dirname, "../public/data/watch.json")),
);
const byId = new Map(parts.map((p) => [p.id, p]));

function depths(id) {
  let low = Infinity,
    high = -Infinity;
  for (const { offset, positions } of byId.get(id).pieces) {
    const points = new Float32Array(bytes, offset, positions);
    for (let i = 2; i < points.length; i += 3) {
      low = Math.min(low, points[i]);
      high = Math.max(high, points[i]);
    }
  }
  return [low, high];
}

test("every packed part is shown once, with a unique name and number", () => {
  const moving = source.inst.map((p) => p.id);
  for (const id of moving) assert.ok(byId.has(id) || id === "static_D", id);
  // static_D becomes two lots, static_E three.
  assert.equal(parts.length, moving.length + 3);
  assert.equal(new Set(parts.map((p) => p.name)).size, parts.length);
  assert.deepEqual(
    parts.map((p) => p.number),
    parts.map((_, i) => i + 1),
  );
});

test("no triangle is lost when the merged lots are told apart", () => {
  const before = source.inst
    .flatMap((p) => p.prims)
    .reduce((n, q) => n + q.fine.m, 0);
  const after = parts
    .flatMap((p) => p.pieces)
    .reduce((n, q) => n + q.indices, 0);
  assert.equal(after, before);
});

test("the front faces -z and each lot lies on its own side", () => {
  assert.ok(depths("hand_minute")[1] < -17);
  assert.ok(depths("static_E_front")[1] < -16.9);
  assert.ok(depths("static_E_back")[0] > 16.9);
  assert.ok(depths("static_D_front")[1] < 0.01);
  assert.ok(depths("static_D_back")[0] > -0.01);
});

test("exploded levels follow the depth of the parts", () => {
  const middles = new Map();
  for (const { id, level } of parts) {
    if (id === "static_E") continue; // the case surrounds the rest
    const [low, high] = depths(id);
    if (!middles.has(level)) middles.set(level, []);
    middles.get(level).push((low + high) / 2);
  }
  const mean = (list) => list.reduce((a, b) => a + b) / list.length;
  const order = [...middles].sort(([a], [b]) => a - b).map(([, l]) => mean(l));
  assert.deepEqual(
    order,
    order.toSorted((a, b) => a - b),
  );
});

// The packer wipes some printed divisions for the page to redraw; the 52 weeks
// must come through from the model, on the right subdial as seen from the back.
test("the packed back dial carries its 52 week divisions", () => {
  const {
    side: [sx, sy],
  } = JSON.parse(
    readFileSync(new URL("../params.json", import.meta.url)),
  ).back_dial;
  const angles = [];
  for (const { offset, positions, indices } of byId.get("static_E_back")
    .pieces) {
    const points = new Float32Array(bytes, offset, positions);
    const corners = new Uint32Array(bytes, offset + positions * 4, indices);
    for (let i = 0; i < indices; i += 3) {
      const [x, y, z] = [0, 1, 2].map(
        (axis) =>
          (points[corners[i] * 3 + axis] +
            points[corners[i + 1] * 3 + axis] +
            points[corners[i + 2] * 3 + axis]) /
          3,
      );
      const radius = Math.hypot(x - sx, y - sy);
      // the printed face stands just above the dial plate at z 17.6
      if (z > 17.62 && z < 17.7 && radius > 9.85 && radius < 10.25)
        angles.push(((Math.atan2(x - sx, y - sy) * 180) / Math.PI + 363) % 360);
    }
  }
  angles.sort((a, b) => a - b);
  const marks = angles.filter((a, i) => !i || a - angles[i - 1] > 2.5);
  assert.equal(marks.length, 52);
});
