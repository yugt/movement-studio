// The sandblasted centres of the two central hands, and the arbor ends seen
// inside the top pipe of each axis.
import { dot, path, radians, sheet } from "./type.js";

// `part` is the topmost hand on the axis.
function arbor(part, [x, y], radius) {
  return sheet(part, [x, y], radius, (ctx) => {
    dot(ctx, [x, y], radius, "#55575b");
    dot(ctx, [x, y], 0.78 * radius, "#d5d7da");
    dot(ctx, [x, y], 0.45 * radius, "#1a1b1e");
    dot(ctx, [x - 0.12 * radius, y + 0.12 * radius], 0.22 * radius, "#c9cbcf");
  });
}

// From (distance, half width) pairs along the hand as modelled at 12.
function blast(part, length, profile) {
  return sheet(part, [0, 0], length, (ctx, { front }) => {
    ctx.rotate(-radians(front.moving[part].rest));
    const side = (way) => profile.map(([y, w]) => [way * w, y]);
    path(ctx, [...side(1), ...side(-1).reverse()], { fill: "#a6a8ac" });
    // One flank of the bevel catches less light.
    path(
      ctx,
      side(1)
        .slice(1, -1)
        .map(([x, y]) => [x + 0.13, y]),
      { stroke: "rgba(60,62,68,0.45)", width: 0.1, closed: false },
    );
  });
}

export default [
  arbor("minute-hand", [0, 0], 0.5),
  arbor("zone-minute-hand", [8.78, 0], 0.36),
  arbor("date-hand", [0, 10.37], 0.4),
  blast("hour-hand", 10, [
    [2.35, 0],
    [2.9, 0.33],
    [8.5, 0.24],
    [9.1, 0],
  ]),
  blast("minute-hand", 15, [
    [2.4, 0],
    [2.95, 0.29],
    [13.9, 0.22],
    [14.5, 0],
  ]),
];
