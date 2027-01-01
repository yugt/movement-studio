import assert from "node:assert/strict";
import { mkdtempSync, readdirSync, readFileSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { inflateSync } from "node:zlib";
import { test } from "node:test";
import { unpackMeshes } from "../../../shared/cad/mesh-pack.mjs";
import { bake, candidates } from "../cad/lib.mjs";

const disc = (x, radius, zMin = 0) => ({
  op: "cylinder",
  x,
  y: 0,
  zMin,
  radius,
  height: 1,
  bore: 0,
});
const part = (id, solid, group = "one") => ({
  id,
  name: id,
  module: "Base.Test",
  group,
  solid,
  level: 0,
  color: 0,
});

test("pairs are limited to boxes that share volume", () => {
  const box = (xMin, xMax) => ({
    xMin,
    xMax,
    yMin: 0,
    yMax: 1,
    zMin: 0,
    zMax: 1,
  });
  assert.deepEqual(candidates([box(0, 2), box(2, 3), box(1, 4)]), [
    [0, 2],
    [1, 2],
  ]);
});

test("bakes, reports every fault, honours fits and rebuilds only changes", async (t) => {
  const dir = mkdtempSync(join(tmpdir(), "vc9600c-"));
  t.after(() => rmSync(dir, { recursive: true }));
  const lines = [];
  const run = (data, only) =>
    bake(data, {
      out: join(dir, "public"),
      cache: join(dir, "cache"),
      only,
      workers: 2,
      log: (line) => lines.push(line),
    });
  const data = {
    layout: {},
    fits: [],
    parts: [
      part("a", disc(0, 2)),
      part("b", disc(1, 2)),
      part("two", { op: "fuse", items: [disc(10, 1), disc(20, 1)] }),
      part("apart", disc(5, 1), "two"),
    ],
  };
  const first = await run(data);
  assert.equal(first.parts.length, 4);
  assert.match(first.problems.join("\n"), /two.*2 separate solids/);
  assert.match(first.problems.join("\n"), /Overlap a .* x b /);
  assert.equal(first.problems.length, 2);

  data.parts.splice(2, 1);
  data.fits = [{ a: "b", b: "a", volume: 12, reason: "test" }];
  lines.length = 0;
  assert.deepEqual((await run(data)).problems, []);
  assert.match(lines[0], /0 to build/);

  const meta = JSON.parse(readFileSync(join(dir, "public/cad-nominal.json")));
  assert.ok(meta.hash);
  assert.equal(meta.parts[2].number, 3);
  const raw = unpackMeshes(
    new Uint8Array(
      inflateSync(readFileSync(join(dir, "public/cad-nominal.bin"))),
    ),
    meta.parts.flatMap((p) => p.pieces),
  );
  assert.ok(raw.byteLength > 0);

  const partial = await run(data, ["two"]);
  assert.deepEqual(
    partial.parts.map((p) => p.id),
    ["apart"],
  );
  assert.deepEqual(partial.problems, []);
});

test("finds a part buried in another, and passes one inside a ring", async (t) => {
  const dir = mkdtempSync(join(tmpdir(), "vc9600c-"));
  t.after(() => rmSync(dir, { recursive: true }));
  const parts = [
    part("block", { ...disc(0, 3), height: 3 }),
    part("buried", disc(0, 1, 1)),
    part("ring", { ...disc(0, 12), bore: 11 }),
    part("within", disc(6, 1)),
  ];
  const { problems } = await bake(
    { parts, fits: [] },
    { out: dir, cache: dir, log: () => {} },
  );
  assert.equal(problems.length, 1);
  assert.match(problems[0], /Overlap block .* x buried .*3\.14/);
});

test("an empty assembly builds", async (t) => {
  const dir = mkdtempSync(join(tmpdir(), "vc9600c-"));
  t.after(() => rmSync(dir, { recursive: true }));
  const result = await bake(
    { parts: [], fits: [] },
    { out: dir, cache: dir, log: () => {} },
  );
  assert.deepEqual(result.problems, []);
});

test("rebuilds a cached solid whose files are incomplete", async (t) => {
  const dir = mkdtempSync(join(tmpdir(), "vc9600c-"));
  t.after(() => rmSync(dir, { recursive: true }));
  const data = {
    parts: [part("a", disc(0, 3)), part("b", disc(5, 2.5))],
    fits: [],
  };
  const options = { out: dir, cache: dir, log: () => {} };
  const first = await bake(data, options);
  assert.equal(first.problems.length, 1);
  for (const file of readdirSync(dir))
    if (file.endsWith(".brep") || file === "pairs.json")
      rmSync(join(dir, file));
  assert.deepEqual((await bake(data, options)).problems, first.problems);
});
