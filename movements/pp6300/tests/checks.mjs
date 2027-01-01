// Planted faults: a check that stops reporting these has stopped looking.
import assert from "node:assert/strict";
import { after, before, test } from "node:test";
import { mkdtempSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { checkClearances } from "../cad/engine.mjs";
import { shapeKey } from "../cad/model.mjs";
import { openPool } from "../cad/pool.mjs";
import { compose, inverse, still } from "../cad/pose.mjs";

const cylinder = (x, radius, zMin = 0) => ({
  op: "cylinder",
  x,
  y: 0,
  zMin,
  height: 1,
  radius,
  bore: 0,
});
const bar = {
  op: "prism",
  zMin: 0,
  height: 1,
  holes: [],
  outline: [
    [0, -0.2],
    [5, -0.2],
    [5, 0.2],
    [0, 0.2],
  ],
};

let pool, dir;
before(() => {
  pool = openPool({ size: 2 });
  dir = mkdtempSync(join(tmpdir(), "checks-"));
});
after(async () => {
  await pool.close();
  rmSync(dir, { recursive: true });
});

const build = (solid) =>
  pool.run({ kind: "build", solid, path: join(dir, shapeKey(solid)) });

async function clearances(solids, { samples = [], fits = [], at = {} } = {}) {
  const boxes = new Map();
  const parts = [];
  for (const [id, solid] of Object.entries(solids)) {
    const shape = shapeKey(solid);
    boxes.set(shape, (await build(solid)).box);
    parts.push({ id, shape, at: at[id] ?? still });
  }
  const { problems } = await checkClearances({
    parts,
    boxes,
    samples,
    fits,
    volume: (_, { a, b, rel }) =>
      pool.run({ kind: "overlap", a: join(dir, a), b: join(dir, b), rel }),
  });
  return problems;
}

const turned = (angle) => [
  0,
  0,
  Math.sin(angle / 2),
  Math.cos(angle / 2),
  0,
  0,
  0,
];

test("two parts in the same place are reported", async () => {
  const problems = await clearances({
    one: cylinder(0, 1),
    two: cylinder(1.5, 1),
  });
  assert.match(problems.join(), /one \/ two share .* at rest/);
});

test("touching faces are not interference", async () => {
  assert.deepEqual(
    await clearances({ one: cylinder(0, 1), two: cylinder(0, 1, 1) }),
    [],
  );
});

test("a hand that sweeps into a post is reported where it does", async () => {
  const solids = { bar, post: cylinder(0, 0.5) };
  const at = { post: [0, 0, 0, 1, 0, 4, 0] };
  const samples = [0.3, Math.PI / 2, 2.5].map((angle, i) => ({
    label: `state ${i}`,
    poses: { bar: turned(angle) },
  }));
  const problems = await clearances(solids, { at, samples });
  assert.equal(problems.length, 1);
  assert.match(problems[0], /bar \/ post share .* state 1/);
  assert.deepEqual(
    await clearances(solids, { at, samples: [samples[0], samples[2]] }),
    [],
  );
});

test("parts that move together are not compared anew", async () => {
  const problems = await clearances(
    { one: cylinder(0, 1), two: cylinder(3, 1) },
    {
      samples: [{ label: "x", poses: { one: turned(1), two: turned(1) } }],
    },
  );
  assert.deepEqual(problems, []);
});

test("fits need a reason, a pair that uses them, and hold their volume", async () => {
  const solids = { one: cylinder(0, 1), two: cylinder(1.5, 1) };
  const fit = { a: "one", b: "two", volume: 1, reason: "a press fit" };
  assert.deepEqual(await clearances(solids, { fits: [fit] }), []);
  assert.match(
    (await clearances(solids, { fits: [{ ...fit, reason: " " }] })).join(),
    /no reason/,
  );
  assert.match(
    (await clearances(solids, { fits: [{ ...fit, volume: 0.01 }] })).join(),
    /share/,
  );
  assert.match(
    (
      await clearances(
        { one: cylinder(0, 1), two: cylinder(5, 1) },
        { fits: [fit] },
      )
    ).join(),
    /never share/,
  );
  assert.match(
    (await clearances(solids, { fits: [{ ...fit, b: "gone" }] })).join(),
    /no part "gone"/,
  );
});

test("two bodies, loose pieces and an empty solid are reported", async () => {
  const fused = (x) => ({
    op: "fuse",
    items: [cylinder(0, 1), cylinder(x, 1)],
  });
  assert.deepEqual((await build(fused(2))).problems, []);
  assert.match((await build(fused(3))).problems.join(), /do not touch/);
  const split = { op: "cut", base: bar, tools: [cylinder(2.5, 0.5)] };
  assert.match((await build(split)).problems.join(), /2 bodies/);
  const nothing = {
    op: "cut",
    base: cylinder(0, 1),
    tools: [cylinder(0, 2)],
  };
  assert.match((await build(nothing)).problems.join(), /no volume/);
});

test("a pose and its inverse cancel", () => {
  const pose = compose(turned(1), [0, 0, 0, 1, 2, 3, 4]);
  compose(pose, inverse(pose)).forEach((v, i) =>
    assert.ok(Math.abs(v - still[i]) < 1e-12),
  );
});
