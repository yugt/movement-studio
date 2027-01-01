// Collisions between posed solids. Each part's tessellation is cut by planes and
// the outlines of two parts are compared: a point of one outline deeper than the
// limit inside the other is a collision. Used by the motion checks.
import { existsSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { solidKey } from "./lib.mjs";

// Deeper than this is a collision; shallower is tessellation or a touching fit.
export const tolerance = 0.02;
const cell = 0.1; // grid of an outline's edges, mm
const spacing = 0.03; // between sampled points of an outline, mm
const reach = 6; // farthest depth looked for, in cells
const coarse = 1; // grid used to pass over whole blocks of an outline, mm
const planeSpacing = 0.2; // at most, between two faces
const maxPlanes = 12;
const cached = 8e5; // outline points kept by one thread
const shapes = 200; // rolled or bent meshes kept by one thread
const turnStep = 0.01; // rolls are rounded to this, under 0.02 mm at the crown's rim

// The meshes of the bake's cache, by part id; null if one is not built.
export function loadMeshes(parts, cache) {
  const found = new Map();
  for (const { id, solid } of parts) {
    const file = join(cache, solidKey(solid));
    if (![".json", ".mesh"].every((kind) => existsSync(file + kind)))
      return null;
    const { positions, indices } = JSON.parse(readFileSync(file + ".json"));
    const raw = Uint8Array.from(readFileSync(file + ".mesh")).buffer;
    found.set(id, {
      v: new Float32Array(raw, 0, positions),
      i: new Uint32Array(raw, 4 * positions, indices),
    });
  }
  return found;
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

// A pose is [angle, x, y, z, roll, shape]: a changed shape (a spring) and a roll
// about the stem first (an axis parallel to x at y 0, z stemZ), then the turn
// about the model's z axis, then the move.
export const still = [0, 0, 0, 0, 0, ""];

// Heights of the level faces: where a cross section can change abruptly.
function faces(v, indices) {
  const found = new Set();
  for (let k = 0; k < indices.length; k += 3) {
    const [a, b, c] = [0, 1, 2].map((n) => v[3 * indices[k + n] + 2]);
    if (Math.abs(a - b) < 1e-4 && Math.abs(a - c) < 1e-4)
      found.add(Math.round(a * 1000) / 1000);
  }
  return [...found];
}

// The levels of a part made of level and upright faces only, whose cross section
// cannot change between two of them; null for any other shape.
function steps(v, indices) {
  for (let k = 0; k < indices.length; k += 3) {
    const [a, b, c] = [0, 1, 2].map((n) => 3 * indices[k + n]);
    const p = [v[b] - v[a], v[b + 1] - v[a + 1], v[b + 2] - v[a + 2]];
    const q = [v[c] - v[a], v[c + 1] - v[a + 1], v[c + 2] - v[a + 2]];
    if (Math.abs(p[2]) < 1e-4 && Math.abs(q[2]) < 1e-4) continue;
    const n = [
      p[1] * q[2] - p[2] * q[1],
      p[2] * q[0] - p[0] * q[2],
      p[0] * q[1] - p[1] * q[0],
    ];
    if (Math.abs(n[2]) > 1e-3 * Math.hypot(...n)) return null;
  }
  const all = new Set();
  for (let k = 2; k < v.length; k += 3) all.add(Math.round(v[k] * 1e4) / 1e4);
  return [...all].sort((a, b) => a - b);
}

// The height to cut a part at for its outline at z: one for each step.
function level(shape, z) {
  const { steps } = shape;
  if (!steps) return z;
  let low = 0;
  let high = steps.length - 1;
  while (high - low > 1) {
    const middle = (low + high) >> 1;
    if (steps[middle] < z) low = middle;
    else high = middle;
  }
  return (steps[low] + steps[high]) / 2;
}

// Heights to compare two parts at, between `from` and `to`.
function heights(from, to, levels) {
  const sorted = [from, ...levels.filter((z) => z > from && z < to), to].sort(
    (a, b) => a - b,
  );
  const planes = sorted.slice(1).flatMap((high, i) => {
    const low = sorted[i];
    if (high - low <= 0.008) return [];
    const n = Math.ceil((high - low) / planeSpacing);
    // On a fine grid where the gap allows, so that cut outlines are reused.
    return Array.from({ length: n }, (_, k) => {
      const z = low + ((k + 0.5) * (high - low)) / n;
      const snapped = Math.round(z / 0.02) * 0.02;
      return snapped > low + 0.004 && snapped < high - 0.004 ? snapped : z;
    });
  });
  return planes.length <= maxPlanes
    ? planes
    : Array.from(
        { length: maxPlanes },
        (_, i) => planes[Math.floor(((i + 0.5) * planes.length) / maxPlanes)],
      );
}

function rolled(from, roll, stemZ) {
  const v = Float32Array.from(from);
  const [c, s] = [Math.cos(roll), Math.sin(roll)];
  for (let k = 0; k < v.length; k += 3) {
    const [y, z] = [from[k + 1], from[k + 2] - stemZ];
    v[k + 1] = y * c - z * s;
    v[k + 2] = stemZ + y * s + z * c;
  }
  return v;
}

const key = (x, y) => x * 100000 + y;
// The two triangles of a mesh edge must cut it at the very same point.
const snap = (value) => Math.round(value * 1e5) / 1e5;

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
          snap(v[p] + t * (v[q] - v[p])),
          snap(v[p + 1] + t * (v[q + 1] - v[p + 1])),
        );
      }
    edges.push(cut);
  }
  const rows = new Map();
  const cells = new Map();
  const near = new Set();
  const blocks = new Map();
  const put = (map, key, item) => {
    const list = map.get(key);
    if (list) list.push(item);
    else map.set(key, [item]);
  };
  for (const e of edges) {
    const [x0, x1] = [Math.min(e[0], e[2]), Math.max(e[0], e[2])];
    const [y0, y1] = [Math.min(e[1], e[3]), Math.max(e[1], e[3])];
    for (let y = Math.floor(y0 / cell); y <= Math.floor(y1 / cell); y++)
      put(rows, y, e);
    // Only the cells along the edge: a long slanting edge crosses few of its box.
    const pieces = Math.ceil(Math.max(x1 - x0, y1 - y0) / cell) || 1;
    const at = (k, n) => e[n] + ((e[n + 2] - e[n]) * k) / pieces;
    for (let k = 0; k < pieces; k++) {
      const xs = [at(k, 0), at(k + 1, 0)].map((v) => Math.floor(v / cell));
      const ys = [at(k, 1), at(k + 1, 1)].map((v) => Math.floor(v / cell));
      for (let x = Math.min(...xs); x <= Math.max(...xs); x++)
        for (let y = Math.min(...ys); y <= Math.max(...ys); y++) {
          near.add(
            key(
              Math.floor((x * cell) / coarse),
              Math.floor((y * cell) / coarse),
            ),
          );
          const list = cells.get(key(x, y));
          if (list?.at(-1) !== e) put(cells, key(x, y), e);
        }
    }
    const n = Math.ceil(Math.hypot(e[2] - e[0], e[3] - e[1]) / spacing) || 1;
    for (let k = 0; k < n; k++) {
      const x = e[0] + ((e[2] - e[0]) * k) / n;
      const y = e[1] + ((e[3] - e[1]) * k) / n;
      put(blocks, key(Math.floor(x), Math.floor(y)), [x, y]);
    }
  }
  const size = [...blocks.values()].reduce((n, b) => n + b.length, 0);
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
  return { rows, cells, blocks: list, box, size, near, clear: new Map() };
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
  const at = key(Math.floor(x / cell), Math.floor(y / cell));
  if (b.cells.has(at)) return inside(b, x, y);
  let value = b.clear.get(at);
  if (value === undefined) b.clear.set(at, (value = inside(b, x, y)));
  return value;
}

// Distance from a point to the outline, no farther than `reach` cells.
function depth({ cells }, x, y) {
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

// Is a whole disc outside the outline, away from every edge?
function outside(b, x, y, r) {
  for (
    let i = Math.floor((x - r - cell) / coarse);
    i <= Math.floor((x + r + cell) / coarse);
    i++
  )
    for (
      let j = Math.floor((y - r - cell) / coarse);
      j <= Math.floor((y + r + cell) / coarse);
      j++
    )
      if (b.near.has(key(i, j))) return false;
  return !within(b, x, y);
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
      by - block.r > y1 ||
      outside(b, bx, by, block.r)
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
// `reshape(id, mesh, shape)` gives the vertices of a changed shape.
// Returns the deepest overlap found for every pair of parts that collide.
// Pairs that stand to each other as modelled are the bake's to check.
export function collisions(parts, samples, options = {}) {
  const {
    stemZ = 0,
    reshape,
    limit = () => tolerance,
    share = [0, 1],
  } = options;
  const ids = [...parts.keys()];
  // One vertex array for each roll and shape a part takes, the oldest forgotten.
  const variants = new Map();
  const variant = (id, pose) => {
    const roll =
      Math.round((pose[4] % (2 * Math.PI)) / turnStep) * turnStep || 0;
    const key = id + " " + roll.toFixed(2) + " " + pose[5];
    let found = variants.get(key);
    if (!found) {
      const mesh = parts.get(id);
      let v = pose[5] ? reshape(id, mesh, pose[5]) : mesh.v;
      if (roll) v = rolled(v, roll, stemZ);
      found = {
        key,
        v,
        i: mesh.i,
        ...boundsOf(v),
        faces: faces(v, mesh.i),
        steps: steps(v, mesh.i),
      };
      if (variants.size >= shapes)
        variants.delete(variants.keys().next().value);
      variants.set(key, found);
    }
    return found;
  };
  // The box of a part's own frame at a pose, found without bending its mesh:
  // a roll turns the corners, and a spring stays inside its modelled box.
  const own = new Map(ids.map((id) => [id, boundsOf(parts.get(id).v)]));
  const frame = (id, roll) => {
    const { low, high } = own.get(id);
    if (!roll) return { low, high };
    const corners = new Float32Array(
      [low[1], high[1]].flatMap((y) =>
        [low[2], high[2]].flatMap((z) => [low[0], y, z]),
      ),
    );
    const turned = boundsOf(rolled(corners, roll, stemZ));
    return {
      low: [low[0], turned.low[1], turned.low[2]],
      high: [high[0], turned.high[1], turned.high[2]],
    };
  };
  const sections = new Map();
  let held = 0;
  const cut = (shape, z) => {
    const key = shape.key + " " + z.toFixed(4);
    let found = sections.get(key);
    if (!found) {
      found = section(shape.v, shape.i, z);
      // Forget the oldest when full.
      for (held += found.size; held > cached && sections.size;) {
        const [oldest, value] = sections.entries().next().value;
        sections.delete(oldest);
        held -= value.size;
      }
      sections.set(key, found);
    }
    return found;
  };

  // World box of a posed part.
  const posed = (id, pose) => {
    const { low, high } = frame(id, pose[4]);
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
        const first = variant(a, p),
          second = variant(b, q);
        const plain = !p[4] && !q[4] && !p[5] && !q[5];
        if (plain && Math.abs(Math.sin(angle / 2)) < 1e-7 && !u && !w && !lift)
          return;
        const key = [
          Math.round((angle % (2 * Math.PI)) * 1e4),
          ...[u, w, lift].map((value) => Math.round(value * 1e3)),
          first.key,
          second.key,
        ].join();
        if (seen.has(key)) return;
        seen.add(key);
        const from = Math.max(first.low[2] + lift, second.low[2]);
        const to = Math.min(first.high[2] + lift, second.high[2]);
        if (to - from <= tolerance) return;
        const levels = [...first.faces.map((z) => z + lift), ...second.faces];
        const compared = new Set();
        for (const z of heights(from, to, levels)) {
          const za = level(first, z - lift),
            zb = level(second, z);
          if (compared.has(za + " " + zb)) continue;
          compared.add(za + " " + zb);
          const sa = cut(first, za),
            sb2 = cut(second, zb);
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
