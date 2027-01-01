// node cad/motion.mjs [--quick] [--only scenario[,scenario]]
// Poses the whole watch through the states of tests/Motion.elm and looks for parts
// that collide. Reads the full bake in public/ (npm run bake:cad first).
import { execFileSync } from "node:child_process";
import { mkdirSync, readFileSync } from "node:fs";
import { join, resolve } from "node:path";
import vm from "node:vm";
import {
  Worker,
  isMainThread,
  parentPort,
  workerData,
} from "node:worker_threads";
import { elmLoader } from "../../../shared/cad/elm.mjs";
import { workerCount } from "../../../shared/cad/workers.mjs";
import { contacts } from "./contacts.mjs";
import { bundleHash } from "./lib.mjs";
import { collisions, loadMeshes, tolerance } from "./section.mjs";

const root = resolve(import.meta.dirname, "..");
const pairKey = (a, b) => [a, b].sort().join("|");
const limits = new Map(contacts.map(([a, b, limit]) => [pairKey(a, b), limit]));
const limit = (a, b) => limits.get(pairKey(a, b)) ?? tolerance;

if (!isMainThread) {
  const { samples, stemZ, share } = workerData;
  const parts = loadMeshes(join(root, "public"));
  parentPort.postMessage(collisions(parts, samples, { stemZ, limit, share }));
}

async function states() {
  const out = join(root, "elm-stuff/Motion.js");
  mkdirSync(join(root, "elm-stuff"), { recursive: true });
  execFileSync(
    "elm",
    ["make", "tests/Motion.elm", "--optimize", `--output=${out}`],
    { cwd: root, stdio: ["ignore", "ignore", "inherit"] },
  );
  const sandbox = { console, setTimeout, clearTimeout };
  vm.runInNewContext(readFileSync(out, "utf8"), sandbox);
  return new Promise((done) =>
    sandbox.Elm.Motion.init().ports.output.subscribe(done),
  );
}

// Scenarios as lists of samples with a pose for every part that is not as modelled.
function posed({ moving, rolling, scenarios }) {
  return scenarios.flatMap(({ name, samples }) =>
    samples.map(({ label, poses, rolls }) => {
      const map = new Map();
      moving.forEach((id, i) => {
        const pose = [...poses.slice(4 * i, 4 * i + 4), 0];
        if (pose.some((value) => value !== 0)) map.set(id, pose);
      });
      rolling.forEach((id, i) => {
        if (!rolls[i]) return;
        const pose = map.get(id) ?? [0, 0, 0, 0, 0];
        pose[4] = rolls[i];
        map.set(id, pose);
      });
      return { scenario: name, label: name + ": " + label, poses: map };
    }),
  );
}

// `stride` keeps every n-th sample of each scenario.
export async function check({ only = null, stride = 1 } = {}) {
  const data = await elmLoader(root)("CadExport");
  const saved = JSON.parse(
    readFileSync(join(root, "public/cad-nominal.json"), "utf8"),
  );
  if (saved.hash !== bundleHash(data))
    throw Error("public/ is not the current full bake: npm run bake:cad");
  const samples = posed(await states()).filter(
    (s, i) => i % stride === 0 && (!only || only.includes(s.scenario)),
  );
  const threads = workerCount({ max: 4 });
  const results = await Promise.all(
    Array.from(
      { length: threads },
      (_, i) =>
        new Promise((done, fail) => {
          const worker = new Worker(new URL(import.meta.url), {
            workerData: {
              samples,
              stemZ: data.layout.stemZ,
              share: [i, threads],
            },
          });
          worker.once("message", done);
          worker.once("error", fail);
        }),
    ),
  );
  const found = results.flat();
  const touching = new Set(found.map((f) => pairKey(f.a, f.b)));
  return {
    samples: samples.length,
    collisions: found
      .filter((f) => f.worst)
      .sort((p, q) => q.worst.depth - p.worst.depth),
    unused: only
      ? []
      : contacts.filter(([a, b]) => !touching.has(pairKey(a, b))),
    modules: new Map(data.parts.map((p) => [p.id, p.module])),
  };
}

export function report({ samples, collisions, unused, modules }) {
  const groups = new Map();
  for (const c of collisions) {
    const key = [...new Set([modules.get(c.a), modules.get(c.b)])]
      .sort()
      .join(" x ");
    if (!groups.has(key)) groups.set(key, []);
    const { depth, state, at } = c.worst;
    groups
      .get(key)
      .push(
        `  ${c.a} x ${c.b}: ${depth.toFixed(3)} mm at (${at.map((v) => v.toFixed(2)).join(", ")}), ${state}`,
      );
  }
  return [
    `${samples} states, ${collisions.length} colliding pairs, ${unused.length} unused contacts`,
    ...[...groups].sort().flatMap(([name, lines]) => [name, ...lines]),
    ...unused.map(([a, b]) => `Unused contact ${a} x ${b}`),
  ].join("\n");
}

if (isMainThread && process.argv[1] === import.meta.filename) {
  const value = (flag) => process.argv[process.argv.indexOf(flag) + 1];
  const result = await check({
    only: process.argv.includes("--only") ? value("--only").split(",") : null,
    stride: process.argv.includes("--quick") ? 4 : 1,
  });
  console.log(report(result));
  if (result.collisions.length || result.unused.length) process.exitCode = 1;
}
