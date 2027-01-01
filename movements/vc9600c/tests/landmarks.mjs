// The exterior of the model against measurements/exterior.json. Every value is a deviation in units of the
// measurement's error, so one limit serves lengths from hundredths to tenths of a millimetre.
import { readFileSync } from "node:fs";
import initOC from "replicad-opencascadejs";
import { buildSolid, tessellateShape } from "../../../shared/cad/kernel.mjs";

const measured = JSON.parse(
  readFileSync(new URL("../measurements/exterior.json", import.meta.url)),
);

// Errors assumed here, in mm and degrees, where the file gives none.
const assumed = { hand: 0.1, window: 0.15, control: 0.1, angle: 1 };

const round = (id, part) => ({ id, part, type: "round" });

// [circle of exterior.json, part whose outline it is]. Back circles are seen from the back, so x flips.
const circles = [
  round("calendar_outer", "calendar-counter"),
  round("zone_outer", "zone-counter"),
  round("moon_outer", "moon-counter"),
  round("sun_outer", "sun-counter"),
  round("earth_dome", "earth"),
  round("crystal_seat", "case_crystal_front"),
  round("case_outer", "case_bezel"),
  round("back_glass", "case_crystal_back"),
  round("back_reserve_channel_outer", "back-reserve-cover"),
  round("back_month_outer", "back-month-ring"),
  round("back_month_inner", "back-seconds-ring"),
  round("back_seconds_inner", "back-hour-ring"),
  round("back_track_outer", "back-sky-bezel"),
  round("green_disc_outer", "back-star-disc"),
  round("counter_disc", "back-counter-disc"),
];

const hands = {
  hour: "hour-hand",
  minute: "minute-hand",
  zone_hour: "zone-hour-hand",
  zone_minute: "zone-minute-hand",
};

const windows = ["year", "day", "month", "leap", "tide", "city"];

// Seen from the front, clockwise from 12.
const controls = {
  crown: "case_crown",
  pusher_upper: "case_pusher_upper",
  pusher_lower: "case_pusher_lower",
};

const extent = (points) => {
  const xs = points.map((p) => p[0]);
  const ys = points.map((p) => p[1]);
  return [Math.min(...xs), Math.max(...xs), Math.min(...ys), Math.max(...ys)];
};

const turn = (a, b) => ((a - b + 540) % 360) - 180;

export async function outlines(data) {
  const oc = await initOC();
  const cache = new Map();
  return (id) => {
    if (!cache.has(id)) {
      const part = data.parts.find((p) => p.id === id);
      if (!part) throw Error("No part " + id);
      const shape = buildSolid(oc, part.solid);
      const { positions } = tessellateShape(oc, shape, {
        linear: 0.004,
        angular: 0.1,
      });
      shape.delete();
      const points = [];
      for (let i = 0; i < positions.length; i += 3)
        points.push([positions[i], positions[i + 1]]);
      cache.set(id, points);
    }
    return cache.get(id);
  };
}

// [{ name, model, measured, sigma, units }], units = |model - measured| / sigma.
export function compare(data, outline) {
  const rows = [];
  const row = (name, model, value, sigma, difference = model - value) =>
    rows.push({
      name,
      model,
      measured: value,
      sigma,
      units: Math.abs(difference) / sigma,
    });

  for (const { id, part } of circles) {
    const m = measured.circles[id];
    const [x0, x1, y0, y1] = extent(outline(part));
    const flip = m.face === "B" ? -1 : 1;
    row(id + " radius", (x1 - x0) / 2, m.radius, m.sigma);
    row(id + " x", (flip * (x0 + x1)) / 2, m.x, m.sigma);
    row(id + " y", (y0 + y1) / 2, m.y, m.sigma);
  }
  for (const [name, part] of Object.entries(hands)) {
    const m = measured.hands[name];
    const length = Math.max(
      ...outline(part).map(([x, y]) =>
        Math.hypot(x - m.centre[0], y - m.centre[1]),
      ),
    );
    row(name + " hand length", length, m.length, assumed.hand);
  }
  for (const name of windows) {
    const model = extent(data.layout.front.dial.windows[name]);
    const value = extent(measured.polygons["window_" + name].vertices);
    ["left", "right", "bottom", "top"].forEach((side, i) =>
      row(`${name} window ${side}`, model[i], value[i], assumed.window),
    );
  }
  for (const [name, part] of Object.entries(controls)) {
    const m = measured.controls[name];
    const a = (m.angle * Math.PI) / 180;
    const along = [Math.sin(a), Math.cos(a)];
    const points = outline(part).map(([x, y]) => ({
      out: x * along[0] + y * along[1],
      side: x * along[1] - y * along[0],
    }));
    const end = Math.max(...points.map((p) => p.out));
    const sides = points.map((p) => p.side);
    const low = Math.min(...sides);
    const high = Math.max(...sides);
    const bearing =
      m.angle + (Math.atan2((low + high) / 2, end) * 180) / Math.PI;
    row(name + " end radius", end, m.outer_r ?? m.end_r, assumed.control);
    row(name + " diameter", high - low, m.diameter, assumed.control);
    row(
      name + " bearing",
      bearing,
      m.angle,
      assumed.angle,
      turn(bearing, m.angle),
    );
  }
  return rows;
}
