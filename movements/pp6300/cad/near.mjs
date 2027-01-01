// Proves most pairs of placed parts apart from their meshes, so that only parts
// that come near each other need the exact solids. A mesh lies within
// 0.008 mm of its solid, so surfaces further apart than MARGIN cannot touch. A part wholly
// inside another is not proved apart.
import { readFileSync } from "node:fs";

// Two meshes' deviation and some slack.
export const MARGIN = 0.03;
const LEAF = 4;

// A tree of boxes over the triangles of one part. `meshes` are { positions, indices }.
export function surface(meshes) {
  const count = meshes.reduce((n, m) => n + m.indices.length / 3, 0);
  const tri = new Float64Array(count * 9);
  const starts = []; // a corner of every piece, for containment
  let t = 0;
  for (const { positions, indices } of meshes) {
    starts.push(t);
    for (const i of indices)
      for (let k = 0; k < 3; k++) tri[t++] = positions[3 * i + k];
  }
  const order = Uint32Array.from({ length: count }, (_, i) => i);
  const middle = [0, 1, 2].map((k) =>
    Float64Array.from(
      order,
      (i) => tri[9 * i + k] + tri[9 * i + 3 + k] + tri[9 * i + 6 + k],
    ),
  );
  const nodes = [];
  (function grow(from, to) {
    const box = [Infinity, Infinity, Infinity, -Infinity, -Infinity, -Infinity];
    for (let n = from; n < to; n++)
      for (let v = 0; v < 9; v++) {
        const x = tri[9 * order[n] + v],
          k = v % 3;
        if (x < box[k]) box[k] = x;
        if (x > box[k + 3]) box[k + 3] = x;
      }
    const node = {
      c: [0, 1, 2].map((k) => (box[k] + box[k + 3]) / 2),
      h: [0, 1, 2].map((k) => (box[k + 3] - box[k]) / 2),
      from,
      to,
      left: -1,
      right: -1,
    };
    const at = nodes.push(node) - 1;
    if (to - from > LEAF) {
      const axis = node.h.indexOf(Math.max(...node.h));
      order
        .subarray(from, to)
        .sort((i, j) => middle[axis][i] - middle[axis][j]);
      const half = (from + to) >> 1;
      node.left = grow(from, half);
      node.right = grow(half, to);
    }
    return at;
  })(0, count);
  return { tri, order, nodes, starts };
}

export function readSurface(path) {
  const data = readFileSync(path + ".bin");
  let at = 0;
  const take = (Type, n) => {
    const bytes = n * Type.BYTES_PER_ELEMENT;
    const copy = Uint8Array.prototype.slice.call(data, at, (at += bytes));
    return new Type(copy.buffer, copy.byteOffset, n);
  };
  const { pieces } = JSON.parse(readFileSync(path + ".json", "utf8"));
  return surface(
    pieces.map((p) => ({
      positions: take(Float32Array, p.positions),
      indices: take(Uint32Array, p.indices),
    })),
  );
}

function matrix([x, y, z, w, tx, ty, tz]) {
  return [
    [1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w), tx],
    [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w), ty],
    [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y), tz],
  ];
}
const inverted = (m) =>
  [0, 1, 2].map((k) => [
    m[0][k],
    m[1][k],
    m[2][k],
    -(m[0][k] * m[0][3] + m[1][k] * m[1][3] + m[2][k] * m[2][3]),
  ]);

// Two boxes, b turned by m: apart along any of the fifteen axes?
function boxesApart(a, b, m, abs) {
  const c = [0, 1, 2].map(
    (i) =>
      m[i][0] * b.c[0] + m[i][1] * b.c[1] + m[i][2] * b.c[2] + m[i][3] - a.c[i],
  );
  for (let i = 0; i < 3; i++)
    if (
      Math.abs(c[i]) >
      a.h[i] +
        abs[i][0] * b.h[0] +
        abs[i][1] * b.h[1] +
        abs[i][2] * b.h[2] +
        MARGIN
    )
      return true;
  for (let j = 0; j < 3; j++)
    if (
      Math.abs(c[0] * m[0][j] + c[1] * m[1][j] + c[2] * m[2][j]) >
      b.h[j] +
        abs[0][j] * a.h[0] +
        abs[1][j] * a.h[1] +
        abs[2][j] * a.h[2] +
        MARGIN
    )
      return true;
  return false;
}

const P = new Float64Array(18),
  E = new Float64Array(18);
function separates(x, y, z) {
  const long = Math.hypot(x, y, z);
  if (long < 1e-12) return false;
  let lowA = Infinity,
    highA = -Infinity,
    lowB = Infinity,
    highB = -Infinity;
  for (let v = 0; v < 9; v += 3) {
    const a = P[v] * x + P[v + 1] * y + P[v + 2] * z,
      b = P[v + 9] * x + P[v + 10] * y + P[v + 11] * z;
    if (a < lowA) lowA = a;
    if (a > highA) highA = a;
    if (b < lowB) lowB = b;
    if (b > highB) highB = b;
  }
  return Math.max(lowA - highB, lowB - highA) > MARGIN * long;
}
// P holds the two triangles. Any axis that parts them by MARGIN proves it.
function trianglesApart() {
  for (let t = 0; t < 18; t += 9)
    for (let v = 0; v < 3; v++)
      for (let k = 0; k < 3; k++)
        E[t + 3 * v + k] = P[t + ((3 * v + 3) % 9) + k] - P[t + 3 * v + k];
  const cross = (i, j) =>
    separates(
      E[i + 1] * E[j + 2] - E[i + 2] * E[j + 1],
      E[i + 2] * E[j] - E[i] * E[j + 2],
      E[i] * E[j + 1] - E[i + 1] * E[j],
    );
  if (cross(0, 3) || cross(9, 12)) return true;
  for (let i = 0; i < 9; i += 3)
    for (let j = 9; j < 18; j += 3) if (cross(i, j)) return true;
  // Triangles in one plane, and corners that face each other.
  for (let t = 0; t < 18; t += 9) {
    const nx = E[t + 1] * E[t + 5] - E[t + 2] * E[t + 4],
      ny = E[t + 2] * E[t + 3] - E[t] * E[t + 5],
      nz = E[t] * E[t + 4] - E[t + 1] * E[t + 3];
    for (let i = t; i < t + 9; i += 3)
      if (
        separates(
          ny * E[i + 2] - nz * E[i + 1],
          nz * E[i] - nx * E[i + 2],
          nx * E[i + 1] - ny * E[i],
        )
      )
        return true;
  }
  for (let i = 0; i < 9; i += 3)
    for (let j = 9; j < 18; j += 3)
      if (separates(P[j] - P[i], P[j + 1] - P[i + 1], P[j + 2] - P[i + 2]))
        return true;
  return false;
}

function put(at, { tri }, t, m) {
  for (let v = 0; v < 9; v += 3) {
    const x = tri[9 * t + v],
      y = tri[9 * t + v + 1],
      z = tri[9 * t + v + 2];
    for (let k = 0; k < 3; k++)
      P[at + v + k] = m
        ? m[k][0] * x + m[k][1] * y + m[k][2] * z + m[k][3]
        : tri[9 * t + v + k];
  }
}

// Is the point inside the closed mesh? By the crossings of three skew rays, and
// only if all three agree.
const RAYS = [
  [0.5377, 0.3129, 0.7829],
  [-0.2817, 0.8731, 0.3979],
  [0.6113, -0.7013, -0.3667],
];
function inside({ tri, order, nodes }, p) {
  for (const d of RAYS) {
    let crossings = 0;
    const stack = [0];
    while (stack.length) {
      const { c, h, left, right, from, to } = nodes[stack.pop()];
      let near = 0,
        far = Infinity;
      for (let k = 0; k < 3; k++) {
        const a = (c[k] - h[k] - 1e-9 - p[k]) / d[k],
          b = (c[k] + h[k] + 1e-9 - p[k]) / d[k];
        near = Math.max(near, Math.min(a, b));
        far = Math.min(far, Math.max(a, b));
      }
      if (near > far) continue;
      if (left >= 0) {
        stack.push(left, right);
        continue;
      }
      for (let n = from; n < to; n++) {
        const o = 9 * order[n];
        const at = (v, k) => tri[o + 3 * v + k];
        const u = [0, 1, 2].map((k) => at(1, k) - at(0, k)),
          w = [0, 1, 2].map((k) => at(2, k) - at(0, k)),
          s = [0, 1, 2].map((k) => p[k] - at(0, k));
        const q = cross3(d, w),
          det = dot3(u, q);
        if (det === 0) continue;
        const r = cross3(s, u),
          a = dot3(s, q) / det,
          b = dot3(d, r) / det;
        if (a >= 0 && b >= 0 && a + b <= 1 && dot3(w, r) / det > 0) crossings++;
      }
    }
    if (crossings % 2 === 0) return false;
  }
  return true;
}
const cross3 = (a, b) => [
  a[1] * b[2] - a[2] * b[1],
  a[2] * b[0] - a[0] * b[2],
  a[0] * b[1] - a[1] * b[0],
];
const dot3 = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];

// `rel` places b in the frame of a. True only if the two are proved apart.
export function provedApart(a, b, rel) {
  const m = matrix(rel);
  const abs = m.map((row) => row.slice(0, 3).map(Math.abs));
  const stack = [0, 0];
  while (stack.length) {
    const j = stack.pop(),
      i = stack.pop();
    const one = a.nodes[i],
      two = b.nodes[j];
    if (boxesApart(one, two, m, abs)) continue;
    if (one.left < 0 && two.left < 0) {
      for (let n = one.from; n < one.to; n++) {
        put(0, a, a.order[n], null);
        for (let k = two.from; k < two.to; k++) {
          put(9, b, b.order[k], m);
          if (!trianglesApart()) return false;
        }
      }
    } else if (
      two.left < 0 ||
      (one.left >= 0 && Math.max(...one.h) > Math.max(...two.h))
    )
      stack.push(one.left, j, one.right, j);
    else stack.push(i, two.left, i, two.right);
  }
  // Surfaces apart: one may still hold a piece of the other.
  const into = (to, from, m) =>
    from.starts.some((s) => {
      const [x, y, z] = from.tri.subarray(s, s + 3);
      return inside(
        to,
        m.map((row) => row[0] * x + row[1] * y + row[2] * z + row[3]),
      );
    });
  return !into(a, b, m) && !into(b, a, inverted(m));
}
