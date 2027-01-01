// The calendar, second time zone and moon counters.
import {
  at,
  band,
  black,
  dot,
  green,
  ink,
  onCircle,
  path,
  punch,
  red,
  ring,
  sheet,
  tick,
  word,
} from "./type.js";

// A flat centre a little lighter than the rim, as the lacquer reads.
function lacquer(ctx, [x, y], radius, middle, edge) {
  const shade = ctx.createRadialGradient(x, y, 0, x, y, radius);
  shade.addColorStop(0, middle);
  shade.addColorStop(1, edge);
  dot(ctx, [x, y], radius, shade);
}

function calendar(ctx, { front }) {
  const { counters, windows } = front.dial;
  const [x, y, radius] = counters.calendar;
  const c = [x, y];
  ring(ctx, c, 5.76, radius, "#202124");
  ring(ctx, c, 4.33, 5.76, "#f3f3f1");
  lacquer(ctx, c, 4.33, "#45474b", "#303236");
  ring(ctx, c, radius - 0.06, radius, "#0e0f11");
  ring(ctx, c, 5.73, 5.81, "#17181a");
  for (let w = 1; w <= 52; w++) {
    const b = (360 / 52) * w;
    if (w % 2) dot(ctx, at(c, 6.33, b), 0.09, ink);
    else
      onCircle(ctx, String(w), c, 6.33, b, {
        cap: 0.74,
        narrow: 0.62,
        color: w === 52 ? green : ink,
      });
  }
  for (let d = 1; d <= 31; d++) {
    const b = (360 / 31) * d;
    if (d % 2 === 0) dot(ctx, at(c, 5.03, b), 0.1, black);
    else
      onCircle(ctx, String(d), c, 5.03, b, {
        cap: 1.08,
        narrow: 0.54,
        weight: 400,
        color: d === 31 ? red : black,
        below: 80,
      });
  }
  const frames = [windows.year, windows.day, windows.month];
  for (const frame of frames)
    path(ctx, frame, { stroke: "#8c8f93", width: 0.12 });
  punch(ctx, [], frames);
}

function zone(ctx, { front }) {
  const { counters, windows } = front.dial;
  const [x, y, radius] = counters.zone;
  const c = [x, y];
  ring(ctx, c, 4.23, radius, "#101114");
  // Night above, day below.
  band(ctx, c, 2.81, 4.23, 270, 450, "#060708");
  band(ctx, c, 2.81, 4.23, 90, 270, "#eeeeec");
  lacquer(ctx, c, 2.81, "#3c3e42", "#222326");
  ring(ctx, c, 5.61, 5.67, ink);
  ring(ctx, c, 5.34, 5.4, ink);
  for (let m = 0; m < 60; m++)
    tick(ctx, c, 6 * m, 5.36, 5.65, m % 5 ? 0.05 : 0.14);
  for (const m of [5, 15, 25, 35, 45, 55]) tick(ctx, c, 6 * m, 4.65, 5.4, 0.08);
  for (const m of [60, 10, 20, 40, 50])
    onCircle(ctx, String(m), c, 4.8, 6 * m, { cap: 0.68, narrow: 0.65 });
  for (let h = 1; h <= 24; h++) {
    const b = 15 * h;
    const day = h > 6 && h <= 18;
    const color = day ? black : ink;
    if (h % 2) dot(ctx, at(c, 3.52, b), 0.11, color);
    else
      onCircle(ctx, String(h), c, 3.52, b, {
        cap: 1.06,
        narrow: 0.62,
        weight: 500,
        // 18 straddles the change of colour.
        color: h === 18 || h === 6 ? "#8f9194" : color,
      });
  }
  path(ctx, windows.city, { stroke: "#1d1e21", width: 0.12 });
  punch(ctx, [], [windows.city]);
}

function moon(ctx, { front }) {
  const { counters, windows } = front.dial;
  const [x, y, radius] = counters.moon;
  const c = [x, y];
  lacquer(ctx, c, radius, "#0a0b0d", "#030405");
  ring(ctx, c, radius - 0.07, radius, "#090a0c");
  // Age track: 29 1/2 days from 9 o'clock over the top to 3.
  band(ctx, c, 4.47, 4.87, 270, 450, "#e9e9e7");
  for (let i = 0; i < 29; i++)
    band(
      ctx,
      c,
      4.55,
      4.79,
      270 + (180 / 29.5) * i + 0.9,
      270 + (180 / 29.5) * (i + 1) - 0.5,
      "#0a0b0d",
    );
  for (const [label, age] of [
    ["0", 0],
    ["5", 5],
    ["10", 10],
    ["15", 15],
    ["20", 20],
    ["25", 25],
    ["29½", 29.5],
  ])
    onCircle(ctx, label, c, 5.31, 270 + (180 / 29.5) * age, {
      cap: 0.64,
      narrow: 0.7,
      below: 0,
    });

  const name = { cap: 0.72, narrow: 0.74, weight: 700, color: "#d9dadc" };
  word(ctx, "VACHERON CONSTANTIN", [-8.82, -1.69], name);
  word(ctx, "GENEVE", [-8.84, -2.66], { ...name, cap: 0.62, narrow: 0.8 });
  word(ctx, "ST", [-10.02, -3.52], { cap: 0.68, color: green, turn: 17 });
  dot(ctx, [-10.14, -4.0], 0.11, green);

  const holes = [windows.moon, windows.tide];
  for (const hole of holes)
    path(ctx, hole, { stroke: "rgba(140,142,146,0.4)", width: 0.12 });
  punch(ctx, [], holes);
}

export default [
  sheet("calendar-counter", [0, 10.37], 6.9, calendar),
  sheet("zone-counter", [8.78, 0], 5.7, zone),
  sheet("moon-counter", [-8.86, 0], 5.76, moon),
];
