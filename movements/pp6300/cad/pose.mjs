// Rigid motions as [qx, qy, qz, qw, x, y, z], as src/Pose.elm encodes them.
export const still = [0, 0, 0, 1, 0, 0, 0];

export function apply([qx, qy, qz, qw, x, y, z], [vx, vy, vz]) {
  const tx = 2 * (qy * vz - qz * vy),
    ty = 2 * (qz * vx - qx * vz),
    tz = 2 * (qx * vy - qy * vx);
  return [
    vx + qw * tx + qy * tz - qz * ty + x,
    vy + qw * ty + qz * tx - qx * tz + y,
    vz + qw * tz + qx * ty - qy * tx + z,
  ];
}

// `first`, then `next`.
export function compose(first, next) {
  const [ax, ay, az, aw] = next,
    [bx, by, bz, bw] = first;
  return [
    aw * bx + ax * bw + ay * bz - az * by,
    aw * by - ax * bz + ay * bw + az * bx,
    aw * bz + ax * by - ay * bx + az * bw,
    aw * bw - ax * bx - ay * by - az * bz,
    ...apply(next, first.slice(4)),
  ];
}

export function inverse([qx, qy, qz, qw, x, y, z]) {
  const back = [-qx, -qy, -qz, qw, 0, 0, 0];
  const [a, b, c] = apply(back, [x, y, z]);
  return [-qx, -qy, -qz, qw, -a, -b, -c];
}

// The box of a moved box; boxes are [xMin, yMin, zMin, xMax, yMax, zMax].
export function movedBox(pose, box) {
  const out = [Infinity, Infinity, Infinity, -Infinity, -Infinity, -Infinity];
  for (let corner = 0; corner < 8; corner++) {
    const point = apply(
      pose,
      [0, 1, 2].map((i) => box[i + (corner & (1 << i) ? 3 : 0)]),
    );
    for (let i = 0; i < 3; i++) {
      out[i] = Math.min(out[i], point[i]);
      out[i + 3] = Math.max(out[i + 3], point[i]);
    }
  }
  return out;
}

// Equal for equal placements, whatever the sign of the quaternion.
export function poseKey(pose) {
  const sign = pose[3] < 0 ? -1 : 1;
  return pose
    .map((v, i) => (Math.round((i < 4 ? sign * v : v) * 1e6) || 0) / 1e6)
    .join(",");
}
