// The exact-solid checks: every solid valid and in one body, no two parts
// sharing volume beyond their declared fits, at rest or at any state of any
// study. Results are remembered in elm-stuff/ until a solid, its placement or
// the checking code changes.
//   --force   rebuild and recompare everything
//   --exact   intersect every pair, even those the meshes prove apart
import { existsSync, readFileSync, writeFileSync } from "node:fs";
import { resolve } from "node:path";
import { checkClearances } from "./engine.mjs";
import {
  assertSound,
  buildShapes,
  digest,
  describeParts,
  kernelKey,
  loadElm,
  root,
  shapePath,
  source,
} from "./model.mjs";
import { provedApart, readSurface } from "./near.mjs";
import { openPool } from "./pool.mjs";
import { checkSupport } from "./support.mjs";

const exact = process.argv.includes("--exact");
const force = process.argv.includes("--force");
const memory = resolve(root, "elm-stuff/cad-check.json");
const saved = existsSync(memory)
  ? JSON.parse(readFileSync(memory, "utf8"))
  : {};
const known = new Map(
  !force && saved.kernel === kernelKey ? saved.volumes : [],
);
// Pairs the meshes prove apart, remembered until that proof changes.
const nearKey = kernelKey + digest(source("cad/near.mjs"));
const clear = new Set(!force && saved.near === nearKey ? saved.clear : []);

const clock = () => performance.now();
const seconds = (from) => ((clock() - from) / 1000).toFixed(1) + " s";
const started = clock();
const { parts, solids } = await describeParts();
const { studies, fits, hidden, bearings } = await loadElm("CheckExport");
const described = seconds(started);

const pool = openPool();
const used = new Map();
// Saved as it goes, so that an interrupted run is not lost.
const save = () =>
  writeFileSync(
    memory,
    JSON.stringify({
      kernel: kernelKey,
      volumes: [...known],
      near: nearKey,
      clear: [...clear],
    }),
  );
// One proof at a time, letting the workers in between.
const surfaces = new Map();
const surfaceOf = (key) => {
  if (!surfaces.has(key)) surfaces.set(key, readSurface(shapePath(key)));
  return surfaces.get(key);
};
let turn = Promise.resolve(),
  since = clock();
const apart = ({ a, b, rel }) =>
  (turn = turn.then(async () => {
    if (clock() - since > 20) {
      await new Promise(setImmediate);
      since = clock();
    }
    return provedApart(surfaceOf(a), surfaceOf(b), rel);
  }));
const saving = setInterval(save, 30000);
try {
  let from = clock();
  const { entries, built } = await buildShapes(pool, solids, { force });
  assertSound(parts, entries);
  console.log(
    `${parts.length} parts, ${solids.size} solids: valid, single bodies ` +
      `(${built} built, ${seconds(from)}; model read in ${described})`,
  );
  from = clock();
  let computed = 0;
  const stillClear = new Set();
  const samples = studies.flatMap((study) =>
    study.samples.map((poses, i) => ({
      label: `in "${study.name}" state ${i}`,
      poses,
    })),
  );
  const { problems, asked } = await checkClearances({
    parts,
    boxes: new Map([...entries].map(([key, e]) => [key, e.box])),
    samples,
    fits,
    async volume(key, { a, b, rel }) {
      let shared = known.get(key);
      if (
        !exact &&
        shared === undefined &&
        (clear.has(key) || (await apart({ a, b, rel })))
      ) {
        clear.add(key);
        stillClear.add(key);
        return 0;
      }
      if (shared === undefined) {
        computed++;
        shared = await pool.run({
          kind: "overlap",
          a: shapePath(a),
          b: shapePath(b),
          rel,
        });
        known.set(key, shared);
      }
      used.set(key, shared);
      return shared;
    },
  });
  console.log(
    `${samples.length} states of ${studies.length} studies · ${asked} placed pairs, ` +
      `${stillClear.size} apart by their meshes, ${computed} intersected (${seconds(from)})`,
  );
  if (problems.length) {
    console.error(problems.join("\n"));
    process.exitCode = 1;
  } else console.log("no interference");
  from = clock();
  // Only the mainspring state that is shown, held by its drum and arbor.
  const enclosed = parts.flatMap(({ id }) => {
    const level = id.match(/^mainspring-(upper|lower)-/)?.[1];
    if (!level) return [];
    const drum = level === "upper" ? "barrel-upper" : "going-barrel";
    return [
      [id, drum],
      [id, "going-barrel-arbor"],
    ];
  });
  const support = await checkSupport({
    parts: parts.filter((p) => !hidden.includes(p.id)),
    enclosed,
    bearings,
    boxes: new Map([...entries].map(([key, e]) => [key, e.box])),
    samples,
    roots: ["main-plate"],
    apart,
  });
  console.log(`support (${seconds(from)}):`);
  for (const [what, ids] of [
    ["floating", support.floating],
    ["held only through a mesh or a follower", support.unheld],
    ["declared bearings that do not touch", support.stale],
  ])
    console.log(`  ${what}: ${ids.length ? ids.join(", ") : "none"}`);
  // A full run keeps only what it used.
  known.clear();
  for (const [key, shared] of used) known.set(key, shared);
  clear.clear();
  for (const key of stillClear) clear.add(key);
} finally {
  clearInterval(saving);
  await pool.close();
  save();
}
