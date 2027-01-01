// The pattern for a print file: a default list of drawings, each keyed by part id.
// `side` 1 prints on the front face of the part, -1 on the back face (x to the right
// as seen from the back). The patch is a square of `radius` or a `box` [width,
// height] in mm, centred at `center` (model x, y). `z` lifts it off the face.
// `resolution` (pixels per mm, normally 56) sharpens or lightens one drawing.
// This one shows on a part with the id "test-dial"; no module has that id.
import { arcText, circle, clock, text, ticks } from "./kit.js";

export default [
  {
    part: "test-dial",
    side: 1,
    radius: 7,
    center: [0, 0],
    draw(ctx, layout) {
      circle(ctx, [0, 0], 6.8);
      ticks(ctx, {
        inner: 6,
        outer: 6.6,
        count: 60,
        major: { every: 5, inner: 5.6, width: 0.14 },
      });
      for (let h = 1; h <= 12; h++)
        text(
          ctx,
          String(h),
          [4.8 * Math.cos(clock(h / 12)), 4.8 * Math.sin(clock(h / 12))],
          { size: 0.9 },
        );
      arcText(ctx, "TEST PRINT", { radius: 3, angle: clock(0), size: 0.8 });
      arcText(ctx, `CASE ${layout.caseRadius * 2} MM`, {
        radius: 3,
        angle: clock(0.5),
        upright: "in",
        size: 0.8,
      });
    },
  },
];
