// A part's pose is a turn about the model origin, then a move: [angle, x, y, z].
// Before it, a part may `roll` about an axis parallel to x through (0, axis.y, axis.z).
// Its pivot sits at the part's centre, so the centre is carried along the same way.
export function place(pivot, center, pose, at = 0, roll = 0, axis = {}) {
  const [angle, x, y, z] = pose ? pose.slice(at, at + 4) : [0, 0, 0, 0];
  const cos = Math.cos(angle),
    sin = Math.sin(angle);
  const { y: axisY = 0, z: axisZ = 0 } = axis;
  const dy = center.y - axisY,
    dz = center.z - axisZ;
  const cy = roll
      ? axisY + dy * Math.cos(roll) - dz * Math.sin(roll)
      : center.y,
    cz = roll ? axisZ + dy * Math.sin(roll) + dz * Math.cos(roll) : center.z;
  pivot.rotation.set(roll, 0, angle, roll ? "ZYX" : "XYZ");
  pivot.position.set(
    x + center.x * cos - cy * sin,
    y + center.x * sin + cy * cos,
    z + cz,
  );
}
