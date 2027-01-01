import assert from "node:assert/strict";
import { test } from "node:test";
import { trayLayout } from "../renderer/tray.js";

// The drawn size of a large part, and the grid, for a tray of `count` parts.
function tray(count, width, height) {
  const labels = { style: {} };
  let scale;
  trayLayout(
    labels,
    count,
    width,
    height,
  )(
    {
      position: { set() {} },
      rotation: { set() {} },
      scale: { setScalar: (s) => (scale = s) },
    },
    0,
    19,
  );
  return { size: scale * 19, columns: labels.style.gridTemplateColumns };
}

test("a tray of a hundred parts keeps labelled cells", () => {
  assert.equal(tray(100, 920, 690).columns, "repeat(11,1fr)");
});

test("parts stay visible in a tray of five hundred", () => {
  assert.ok(tray(501, 920, 690).size > 25);
  assert.ok(tray(501, 378, 1570).size > 25);
});
