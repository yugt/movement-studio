// Contacts the mechanism needs, as [part, part, depth limit in mm, reason]. Each
// limit is just over the depth the modelled shapes reach; anything deeper, and any
// pair not listed, is a collision. A listed pair that no longer touches fails too.
export const contacts = [
  ["chrono-coupling-2", "chrono-wheel", 0.06, "gear teeth"],
  ["ratchet_wheel", "click", 0.06, "pawl on the ratchet"],
  ["strike_ratchet", "strike_pawl", 0.08, "pawl on the ratchet"],
  ["strike_quarter_rack", "strike_quarter_piece", 0.03, "gear teeth"],
  [
    "strike_minute_rack",
    "strike_minute_snail",
    0.035,
    "the beak rests on its step; the walls are radial and the beak swings in an arc",
  ],
  ["astro.zone-jumper", "astro.zone-mobile", 0.08, "jumper on its star"],
  [
    "astro.cal-day-arbor",
    "astro.cal-day-click",
    0.11,
    "jumper on the day star",
  ],
  [
    "chrono-column-wheel",
    "chrono-column-jumper",
    0.12,
    "jumper on the column wheel",
  ],
  [
    "chrono-split-column-wheel",
    "chrono-split-column-jumper",
    0.12,
    "jumper on the column wheel",
  ],
  ["astro.zone-rocker", "astro.zone-spring", 0.16, "spring, drawn rigid"],
  [
    "astro.cal-grand-lever",
    "astro.cal-grand-lever-spring",
    0.11,
    "spring, drawn rigid",
  ],
  [
    "astro.cal-leap-jumper",
    "astro.cal-leap-spring",
    0.03,
    "spring, drawn rigid",
  ],
];
