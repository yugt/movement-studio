export const stackAngle = 2.12;

export const stackTilt = (width, height) => (width > height ? -0.74 : -1.18);

export function orientStack(root, tilt, pitch, yaw) {
  root.rotation.set(pitch - Math.PI / 36, yaw, 0, "XYZ");
  root.rotateZ(tilt).rotateY(stackAngle).rotateZ(Math.PI);
}

// A stack of many layers is a long thin diagonal, which a scale from its length
// and the canvas's shorter side would shrink to a thread. Instead fit what will
// be seen, `points` being its corners as the camera sees them, into the canvas
// less the controls above and below it.
export function frameStack(points, width, height) {
  const across = (k) => points.map((p) => p[k]);
  const [left, right] = [Math.min(...across(0)), Math.max(...across(0))];
  const [bottom, top] = [Math.min(...across(1)), Math.max(...across(1))];
  const scale = Math.min(
    (0.92 * width) / Math.max(right - left, 1e-6),
    (0.66 * height) / Math.max(top - bottom, 1e-6),
  );
  return {
    scale,
    dx: (-scale * (left + right)) / 2,
    dy: (scale * (bottom + top)) / 2 - 0.05 * height,
  };
}
