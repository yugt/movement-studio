// Whole-tooth trains for the astronomical rates: node movements/vc9600c/docs/trains.mjs
// A stage [a, b] turns the output a/b times for each turn of its input (a drives b).
// "CHOSEN" are the trains quoted in PATENTS.md; each is checked. --search lists alternatives.
import assert from "node:assert/strict";

const SIDEREAL = 1.0027379093; // sidereal days per mean solar day
const TROPICAL = 365.24219; // mean solar days
const SYNODIC = 29.530588853;

const ratio = (stages) => stages.reduce((r, [a, b]) => (r * a) / b, 1);

// period: days per output turn. input: days per input turn.
const CHOSEN = {
  // 24 h from the 12 h hour wheel
  day: { stages: [[24, 48]], input: 0.5, period: 1, tolerance: 0 },
  week: { stages: [[12, 84]], input: 1, period: 7, tolerance: 0 },
  // sky disc: turns SIDEREAL times a day; period is one sidereal day
  sidereal: {
    stages: [
      [53, 49],
      [73, 74],
      [78, 83],
    ],
    input: 1,
    period: 1 / SIDEREAL,
    tolerance: 2e-8,
  },
  // CH713349: 7-day star, then 49/55, 16/75, 12/119
  tropicalPatent: {
    stages: [
      [49, 55],
      [16, 75],
      [12, 119],
    ],
    input: 7,
    period: 365.234375,
    tolerance: 1e-9,
  },
  tropicalFine: {
    stages: [
      [8, 44],
      [10, 89],
      [13, 97],
    ],
    input: 1,
    period: TROPICAL,
    tolerance: 4e-7,
  },
  // double-moon disc, 135 teeth (1 day in 122 years)
  moon135: {
    stages: [
      [16, 112],
      [16, 135],
    ],
    input: 1,
    period: 2 * 29.53125,
    tolerance: 1e-9,
  },
  moonFine: {
    stages: [
      [13, 37],
      [16, 59],
      [17, 28],
      [12, 41],
    ],
    input: 1,
    period: 2 * SYNODIC,
    tolerance: 5e-8,
  },
};

for (const [name, { stages, input, period, tolerance }] of Object.entries(
  CHOSEN,
)) {
  assert(stages.flat().every(Number.isInteger), `${name}: whole teeth`);
  const got = input / ratio(stages);
  const error = got / period - 1;
  assert(
    Math.abs(error) <= tolerance + 1e-12,
    `${name}: ${got} days, wanted ${period}`,
  );
  console.log(
    name,
    JSON.stringify(stages),
    `period ${got.toFixed(9)} d, error ${error.toExponential(2)}`,
  );
}

// Other patent trains, checked the same way.
// CH713349 differential: lever swing to true-minute-hand swing.
const lever = (1 - (120 / 10) * (45 / 72)) * -(56 / 63);
assert(
  Math.abs((18 / 120) * (120 / 10) * (45 / 72) * (56 / 63) - 1) < 1e-12,
  "equation: civil minutes 1:1",
);
console.log("equation: hand turns", lever.toFixed(4), "x lever angle");
// CH721098: two bevel differential inputs of nearly equal, opposite speed.
const reducer = ((15 / 12) * (12 / 43)) / 2 - 15 / 44 / 2;
assert(Math.abs(1 / reducer - 252.27) < 0.01, "reducer 1/252.27");
console.log("reducer 1 :", (1 / reducer).toFixed(2));

// All trains of `n` stages within `tolerance` of `target`, fewest teeth first.
function search(
  target,
  n,
  { pinion = [10, 20], wheel = [20, 130], tolerance },
) {
  const pairs = [];
  for (let p = pinion[0]; p <= pinion[1]; p++)
    for (let w = wheel[0]; w <= wheel[1]; w++) pairs.push([p, w]);
  const down = target < 1;
  const found = [];
  const walk = (stages, r, from) => {
    if (stages.length === n - 1) {
      for (let p = pinion[0]; p <= pinion[1]; p++) {
        const w = Math.round(down ? (p * r) / target : (p * target) / r);
        if (w < wheel[0] || w > wheel[1]) continue;
        const stage = down ? [p, w] : [w, p];
        const t = [...stages, stage];
        if (Math.abs(ratio(t) / target - 1) <= tolerance) found.push(t);
      }
      return;
    }
    for (let i = from; i < pairs.length; i++) {
      const [p, w] = pairs[i];
      const stage = down ? [p, w] : [w, p];
      walk([...stages, stage], (r * stage[0]) / stage[1], i);
    }
  };
  walk([], 1, 0);
  const teeth = (t) => t.flat().reduce((a, b) => a + b, 0);
  return found.sort((a, b) => teeth(a) - teeth(b));
}

if (process.argv.includes("--search")) {
  const show = (name, trains) =>
    console.log(name, trains.length, JSON.stringify(trains.slice(0, 5)));
  show(
    "sidereal",
    search(SIDEREAL, 3, {
      pinion: [40, 110],
      wheel: [40, 110],
      tolerance: 2e-8,
    }),
  );
  show(
    "tropical",
    search(1 / TROPICAL, 3, {
      pinion: [8, 20],
      wheel: [30, 150],
      tolerance: 4e-7,
    }),
  );
  show(
    "moon",
    search(1 / (2 * SYNODIC), 4, {
      pinion: [12, 21],
      wheel: [25, 64],
      tolerance: 5e-8,
    }),
  );
}
