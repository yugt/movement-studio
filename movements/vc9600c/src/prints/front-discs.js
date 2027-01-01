// The discs of the astronomical module as read through the dial's windows.
// Their axes, sizes and angles are src/Exterior/Discs.elm, in layout.windows.
// Each print is drawn as the disc stands at Model.rest.
import {
  arcWord,
  at,
  band,
  dot,
  green,
  ink,
  onCircle,
  path,
  radians,
  red,
  ring,
  word,
} from "./front/type.js";
import { figures } from "./front/zodiac.js";

const face = "#0b0c0e";

// `item(ctx, k, bearing, turn)` draws item k as it stands at Model.rest; `turn`
// makes it upright when it is in the window.
function disc(name, [x, y], outer, draw) {
  const id = `astro.disc-${name}`;
  return {
    part: id,
    side: 1,
    center: [x, y],
    radius: outer,
    draw(ctx, layout) {
      const d = layout.windows.discs[id];
      if (Math.hypot(d.x - x, d.y - y) > 1e-6 || d.outer > outer)
        throw Error(`Print of ${id} does not match Exterior.Discs`);
      ctx.translate(-x, -y);
      const c = [x, y];
      ring(ctx, c, d.inner, d.outer, face);
      const place = (k) => d.window - k * d.pitch + d.rest;
      draw(ctx, c, d, place, layout.windows);
    },
  };
}

// Items at one radius, upright in the window.
const labels = (list, radius, options) => (ctx, c, d, place) =>
  list.forEach((label, k) =>
    word(ctx, label, at(c, radius, place(k)), {
      ...options,
      ...(options.colors && { color: options.colors(k) }),
      turn: place(k) - d.window,
    }),
  );

const digits = [..."0123456789"];

const year = (name, outer, radius) =>
  disc(
    name,
    [2.7, 13.7],
    outer,
    labels(digits, radius, { cap: 0.74, narrow: 0.68 }),
  );

// Stars scattered so that half a turn gives the same sky.
function stars(ctx, c) {
  let seed = 5;
  const random = () => (seed = (seed * 48271) % 2147483647) / 2147483647;
  for (let i = 0; i < 90; i++) {
    const r = 0.5 + 3.8 * Math.sqrt(random());
    const b = 180 * random();
    const size = random() < 0.15 ? 0.085 : 0.05;
    for (const half of [0, 180]) dot(ctx, at(c, r, b + half), size, "#e8e9ee");
  }
}

function moon(ctx, c, d) {
  dot(ctx, c, d.outer, "#05060a");
  stars(ctx, c);
  for (const half of [0, 180]) {
    const m = at(c, 2.45, d.rest + half);
    const shade = ctx.createRadialGradient(
      m[0] - 0.5,
      m[1] + 0.5,
      0.2,
      ...m,
      1.75,
    );
    shade.addColorStop(0, "#eeeeec");
    shade.addColorStop(1, "#b4b5b8");
    dot(ctx, m, 1.74, shade);
    let seed = 3;
    const random = () => (seed = (seed * 48271) % 2147483647) / 2147483647;
    for (let i = 0; i < 420; i++) {
      const r = 1.65 * Math.sqrt(random());
      dot(
        ctx,
        at(m, r, 360 * random()),
        0.02 + 0.03 * random() ** 3,
        "rgba(90,92,98,0.22)",
      );
    }
  }
}

// Four tides to a turn. Light inside the wave is low water, dark outside high;
// the green line, read at the index 199 degrees from the moon axis, runs from
// spring (inner) to neap (outer) tides.
function tide(ctx, c, d) {
  const wave = (radius) => {
    const points = [];
    for (let b = 0; b <= 360; b += 2) points.push(at(c, radius(b), b));
    return points;
  };
  const turned = d.rest - 37.2;
  ctx.save();
  ctx.beginPath();
  wave((b) => 5.4 + 0.8 * Math.cos(radians(4 * (b - turned - 229)))).forEach(
    ([x, y], i) => (i ? ctx.lineTo(x, y) : ctx.moveTo(x, y)),
  );
  ctx.arc(c[0], c[1], d.inner, 0, 2 * Math.PI, true);
  ctx.fillStyle = "#d4d5d7";
  ctx.fill("evenodd");
  ctx.restore();
  for (let k = 0; k < 4; k++) {
    const high = 183 + 90 * k + turned;
    arcWord(ctx, "HIGH", c, 5.5, high, { cap: 0.78, narrow: 0.68, low: true });
    arcWord(ctx, "LOW", c, 5.3, high + 47, {
      cap: 0.78,
      narrow: 0.68,
      low: true,
      color: "#16171a",
    });
  }
  path(
    ctx,
    wave((b) => 5.35 - 0.85 * Math.cos(radians(4 * (b - 199 - d.rest)))),
    { stroke: green, width: 0.13 },
  );
}

function city(ctx, c, d, place, { cities }) {
  for (const { name, hours } of cities) {
    const inner = Math.abs(hours) % 2 === 1;
    const bearing = place(hours);
    const radius = inner ? 3.91 : 4.74;
    // Long names are squeezed into their 30 degrees.
    const narrow = Math.min(0.72, 3.2 / name.length ** 0.9 / 1.1);
    arcWord(ctx, name, c, radius, bearing, {
      cap: 0.62,
      narrow,
      spacing: 0.03,
      low: true,
    });
    if (inner)
      path(
        ctx,
        [
          at(c, 4.72, bearing),
          at(c, 4.43, bearing - 2.5),
          at(c, 4.43, bearing + 2.5),
        ],
        { fill: green },
      );
  }
}

const seasons = [
  ["SPRING", 45],
  ["SUMMER", 135],
  ["AUTUMN", 225],
  ["WINTER", 315],
];

function zodiac(ctx, c, d, place, { constellations }) {
  ring(ctx, c, 2.5, 4.02, "#2f3135");
  ring(ctx, c, 4.02, d.outer, "#050607");
  for (const [name, longitude] of seasons)
    arcWord(ctx, name, c, 3.22, place(longitude), {
      cap: 0.84,
      narrow: 0.66,
      low: true,
    });
  // EQ at the equinoxes, SOL at the solstices.
  for (const [name, longitude] of [
    ["EQ", 0],
    ["SOL", 90],
    ["EQ", 180],
    ["SOL", 270],
  ])
    onCircle(ctx, name, c, 3.22, place(longitude), {
      cap: 0.74,
      narrow: 0.6,
      below: 180,
      color: name === "EQ" ? green : red,
    });
  constellations.forEach(({ name, from }, i) => {
    const next = constellations[(i + 1) % constellations.length].from;
    const span = (next - from + 360) % 360;
    const middle = place(from + span / 2);
    path(ctx, [at(c, 4.05, place(from)), at(c, 5.85, place(from))], {
      stroke: "#8d8f93",
      width: 0.05,
      closed: false,
    });
    const arc = radians(span) * 4.95;
    const size = Math.min(0.92, 0.5 * arc);
    ctx.save();
    ctx.translate(...at(c, 4.98, middle));
    ctx.rotate(-radians(middle + 180));
    ctx.scale(size, Math.max(size, 0.6));
    ctx.fillStyle = ctx.strokeStyle = ink;
    ctx.lineCap = ctx.lineJoin = "round";
    figures[name](ctx);
    ctx.restore();
  });
}

const words = { cap: 0.92, narrow: 0.74 };

export default [
  year("year-1000", 3.98, 3.48),
  year("year-100", 3.2, 2.96),
  year("year-10", 2.68, 2.44),
  year("year-1", 2.16, 1.92),
  disc(
    "day",
    [-5.74, 10.31],
    4.45,
    labels("MON TUE WED THU FRI SAT SUN".split(" "), 3.05, words),
  ),
  disc(
    "month",
    [5.79, 10.29],
    4.45,
    labels(
      "JAN FEB MAR APR MAY JUN JUL AUG SEP OCT NOV DEC".split(" "),
      3.05,
      words,
    ),
  ),
  disc(
    "weekday",
    [-8.87, 11.5],
    1.7,
    labels([..."1234567"], 1.24, { cap: 0.72, weight: 600, color: green }),
  ),
  disc(
    "leap",
    [8.79, 11.5],
    1.6,
    labels([..."4123"], 1.21, {
      cap: 0.46,
      colors: (k) => (k ? ink : red),
    }),
  ),
  disc("moon", [-8.86, 0], 4.4, moon),
  disc("tide", [-8.86, 0], 6.3, tide),
  disc("city", [9.12, -1.07], 5.5, city),
  disc("zodiac", [0, -10.12], 5.9, zodiac),
];
