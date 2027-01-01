import assert from "node:assert/strict";
import { test } from "node:test";
import { Box3, Quaternion, Vector3 } from "three";
import { fitStack } from "../renderer/stack.js";

test("a stack is framed by what it shows, not by the assembled size", () => {
  const box = new Box3(new Vector3(10, 0, -5), new Vector3(30, 10, 5));
  const framed = fitStack([box], new Quaternion(), 200, 200, 1);
  assert.equal(framed.scale, 10);
  assert.deepEqual(framed.center.toArray(), [20, 5, 0]);
});
