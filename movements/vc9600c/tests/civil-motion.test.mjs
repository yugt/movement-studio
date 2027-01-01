// The civil module's moving parts must stay clear of each other over a day of the
// differential and over a correction stroke, posed by the module alone.
import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import { test } from "node:test";
import vm from "node:vm";
import { bake } from "../cad/lib.mjs";
import { limit } from "../cad/motion.mjs";
import { collisions, loadMeshes } from "../cad/section.mjs";

const root = resolve(import.meta.dirname, "..");
async function load() {
  const out = join(root, "elm-stuff/CivilMotion.js");
  execFileSync(
    "elm",
    ["make", "tests/CivilMotion.elm", "--optimize", `--output=${out}`],
    { cwd: root, stdio: ["ignore", "pipe", "inherit"] },
  );
  const sandbox = { console, setTimeout, clearTimeout };
  vm.runInNewContext(readFileSync(out, "utf8"), sandbox);
  return new Promise((done) =>
    sandbox.Elm.CivilMotion.init().ports.output.subscribe(done),
  );
}

async function meshes(data) {
  const out = mkdtempSync(join(tmpdir(), "civil-"));
  // Its own cache: a bake of a few parts forgets every other solid.
  const cache = join(root, "elm-stuff/civil-motion-cache");
  try {
    const parts = data.parts.map((p) => ({
      ...p,
      name: p.id,
      module: "Astro.Civil",
      group: "Astro.Civil",
      level: 0,
      color: 0,
    }));
    await bake({ parts, fits: [] }, { out, cache, log: () => {} });
    return loadMeshes(parts, cache);
  } finally {
    rmSync(out, { recursive: true, force: true });
  }
}

const data = await load();
const parts = await meshes(data);

// The pairs that collide over samples of {id: [angle, x, y]}.
const collide = (samples) =>
  collisions(
    parts,
    samples.map((sample, i) => ({
      label: String(i),
      poses: new Map(
        Object.entries(sample).map(([id, pose]) => [id, [...pose, 0, 0, ""]]),
      ),
    })),
    { limit },
  )
    .filter((found) => found.worst)
    .map(({ a, b }) => a + " x " + b);

test("a day of the motion work and differential stays clear", () => {
  assert.deepEqual(collide(data.day), []);
});

test("a correction stroke stays clear but for its listed contacts", () => {
  assert.deepEqual(collide(data.strokes), []);
});

test("a planet carried the wrong way is caught", () => {
  const wrong = data.day.map((s) => {
    const [angle, x, y] = s["astro.zone-planet"];
    return { ...s, "astro.zone-planet": [-angle, x, y] };
  });
  assert.ok(collide(wrong).length > 0);
});
