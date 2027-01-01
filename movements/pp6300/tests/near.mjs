import assert from "node:assert/strict";
import { test } from "node:test";
import { MARGIN, provedApart, surface } from "../cad/near.mjs";

// A box as a closed mesh, outward faces.
function box([x, y, z], [w, d, h]) {
  const positions = [];
  for (let i = 0; i < 8; i++)
    positions.push(x + (i & 1) * w, y + ((i >> 1) & 1) * d, z + (i >> 2) * h);
  const quads = [
    [0, 2, 3, 1],
    [4, 5, 7, 6],
    [0, 1, 5, 4],
    [2, 6, 7, 3],
    [0, 4, 6, 2],
    [1, 3, 7, 5],
  ];
  return {
    positions,
    indices: quads.flatMap(([a, b, c, d]) => [a, b, c, a, c, d]),
  };
}
const still = [0, 0, 0, 1, 0, 0, 0];
const at = (x, y = 0, z = 0) => [0, 0, 0, 1, x, y, z];
const cube = surface([box([0, 0, 0], [1, 1, 1])]);

test("parts further apart than the meshes' deviation are proved apart", () => {
  assert(provedApart(cube, cube, at(1 + 2 * MARGIN)));
  assert(provedApart(cube, cube, at(0.5, 0, -1 - 2 * MARGIN)));
  const r = Math.SQRT1_2; // a quarter turn about z carries the cube to x < 0
  assert(provedApart(cube, cube, [0, 0, r, r, -2 * MARGIN, 0, 0]));
});

test("touching, close and overlapping parts need the exact solids", () => {
  assert(!provedApart(cube, cube, at(1)));
  assert(!provedApart(cube, cube, at(1 + MARGIN / 2)));
  assert(!provedApart(cube, cube, at(0.99, 0.3, 0.2)));
  assert(!provedApart(cube, cube, still));
});

test("a part inside another is not proved apart, either way round", () => {
  const big = surface([box([-5, -5, -5], [10, 10, 10])]);
  assert(!provedApart(big, cube, still));
  assert(!provedApart(cube, big, still));
});

test("one piece of several inside another part is found", () => {
  const big = surface([box([-5, -5, -5], [10, 10, 10])]);
  const two = surface([box([20, 0, 0], [1, 1, 1]), box([0, 0, 0], [1, 1, 1])]);
  assert(!provedApart(big, two, still));
  assert(!provedApart(two, big, still));
  assert(provedApart(big, two, at(30)));
});

test("a bore's pin is apart, though its box lies inside", () => {
  // Four walls round a square hole.
  const frame = surface([
    box([-3, -3, 0], [6, 2, 1]),
    box([-3, 1, 0], [6, 2, 1]),
    box([-3, -1, 0], [2, 2, 1]),
    box([1, -1, 0], [2, 2, 1]),
  ]);
  const pin = surface([box([-0.5, -0.5, -1], [1, 1, 3])]);
  assert(provedApart(frame, pin, still));
  assert(!provedApart(frame, pin, at(0.5)));
});
