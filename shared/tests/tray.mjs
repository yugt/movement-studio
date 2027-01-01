import assert from "node:assert/strict";
import { test } from "node:test";
import { CELL, trayLayout } from "../renderer/tray.js";

const grid = (count, scroll) => {
  const labels = { style: {}, scrollTop: 0 };
  const slot = trayLayout(labels, count, 822, 700, scroll);
  const place = (index) => {
    let at;
    slot(
      {
        position: { set: (x, y) => (at = [x, y]) },
        rotation: { set() {} },
        scale: { setScalar() {} },
      },
      index,
      10,
      false,
    );
    return at;
  };
  return { labels, place };
};

test("a tray of very many parts keeps its cells and scrolls", () => {
  const { labels, place } = grid(540, true);
  assert.match(
    labels.style.gridTemplateRows,
    new RegExp(`repeat\\(\\d+,${CELL}px\\)`),
  );
  assert.equal(labels.style.overflowY, "auto");
  const before = place(539)[1];
  labels.scrollTop = 100;
  assert.equal(place(539)[1], before + 100);
});

test("a short tray, or one that has not asked, fits the canvas as before", () => {
  for (const [count, scroll] of [
    [60, true],
    [540, false],
  ]) {
    const { labels } = grid(count, scroll);
    assert.match(labels.style.gridTemplateRows, /1fr/);
    assert.equal(labels.style.overflowY, "");
  }
});
