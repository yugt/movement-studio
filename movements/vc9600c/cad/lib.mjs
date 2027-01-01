import { createHash } from "node:crypto";
import {
  existsSync,
  mkdirSync,
  readFileSync,
  readdirSync,
  rmSync,
  writeFileSync,
} from "node:fs";
import { join } from "node:path";
import { Worker } from "node:worker_threads";
import { deflateSync } from "node:zlib";
import { canonicalJson } from "../../../shared/cad/canonical.mjs";
import { kernelSource } from "../../../shared/cad/opencascade.mjs";
import { packMeshes } from "../../../shared/cad/mesh-pack.mjs";
import { workerCount } from "../../../shared/cad/workers.mjs";

const digest = (data) => createHash("sha256").update(data).digest("hex");
const source = (file) => readFileSync(new URL(file, import.meta.url), "utf8");
const solidSource =
  kernelSource + source("./worker.mjs") + source("./near.mjs");

export const solidKey = (solid) => digest(solidSource + canonicalJson(solid));

export function bundleHash(data) {
  return digest(
    solidSource +
      source("./lib.mjs") +
      source("../../../shared/cad/verification.mjs") +
      source("../../../shared/cad/mesh-pack.mjs") +
      canonicalJson(data),
  );
}

export function isCurrent(hash, out) {
  try {
    const saved = JSON.parse(
      readFileSync(join(out, "cad-nominal.json"), "utf8"),
    );
    return (
      saved.hash === hash &&
      saved.dataHash === digest(readFileSync(join(out, "cad-nominal.bin")))
    );
  } catch (error) {
    if (error.code === "ENOENT" || error instanceof SyntaxError) return false;
    throw error;
  }
}

// A small queue of worker threads. A crashed or hung worker fails only its job.
function pool(size, cache, timeout = 180000) {
  const workers = new Set();
  function start() {
    const worker = new Worker(new URL("./worker.mjs", import.meta.url), {
      workerData: { cache },
    });
    workers.add(worker);
    return new Promise((resolve, reject) => {
      worker.once("message", () => resolve(worker));
      worker.once("error", reject);
    });
  }
  function send(worker, job) {
    return new Promise((resolve) => {
      const done = (result) => {
        clearTimeout(timer);
        worker.off("message", done);
        worker.off("error", failed);
        worker.off("exit", exited);
        resolve(result);
      };
      const failed = (error) => done({ error: String(error), dead: true });
      const exited = (code) =>
        done({ error: "worker exited " + code, dead: true });
      const timer = setTimeout(
        () => done({ error: "timed out", dead: true }),
        timeout,
      );
      worker.on("message", done);
      worker.on("error", failed);
      worker.on("exit", exited);
      worker.postMessage(job);
    });
  }
  const idle = [];
  return {
    async map(jobs, finish) {
      let next = 0;
      const lanes = Math.min(size, jobs.length);
      await Promise.all(
        Array.from({ length: lanes }, async () => {
          let worker = idle.pop() ?? (await start());
          while (next < jobs.length) {
            const job = jobs[next++];
            const result = await send(worker, job);
            finish(job, result);
            if (result.dead) {
              workers.delete(worker);
              worker.terminate();
              worker = await start();
            }
          }
          idle.push(worker);
        }),
      );
    },
    close: () => Promise.all([...workers].map((w) => w.terminate())),
  };
}

const overlapping = (a, b) =>
  ["x", "y", "z"].every(
    (k) =>
      Math.min(a[k + "Max"], b[k + "Max"]) -
        Math.max(a[k + "Min"], b[k + "Min"]) >
      1e-6,
  );

// Pairs whose boxes share a volume, found by sweeping along x.
export function candidates(boxes) {
  const order = boxes
    .map((box, i) => [box, i])
    .filter(([box]) => box)
    .sort((a, b) => a[0].xMin - b[0].xMin);
  const pairs = [];
  order.forEach(([a, i], n) => {
    for (let m = n + 1; m < order.length && order[m][0].xMin < a.xMax; m++) {
      const [b, j] = order[m];
      if (overlapping(a, b)) pairs.push(i < j ? [i, j] : [j, i]);
    }
  });
  return pairs;
}

function selected(part, only) {
  const names = [part.group, part.module, part.module?.split(".").at(-1)];
  return only.some((wanted) =>
    names.some((name) => name?.toLowerCase() === wanted.toLowerCase()),
  );
}

export async function bake(
  data,
  { out, cache, only = null, workers, log = console.log },
) {
  const started = Date.now();
  mkdirSync(out, { recursive: true });
  mkdirSync(cache, { recursive: true });
  const problems = [];
  const ids = new Set();
  for (const { id } of data.parts) {
    if (ids.has(id)) problems.push("Duplicate id: " + id);
    ids.add(id);
  }
  const parts = data.parts
    .map((part, i) => ({
      ...part,
      number: i + 1,
      key: solidKey(part.solid),
    }))
    .filter((part) => !only || selected(part, only));
  if (only && !parts.length)
    throw Error(
      "No part in " +
        only.join(",") +
        ". Groups: " +
        [...new Set(data.parts.map((p) => p.group))].join(", "),
    );

  const threads = pool(workers ?? workerCount({ max: 4 }), cache);
  const results = new Map();
  const jobs = [];
  for (const { key, solid, id } of parts) {
    if (results.has(key)) continue;
    // Another bake may have pruned part of an entry: use it only when whole.
    const whole = [".json", ".brep", ".mesh"].every((kind) =>
      existsSync(join(cache, key + kind)),
    );
    const saved =
      whole && JSON.parse(readFileSync(join(cache, key + ".json"), "utf8"));
    results.set(key, saved || null);
    if (!saved) jobs.push({ type: "build", key, solid, id });
  }
  log(`${parts.length} parts, ${results.size} solids, ${jobs.length} to build`);
  const pairFile = join(cache, "pairs.json");
  const known = existsSync(pairFile)
    ? JSON.parse(readFileSync(pairFile, "utf8"))
    : {};
  try {
    let count = 0;
    await threads.map(jobs, (job, { value, error }) => {
      results.set(job.key, value ?? { error, box: null });
      if (++count % 100 === 0) log(`  built ${count}/${jobs.length}`);
    });
    for (const part of parts) {
      const { error } = results.get(part.key);
      if (error)
        problems.push(`Bad solid ${part.id} (${part.module}): ${error}`);
    }

    const solid = parts.map((p) => results.get(p.key));
    const pairs = candidates(solid.map((r) => r.box)).map(([i, j]) => ({
      i,
      j,
      type: "pair",
      a: parts[i].key,
      b: parts[j].key,
      key: [parts[i].key, parts[j].key].sort().join("|"),
    }));
    const todo = pairs.filter((p) => !(p.key in known));
    log(`${pairs.length} near pairs, ${todo.length} to test`);
    const failed = new Map();
    count = 0;
    await threads.map(
      todo.sort((p, q) => p.i - q.i),
      (job, { value, error }) => {
        if (error) failed.set(job.key, error);
        else known[job.key] = value;
        if (++count % 2000 === 0) log(`  tested ${count}/${todo.length}`);
      },
    );
    writeFileSync(pairFile, JSON.stringify(known));

    const fits = new Map(
      data.fits.map((f) => [[f.a, f.b].sort().join("|"), f]),
    );
    const used = new Set();
    const overlaps = [];
    for (const { i, j, key } of pairs) {
      const [a, b] = [parts[i], parts[j]];
      const name = `${a.id} (${a.module}) x ${b.id} (${b.module})`;
      if (failed.has(key)) {
        problems.push(`Untested pair ${name}: ${failed.get(key)}`);
        continue;
      }
      const volume = known[key];
      if (volume <= 1e-6) continue;
      const pair = [a.id, b.id].sort().join("|");
      const fit = fits.get(pair);
      if (fit) used.add(pair);
      if (!fit || volume > fit.volume) {
        const box = (k) =>
          (
            (Math.max(solid[i].box[k + "Min"], solid[j].box[k + "Min"]) +
              Math.min(solid[i].box[k + "Max"], solid[j].box[k + "Max"])) /
            2
          ).toFixed(2);
        overlaps.push([
          volume,
          `Overlap ${name}: ${volume.toPrecision(3)} mm3 near (${box("x")}, ${box("y")}, ${box("z")})` +
            (fit ? `, fit allows ${fit.volume}` : ""),
        ]);
      }
    }
    problems.push(...overlaps.sort((a, b) => b[0] - a[0]).map((o) => o[1]));
    for (const [pair, fit] of fits) {
      if (only && ![fit.a, fit.b].every((id) => parts.some((p) => p.id === id)))
        continue;
      if (!used.has(pair))
        problems.push(
          `Unused fit ${fit.a} x ${fit.b}: remove it from Fits.elm`,
        );
      else if (!fit.reason) problems.push(`Fit without reason: ${pair}`);
    }
  } finally {
    await threads.close();
  }

  const buffers = [];
  let offset = 0;
  const entries = parts
    .filter((p) => results.get(p.key).positions)
    .map(({ solid, key, ...part }, i) => {
      const result = results.get(key);
      const mesh = readFileSync(join(cache, key + ".mesh"));
      const piece = {
        offset,
        positions: result.positions,
        indices: result.indices,
        volume: result.volume,
        color: part.color,
      };
      buffers.push(mesh);
      offset += mesh.length;
      return { ...part, number: i + 1, bounds: result.box, pieces: [piece] };
    });
  const raw = Uint8Array.from(Buffer.concat(buffers)).buffer;
  const bin = deflateSync(
    packMeshes(
      raw,
      entries.flatMap((p) => p.pieces),
    ),
  );
  const { parts: _, fits: __, ...shared } = data;
  const meta = {
    hash: only || problems.length ? null : bundleHash(data),
    size: bin.length,
    dataHash: digest(bin),
    ...shared,
    parts: entries,
  };
  writeFileSync(join(out, "cad-nominal.bin"), bin);
  writeFileSync(join(out, "cad-nominal.json"), JSON.stringify(meta));

  if (!only) {
    const keep = new Set(parts.map((p) => p.key));
    for (const file of readdirSync(cache))
      if (file !== "pairs.json" && !keep.has(file.split(".")[0]))
        rmSync(join(cache, file));
  }
  for (const problem of problems) log(problem);
  log(
    `${entries.length} solids, ${(bin.length / 1e6).toFixed(1)} MB, ` +
      `${problems.length} problems, ${((Date.now() - started) / 1000).toFixed(1)} s` +
      (only ? " (partial bundle: " + only.join(",") + ")" : ""),
  );
  return { problems, parts: entries, size: bin.length };
}
