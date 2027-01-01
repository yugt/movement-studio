// Lettering on the back of the case. Positions are angles and radii from
// measurements/exterior.json, clockwise from 12 as seen from the back.
// The maker's capitals are raised; they are drawn with a lit face and a shadow.
import { arcText, circle, clock, point, polyline, serif } from "./kit.js";

const at = (degrees, radius) => point(radius, clock(degrees / 360));

const ink = "#3d4046";
const capitals = { size: 1.55, weight: 600, spacing: 0.08, color: ink };
const script = {
  size: 1.5,
  family: `italic ${serif}`,
  color: ink,
  upright: "out",
};
const small = { size: 1.05, weight: 500, color: ink, upright: "in" };

const words = [
  ["VACHERON", 343.7, 20.7, { ...capitals, upright: "out" }],
  ["CONSTANTIN", 19.3, 20.6, { ...capitals, upright: "out" }],
  ["Les Cabinotiers", 292.8, 20.2, script],
  ["Piece Unique", 67.8, 20.3, script],
  ["9600C", 254.8, 20.7, { ...capitals, size: 1.2, upright: "in" }],
  ["GENEVE", 246.1, 20.2, { ...small, size: 0.55 }],
  ["2224126", 235.5, 20.7, small],
  ["SWISS MADE", 112.2, 20.75, { ...capitals, size: 1.15, upright: "in" }],
  ["Au750", 199.8, 20.75, small],
  ["L", 174.3, 20.7, small],
  ["O", 141.9, 20.8, small],
];

// A Maltese cross, as on the crown.
function cross(ctx, [x, y], radius) {
  const arm = (a) => [
    [0.15, a - 45],
    [1, a - 22],
    [0.65, a],
    [1, a + 22],
  ];
  polyline(
    ctx,
    [0, 90, 180, 270]
      .flatMap(arm)
      .map(([r, a]) => point(r * radius, (a * Math.PI) / 180, [x, y])),
    { width: 0, fill: ink, closed: true },
  );
}

// The shield of the Geneva seal, without its arms.
function shield(ctx, [x, y]) {
  const outline = [
    [-0.55, 0.65],
    [0.55, 0.65],
    [0.55, -0.1],
    [0, -0.7],
    [-0.55, -0.1],
  ];
  polyline(
    ctx,
    outline.map(([u, v]) => [x + u, y + v]),
    { width: 0.14, color: ink, closed: true },
  );
}

export default [
  {
    part: "case_back",
    side: -1,
    radius: 22,
    center: [0, 0],
    draw(ctx) {
      for (const [word, angle, radius, options] of words) {
        const write = (color) =>
          arcText(ctx, word, {
            ...options,
            color,
            radius,
            angle: clock(angle / 360),
          });
        if (options.weight !== capitals.weight) {
          write(ink);
          continue;
        }
        ctx.save();
        ctx.translate(0.09, 0.09);
        write(ink);
        ctx.restore();
        write("#f4f5f7");
      }
      cross(ctx, at(36.4, 20.95), 0.75);
      // The mark left of 12 is not legible enough to copy; a ring stands for it.
      circle(ctx, at(325.5, 21), 0.5, { width: 0.16, color: ink });
      shield(ctx, at(248.5, 21.4));
    },
  },
];
