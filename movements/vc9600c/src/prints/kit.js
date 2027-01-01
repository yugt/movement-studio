// Drawing helpers for prints. The context is in millimetres, y up, origin at the
// centre of the patch. Angles are radians counter-clockwise from +x.

export const font = '"Jost Variable", sans-serif';
export const serif = 'Georgia, "Times New Roman", serif';

// The angle of a hand at `turns` of a revolution clockwise from 12.
export const clock = (turns) => Math.PI / 2 - 2 * Math.PI * turns;

export const point = (radius, angle, [x, y] = [0, 0]) => [
  x + radius * Math.cos(angle),
  y + radius * Math.sin(angle),
];

// Canvas text is sized for y down and misrounds below a few pixels, so letters
// are set at 100 units and scaled to millimetres.
function prepare(ctx, { size, family = font, weight = 400, color = "#111" }) {
  ctx.fillStyle = color;
  ctx.font = `${weight} 100px ${family}`;
  ctx.textBaseline = "middle";
  ctx.textAlign = "center";
  return size / 100;
}

// `size` is the font size in mm; capitals are about 0.7 of it.
export function text(ctx, string, [x, y], options) {
  const { angle = 0, align = "center" } = options;
  ctx.save();
  const scale = prepare(ctx, options);
  ctx.translate(x, y);
  ctx.rotate(angle);
  ctx.scale(scale, -scale);
  ctx.textAlign = align;
  ctx.fillText(string, 0, 0);
  ctx.restore();
}

// Text centred at `angle` on a circle. `upright: "out"` reads clockwise with the
// tops away from the centre; "in" reads counter-clockwise, as along a lower rim.
export function arcText(ctx, string, options) {
  const {
    center = [0, 0],
    radius,
    angle,
    upright = "out",
    spacing = 0,
  } = options;
  const turn = upright === "out" ? -1 : 1;
  ctx.save();
  const scale = prepare(ctx, options);
  const widths = [...string].map(
    (c) => ctx.measureText(c).width * scale + spacing,
  );
  let at =
    angle - (turn * (widths.reduce((a, b) => a + b, 0) - spacing)) / 2 / radius;
  [...string].forEach((c, i) => {
    const mid = at + (turn * (widths[i] - spacing)) / 2 / radius;
    ctx.save();
    ctx.translate(...point(radius, mid, center));
    ctx.rotate(mid + (turn * Math.PI) / 2);
    ctx.scale(scale, -scale);
    ctx.fillText(c, 0, 0);
    ctx.restore();
    at += (turn * widths[i]) / radius;
  });
  ctx.restore();
}

// Text centred on the segment from `from` to `to`, upright above that direction.
export function lineText(ctx, string, from, to, options) {
  const dx = to[0] - from[0],
    dy = to[1] - from[1];
  text(ctx, string, [(from[0] + to[0]) / 2, (from[1] + to[1]) / 2], {
    ...options,
    angle: Math.atan2(dy, dx),
  });
}

export function polyline(ctx, points, options = {}) {
  const {
    width = 0.08,
    color = "#111",
    closed,
    fill,
    dash = [],
    cap = "butt",
  } = options;
  ctx.save();
  ctx.beginPath();
  points.forEach(([x, y], i) => (i ? ctx.lineTo(x, y) : ctx.moveTo(x, y)));
  if (closed) ctx.closePath();
  if (fill) {
    ctx.fillStyle = fill;
    ctx.fill();
  }
  if (width) {
    ctx.strokeStyle = color;
    ctx.lineWidth = width;
    ctx.lineCap = cap;
    ctx.setLineDash(dash);
    ctx.stroke();
  }
  ctx.restore();
}

export function circle(ctx, center, radius, options = {}) {
  const { width = 0.08, color = "#111", fill } = options;
  ctx.save();
  ctx.beginPath();
  ctx.arc(center[0], center[1], radius, 0, 2 * Math.PI);
  if (fill) {
    ctx.fillStyle = fill;
    ctx.fill();
  }
  if (width) {
    ctx.strokeStyle = color;
    ctx.lineWidth = width;
    ctx.stroke();
  }
  ctx.restore();
}

// `count` radial strokes evenly from `from` to `to`; a full turn has no doubled
// end. `major: { every, inner, outer, width }` overrides every nth stroke.
export function ticks(ctx, options) {
  const {
    center = [0, 0],
    inner,
    outer,
    count,
    from = Math.PI / 2,
    to = from - 2 * Math.PI,
    width = 0.06,
    color = "#111",
    major,
  } = options;
  const full = Math.abs(Math.abs(to - from) - 2 * Math.PI) < 1e-9;
  const steps = full ? count : count - 1;
  for (let i = 0; i < count; i++) {
    const a = from + ((to - from) * i) / Math.max(1, steps);
    const mark = major && i % major.every === 0 ? major : {};
    polyline(
      ctx,
      [
        point(mark.inner ?? inner, a, center),
        point(mark.outer ?? outer, a, center),
      ],
      { width: mark.width ?? width, color },
    );
  }
}

// The part of a ring between two angles, counter-clockwise from `from` to `to`.
export function sector(ctx, options) {
  const {
    center = [0, 0],
    inner,
    outer,
    from,
    to,
    fill,
    color = "#111",
    width = 0,
  } = options;
  ctx.save();
  ctx.beginPath();
  ctx.arc(center[0], center[1], outer, from, to);
  ctx.arc(center[0], center[1], inner, to, from, true);
  ctx.closePath();
  if (fill) {
    ctx.fillStyle = fill;
    ctx.fill();
  }
  if (width) {
    ctx.strokeStyle = color;
    ctx.lineWidth = width;
    ctx.stroke();
  }
  ctx.restore();
}
