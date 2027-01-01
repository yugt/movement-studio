// Builds solids and measures shared volume; results travel through the cache directory.
import { parentPort, workerData } from "node:worker_threads";
import { readFileSync, renameSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import initOC from "replicad-opencascadejs";
import { readBrep, writeBrep } from "../../../shared/cad/brep.mjs";
import {
  boundingBox,
  buildSolid,
  measureVolume,
  tessellateShape,
  threaded,
} from "../../../shared/cad/kernel.mjs";
import { intersection } from "../../../shared/cad/verification.mjs";
import { mayOverlap, prepare } from "./near.mjs";

const { cache } = workerData;
const oc = await initOC();
const shapes = new Map();
const meshes = new Map();

function write(name, data) {
  const file = join(cache, name);
  writeFileSync(file + ".tmp" + process.pid, data);
  renameSync(file + ".tmp" + process.pid, file);
}

function solidCount(shape) {
  const explorer = new oc.TopExp_Explorer(
    shape,
    oc.TopAbs_ShapeEnum.TopAbs_SOLID,
  );
  let count = 0;
  for (; explorer.More(); explorer.Next()) count++;
  explorer.delete();
  return count;
}

function build({ key, solid }) {
  const shape = buildSolid(oc, solid);
  const box = boundingBox(oc, shape);
  const volume = measureVolume(oc, shape);
  const solids = solidCount(shape);
  const analyzer = new oc.BRepCheck_Analyzer(shape);
  const error = !analyzer.IsValid()
    ? "invalid shape"
    : !(volume > 0)
      ? "no volume (inside out or empty)"
      : solids !== 1
        ? solids + " separate solids"
        : null;
  analyzer.delete();
  write(key + ".brep", writeBrep(oc, shape));
  const { positions, indices } = tessellateShape(oc, shape, {
    linear: 0.008,
    angular: 0.3,
    coarseThreads: threaded(solid),
  });
  write(
    key + ".mesh",
    Buffer.concat([Buffer.from(positions.buffer), Buffer.from(indices.buffer)]),
  );
  const result = {
    box,
    volume,
    error,
    positions: positions.length,
    indices: indices.length,
  };
  write(key + ".json", JSON.stringify(result));
  shape.delete();
  return result;
}

// Most recently used entries, so that a part met by many is read once.
function recent(map, key, read, drop) {
  let value = map.get(key);
  if (value) map.delete(key);
  else value = read();
  map.set(key, value);
  if (map.size > 200) {
    const [oldest, old] = map.entries().next().value;
    map.delete(oldest);
    drop?.(old);
  }
  return value;
}

const load = (key) =>
  recent(
    shapes,
    key,
    () => readBrep(oc, readFileSync(join(cache, key + ".brep"))),
    (shape) => shape.delete(),
  );

const mesh = (key) =>
  recent(meshes, key, () => {
    const { box, positions, indices } = JSON.parse(
      readFileSync(join(cache, key + ".json"), "utf8"),
    );
    const data = readFileSync(join(cache, key + ".mesh"));
    const copy = data.buffer.slice(
      data.byteOffset,
      data.byteOffset + data.length,
    );
    return prepare({
      box,
      positions: new Float32Array(copy, 0, positions),
      indices: new Uint32Array(copy, 4 * positions, indices),
    });
  });

function pair({ a, b }) {
  const [first, second] = [mesh(a), mesh(b)];
  return mayOverlap(first, second, first.box, second.box)
    ? intersection(oc, load(a), load(b))
    : 0;
}

const run = { build, pair };

parentPort.on("message", (job) => {
  try {
    parentPort.postMessage({ value: run[job.type](job) });
  } catch (error) {
    parentPort.postMessage({
      error: String(error?.message ?? "Open CASCADE error " + error),
    });
  }
});
parentPort.postMessage({ ready: true });
