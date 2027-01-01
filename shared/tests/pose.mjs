import assert from "node:assert/strict";
import { test } from "node:test";
import * as T from "three";
import { place } from "../renderer/pose.js";

test("a posed pivot turns its part about the model origin, then moves it", () => {
  const center = new T.Vector3(2, 0, 1);
  const pivot = new T.Group(),
    model = new T.Group(),
    corner = new T.Object3D();
  model.position.copy(center).negate();
  corner.position.set(3, 0, 1);
  pivot.add(model.add(corner));
  place(pivot, center, [9, 9, 9, 9, Math.PI / 2, 10, 0, 4], 4);
  pivot.updateMatrixWorld(true);
  const at = corner.getWorldPosition(new T.Vector3());
  assert.deepEqual(
    at.toArray().map((v) => Math.round(v * 1e6) / 1e6),
    [10, 3, 5],
  );
  place(pivot, center, null);
  assert.deepEqual(pivot.position.toArray(), [2, 0, 1]);
  // A quarter roll about the x axis at z 4 first, then a quarter turn.
  corner.position.set(3, 0, 5);
  place(pivot, center, [Math.PI / 2, 0, 0, 0], 0, Math.PI / 2, { z: 4 });
  pivot.updateMatrixWorld(true);
  corner.getWorldPosition(at);
  assert.deepEqual(
    at.toArray().map((v) => Math.round(v * 1e6) / 1e6),
    [1, 3, 4],
  );
});
