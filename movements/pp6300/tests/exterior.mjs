// The outside as built against `measurements/exterior.json`: places and sizes
// of the solids and of the words on the name bar, each in units of its error.
// A planted 2 mm error must be reported.
import assert from "node:assert/strict";
import { test } from "node:test";
import { readFileSync } from "node:fs";
import { resolve } from "node:path";
import { buildShapes, describeParts, root } from "../cad/model.mjs";
import { openPool } from "../cad/pool.mjs";
import { movedBox } from "../cad/pose.mjs";

const m = JSON.parse(
  readFileSync(resolve(root, "measurements/exterior.json"), "utf8"),
);
// What drawing an outline by hand may add to a measured error, and the most
// errors a built feature may be out by.
const DRAWING = 0.1;
const LIMIT = 3;

const { parts, solids } = await describeParts();
const pool = openPool();
const { entries } = await buildShapes(pool, solids);
await pool.close();

const part = (id) => {
  const found = parts.find((p) => p.id === id);
  assert.ok(found, `no part ${id}`);
  return found;
};
// [xmin, ymin, zmin, xmax, ymax, zmax] of parts at rest, in the model.
const box = (...ids) => {
  const boxes = ids.map((id) =>
    movedBox(part(id).at, entries.get(part(id).shape).box),
  );
  return [0, 1, 2, 3, 4, 5].map((i) =>
    (i < 3 ? Math.min : Math.max)(...boxes.map((b) => b[i])),
  );
};
const centre = (b) => [(b[0] + b[3]) / 2, (b[1] + b[4]) / 2];
const size = (b) => [b[3] - b[0], b[4] - b[1]];
// The extent of the lines printed on a part.
const printed = (id) => {
  const points = part(id)
    .print.flatMap((p) => p.marks)
    .filter((mark) => mark.ink > 0xeeeeee)
    .flatMap((mark) => mark.points);
  const xs = points.map((p) => p[0]),
    ys = points.map((p) => p[1]);
  return [
    Math.min(...xs),
    Math.min(...ys),
    0,
    Math.max(...xs),
    Math.max(...ys),
    0,
  ];
};

function features() {
  const list = [];
  const add = (name, value, measured, sigma) =>
    list.push({ name, value, measured, sigma });
  const place = (name, [x, y], o, mirrored = false) => {
    add(`${name} x`, mirrored ? -x : x, o.x, o.sigma_x ?? o.sigma);
    add(`${name} y`, y, o.y, o.sigma_y ?? o.sigma);
  };

  // A figure's measured point is a pick on it, not the middle of its outline,
  // so it counts no better than the figures' common radius is known.
  const loose = m.hour_numeral_radius.sigma;
  for (const n of [1, 2, 3, 4, 5, 7, 8, 9, 10, 11]) {
    const b =
      n < 10 ? box(`numeral-${n}`) : box(`numeral-${n}-1`, `numeral-${n}-2`);
    const o = m.points[`num${n}`];
    place(`numeral ${n}`, centre(b), { ...o, sigma_x: loose, sigma_y: loose });
  }

  for (const [id, key] of [
    ["frame-isolator", "window_isolator"],
    ["frame-day-night", "window_daynight"],
    ["frame-alarm-bell", "window_alarm_bell"],
  ])
    place(id, centre(box(id)), m.points[key]);
  const frame = m.boxes.window_daynight_frame;
  size(box("frame-day-night")).forEach((v, i) =>
    add("day-night rim size", v, [frame.width, frame.height][i], frame.sigma),
  );
  const year = m.boxes.window_year_frame;
  place("year frame", centre(box("year-frame")), year, true);
  size(box("year-frame")).forEach((v, i) =>
    add("year frame size", v, [year.width, year.height][i], year.sigma),
  );

  for (const [id, key, mirrored] of [
    ["alarm-ring", "h24_rim", false],
    ["date-ring", "date_rim", false],
    ["hours24-disc", "top_rim", true],
    ["day-disc", "day_rim", true],
    ["month-disc", "month_rim", true],
    ["date-disc", "date_rim_cal", true],
  ]) {
    const ring = m.rings[key];
    place(id, centre(box(id)), ring, mirrored);
    add(`${id} radius`, size(box(id))[0] / 2, ring.r, ring.sigma_r);
  }

  for (const word of ["PATEK", "PHILIPPE"]) {
    const id = word === "PATEK" ? "bar-left" : "bar-right";
    const o = m.boxes[`word_${word}`];
    place(word, centre(printed(id)), o);
    add(`${word} width`, size(printed(id))[0], o.width, o.sigma);
    add(`${word} height`, size(printed(id))[1], o.height, o.sigma);
  }

  for (const [id, key, axis] of [
    ["reserve-going", "reserveMouvement", "reserveMouvement"],
    ["reserve-strike", "reserveSonnerie", "reserveSonnerie"],
  ]) {
    const arc = m.arcs[key],
      b = box(id),
      y = m.axes[axis].y;
    add(
      `${key} outer radius`,
      (b[4] - b[1]) / 2 / Math.cos((7.5 * Math.PI) / 180),
      arc.outer_radius,
      arc.sigma,
    );
    add(`${key} y`, centre(b)[1], y, arc.sigma);
  }

  // Hands: the length from the pivot to the tip, and the pivot itself.
  for (const [id, key, axis] of [
    ["hour-hand", "hourHome", "centre"],
    ["zone-hand", "hourLocal", "centre"],
    ["minute-hand", "minute", "centre"],
    ["alarm-hand", "alarm24", "alarm24"],
    ["date-hand", "dateTime", "dateTime"],
    ["going-reserve-hand", "reserveMouvement", "reserveMouvement"],
    ["strike-reserve-hand", "reserveSonnerie", "reserveSonnerie"],
    ["mode-hand", "strikeMode", "strikeMode"],
    ["crown-position-hand", "crownPosition", "crownPosition"],
    ["hour24-hand", "hour24", "hour24"],
    ["minute24-hand", "minute24", "hour24"],
    ["day-hand", "day", "day"],
    ["month-hand", "month", "month"],
    ["calendar-date-hand", "dateCalendar", "dateCalendar"],
    ["leap-hand", "leapYear", "dateCalendar"],
  ]) {
    const hand = m.hands[key],
      pivot = part(id).at.slice(4, 6),
      o = m.axes[axis],
      mirrored = o.face === "B";
    // As built a hand points to twelve from the origin, wherever it rests.
    add(
      `${id} length`,
      entries.get(part(id).shape).box[4],
      hand.length,
      hand.sigma_length,
    );
    place(`${id} pivot`, pivot, o, mirrored);
  }

  const c = m.case;
  // A sector as built, before it is turned to its place, reaches along x.
  add(
    "flank radius",
    entries.get(part("hobnail-4").shape).box[3],
    c.diameter.official / 2,
    0.05,
  );
  add("bezel step", box("bezel-time")[3], 22.2, 0.25);
  add(
    "case top",
    box("crystal-time")[5] - 5.35,
    c.z_ends.time,
    c.sigma_profile,
  );
  add(
    "case bottom",
    box("crystal-calendar")[2] - 5.35,
    c.z_ends.calendar,
    c.sigma_profile,
  );
  add(
    "lug outer width",
    size(box("lug-12-pod-left", "lug-12-pod-right"))[0],
    c.lug_outer_width.value,
    c.lug_outer_width.sigma,
  );
  add("crown diameter", size(box("crown"))[1], c.crown.diameter, c.crown.sigma);
  add("crown end", box("repeater-pusher")[3], c.crown.end_x, c.crown.sigma);
  return list;
}

const out = ({ value, measured, sigma }) =>
  Math.abs(value - measured) / Math.hypot(sigma, DRAWING);
const faults = (list) =>
  list
    .filter((f) => !(out(f) <= LIMIT))
    .map(
      (f) =>
        `${f.name}: ${f.value.toFixed(2)} against ${f.measured} (${out(f).toFixed(1)} errors)`,
    );

test("the outside is where it was measured", (t) => {
  const list = features();
  const worst = [...list].sort((a, b) => out(b) - out(a)).slice(0, 5);
  t.diagnostic(
    `${list.length} features; worst ` +
      worst.map((f) => `${f.name} ${out(f).toFixed(1)}`).join(", "),
  );
  assert.deepEqual(faults(list), []);
});

test("a feature 2 mm out is reported", () => {
  for (const f of features())
    assert.equal(
      faults([{ ...f, value: f.value + 2 }]).length,
      1,
      `${f.name} would pass 2 mm out`,
    );
});
