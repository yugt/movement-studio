// Gilt engravings of the back bridges, as read in the press close-ups. Patches are drawn as seen from the back.
import { arcText, text } from "./kit.js";

const gilt = { color: "#a07c3a", weight: 500 };
const engraving = (part, center, radius, draw) => ({
  part,
  side: -1,
  center,
  radius,
  draw,
});

const rad = (degrees) => (degrees * Math.PI) / 180;

export default [
  // Below the ratchet wheel, on the crescent bridge.
  engraving("plate-ratchet", [11.3, -5.9], 2.6, (ctx) => {
    const words = { ...gilt, size: 0.72 };
    text(ctx, "VACHERON", [0, 0.8], words);
    text(ctx, "CONSTANTIN", [0, -0.2], words);
    text(ctx, "3655", [0, -1.5], words);
  }),
  // Round the large jewel.
  engraving("plate-jewels", [-11.8, 0.37], 3, (ctx) => {
    arcText(ctx, "TWO HUNDRED FOUR", {
      ...gilt,
      radius: 2.2,
      angle: rad(90),
      size: 0.52,
      spacing: 0.04,
    });
    text(ctx, "204 JEWELS", [0, -2], { ...gilt, size: 0.56 });
  }),
];
