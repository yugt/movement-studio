// Lettering of the civil face. Bearings are degrees clockwise from 12 and, like
// `turn`, count the way a hand goes.

// The dial's condensed capitals: Noto Sans Display squeezed to `narrow`.
export const family = '"Noto Sans Display Variable", sans-serif';
const capRatio = 0.714;
// Applied to every width: the press lettering is narrower still.
const condense = 0.9;

export const ink = "#f2f2f0";
export const black = "#08090b";
export const red = "#d0363a";
export const green = "#2fae7e";
export const yellow = "#dfc540";

export const radians = (degrees) => (degrees * Math.PI) / 180;

export const at = ([x, y], radius, bearing) => [
  x + radius * Math.sin(radians(bearing)),
  y + radius * Math.cos(radians(bearing)),
];

function prepare(ctx, { color = ink, weight = 500 }) {
  ctx.fillStyle = color;
  ctx.font = `${weight} 100px ${family}`;
  ctx.textBaseline = "alphabetic";
  ctx.textAlign = "center";
}

function glyphs(ctx, string, { cap, narrow = 0.72 }) {
  const scale = cap / capRatio / 100;
  ctx.scale(scale * narrow * condense, -scale);
  ctx.fillText(string, 0, (capRatio * 100) / 2);
}

// Capitals of height `cap` centred on a point, turned clockwise by `turn`.
export function word(ctx, string, [x, y], options) {
  ctx.save();
  prepare(ctx, options);
  ctx.translate(x, y);
  ctx.rotate(-radians(options.turn ?? 0));
  glyphs(ctx, string, options);
  ctx.restore();
}

// Upright on a circle: tops outwards, except along the lower rim, where tops
// point to the centre when the bearing is within `below` of 6 o'clock.
export function onCircle(ctx, string, center, radius, bearing, options) {
  const { below = 89 } = options;
  const low = Math.abs((((bearing % 360) + 360) % 360) - 180) < below;
  word(ctx, string, at(center, radius, bearing), {
    ...options,
    turn: bearing + (low ? 180 : 0),
  });
}

// Letter by letter along a circle, centred on `bearing`. `low` reads
// anticlockwise with the tops to the centre.
export function arcWord(ctx, string, center, radius, bearing, options) {
  const { cap, narrow = 0.72, spacing = 0.04, low = false } = options;
  ctx.save();
  prepare(ctx, options);
  const scale = (cap / capRatio / 100) * narrow * condense;
  const widths = [...string].map(
    (c) => ctx.measureText(c).width * scale + spacing,
  );
  ctx.restore();
  const way = low ? -1 : 1;
  const degreesPer = 180 / Math.PI / radius;
  let b = bearing - (way * widths.reduce((a, w) => a + w, 0) * degreesPer) / 2;
  [...string].forEach((c, i) => {
    const mid = b + (way * widths[i] * degreesPer) / 2;
    word(ctx, c, at(center, radius, mid), {
      ...options,
      turn: mid + (low ? 180 : 0),
    });
    b += way * widths[i] * degreesPer;
  });
}

export function path(
  ctx,
  points,
  { fill, stroke, width = 0.05, closed = true },
) {
  ctx.save();
  ctx.beginPath();
  points.forEach(([x, y], i) => (i ? ctx.lineTo(x, y) : ctx.moveTo(x, y)));
  if (closed) ctx.closePath();
  if (fill) {
    ctx.fillStyle = fill;
    ctx.fill();
  }
  if (stroke) {
    ctx.strokeStyle = stroke;
    ctx.lineWidth = width;
    ctx.stroke();
  }
  ctx.restore();
}

export function dot(ctx, [x, y], radius, fill) {
  ctx.save();
  ctx.beginPath();
  ctx.arc(x, y, radius, 0, 2 * Math.PI);
  ctx.fillStyle = fill;
  ctx.fill();
  ctx.restore();
}

// A stroke along the radius at `bearing`.
export function tick(ctx, center, bearing, from, to, width, color = ink) {
  path(ctx, [at(center, from, bearing), at(center, to, bearing)], {
    stroke: color,
    width,
    closed: false,
  });
}

// Filled part of a ring, clockwise from `from` to `to`.
export function band(ctx, center, inner, outer, from, to, fill) {
  const a = radians(90 - from);
  const b = radians(90 - to);
  ctx.save();
  ctx.beginPath();
  ctx.arc(center[0], center[1], outer, a, b, true);
  ctx.arc(center[0], center[1], inner, b, a, false);
  ctx.closePath();
  ctx.fillStyle = fill;
  ctx.fill();
  ctx.restore();
}

export const ring = (ctx, center, inner, outer, fill) =>
  band(ctx, center, inner, outer, 0, 360, fill);

// A drawing for paint.js whose coordinates are the model's.
export function sheet(part, [x, y], radius, draw, z) {
  return {
    part,
    side: 1,
    center: [x, y],
    radius,
    z,
    draw(ctx, layout) {
      ctx.translate(-x, -y);
      draw(ctx, layout);
    },
  };
}

// Removes circles and outlines from what was drawn, so a print does not cover an
// aperture.
export function punch(ctx, circles, outlines = []) {
  ctx.save();
  ctx.globalCompositeOperation = "destination-out";
  for (const [x, y, r] of circles) dot(ctx, [x, y], r, "#000");
  for (const outline of outlines) path(ctx, outline, { fill: "#000" });
  ctx.restore();
}
