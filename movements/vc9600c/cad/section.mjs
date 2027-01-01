// Collisions between posed solids. Each part's tessellation is cut by planes and
// the outlines of two parts are compared: a point of one outline deeper than the
// limit inside the other is a collision. Used by the motion checks.
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { inflateSync } from "node:zlib";
import { unpackMeshes } from "../../../shared/cad/mesh-pack.mjs";

// Deeper than this is a collision; shallower is tessellation or a touching fit.
export const tolerance = 0.02;
const cell = 0.1; // grid of an outline's edges, mm
const spacing = 0.03; // between sampled points of an outline, mm
const reach = 6; // farthest depth looked for, in cells
const maxPlanes = 9;

// The meshes of a baked bundle, by part id.
export function loadMeshes(directory) {
  const saved = JSON.parse(
    readFileSync(join(directory, "cad-nominal.json"), "utf8"),
  );
  const raw = unpackMeshes(
    inflateSync(readFileSync(join(directory, "cad-nominal.bin"))),
    saved.parts.flatMap((p) => p.pieces),
  );
  return new Map(
    saved.parts.map((p) => {
      const [q] = p.pieces;
      return [
        p.id,
        {
          module: p.module,
          v: new Float32Array(raw, q.offset, q.positions),
          i: new Uint32Array(raw, q.offset + 4 * q.positions, q.indices),
        },
      ];
    }),
  );
}

const boundsOf = (v) => {
  const low = [Infinity, Infinity, Infinity];
  const high = [-Infinity, -Infinity, -Infinity];
  for (let k = 0; k < v.length; k++) {
    low[k % 3] = Math.min(low[k % 3], v[k]);
    high[k % 3] = Math.max(high[k % 3], v[k]);
  }
  return { low, high };
};

// A pose is [angle, x, y, z, roll]: roll about the stem first (an axis parallel
// to x at y 0, z stemZ), then the turn about the model's z axis, then the move.
export const still = [0, 0, 0, 0, 0];

function rolled(mesh, roll, stemZ) {
  const v = Float32Array.from(mesh.v);
  const [c, s] = [Math.cos(roll), Math.sin(roll)];
  for (let k = 0; k < v.length; k += 3) {
    const [y, z] = [mesh.v[k + 1], mesh.v[k + 2] - stemZ];
    v[k + 1] = y * c - z * s;
    v[k + 2] = stemZ + y * s + z * c;
  }
  return v;
}

// The cross section at height z: sampled outline in blocks, and a grid of edges.
function section(v, indices, z) {
  const edges = [];
  for (let k = 0; k < indices.length; k += 3) {
    const a = 3 * indices[k],
      b = 3 * indices[k + 1],
      c = 3 * indices[k + 2];
    const above = [v[a + 2] > z, v[b + 2] > z, v[c + 2] > z];
    if (above[0] === above[1] && above[1] === above[2]) continue;
    const cut = [];
    for (const [p, q, n] of [
      [a, b, 0],
      [b, c, 1],
      [c, a, 2],
    ])
      if (above[n] !== above[(n + 1) % 3]) {
        const t = (z - v[p + 2]) / (v[q + 2] - v[p + 2]);
        cut.push(
          v[p] + t * (v[q] - v[p]),
          v[p + 1] + t * (v[q + 1] - v[p + 1]),
        );
      }
    edges.push(cut);
  }
  const rows = new Map();
  const cells = new Map();
  const blocks = new Map();
  const put = (map, key, item) => {
    const list = map.get(key);
    if (list) list.push(item);
    else map.set(key, [item]);
  };
  const key = (x, y) => x * 100000 + y;
  for (const e of edges) {
    const [x0, x1] = [Math.min(e[0], e[2]), Math.max(e[0], e[2])];
    const [y0, y1] = [Math.min(e[1], e[3]), Math.max(e[1], e[3])];
    for (let y = Math.floor(y0 / cell); y <= Math.floor(y1 / cell); y++) {
      put(rows, y, e);
      for (let x = Math.floor(x0 / cell); x <= Math.floor(x1 / cell); x++)
        put(cells, key(x, y), e);
    }
    const n = Math.ceil(Math.hypot(e[2] - e[0], e[3] - e[1]) / spacing) || 1;
    for (let k = 0; k < n; k++) {
      const x = e[0] + ((e[2] - e[0]) * k) / n;
      const y = e[1] + ((e[3] - e[1]) * k) / n;
      put(blocks, key(Math.floor(x), Math.floor(y)), [x, y]);
    }
  }
  const list = [...blocks.values()].map((points) => {
    const xs = points.map((p) => p[0]),
      ys = points.map((p) => p[1]);
    return {
      points,
      x: (Math.min(...xs) + Math.max(...xs)) / 2,
      y: (Math.min(...ys) + Math.max(...ys)) / 2,
      r:
        Math.hypot(
          Math.max(...xs) - Math.min(...xs),
          Math.max(...ys) - Math.min(...ys),
        ) / 2,
    };
  });
  const box = [
    Math.min(...edges.flatMap((e) => [e[0], e[2]])),
    Math.max(...edges.flatMap((e) => [e[0], e[2]])),
    Math.min(...edges.flatMap((e) => [e[1], e[3]])),
    Math.max(...edges.flatMap((e) => [e[1], e[3]])),
  ];
  return { rows, cells, blocks: list, box, key, clear: new Map() };
}

function inside({ rows }, x, y) {
  let odd = false;
  for (const [ax, ay, bx, by] of rows.get(Math.floor(y / cell)) ?? [])
    if (ay > y !== by > y && x < ax + ((y - ay) / (by - ay)) * (bx - ax))
      odd = !odd;
  return odd;
}

// `inside`, remembered for the cells that no edge crosses.
function within(b, x, y) {
  const at = b.key(Math.floor(x / cell), Math.floor(y / cell));
  if (b.cells.has(at)) return inside(b, x, y);
  let value = b.clear.get(at);
  if (value === undefined) b.clear.set(at, (value = inside(b, x, y)));
  return value;
}

// Distance from a point to the outline, no farther than `reach` cells.
function depth({ cells, key }, x, y) {
  const [cx, cy] = [Math.floor(x / cell), Math.floor(y / cell)];
  let best = reach * cell;
  for (let ring = 0; ring <= reach && best > (ring - 1) * cell; ring++)
    for (let i = cx - ring; i <= cx + ring; i++)
      for (let j = cy - ring; j <= cy + ring; j++) {
        if (Math.max(Math.abs(i - cx), Math.abs(j - cy)) !== ring) continue;
        for (const [ax, ay, bx, by] of cells.get(key(i, j)) ?? []) {
          const dx = bx - ax,
            dy = by - ay;
          let t = ((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy || 1);
          t = t < 0 ? 0 : t > 1 ? 1 : t;
          best = Math.min(best, Math.hypot(x - ax - t * dx, y - ay - t * dy));
        }
      }
  return best;
}

// The deepest point of `a`'s outline (moved by `m`) inside `b`, in b's frame.
function enters(a, m, b, limit) {
  const [c, s, u, w] = m;
  let found = null;
  const [x0, x1, y0, y1] = b.box;
  for (const block of a.blocks) {
    const bx = block.x * c - block.y * s + u,
      by = block.x * s + block.y * c + w;
    if (
      bx + block.r < x0 ||
      bx - block.r > x1 ||
      by + block.r < y0 ||
      by - block.r > y1
    )
      continue;
    for (const [px, py] of block.points) {
      const x = px * c - py * s + u,
        y = px * s + py * c + w;
      if (x < x0 || x > x1 || y < y0 || y > y1 || !within(b, x, y)) continue;
      const d = depth(b, x, y);
      if (d > (found?.depth ?? limit)) found = { depth: d, x, y };
    }
  }
  return found;
}

const same = (p, q) => p.every((value, i) => Math.abs(value - q[i]) < 1e-7);

// `parts`: Map from id to mesh. `samples`: [{label, poses: Map id -> pose}].
// Returns the deepest overlap found for every pair of parts that collide.
// Pairs that stand to each other as modelled are the bake's to check.
export function collisions(parts, samples, options = {}) {
  const { stemZ = 0, limit = () => tolerance, share = [0, 1] } = options;
  const ids = [...parts.keys()];
  const sections = new Map();
  const meshes = new Map();
  const vertices = (id, roll) => {
    const mesh = parts.get(id);
    if (!roll) return mesh.v;
    const key = id + " " + roll.toFixed(5);
    if (!meshes.has(key)) meshes.set(key, rolled(mesh, roll, stemZ));
    return meshes.get(key);
  };
  const bounds = new Map();
  const boundsAt = (id, roll) => {
    const key = roll ? id + " " + roll.toFixed(5) : id;
    if (!bounds.has(key)) bounds.set(key, boundsOf(vertices(id, roll)));
    return bounds.get(key);
  };
  const cut = (id, roll, z) => {
    const key = id + " " + (roll || 0).toFixed(5) + " " + z.toFixed(4);
    if (!sections.has(key)) {
      if (sections.size > 4000) sections.clear();
      sections.set(key, section(vertices(id, roll), parts.get(id).i, z));
    }
    return sections.get(key);
  };
  const faces = new Map();
  const facesAt = (id, roll) => {
    const key = roll ? id + " " + roll.toFixed(5) : id;
    if (!faces.has(key)) {
      const v = vertices(id, roll);
      const set = new Set();
      for (let k = 2; k < v.length; k += 3)
        set.add(Math.round(v[k] * 100) / 100);
      faces.set(key, [...set]);
    }
    return faces.get(key);
  };

  // World box of a posed part.
  const posed = (id, pose) => {
    const { low, high } = boundsAt(id, pose[4]);
    const [angle, x, y, z] = pose;
    const c = Math.cos(angle),
      s = Math.sin(angle);
    const xs = [],
      ys = [];
    for (const px of [low[0], high[0]])
      for (const py of [low[1], high[1]]) {
        xs.push(x + px * c - py * s);
        ys.push(y + px * s + py * c);
      }
    return [
      Math.min(...xs),
      Math.max(...xs),
      Math.min(...ys),
      Math.max(...ys),
      low[2] + z,
      high[2] + z,
    ];
  };
  const apart = (p, q) =>
    p[1] < q[0] ||
    q[1] < p[0] ||
    p[3] < q[2] ||
    q[3] < p[2] ||
    Math.min(p[5], q[5]) - Math.max(p[4], q[4]) <= tolerance;

  const moving = new Set(samples.flatMap((s) => [...s.poses.keys()]));
  const boxes = new Map();
  const boxesOf = (id) => {
    if (!boxes.has(id))
      boxes.set(
        id,
        moving.has(id)
          ? samples.map((s) => posed(id, s.poses.get(id) ?? still))
          : null,
      );
    return boxes.get(id);
  };
  const swept = new Map(
    ids.map((id) => {
      const all = boxesOf(id) ?? [posed(id, still)];
      const pick = (k, f) => f(...all.map((b) => b[k]));
      return [
        id,
        [0, 1, 2, 3, 4, 5].map((k) => pick(k, k % 2 ? Math.max : Math.min)),
      ];
    }),
  );

  const found = [];
  let number = 0;
  for (let n = 0; n < ids.length; n++)
    for (let m = n + 1; m < ids.length; m++) {
      const [a, b] = [ids[n], ids[m]];
      if (!moving.has(a) && !moving.has(b)) continue;
      if (apart(swept.get(a), swept.get(b))) continue;
      if (number++ % share[1] !== share[0]) continue;
      const allowed = limit(a, b);
      const seen = new Set();
      let worst = null;
      let touched = 0;
      samples.forEach((sample, k) => {
        const p = sample.poses.get(a) ?? still,
          q = sample.poses.get(b) ?? still;
        if (same(p, q)) return;
        const boxA = boxesOf(a)?.[k] ?? swept.get(a),
          boxB = boxesOf(b)?.[k] ?? swept.get(b);
        if (apart(boxA, boxB)) return;
        // a as seen from b.
        const angle = p[0] - q[0];
        const cb = Math.cos(q[0]),
          sb = Math.sin(q[0]);
        const dx = p[1] - q[1],
          dy = p[2] - q[2];
        const c = Math.cos(angle),
          s = Math.sin(angle);
        const u = dx * cb + dy * sb,
          w = -dx * sb + dy * cb;
        const lift = p[3] - q[3];
        const key = [angle, u, w, lift, p[4], q[4]]
          .map((value, i) =>
            i === 0 || i > 3
              ? Math.round((value % (2 * Math.PI)) * 1e4)
              : Math.round(value * 1e3),
          )
          .join();
        if (seen.has(key)) return;
        seen.add(key);
        if (
          Math.abs(Math.sin(angle / 2)) < 1e-7 &&
          !u &&
          !w &&
          !lift &&
          !p[4] &&
          !q[4]
        )
          return;
        const from = Math.max(
          boundsAt(a, p[4]).low[2] + lift,
          boundsAt(b, q[4]).low[2],
        );
        const to = Math.min(
          boundsAt(a, p[4]).high[2] + lift,
          boundsAt(b, q[4]).high[2],
        );
        if (to - from <= tolerance) return;
        // Between any two faces of either part.
        const levels = [
          ...new Set([
            from,
            to,
            ...facesAt(a, p[4]).map((z) => z + lift),
            ...facesAt(b, q[4]),
          ]),
        ]
          .filter((z) => z >= from && z <= to)
          .sort((i, j) => i - j);
        let planes = levels
          .slice(1)
          .flatMap((z, i) =>
            z - levels[i] > 0.008 ? [[(z + levels[i]) / 2, z - levels[i]]] : [],
          );
        if (planes.length > maxPlanes)
          planes = Array.from(
            { length: maxPlanes },
            (_, i) =>
              planes[Math.floor(((i + 0.5) * planes.length) / maxPlanes)],
          );
        for (const [z] of planes) {
          const sa = cut(a, p[4], z - lift),
            sb2 = cut(b, q[4], z);
          if (!sa.blocks.length || !sb2.blocks.length) continue;
          const ab = enters(sa, [c, s, u, w], sb2, tolerance);
          // The same point seen from a, for b's outline.
          const back = enters(
            sb2,
            [c, -s, -(u * c + w * s), u * s - w * c],
            sa,
            tolerance,
          );
          let hit = ab && { ...ab };
          if (back && back.depth > (hit?.depth ?? 0))
            hit = {
              depth: back.depth,
              x: back.x * c - back.y * s + u,
              y: back.x * s + back.y * c + w,
            };
          if (!hit) continue;
          // No deeper than the two share in height.
          const value = Math.min(hit.depth, to - from);
          if (value <= tolerance) continue;
          touched = Math.max(touched, value);
          const excess = value - allowed;
          if (excess > 0 && (!worst || value > worst.depth))
            worst = {
              depth: value,
              state: sample.label,
              at: [
                hit.x * cb - hit.y * sb + q[1],
                hit.x * sb + hit.y * cb + q[2],
                z + q[3],
              ],
            };
        }
      });
      if (touched) found.push({ a, b, touched, allowed, worst });
    }
  return found;
}
