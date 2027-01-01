// The day-length ring with its scale, the sunrise and sunset rings, and the Sun
// on the sapphire ring. A moving ring is printed as it stands at Model.rest.
import {
  arcWord,
  at,
  band,
  dot,
  onCircle,
  path,
  radians,
  sheet,
  tick,
  yellow,
} from "./type.js";

const o = [0, 0];
const dark = "#08090a";

// 15 degrees an hour; 9 h stands at 332 degrees.
const hour = (h) => 332 + 15 * (h - 9);

function day(ctx) {
  band(ctx, o, 17.28, 18.73, 304, 433, "#f4f4f2");
  // Perforated end: the white fades out before 5 o'clock.
  for (let row = 0; row < 9; row++)
    for (let b = 63 + (row % 2) * 0.35; b < 73; b += 0.7)
      dot(ctx, at(o, 17.35 + 0.16 * row, b), 0.03 + 0.005 * (b - 63), dark);
  band(ctx, o, 17.28, 18.73, 72.5, 82, dark);
  band(ctx, o, 17.36, 17.47, 324.7, 77, "#d8646c");
  for (let q = 0; q <= 30; q++) {
    const b = 324.7 + 3.75 * q;
    if (q % 4 === 0) tick(ctx, o, b, 17.47, 18.26, 0.07, "#222326");
    // A quarter hour; the figures stand on the hours.
    else if (q % 2) tick(ctx, o, b, 17.47, 17.85, 0.05, "#222326");
  }
  const figure = { cap: 0.86, narrow: 0.56, color: "#222326", below: 0 };
  for (let h = 9; h <= 15; h++)
    onCircle(ctx, String(h), o, 18.05, hour(h), figure);
  onCircle(ctx, "16", o, 18.05, hour(16), { ...figure, color: "#55575b" });
  arcWord(ctx, "DURATION", o, 17.93, 316.9, {
    cap: 0.72,
    narrow: 0.68,
    color: "#222326",
  });
}

// Lines that thin out towards the triangle, from the ring's open end.
function hatch(ctx, bearing, way) {
  for (let i = 0; i < 9; i++) {
    const b = bearing + way * 0.55 * i;
    tick(ctx, o, b, 17.29, 18.72, 0.17 - 0.015 * i, dark);
  }
}

function sunrise(ctx, { front }) {
  const b = front.moving["sunrise-ring"].rest;
  band(ctx, o, 17.28, 18.73, b - 7, b + 66, "#f4f4f2");
  band(ctx, o, 17.28, 18.73, b - 7, b - 4.6, dark);
  hatch(ctx, b - 4.6, 1);
}

function sunset(ctx, { front }) {
  const b = front.moving["sunset-ring"].rest;
  const shade = ctx.createConicGradient(radians(90 - b), 0, 0);
  // Darkest far from the triangle, under the day-length ring.
  shade.addColorStop(0, "#222327");
  shade.addColorStop(0.1, "#121316");
  shade.addColorStop(0.9, "#050506");
  shade.addColorStop(1, "#222327");
  band(ctx, o, 17.28, 18.73, b - 46, b + 6, shade);
  band(ctx, o, 17.28, 18.73, b + 4.8, b + 6, "#08090a");
  hatch(ctx, b + 4.8, -1);
}

function sun(ctx, { front }) {
  const b = front.moving["sun-ring"].rest;
  const place = at(o, 17.93, b);
  dot(ctx, place, 0.63, "#5a5330");
  dot(ctx, place, 0.57, yellow);
  path(ctx, [at(o, 17.42, b), at(o, 18.44, b)], {
    stroke: "#222326",
    width: 0.09,
    closed: false,
  });
}

export default [
  sheet("day-length-ring", o, 18.75, day),
  sheet("sunrise-ring", o, 18.75, sunrise),
  sheet("sunset-ring", o, 18.75, sunset),
  sheet("sun-ring", o, 18.75, sun),
];
