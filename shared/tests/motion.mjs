import assert from "node:assert/strict";
import { test } from "node:test";
import { gather } from "../renderer/motion.js";

test("motion sent before the stage exists is kept, later changes pass on", () => {
  let send;
  const motion = gather({ subscribe: (listener) => (send = listener) });
  send({ turn: 0, moved: [["a", [1]]] });
  send({ turn: 0.5, moved: [["b", [2]]] });
  send({ turn: 1, moved: [["a", [3]]] });
  const seen = [];
  motion.subscribe((moved, turn) => seen.push([moved, turn]));
  send({ turn: 1, moved: [["b", [4]]] });
  assert.deepEqual(seen, [
    [
      [
        ["a", [3]],
        ["b", [2]],
      ],
      1,
    ],
    [[["b", [4]]], 1],
  ]);
});
