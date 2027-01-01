import assert from "node:assert/strict";
import { resolve } from "node:path";
import { test } from "node:test";
import { elmLoader } from "../../../shared/cad/elm.mjs";
import { compare, outlines } from "./landmarks.mjs";

// Deviations the model has today, with their cause. The list must stay exact.
const known = {
  "back_glass radius":
    "the back sapphire is 1.7 mm inside the measured bezel edge",
  "back_reserve_channel_outer radius":
    "the reserve cover stands in for the channel's edge",
  "pusher_upper diameter": "one head diameter serves both pushers",
};

const data = await elmLoader(resolve(import.meta.dirname, ".."))("CadExport");
const outline = await outlines(data);
const beyond = (rows) => rows.filter((r) => r.units > 3).map((r) => r.name);

test("the exterior stays within three errors of its measurements", () => {
  assert.deepEqual(
    beyond(compare(data, outline)).sort(),
    Object.keys(known).sort(),
  );
});

test("planted fault: a sub-dial half a millimetre out is caught", () => {
  const shifted = (id) =>
    id === "calendar-counter"
      ? outline(id).map(([x, y]) => [x, y + 0.5])
      : outline(id);
  assert.ok(beyond(compare(data, shifted)).includes("calendar_outer y"));
});
