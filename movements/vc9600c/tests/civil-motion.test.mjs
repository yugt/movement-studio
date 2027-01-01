// The civil module's moving parts must stay clear of each other over a day of the
// differential and over a correction stroke. The baked meshes are cut by planes and
// the cross sections compared in every sampled pose.
import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import { test } from "node:test";
import vm from "node:vm";
import { inflateSync } from "node:zlib";
import { unpackMeshes } from "../../../shared/cad/mesh-pack.mjs";
import { bake } from "../cad/lib.mjs";

const root = resolve(import.meta.dirname, "..");
// Deeper than this is a collision; shallower is tessellation or a touching fit.
const tolerance = 0.02;
// Contacts that are meant to happen during a stroke and are not modelled exactly.
const intended = {
  "astro.zone-brake|astro.zone-sun": "the brake teeth drop into the wheel",
  "astro.zone-brake|astro.zone-mobile": "the finger pushes the star",
  "astro.zone-jumper|astro.zone-mobile": "the star lifts the jumper",
  "astro.zone-rocker|astro.zone-spring": "the spring bends; it is drawn rigid",
};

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
  try {
    const parts = data.parts.map((p) => ({
      ...p,
      name: p.id,
      module: "Astro.Civil",
      group: "Astro.Civil",
      level: 0,
      color: 0,
    }));
    await bake(
      { parts, fits: [] },
      { out, cache: join(root, "elm-stuff/cad-cache"), log: () => {} },
    );
    const saved = JSON.parse(readFileSync(join(out, "cad-nominal.json")));
    const raw = unpackMeshes(
      inflateSync(readFileSync(join(out, "cad-nominal.bin"))),
      saved.parts.flatMap((p) => p.pieces),
    );
    return new Map(
      saved.parts.map((p) => {
        const [q] = p.pieces;
        return [
          p.id,
          {
            bounds: p.bounds,
            v: new Float32Array(raw, q.offset, q.positions),
            i: new Uint32Array(raw, q.offset + 4 * q.positions, q.indices),
          },
        ];
      }),
    );
  } finally {
    rmSync(out, { recursive: true, force: true });
  }
}

// The cross section at height z: its edges, and a grid to find them by.
const cell = 0.1;
function section({ v, i }, z) {
  const edges = [];
  for (let k = 0; k < i.length; k += 3) {
    const points = [0, 1, 2].map((n) =>
      v.subarray(3 * i[k + n], 3 * i[k + n] + 3),
    );
    const cut = [];
    for (let n = 0; n < 3; n++) {
      const [a, b] = [points[n], points[(n + 1) % 3]];
      if (a[2] > z !== b[2] > z) {
        const t = (z - a[2]) / (b[2] - a[2]);
        cut.push(a[0] + t * (b[0] - a[0]), a[1] + t * (b[1] - a[1]));
      }
    }
    if (cut.length === 4) edges.push(cut);
  }
  const rows = new Map();
  const cells = new Map();
  const put = (map, key, edge) => {
    if (!map.has(key)) map.set(key, []);
    map.get(key).push(edge);
  };
  for (const e of edges) {
    const [x0, x1] = [Math.min(e[0], e[2]), Math.max(e[0], e[2])];
    const [y0, y1] = [Math.min(e[1], e[3]), Math.max(e[1], e[3])];
    for (let y = Math.floor(y0 / cell); y <= Math.floor(y1 / cell); y++) {
      put(rows, y, e);
      for (let x = Math.floor(x0 / cell); x <= Math.floor(x1 / cell); x++)
        put(cells, x + "," + y, e);
    }
  }
  // Points of the outline no farther apart than a third of the tolerance's cell.
  const samples = [];
  for (const [ax, ay, bx, by] of edges) {
    const n = Math.ceil(Math.hypot(bx - ax, by - ay) / 0.03) || 1;
    for (let k = 0; k < n; k++)
      samples.push([ax + ((bx - ax) * k) / n, ay + ((by - ay) * k) / n]);
  }
  return { rows, cells, samples };
}

function inside({ rows }, x, y) {
  let odd = false;
  for (const [ax, ay, bx, by] of rows.get(Math.floor(y / cell)) ?? [])
    if (ay > y !== by > y && x < ax + ((y - ay) / (by - ay)) * (bx - ax))
      odd = !odd;
  return odd;
}

function deeperThan({ cells }, x, y, limit) {
  const [cx, cy] = [Math.floor(x / cell), Math.floor(y / cell)];
  for (let i = cx - 1; i <= cx + 1; i++)
    for (let j = cy - 1; j <= cy + 1; j++)
      for (const [ax, ay, bx, by] of cells.get(i + "," + j) ?? []) {
        const [dx, dy] = [bx - ax, by - ay];
        const t = Math.max(
          0,
          Math.min(
            1,
            ((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy || 1),
          ),
        );
        if (Math.hypot(x - ax - t * dx, y - ay - t * dy) < limit) return false;
      }
  return true;
}

// Does the outline of `a` (posed p) enter `b` (posed q)?
function enters(a, p, b, q) {
  const [angle, x, y] = p;
  const [back, u, w] = q;
  const [c, s] = [Math.cos(angle), Math.sin(angle)];
  const [cb, sb] = [Math.cos(back), Math.sin(back)];
  for (const [px, py] of a.samples) {
    const wx = x + px * c - py * s - u;
    const wy = y + px * s + py * c - w;
    const lx = wx * cb + wy * sb;
    const ly = -wx * sb + wy * cb;
    if (inside(b, lx, ly) && deeperThan(b, lx, ly, tolerance)) return [lx, ly];
  }
  return null;
}

// Heights at which two parts can be compared: between any two of their faces.
function planes(a, b) {
  const from = Math.max(a.bounds.zMin, b.bounds.zMin);
  const to = Math.min(a.bounds.zMax, b.bounds.zMax);
  if (to - from < 0.005) return [];
  const faces = new Set([from, to]);
  for (const { v } of [a, b])
    for (let k = 2; k < v.length; k += 3)
      if (v[k] > from && v[k] < to) faces.add(Math.round(v[k] * 1000) / 1000);
  const sorted = [...faces].sort((m, n) => m - n);
  return sorted
    .slice(1)
    .flatMap((z, n) => (z - sorted[n] > 0.005 ? [(z + sorted[n]) / 2] : []));
}

const still = [0, 0, 0];

function collisions(parts, samples) {
  const sections = new Map();
  const cut = (id, z) => {
    const key = id + " " + z;
    if (!sections.has(key)) sections.set(key, section(parts.get(id), z));
    return sections.get(key);
  };
  // Only parts that can reach each other: round parts sweep their own box.
  const reach = (id) => {
    const b = parts.get(id).bounds;
    const posed = samples.flatMap((s) => {
      const [angle, x, y] = s[id] ?? still;
      return [
        [b.xMin, b.yMin],
        [b.xMin, b.yMax],
        [b.xMax, b.yMin],
        [b.xMax, b.yMax],
      ].map(([px, py]) => [
        x + px * Math.cos(angle) - py * Math.sin(angle),
        y + px * Math.sin(angle) + py * Math.cos(angle),
      ]);
    });
    const xs = posed.map((p) => p[0]);
    const ys = posed.map((p) => p[1]);
    return [Math.min(...xs), Math.max(...xs), Math.min(...ys), Math.max(...ys)];
  };
  const ids = [...parts.keys()];
  const boxes = new Map(ids.map((id) => [id, reach(id)]));
  const found = new Map();
  ids.forEach((a, n) => {
    for (const b of ids.slice(n + 1)) {
      const [p, q] = [boxes.get(a), boxes.get(b)];
      if (p[1] < q[0] || q[1] < p[0] || p[3] < q[2] || q[3] < p[2]) continue;
      const zs = planes(parts.get(a), parts.get(b));
      const seen = new Set();
      for (const sample of samples) {
        const [pa, pb] = [sample[a] ?? still, sample[b] ?? still];
        const pose = pa.join() + ";" + pb.join();
        if (seen.has(pose)) continue;
        seen.add(pose);
        const hit = zs.find((z) => {
          const [sa, sb] = [cut(a, z), cut(b, z)];
          return enters(sa, pa, sb, pb) || enters(sb, pb, sa, pa);
        });
        if (hit !== undefined) {
          found.set([a, b].sort().join("|"), hit);
          break;
        }
      }
    }
  });
  return found;
}

const data = await load();
const parts = await meshes(data);

test("a day of the motion work and differential stays clear", () => {
  assert.deepEqual([...collisions(parts, data.day)], []);
});

test("a correction stroke stays clear but for its intended contacts", () => {
  const found = [...collisions(parts, data.strokes)];
  assert.deepEqual(
    found.filter(([pair]) => !(pair in intended)),
    [],
  );
});

test("a planet carried the wrong way is caught", () => {
  const wrong = data.day.map((s) => {
    const [angle, x, y] = s["astro.zone-planet"];
    return { ...s, "astro.zone-planet": [-angle, x, y] };
  });
  assert.ok(collisions(parts, wrong).size > 0);
});
