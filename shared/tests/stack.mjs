import assert from "node:assert/strict";
import { test } from "node:test";
import { frameStack } from "../renderer/stack.js";

// Where a camera-space point lands in pixels, as `project` maps it.
const pixel = ([x, y], { scale, dx, dy }, width, height) => [
  width / 2 + dx + scale * x,
  height / 2 + dy - scale * y,
];

test("a long stack fills the canvas between the controls", () => {
  const points = [
    [-130, 60],
    [170, -140],
  ];
  for (const [width, height] of [
    [822, 782],
    [390, 600],
  ]) {
    const fit = frameStack(points, width, height);
    const [a, b] = points.map((p) => pixel(p, fit, width, height));
    for (const [x, y] of [a, b]) {
      assert.ok(x >= 0.039 * width && x <= 0.961 * width);
      assert.ok(y >= 0.1 * height && y <= 0.8 * height);
    }
    const wide = Math.abs(b[0] - a[0]) / width,
      tall = Math.abs(b[1] - a[1]) / height;
    assert.ok(Math.abs(wide - 0.92) < 1e-9 || Math.abs(tall - 0.66) < 1e-9);
  }
});
