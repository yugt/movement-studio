import assert from "node:assert/strict";
import test from "node:test";
import { checkSupport } from "../cad/support.mjs";
import { still } from "../cad/pose.mjs";

// Unit cubes in a row along x, each touching the next; `gap` is their spacing.
const row = (places) => ({
  parts: places.map(([id, x]) => ({
    id,
    shape: "cube",
    at: [0, 0, 0, 1, x, 0, 0],
  })),
  boxes: new Map([["cube", [0, 0, 0, 1, 1, 1]]]),
  roots: ["plate"],
  apart: async ({ rel }) => Math.abs(rel[4]) - 1 > 0.03,
});
const turned = [0, 0, Math.sin(0.1), Math.cos(0.1), 0, 0, 0];

test("a part is held by what it touches, and a gap lets it float", async () => {
  const result = await checkSupport({
    ...row([
      ["plate", 0],
      ["post", 1],
      ["loose", 2.5],
    ]),
    samples: [],
  });
  assert.deepEqual(result, { floating: ["loose"], unheld: [] });
});

test("a mesh between two moving parts holds neither", async () => {
  const model = row([
    ["plate", 0],
    ["wheel", 1],
    ["pinion", 2],
  ]);
  const samples = [{ poses: { wheel: turned, pinion: still } }];
  const moving = await checkSupport({
    ...model,
    samples: [{ poses: { wheel: turned, pinion: turned } }],
  });
  assert.deepEqual(moving, { floating: [], unheld: [] });
  const meshed = await checkSupport({
    ...model,
    samples: [
      ...samples,
      { poses: { wheel: turned, pinion: [...turned.slice(0, 6), 1] } },
    ],
  });
  assert.deepEqual(meshed, { floating: [], unheld: ["pinion"] });
});

test("a spring enclosed by its drum is held without touching it", async () => {
  const model = row([
    ["plate", 0],
    ["drum", 1],
    ["spring", 2.5],
  ]);
  const result = await checkSupport({
    ...model,
    samples: [],
    enclosed: [["spring", "drum"]],
  });
  assert.deepEqual(result, { floating: [], unheld: [] });
});
