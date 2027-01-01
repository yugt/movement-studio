// A part's pose is a turn about the model origin, then a move: [angle, x, y, z].
// Its pivot sits at the part's centre, so the centre is carried along the same way.
export function place(pivot, center, pose, at = 0) {
  const [angle, x, y, z] = pose ? pose.slice(at, at + 4) : [0, 0, 0, 0];
  const cos = Math.cos(angle),
    sin = Math.sin(angle);
  pivot.rotation.set(0, 0, angle);
  pivot.position.set(
    x + center.x * cos - center.y * sin,
    y + center.x * sin + center.y * cos,
    z + center.z,
  );
}
