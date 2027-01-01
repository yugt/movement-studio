import { Box3, Vector3 } from "three";

export const stackAngle = 2.12;

export const stackTilt = (width, height) => (width > height ? -0.74 : -1.18);

export function orientStack(root, tilt, pitch, yaw) {
  root.rotation.set(pitch - Math.PI / 36, yaw, 0, "XYZ");
  root.rotateZ(tilt).rotateY(stackAngle).rotateZ(Math.PI);
}

// How far the camera must magnify, and where it must look, for boxes turned by
// `quaternion` to fill `fill` of the view. Boxes carry the lift of the stack.
// Watch parts are mostly round, so each box stands for the elliptic cylinder in
// it: its corners would leave a turned stack small in the view.
export function fitStack(boxes, quaternion, width, height, fill = 0.86) {
  const seen = new Box3();
  const point = new Vector3();
  for (const { min, max } of boxes)
    for (let i = 0; i < 16; i++) {
      const a = (Math.PI / 4) * (i >> 1);
      seen.expandByPoint(
        point
          .set(
            (min.x + max.x + (max.x - min.x) * Math.cos(a)) / 2,
            (min.y + max.y + (max.y - min.y) * Math.sin(a)) / 2,
            i & 1 ? max.z : min.z,
          )
          .applyQuaternion(quaternion),
      );
    }
  const size = seen.getSize(new Vector3());
  return {
    scale: fill * Math.min(width / size.x, height / size.y),
    center: seen.getCenter(new Vector3()),
  };
}
