// node cad/motion.mjs [--quick] [--only scenario[,scenario]]
// Poses the whole watch through the states of tests/Motion.elm and looks for parts
// that collide. Meshes come from the bake's cache; if a solid is missing the
// whole watch is baked first, which is the same as npm run bake:cad.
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
import * as T from "three";
import { springs } from "../src/springs.js";
import { contacts } from "./contacts.mjs";
import { bake } from "./lib.mjs";
import { collisions, loadMeshes, tolerance } from "./section.mjs";

const root = resolve(import.meta.dirname, "..");
export const cache = join(root, "elm-stuff/cad-cache");
const pairKey = (a, b) => [a, b].sort().join("|");
const limits = new Map(contacts.map(([a, b, depth]) => [pairKey(a, b), depth]));
export const limit = (a, b) => limits.get(pairKey(a, b)) ?? tolerance;

// A spring bent as the page bends it (src/springs.js).
function reshape(id, mesh, shape) {
  const geometry = new T.BufferGeometry();
  for (const [name, values] of [
    ["position", Float32Array.from(mesh.v)],
    ["normal", new Float32Array(mesh.v.length)],
  ])
    geometry.setAttribute(name, new T.BufferAttribute(values, 3));
  const coil = new T.Mesh(geometry);
  const part = { entry: { id }, pivot: { children: [{ children: [coil] }] } };
  const idle = { part: "" };
  springs([part], {
    flexed: { mainspring: idle, hairspring: idle, ...JSON.parse(shape) },
  });
  return geometry.attributes.position.array;
}

// The shape of each spring in a state; none where it is as modelled. The balance
// is rounded to 0.05 rad, which moves the coil by under 0.01 mm.
function shapes({ mainspring, hairspring }) {
  const angle = Math.round(hairspring.angle * 20) / 20;
  const wound = mainspring.current.turns - mainspring.reference.turns;
  return [
    ...(Math.abs(wound) < 1e-8
      ? []
      : [[mainspring.part, JSON.stringify({ mainspring })]]),
    ...(angle
      ? [
          [
            hairspring.part,
            JSON.stringify({ hairspring: { ...hairspring, angle } }),
          ],
        ]
      : []),
  ];
}

if (!isMainThread) {
  const { parts, samples, stemZ, share } = workerData;
  const meshes = loadMeshes(parts, cache);
  parentPort.postMessage(
    collisions(meshes, samples, { stemZ, reshape, limit, share }),
  );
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
    sandbox.Elm.Motion.init().ports.motion.subscribe(done),
  );
}

// Scenarios as lists of samples with a pose for every part that is not as modelled.
function posed({ moving, rolling, scenarios }) {
  return scenarios.flatMap(({ name, samples }) =>
    samples.map(({ label, poses, rolls, flexed }) => {
      const map = new Map();
      const pose = (id) => {
        if (!map.has(id)) map.set(id, [0, 0, 0, 0, 0, ""]);
        return map.get(id);
      };
      moving.forEach((id, i) => {
        const values = poses.slice(4 * i, 4 * i + 4);
        if (values.some((value) => value !== 0))
          pose(id).splice(0, 4, ...values);
      });
      rolling.forEach((id, i) => {
        if (rolls[i]) pose(id)[4] = rolls[i];
      });
      for (const [id, shape] of shapes(flexed)) pose(id)[5] = shape;
      return { scenario: name, label: name + ": " + label, poses: map };
    }),
  );
}

// The watch's parts with their meshes built.
export async function watch() {
  const data = await elmLoader(root)("CadExport");
  if (!loadMeshes(data.parts, cache))
    await bake(data, { out: join(root, "public"), cache, log: () => {} });
  return data;
}

// `stride` keeps every n-th sample of each scenario.
export async function check({ only = null, stride = 1 } = {}) {
  const data = await watch();
  const all = await states();
  const unknown = only?.filter((n) => !all.scenarios.some((s) => s.name === n));
  if (unknown?.length) throw Error("No scenario " + unknown.join());
  const samples = posed(all).filter(
    (s, i) => i % stride === 0 && (!only || only.includes(s.scenario)),
  );
  const parts = data.parts.map(({ id, solid }) => ({ id, solid }));
  const threads = workerCount({ max: 4 });
  const results = await Promise.all(
    Array.from(
      { length: threads },
      (_, i) =>
        new Promise((done, fail) => {
          const worker = new Worker(new URL(import.meta.url), {
            workerData: {
              parts,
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
