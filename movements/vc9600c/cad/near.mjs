// A cheap test before a boolean: can two tessellated solids share volume at all?
// They can if some triangle boxes meet, or if one solid lies wholly in the other.

// Above the tessellation's departure from the true surface, in mm.
const margin = 0.02;

function boxes({ positions, indices }) {
  const out = new Float64Array(2 * indices.length);
  for (let t = 0; t < indices.length; t += 3)
    for (let axis = 0; axis < 3; axis++) {
      const a = positions[3 * indices[t] + axis],
        b = positions[3 * indices[t + 1] + axis],
        c = positions[3 * indices[t + 2] + axis];
      out[2 * t + axis] = Math.min(a, b, c) - margin;
      out[2 * t + 3 + axis] = Math.max(a, b, c) + margin;
    }
  return out;
}

export function prepare(mesh) {
  const all = boxes(mesh);
  const order = Array.from({ length: all.length / 6 }, (_, i) => 6 * i).sort(
    (i, j) => all[i] - all[j],
  );
  return { ...mesh, boxes: all, order };
}

// Triangle boxes of a mesh that reach into the region, still sorted by x.
function within({ boxes, order }, low, high) {
  return order.filter((i) =>
    [0, 1, 2].every(
      (k) => boxes[i + k] <= high[k] && boxes[i + 3 + k] >= low[k],
    ),
  );
}

function surfacesMeet(a, b, low, high) {
  const first = within(a, low, high),
    second = within(b, low, high);
  const meets = (i, j) =>
    [0, 1, 2].every(
      (k) =>
        a.boxes[i + k] <= b.boxes[j + 3 + k] &&
        b.boxes[j + k] <= a.boxes[i + 3 + k],
    );
  let start = 0;
  let widest = 0;
  for (const j of second)
    widest = Math.max(widest, b.boxes[j + 3] - b.boxes[j]);
  for (const i of first) {
    while (
      start < second.length &&
      b.boxes[second[start]] < a.boxes[i] - widest
    )
      start++;
    for (
      let n = start;
      n < second.length && b.boxes[second[n]] <= a.boxes[i + 3];
      n++
    )
      if (meets(i, second[n])) return true;
  }
  return false;
}

// Parity of a ray from the point; the direction avoids edges of turned parts.
export function inside([x, y, z], { positions, indices }) {
  const d = [0.5380231, 0.6143079, 0.5773517];
  let crossings = 0;
  for (let t = 0; t < indices.length; t += 3) {
    const at = (n, k) => positions[3 * indices[t + n] + k];
    const e = [0, 1, 2].map((k) => at(1, k) - at(0, k)),
      f = [0, 1, 2].map((k) => at(2, k) - at(0, k)),
      s = [x - at(0, 0), y - at(0, 1), z - at(0, 2)];
    const cross = (a, b) => [
      a[1] * b[2] - a[2] * b[1],
      a[2] * b[0] - a[0] * b[2],
      a[0] * b[1] - a[1] * b[0],
    ];
    const dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
    const p = cross(d, f),
      det = dot(e, p);
    if (Math.abs(det) < 1e-14) continue;
    const u = dot(s, p) / det;
    if (u < 0 || u > 1) continue;
    const q = cross(s, e),
      v = dot(d, q) / det;
    if (v < 0 || u + v > 1) continue;
    if (dot(f, q) / det > 0) crossings++;
  }
  return crossings % 2 === 1;
}

export function mayOverlap(a, b, boxA, boxB) {
  const low = ["xMin", "yMin", "zMin"].map((k) => Math.max(boxA[k], boxB[k]));
  const high = ["xMax", "yMax", "zMax"].map((k) => Math.min(boxA[k], boxB[k]));
  const vertex = (m) => [...m.positions.subarray(0, 3)];
  return (
    surfacesMeet(a, b, low, high) ||
    inside(vertex(a), b) ||
    inside(vertex(b), a)
  );
}
