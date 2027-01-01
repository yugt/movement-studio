// The parts as Elm describes them, and their solids in a cache keyed by what
// shapes them: a part is rebuilt only when its own solid or the kernel changes,
// and equal solids are built once.
import { createHash } from "node:crypto";
import {
  existsSync,
  mkdirSync,
  readFileSync,
  readdirSync,
  rmSync,
  statSync,
  utimesSync,
} from "node:fs";
import { resolve } from "node:path";
import { canonicalJson } from "../../../shared/cad/canonical.mjs";
import { elmLoader } from "../../../shared/cad/elm.mjs";
import {
  kernelSource,
  verificationSource,
} from "../../../shared/cad/opencascade.mjs";

export const root = resolve(import.meta.dirname, "..");
export const digest = (data) => createHash("sha256").update(data).digest("hex");
export const source = (file) => readFileSync(resolve(root, file), "utf8");
export const loadElm = elmLoader(root);
export const cacheDir = resolve(root, "elm-stuff/cad-cache");

export const kernelKey = digest(
  kernelSource +
    verificationSource +
    source("cad/worker.mjs") +
    source("../../shared/cad/brep.mjs"),
);

export const shapeKey = (solid) =>
  digest(kernelKey + canonicalJson(solid)).slice(0, 32);

export const shapePath = (key) => resolve(cacheDir, key);

// Builds what the cache lacks and returns key -> { pieces, box, problems }.
export async function buildShapes(pool, solids, { force = false } = {}) {
  mkdirSync(cacheDir, { recursive: true });
  const entries = new Map();
  let built = 0;
  await Promise.all(
    [...solids].map(async ([key, solid]) => {
      const path = shapePath(key);
      if (!force && existsSync(path + ".json"))
        entries.set(key, JSON.parse(readFileSync(path + ".json", "utf8")));
      else {
        built++;
        entries.set(key, await pool.run({ kind: "build", solid, path }));
      }
    }),
  );
  prune(entries);
  return { entries, built };
}

// Solids of earlier designs stay for a week, in case an edit is undone.
function prune(entries) {
  const now = Date.now() / 1000;
  for (const key of entries.keys())
    for (const end of [".json", ".bin", ".brep"])
      utimesSync(shapePath(key) + end, now, now);
  for (const name of readdirSync(cacheDir)) {
    const path = resolve(cacheDir, name);
    if (statSync(path).mtimeMs / 1000 < now - 7 * 86400) rmSync(path);
  }
}

export function assertSound(parts, entries) {
  const seen = new Set();
  const problems = [];
  for (const part of parts) {
    if (!part.id || seen.has(part.id))
      problems.push(`Missing or repeated part id "${part.id}"`);
    seen.add(part.id);
    for (const problem of entries.get(part.shape).problems)
      problems.push(`${part.id}: ${problem}`);
  }
  if (problems.length) throw Error(problems.join("\n"));
}

// The export with each solid replaced by its key.
export async function describeParts() {
  // Copied out of the sandbox the Elm program ran in.
  const model = structuredClone(await loadElm("CadExport"));
  const solids = new Map();
  const parts = model.parts.map(({ solid, ...part }) => {
    const shape = shapeKey(solid);
    solids.set(shape, solid);
    return { ...part, shape };
  });
  return { parts, solids, levels: model.levels };
}
