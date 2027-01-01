// The two things that need Open CASCADE: building a part into its cache entry,
// and the volume two placed parts share.
import { readFileSync, renameSync, writeFileSync } from "node:fs";
import { parentPort } from "node:worker_threads";
import initOC from "replicad-opencascadejs";
import { readBrep, writeBrep } from "../../../shared/cad/brep.mjs";
import {
  boundingBox,
  buildSolid,
  measureVolume,
  tessellateShape,
  threaded,
} from "../../../shared/cad/kernel.mjs";
import {
  describe,
  distance,
  interference,
} from "../../../shared/cad/verification.mjs";

const TOUCHING = 1e-4;

// Paint and top-level fusions give separately coloured pieces of one part.
function split(spec, color = null, pieces = []) {
  if (spec.op === "paint") return split(spec.solid, spec.color, pieces);
  if (spec.op === "fuse") {
    for (const item of spec.items) split(item, color, pieces);
    return pieces;
  }
  if (spec.op === "transform" && ["paint", "fuse"].includes(spec.solid.op)) {
    const wrap = (solid) => ({ ...spec, solid });
    if (spec.solid.op === "paint")
      return split(wrap(spec.solid.solid), spec.solid.color, pieces);
    for (const item of spec.solid.items) split(wrap(item), color, pieces);
    return pieces;
  }
  pieces.push({ spec, color });
  return pieces;
}

function bodies(oc, shape) {
  const found = new oc.TopExp_Explorer(shape, oc.TopAbs_ShapeEnum.TopAbs_SOLID);
  let count = 0;
  for (; found.More(); found.Next()) count++;
  found.delete();
  return count;
}

// Every piece must reach every other through pieces that touch.
function connected(oc, shapes) {
  const reached = new Set([0]);
  for (const i of reached)
    shapes.forEach((shape, j) => {
      if (!reached.has(j) && distance(oc, shapes[i], shape) < TOUCHING)
        reached.add(j);
    });
  return reached.size === shapes.length;
}

function build(oc, { solid, path }) {
  const pieces = [],
    meshes = [],
    breps = [],
    shapes = [],
    problems = [];
  const box = [Infinity, Infinity, Infinity, -Infinity, -Infinity, -Infinity];
  for (const { spec, color } of split(solid)) {
    try {
      const shape = buildSolid(oc, spec);
      const volume = measureVolume(oc, shape);
      if (!new oc.BRepCheck_Analyzer(shape).IsValid())
        problems.push("not valid");
      if (!(volume > 1e-9)) {
        problems.push("no volume");
        continue;
      }
      const count = bodies(oc, shape);
      if (count !== 1) problems.push(`${count} bodies in one piece`);
      const brep = Buffer.from(writeBrep(oc, shape, "/out.brep"));
      const bounds = boundingBox(oc, shape);
      ["x", "y", "z"].forEach((axis, i) => {
        box[i] = Math.min(box[i], bounds[axis + "Min"]);
        box[i + 3] = Math.max(box[i + 3], bounds[axis + "Max"]);
      });
      const { positions, indices } = tessellateShape(oc, shape, {
        coarseThreads: threaded(spec),
        linear: 0.008,
        angular: 0.25,
      });
      if (!indices.length || !positions.every(Number.isFinite))
        problems.push("empty mesh");
      shapes.push(shape);
      breps.push(brep);
      meshes.push(Buffer.from(positions.buffer), Buffer.from(indices.buffer));
      pieces.push({
        color,
        volume,
        bytes: brep.length,
        positions: positions.length,
        indices: indices.length,
      });
    } catch (error) {
      problems.push(`cannot be built (${error.message ?? error})`);
    }
  }
  if (!problems.length && !connected(oc, shapes))
    problems.push("pieces that do not touch");
  for (const shape of shapes) shape.delete();
  const entry = { pieces, box, problems };
  writeFileSync(path + ".bin", Buffer.concat(meshes));
  writeFileSync(path + ".brep", Buffer.concat(breps));
  // Moved into place last: its presence marks the entry as complete.
  writeFileSync(path + ".tmp", JSON.stringify(entry));
  renameSync(path + ".tmp", path + ".json");
  return entry;
}

const loaded = new Map();
export function load(oc, path) {
  if (!loaded.has(path)) {
    const data = readFileSync(path + ".brep");
    let at = 0;
    const shapes = JSON.parse(readFileSync(path + ".json")).pieces.map((p) =>
      readBrep(oc, data.subarray(at, (at += p.bytes)), "/in.brep"),
    );
    loaded.set(path, describe(oc, shapes));
  }
  return loaded.get(path);
}

export function location(oc, [qx, qy, qz, qw, x, y, z]) {
  const move = new oc.gp_Trsf();
  const s = Math.hypot(qx, qy, qz);
  if (s > 1e-12)
    move.SetRotation(
      new oc.gp_Ax1(
        new oc.gp_Pnt(0, 0, 0),
        new oc.gp_Dir(qx / s, qy / s, qz / s),
      ),
      2 * Math.atan2(s, qw),
    );
  move.SetTranslationPart(new oc.gp_Vec(x, y, z));
  return new oc.TopLoc_Location(move);
}

// `rel` places b in the frame of a.
function overlap(oc, { a, b, rel }) {
  const where = location(oc, rel);
  const shapes = load(oc, b).map(({ shape }) => shape.Moved(where, false));
  try {
    return interference(oc, load(oc, a), describe(oc, shapes)).volume;
  } finally {
    for (const shape of shapes) shape.delete();
    where.delete();
  }
}

// The least distance between the pieces of a and of b, placed by `rel`.
function nearest(oc, { a, b, rel }) {
  const where = location(oc, rel);
  const shapes = load(oc, b).map(({ shape }) => shape.Moved(where, false));
  try {
    let gap = Infinity;
    for (const one of load(oc, a))
      for (const other of shapes)
        gap = Math.min(gap, distance(oc, one.shape, other));
    return gap;
  } finally {
    for (const shape of shapes) shape.delete();
    where.delete();
  }
}

if (parentPort) {
  const ready = initOC();
  parentPort.on("message", async (job) => {
    try {
      const oc = await ready;
      const task = { build, overlap, gap: nearest }[job.kind];
      const result = task(oc, job);
      parentPort.postMessage({ result });
    } catch (error) {
      parentPort.postMessage({ error: `${job.path ?? job.a}: ${error}` });
    }
  });
}
