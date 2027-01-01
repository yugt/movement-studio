// The exact-solid checks: every solid valid and in one body, no two parts
// sharing volume beyond their declared fits, at rest or at any state of any
// study. Results are remembered in elm-stuff/ until a solid, its placement or
// the checking code changes.
//   --force   rebuild and recompare everything
import { existsSync, readFileSync, writeFileSync } from "node:fs";
import { resolve } from "node:path";
import { checkClearances } from "./engine.mjs";
import {
  assertSound,
  buildShapes,
  describeParts,
  kernelKey,
  loadElm,
  root,
  shapePath,
} from "./model.mjs";
import { openPool } from "./pool.mjs";
import { poseKey } from "./pose.mjs";
import { checkSupport } from "./support.mjs";

const force = process.argv.includes("--force");
const memory = resolve(root, "elm-stuff/cad-check.json");
const saved = existsSync(memory)
  ? JSON.parse(readFileSync(memory, "utf8"))
  : {};
const known = new Map(
  !force && saved.kernel === kernelKey ? saved.volumes : [],
);

const clock = () => performance.now();
const seconds = (from) => ((clock() - from) / 1000).toFixed(1) + " s";
const started = clock();
const { parts, solids } = await describeParts();
const { studies, fits } = await loadElm("CheckExport");
const described = seconds(started);

const pool = openPool();
const used = new Map();
// Saved as it goes, so that an interrupted run is not lost.
const save = () =>
  writeFileSync(
    memory,
    JSON.stringify({ kernel: kernelKey, volumes: [...known] }),
  );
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
      `${computed} intersected (${seconds(from)})`,
  );
  if (problems.length) {
    console.error(problems.join("\n"));
    process.exitCode = 1;
  } else console.log("no interference");
  from = clock();
  const support = await checkSupport({
    parts,
    boxes: new Map([...entries].map(([key, e]) => [key, e.box])),
    samples,
    roots: ["main-plate"],
    async gap(a, b, rel) {
      const key = `gap ${a} ${b} ${poseKey(rel)}`;
      let found = known.get(key);
      if (found === undefined) {
        found = await pool.run({
          kind: "gap",
          a: shapePath(a),
          b: shapePath(b),
          rel,
        });
        known.set(key, found);
      }
      used.set(key, found);
      return found;
    },
  });
  console.log(`support (${seconds(from)}):`);
  for (const [what, ids] of [
    ["floating", support.floating],
    ["held only through a mesh or a follower", support.unheld],
  ])
    console.log(`  ${what}: ${ids.length ? ids.join(", ") : "none"}`);
  // A full run keeps only what it used.
  known.clear();
  for (const [key, shared] of used) known.set(key, shared);
} finally {
  clearInterval(saving);
  await pool.close();
  save();
}
