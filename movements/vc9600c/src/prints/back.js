// The star face. Every patch is drawn as seen from the back: x right, y up.
// Radii are millimetres and `cw` degrees clockwise from 12. Discs are drawn as
// they stand in the rest pose of src/Model.elm and turn with their parts.
import { circle, polyline, sector, text } from "./kit.js";
import sky from "./stars.json";

const red = "#cf2a27";
const green = "#2db486";
const gold = "#d2a93c";
const ink = "#141517";
const paper = "#fbfcfb";

const rad = (degrees) => (degrees * Math.PI) / 180;
const math = (cw) => rad(90 - cw);
const at = (r, cw) => [r * Math.cos(math(cw)), r * Math.sin(math(cw))];
const ring = (ctx, inner, outer, fill) =>
  sector(ctx, { inner, outer, from: 0, to: 2 * Math.PI, fill });
const radial = (ctx, cw, from, to, width, color) =>
  polyline(ctx, [at(from, cw), at(to, cw)], { width, color });

// A condensed figure or name on radius `r`, its top away from the centre
// ("out") or towards it ("in").
function label(ctx, string, r, cw, { up = "out", narrow = 0.7, ...options }) {
  ctx.save();
  ctx.translate(...at(r, cw));
  ctx.rotate(rad(up === "out" ? -cw : 180 - cw));
  ctx.scale(narrow, 1);
  text(ctx, string, [0, 0], options);
  ctx.restore();
}

// Sky.Map: the sky chart in the rest pose, 29 August 2025 at 10:10.
const marker = 237;
const latitude = rad(46.204);
const redRadius = 11.516;
const fromPole = (dec) => (redRadius * 0.735 * (90 - dec)) / 90;
const polar = (r, ccw) => [r * Math.cos(rad(ccw)), r * Math.sin(rad(ccw))];

function restDiscAngle() {
  const civil = 9372 + 10 / 24 + 10 / 1440;
  const days = 2451544.5 + civil - 1 / 24 - 2451545;
  const sidereal =
    280.46061837 +
    360.98564736629 * days +
    0.000387933 * (days / 36525) ** 2 +
    6.143;
  return (marker + sidereal) % 360;
}

function horizon(azimuth) {
  const a = rad(azimuth);
  const dec = Math.asin(Math.cos(latitude) * Math.cos(a));
  const hour = Math.atan2(-Math.sin(a), -Math.cos(a) * Math.sin(latitude));
  return polar(fromPole(dec / rad(1)), marker + hour / rad(1));
}

function clipped(ctx, r, draw) {
  ctx.save();
  ctx.beginPath();
  ctx.arc(0, 0, r, 0, 2 * Math.PI);
  ctx.clip();
  draw();
  ctx.restore();
}

function skyChart(ctx) {
  const disc = restDiscAngle();
  const place = ([ra, dec]) => polar(fromPole(dec), disc - ra);
  clipped(ctx, 11.35, () => {
    circle(ctx, [0, 0], 11.35, { width: 0, fill: "rgba(12,14,18,0.2)" });
    for (const line of sky.lines) {
      polyline(ctx, line.map(place), { width: 0.032, color: paper });
      for (const vertex of line)
        circle(ctx, place(vertex), 0.055, { width: 0, fill: paper });
    }
    for (const [ra, dec, magnitude] of sky.stars) {
      const size = Math.min(0.24, Math.max(0.05, 0.185 - 0.04 * magnitude));
      circle(ctx, place([ra, dec]), size, { width: 0, fill: paper });
    }
    // The grey circle is the watch's ecliptic, set towards right ascension 18 h.
    circle(ctx, polar(0.142 * redRadius, disc - 270), 0.681 * redRadius, {
      width: 0.055,
      color: "#a9adad",
    });
    circle(ctx, [0, 0], 0.696 * redRadius, { width: 0.08, color: "#d6d25e" });
  });
}

function shade(ctx) {
  clipped(ctx, 11.35, () => {
    circle(ctx, [0, 0], 11.35, { width: 0, fill: "rgba(12,14,18,0.05)" });
    polyline(
      ctx,
      Array.from({ length: 180 }, (_, i) => horizon(2 * i)),
      { width: 0, closed: true, fill: "rgba(4,5,8,0.62)" },
    );
  });
  polyline(ctx, [polar(7.5, marker), polar(9.5, marker)], {
    width: 0.32,
    color: green,
  });
}

function skyBezel(ctx) {
  ring(ctx, 11.4, 12.06, paper);
  for (let i = 0; i < 120; i++) {
    const heavy = i % 10 === 0;
    radial(ctx, 3 * i, 11.6, 12.0, heavy ? 0.2 : 0.07, ink);
  }
  circle(ctx, [0, 0], 12.02, { width: 0.05, color: ink });
  ring(ctx, 11.4, 11.55, red);
}

function skyHours(ctx) {
  ring(ctx, 12.07, 13.58, "rgba(10,11,14,0.38)");
  const cardinal = ["N", "E", "S", "W"];
  for (let quarter = 0; quarter < 96; quarter++) {
    const cw = 32 - 3.75 * quarter;
    if (quarter % 4)
      radial(ctx, cw, quarter % 2 ? 12.85 : 12.5, 13.2, 0.06, "#d7dada");
    else {
      const hour = quarter / 4;
      const point = hour % 6 === 0;
      label(ctx, point ? cardinal[hour / 6] : String(hour), 12.78, cw, {
        up: "in",
        size: 1.42,
        narrow: 0.65,
        weight: point ? 500 : 400,
        color: point ? gold : "#dfe2e2",
      });
    }
  }
}

function secondsRing(ctx) {
  ring(ctx, 13.59, 15.09, paper);
  circle(ctx, [0, 0], 13.77, { width: 0.07, color: ink });
  for (let half = 0; half < 120; half++)
    if (half % 10) radial(ctx, 3 * half, 14.02, 14.97, 0.085, "#55585a");
  for (let n = 5; n <= 60; n += 5) {
    const cw = 6 * n;
    radial(ctx, cw, 13.59, 13.77, 0.24, ink);
    label(ctx, String(n), 14.48, cw, {
      up: cw % 360 > 90 && cw < 270 ? "in" : "out",
      size: 1.18,
      narrow: 0.72,
      weight: 500,
      color: n === 60 ? red : ink,
    });
  }
}

const months = "JAN FEB MAR APR MAY JUN JUL AUG SEP OCT NOV DEC".split(" ");
const counterAxis = [0, 12.09];

function monthRing(ctx) {
  ring(ctx, 15.1, 17.02, "#898c8b");
  months.forEach((name, i) => {
    label(ctx, name, 15.98, 15 + 30 * i, {
      up: "in",
      size: 1.52,
      narrow: 0.74,
      color: paper,
    });
    radial(ctx, 30 * i, 15.1, 16.5, 0.07, paper);
  });
  ctx.save();
  ctx.globalCompositeOperation = "destination-out";
  circle(ctx, counterAxis, 4.62, { width: 0, fill: "#000" });
  ctx.restore();
}

function reserveCover(ctx) {
  ring(ctx, 16.98, 18.6, "#292c31");
  ctx.save();
  ctx.globalCompositeOperation = "destination-out";
  ctx.lineCap = "round";
  ctx.lineWidth = 0.75;
  ctx.beginPath();
  ctx.arc(0, 0, 17.525, math(96.5), math(264.8), true);
  ctx.stroke();
  ctx.restore();
  // The last hours before the spring is run down.
  [0.09, 0.16, 0.27, 0.38].forEach((width, i) =>
    radial(ctx, [102.6, 104.5, 106.8, 109.4][i], 17.15, 17.9, width, "#a81a17"),
  );
  const word = { size: 0.92, narrow: 0.68, weight: 600 };
  label(ctx, "FULL", 17.55, 270, { ...word, color: green });
  label(ctx, "EMPTY", 17.55, 90, { ...word, color: red });
  polyline(ctx, [at(17.22, 0), at(17.72, 1.25), at(17.72, -1.25)], {
    width: 0,
    closed: true,
    fill: "#e0564f",
  });
}

// Green from the empty end to the boundary, red beyond it; full at rest.
function reserveDisc(ctx) {
  const half = (from, to, fill) =>
    sector(ctx, {
      inner: 16.9,
      outer: 18.05,
      from: math(to),
      to: math(from),
      fill,
    });
  half(85, 265, "#27bc97");
  half(265, 445, "#b03236");
}

// Figures rise clockwise; 60 stands at the index when the counter is at zero.
function counter(ctx) {
  for (let minute = 0; minute < 60; minute++)
    radial(
      ctx,
      6 * minute,
      minute % 5 ? 4.05 : 3.9,
      4.44,
      minute % 5 ? 0.07 : 0.16,
      ink,
    );
  for (let n = 5; n <= 60; n += 5)
    label(ctx, String(n), 3.35, 6 * n, { size: 1.2, narrow: 0.7, color: ink });
}

// 0 is opposite the split hand's tip; the hours run counter-clockwise.
function starHours(ctx) {
  const color = "#e6e8e8";
  for (let h = 2; h < 24; h += 2)
    label(ctx, String(h), 2.02, 180 - 15 * h, {
      up: "in",
      size: 0.98,
      narrow: 0.74,
      color,
    });
  for (let h = 1; h < 24; h += 2)
    radial(ctx, 180 - 15 * h, 1.85, 2.3, 0.07, color);
  radial(ctx, 180, 1.65, 2.48, 0.09, color);
}

function starTriangle(ctx) {
  circle(ctx, [0, 0], 1.43, { width: 0.1, color: green });
  polyline(ctx, [at(1.42, 180), at(0.72, 148), at(0.72, 212)], {
    width: 0,
    closed: true,
    fill: green,
  });
}

// Lacquer on a blade that points to 12: `bands` are [from, to, colour] by radius.
function lacquer(root, bands) {
  const half = (r) => (root + ((0.14 - root) * r) / 11.45) / 2;
  return (ctx) => {
    ctx.translate(0, -5.75);
    for (const [from, to, fill] of bands)
      polyline(
        ctx,
        [
          [-half(from), from],
          [half(from), from],
          [half(to), to],
          [-half(to), to],
        ],
        { width: 0, closed: true, fill },
      );
  };
}

const face = (part, radius, draw, center = [0, 0]) => ({
  part: `back-${part}`,
  side: -1,
  radius,
  center,
  draw,
});

// `lift` brings the patch from the pipe's end back to the blade.
const blade = (part, lift, draw) => ({
  part: `back-${part}`,
  side: -1,
  box: [0.5, 11.5],
  center: [0, 5.75],
  z: lift,
  draw,
});

export default [
  face("sky-disc", 11.35, skyChart),
  face("shade-disc", 11.35, shade),
  face("sky-bezel", 12.07, skyBezel),
  face("hour-ring", 13.59, skyHours),
  face("seconds-ring", 15.1, secondsRing),
  face("month-ring", 17.03, monthRing),
  face("reserve-cover", 18.6, reserveCover),
  face("reserve-disc", 18.06, reserveDisc),
  face("counter-disc", 4.54, counter, counterAxis),
  face("star-disc", 2.55, starHours),
  face("triangle-disc", 1.55, starTriangle),
  blade(
    "chrono-hand",
    -0.07,
    lacquer(0.42, [
      [0.5, 7.7, "#a6abb0"],
      [7.7, 9.45, green],
      [9.45, 11.45, red],
    ]),
  ),
  blade(
    "split-hand",
    -0.11,
    lacquer(0.44, [
      [0.65, 9.45, green],
      [9.45, 11.45, red],
    ]),
  ),
];
