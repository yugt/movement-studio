// public/cad-nominal.{json,bin}: one mesh per distinct solid, and for every
// part which mesh it is and where it rests.
//   --ensure  do nothing if the bundle matches the model
//   --force   rebuild every solid
//   --step    also write dist/pp6300.step
import { existsSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { resolve } from "node:path";
import { deflateSync } from "node:zlib";
import { canonicalJson } from "../../../shared/cad/canonical.mjs";
import { packMeshes } from "../../../shared/cad/mesh-pack.mjs";
import {
  assertSound,
  buildShapes,
  describeParts,
  digest,
  kernelKey,
  root,
  shapePath,
  source,
} from "./model.mjs";
import { openPool } from "./pool.mjs";
import { movedBox } from "./pose.mjs";

const flags = new Set(process.argv.slice(2));
const base = resolve(root, "public/cad-nominal");
const started = performance.now();
const { parts, solids, levels } = await describeParts();
const hash = digest(
  kernelKey +
    source("cad/bake.mjs") +
    source("cad/model.mjs") +
    source("../../shared/cad/mesh-pack.mjs") +
    canonicalJson([parts, levels]),
);

function current() {
  if (!existsSync(base + ".json") || !existsSync(base + ".bin")) return false;
  const meta = JSON.parse(readFileSync(base + ".json", "utf8"));
  return (
    meta.hash === hash && meta.dataHash === digest(readFileSync(base + ".bin"))
  );
}

if (flags.has("--ensure") && current()) console.log("CAD up to date");
else await bake();
if (flags.has("--step")) await step();

async function bake() {
  const pool = openPool();
  let shapes;
  try {
    shapes = await buildShapes(pool, solids, { force: flags.has("--force") });
  } finally {
    await pool.close();
  }
  const { entries, built } = shapes;
  assertSound(parts, entries);

  const buffers = [];
  let offset = 0;
  const keys = [...new Set(parts.map((p) => p.shape))];
  const meshes = keys.map((key) => {
    buffers.push(readFileSync(shapePath(key) + ".bin"));
    const pieces = entries
      .get(key)
      .pieces.map(({ color, volume, positions, indices }) => {
        const piece = { offset, positions, indices, volume };
        if (color !== null) piece.color = color;
        offset += 4 * (positions + indices);
        return piece;
      });
    return { pieces };
  });
  const listed = parts.map(({ shape, level, ...part }, i) => {
    const box = movedBox(part.at, entries.get(shape).box);
    const middle = (box[2] + box[5]) / 2;
    return {
      ...part,
      number: i + 1,
      shape: keys.indexOf(shape),
      level: level ?? levels.filter((edge) => edge <= middle).length - 3,
      bounds: [box.slice(0, 3), box.slice(3)].map((v) =>
        v.map((x) => +x.toFixed(4)),
      ),
    };
  });
  // Pieces carry their part's colour unless painted.
  for (const part of listed)
    for (const piece of meshes[part.shape].pieces) piece.color ??= part.color;

  const raw = new Uint8Array(Buffer.concat(buffers)).buffer;
  const data = deflateSync(
    packMeshes(
      raw,
      meshes.flatMap((m) => m.pieces),
    ),
    { level: 6 },
  );
  mkdirSync(resolve(root, "public"), { recursive: true });
  writeFileSync(base + ".bin", data);
  const json = JSON.stringify({
    hash,
    size: data.length,
    dataHash: digest(data),
    shapes: meshes,
    parts: listed,
  });
  writeFileSync(base + ".json", json);
  console.log(
    `${parts.length} parts, ${keys.length} solids (${built} built) · ` +
      `${(data.length / 1024).toFixed(0)} KiB meshes, ${(json.length / 1024).toFixed(0)} KiB list · ` +
      `${((performance.now() - started) / 1000).toFixed(1)} s`,
  );
}

async function step() {
  const { default: initOC } = await import("replicad-opencascadejs");
  const { exportStep } = await import("../../../shared/cad/kernel.mjs");
  const { load, location } = await import("./worker.mjs");
  const oc = await initOC();
  const placed = parts.flatMap((part) =>
    load(oc, shapePath(part.shape)).map(({ shape }) =>
      shape.Moved(location(oc, part.at), false),
    ),
  );
  mkdirSync(resolve(root, "dist"), { recursive: true });
  writeFileSync(resolve(root, "dist/pp6300.step"), exportStep(oc, placed));
}
