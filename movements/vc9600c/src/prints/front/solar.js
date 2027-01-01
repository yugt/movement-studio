// The solar counter, the Earth and the Sun's socket.
import {
  arcWord,
  at,
  band,
  black,
  dot,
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

const axis = [0, -10.12];
const ball = [5.74, -10.136];
const gold = "#d7b93e";

function counter(ctx, { front }) {
  const c = axis;
  ring(ctx, c, 0.4, 7.31, "#141517");
  ring(ctx, c, 6.22, 7.31, "#1a1b1e");
  ring(ctx, c, 7.2, 7.31, "#0d0e10");

  // Culmination: 6 degrees a minute, 12:30 at the bottom. Height: its own angle.
  for (const [from, to] of [
    [120, 300],
    [20, 68],
  ]) {
    band(ctx, c, 6.07, 6.24, from, to, black);
    band(ctx, c, 5.93, 6.08, from, to, gold);
  }
  for (let m = 20; m <= 50; m++) {
    if (m % 5 === 0) {
      tick(ctx, c, 6 * m, 6.06, 6.3, 0.17);
      const figure = { cap: 0.72, narrow: 0.62 };
      if (m !== 35) onCircle(ctx, String(m), c, 6.76, 6 * m, figure);
      else {
        // 12ᴴ35, read from the left along the lower rim.
        onCircle(ctx, "12", c, 6.76, 214.6, figure);
        onCircle(ctx, "H", c, 6.62, 210.6, { cap: 0.38, narrow: 0.8 });
        onCircle(ctx, "35", c, 6.76, 206.4, figure);
      }
    } else tick(ctx, c, 6 * m, 6.25, 6.92, 0.05);
  }
  for (const [label, b] of [
    ["20", 20],
    ["46°", 46],
    ["68", 68],
  ]) {
    tick(ctx, c, b, 6.06, 6.3, 0.15);
    onCircle(ctx, label, c, 6.76, b, { cap: 0.74, narrow: 0.64 });
  }
  for (const b of [33, 57]) tick(ctx, c, b, 6.22, 6.85, 0.05);
  const title = { cap: 0.68, narrow: 0.66, spacing: 0.02 };
  arcWord(ctx, "CULMINATION", c, 6.64, 331.5, title);
  arcWord(ctx, "HEIGHT", c, 6.64, 1.2, title);
  tick(ctx, c, 349.6, 6.25, 7.08, 0.06);
  for (const [b, way] of [
    [312.5, -1],
    [13, 1],
  ])
    path(ctx, [at(c, 6.88, b), at(c, 6.4, b), at(c, 6.64, b + 1.9 * way)], {
      fill: ink,
    });

  // Equation of time: 6 degrees a minute, 0 at 324.
  band(ctx, c, 3.93, 5.83, 232, 417, "#eeeeec");
  band(ctx, c, 4.02, 4.13, 232, 415, black);
  band(ctx, c, 3.86, 3.99, 228, 413, gold);
  for (let m = -15; m <= 15; m++)
    tick(ctx, c, 324 + 6.04 * m, 4.1, 4.56, m % 5 ? 0.06 : 0.12, black);
  for (const m of [-15, -10, -5, 0, 5, 10, 15])
    onCircle(
      ctx,
      m === 0 ? "-0+" : String(Math.abs(m)),
      c,
      5.14,
      324 + 6.04 * m,
      { cap: 0.86, narrow: 0.58, color: black, below: 0 },
    );

  const label = { cap: 0.69, narrow: 0.68 };
  arcWord(ctx, "TIME EQUATION", c, 3.2, 323, label);
  arcWord(ctx, "DECLINATION", c, 3.2, 93, label);

  // Declination: its own angle from 3 o'clock, north above.
  band(ctx, c, 3.95, 5.83, 57.5, 121, "#b9babc");
  band(ctx, c, 4.02, 4.14, 66.6, 113.4, red);
  for (const b of [66.6, 113.4]) tick(ctx, c, b, 4.02, 4.5, 0.09, red);
  for (let i = -5; i <= 5; i++)
    tick(ctx, c, 90 + (23.4 / 6) * i, 4.1, i % 3 ? 4.44 : 4.62, 0.05, red);
  for (const [text, b] of [
    ["-23°4", 69],
    ["+23°4", 111],
  ])
    word(ctx, text, at(c, 5.17, b), {
      cap: 0.66,
      narrow: 0.6,
      color: red,
      turn: b - 90,
    });
  band(ctx, c, 4.1, 5.83, 121.5, 136.5, "#e9e9e7");

  // The Sun's socket.
  tick(ctx, c, 90, 4.1, 4.8, 0.1, red);
  dot(ctx, ball, 1.03, red);
  dot(ctx, ball, 0.91, "#17181b");

  // Zodiac window: bezel and the index below it.
  const { zodiac } = front.dial.windows;
  path(ctx, zodiac, { stroke: "#101113", width: 0.14 });
  punch(ctx, [], [zodiac]);
  band(ctx, c, 5.9, 6.04, 120, 240, yellow);
  path(ctx, [at(c, 5.5, 180), at(c, 5.9, 177.5), at(c, 5.9, 182.5)], {
    fill: red,
  });
}

// Coastlines in a disc of radius 1, drawn freehand: the Atlantic side.
const lands = [
  // North America
  "-.75,.6 -.5,.78 -.2,.86 -.12,.7 -.3,.62 -.18,.52 -.34,.4 -.4,.22 -.52,.12 -.46,.02 -.62,.08 -.72,.24 -.86,.3",
  // South America
  "-.46,-.04 -.3,-.06 -.06,-.22 -.14,-.36 -.24,-.46 -.32,-.66 -.42,-.8 -.46,-.56 -.5,-.34 -.56,-.18",
  // Greenland
  "-.08,.9 .14,.94 .12,.8 0,.72",
  // Europe
  ".18,.5 .24,.66 .38,.72 .36,.82 .62,.74 .86,.46 .6,.42 .5,.5 .42,.4 .34,.46 .26,.4",
  // Africa
  ".2,.34 .42,.36 .58,.3 .68,.12 .86,.08 .7,-.12 .68,-.34 .54,-.56 .44,-.4 .42,-.16 .3,-.02 .14,.04 .1,.2",
].map((outline) => outline.split(" ").map((p) => p.split(",").map(Number)));

function earth(ctx, { front }) {
  const c = axis;
  ctx.save();
  ctx.translate(...c);
  ctx.rotate(-radians(front.moving.earth.rest));
  const sea = ctx.createRadialGradient(-0.8, 0.8, 0.2, 0, 0, 2.46);
  sea.addColorStop(0, "#d6d7d9");
  sea.addColorStop(1, "#8f9195");
  dot(ctx, [0, 0], 2.44, sea);
  let seed = 11;
  const random = () => (seed = (seed * 48271) % 2147483647) / 2147483647;
  for (const land of lands)
    path(
      ctx,
      land.map(([x, y]) => [2.44 * x, 2.44 * y]),
      { fill: "rgba(100,103,108,0.75)" },
    );
  // The sandblasted grain.
  for (let i = 0; i < 1500; i++) {
    const r = 2.4 * Math.sqrt(random());
    const a = 2 * Math.PI * random();
    dot(
      ctx,
      [r * Math.cos(a), r * Math.sin(a)],
      0.025,
      random() > 0.5 ? "rgba(255,255,255,0.45)" : "rgba(40,42,46,0.25)",
    );
  }
  path(
    ctx,
    [
      [-2.45, 0],
      [2.45, 0],
    ],
    { stroke: red, width: 0.11, closed: false },
  );
  word(ctx, "N", [0, 1.4], { cap: 0.62, color: red });
  word(ctx, "S", [0, -1.4], { cap: 0.62, color: red });
  ctx.restore();
}

export default [
  sheet("sun-counter", axis, 7.33, counter),
  sheet("earth", axis, 2.48, earth),
];
