// The dial plate: sunray, sunrise and sunset scales, tide and city marks, the
// 270 emblem; and the flange round it. Radii and angles from the press picture.
import {
  arcWord,
  at,
  band,
  black,
  dot,
  green,
  ink,
  onCircle,
  path,
  punch,
  radians,
  red,
  ring,
  sheet,
  tick,
  word,
  yellow,
} from "./type.js";

const o = [0, 0];

// Fine radial brushing and two broad sheens.
function sunray(ctx, radius) {
  let seed = 7;
  const random = () => (seed = (seed * 48271) % 2147483647) / 2147483647;
  // Bearing (turns from 12) and strength of the sheen.
  const sheen = ctx.createConicGradient(radians(90), 0, 0);
  [
    [0, 0.2],
    [0.1, 0.06],
    [0.25, 0.08],
    [0.36, 0.01],
    [0.44, 0.08],
    [0.53, 0.13],
    [0.65, 0],
    [0.78, 0.07],
    [0.88, 0.01],
    [1, 0.2],
  ].forEach(([turn, v]) =>
    // Conic gradients run anticlockwise here, with y up.
    sheen.addColorStop(1 - turn, `rgba(255,255,255,${v})`),
  );
  ctx.save();
  ctx.beginPath();
  ctx.arc(0, 0, radius, 0, 2 * Math.PI);
  ctx.fillStyle = "#030304";
  ctx.fill();
  ctx.fillStyle = sheen;
  ctx.fill();
  for (let i = 0; i < 1400; i++) {
    const light = random() > 0.5 ? 255 : 0;
    tick(
      ctx,
      o,
      random() * 360,
      0.5,
      radius,
      0.015 + 0.04 * random(),
      `rgba(${light},${light},${light},${0.01 + 0.03 * random()})`,
    );
  }
  ctx.restore();
}

// A sunrise or sunset scale: `hour(h)` is the bearing of a full hour.
function hours(ctx, from, to, first, hour) {
  band(ctx, o, 16.62, 16.99, from, to, black);
  band(ctx, o, 16.93, 17.1, from, to, yellow);
  for (let q = -2; q <= 14; q++) {
    const b = hour(first) + q * 3.75;
    if (b < from - 0.1 || b > to + 0.1) continue;
    if (q % 4 === 0) tick(ctx, o, b, 16.62, 16.94, 0.17);
    else tick(ctx, o, b, q % 2 ? 16.64 : 16.05, 16.94, 0.06);
  }
  for (let h = first; h < first + 4; h++)
    // The figures lie along the radius, upright at 9 and at 3 o'clock.
    word(ctx, String(h), at(o, 16.25, hour(h)), {
      cap: 0.78,
      narrow: 0.72,
      turn: hour(h) - (hour(h) > 180 ? 270 : 90),
    });
}

function cross270(ctx, center) {
  const points = [];
  for (let i = 0; i < 4; i++) {
    const b = 90 * i;
    points.push(
      at(center, 0.3, b - 45),
      at(center, 1.4, b - 24),
      at(center, 0.85, b),
      at(center, 1.4, b + 24),
    );
  }
  path(ctx, points, { stroke: "#b9bbbd", width: 0.06 });
  const small = { cap: 0.55, color: "#b9bbbd", turn: -8 };
  word(ctx, "2", [center[0] - 0.4, center[1] - 0.12], small);
  word(ctx, "7", [center[0], center[1] + 0.05], small);
  word(ctx, "0", [center[0] + 0.4, center[1] + 0.2], { ...small, cap: 0.4 });
}

function dial(ctx, { front }) {
  const { radius, counters, windows } = front.dial;
  sunray(ctx, radius);
  // Rim of each counter's recess.
  for (const [x, y, r] of Object.values(counters))
    ring(ctx, [x, y], r, r + 0.16, "rgba(0,0,0,0.55)");
  hours(ctx, 251.2, 307.6, 5, (h) => 270 + 15 * (h - 6));
  hours(ctx, 71.5, 127.4, 17, (h) => 90 + 15 * (h - 18));
  arcWord(ctx, "SUNRISE", o, 16.62, 314.9, { cap: 0.7, narrow: 0.74 });
  arcWord(ctx, "SUNSET", o, 16.66, 134.3, {
    cap: 0.7,
    narrow: 0.74,
    low: true,
  });

  // Rims of the apertures in the dial.
  for (const name of ["tide", "city", "leap", "weekday"])
    path(ctx, windows[name], { stroke: "rgba(150,152,156,0.4)", width: 0.12 });

  // Neap mark and index of the tide.
  word(ctx, "NT", [-11.17, -6.76], { cap: 0.68, color: green, turn: -17 });
  dot(ctx, [-11.02, -6.28], 0.11, green);
  path(
    ctx,
    [
      [-10.86, -5.72],
      [-11.28, -6.18],
      [-10.58, -6.32],
    ],
    { fill: red },
  );
  // The city index.
  path(
    ctx,
    [
      [10.74, -5.74],
      [10.62, -6.35],
      [11.3, -6.08],
    ],
    { fill: red },
  );
  cross270(ctx, [9.96, -9.31]);
  punch(ctx, Object.values(counters), Object.values(windows));
}

// The flange's top: the minute track.
function track(ctx) {
  ring(ctx, o, 18.84, 19.68, "#08090a");
  for (let m = 0; m < 300; m += 5)
    band(ctx, o, 18.99, 19.24, m * 1.2 + 0.25, m * 1.2 + 5.75, "#1b1c1f");
  ring(ctx, o, 18.9, 18.98, ink);
  ring(ctx, o, 19.25, 19.33, ink);
  for (let m = 0; m < 60; m++)
    tick(ctx, o, 6 * m, 18.9, 19.33, m % 5 ? 0.06 : 0.19);
}

// The floor under the sun rings: the slot they run in, and SWISS MADE.
function floor(ctx) {
  ring(ctx, o, 17.22, 18.84, "#050506");
  const slot = [];
  for (let b = 251; b <= 487.5; b += 1.5) slot.push(at(o, 18.74, b));
  for (let a = 0; a <= 180; a += 15)
    slot.push(
      at(
        o,
        18 + 0.74 * Math.cos(radians(a)),
        487.5 + 2.4 * Math.sin(radians(a)),
      ),
    );
  for (let b = 487.5; b >= 251; b -= 1.5) slot.push(at(o, 17.27, b));
  for (let a = 180; a >= 0; a -= 15)
    slot.push(
      at(o, 18 + 0.74 * Math.cos(radians(a)), 251 - 2.4 * Math.sin(radians(a))),
    );
  path(ctx, slot, { stroke: "#77797d", width: 0.07 });
  word(ctx, "SWISS MADE", [0, -18.5], { cap: 0.52, narrow: 0.82 });
}

export default [
  sheet("dial", o, 17.25, dial),
  sheet("flange", o, 19.72, track),
  // The flange's inner lip lies 0.68 below its top.
  sheet("flange", o, 19.72, floor, -0.67),
];
