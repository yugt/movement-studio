// Arithmetic of measurements/movement.json: train ratios, centre distances,
// clearances between wheels and arbors, and heights. Not a solid check.
import { readFileSync } from "node:fs";

const STAFF_GAP = 0.05;
const PIVOT = 0.15;

export function problems(data) {
  const { design, official } = data;
  const out = [];
  const wheel = new Map(design.wheels.map((w) => [w.id, w]));
  const arbor = new Map(design.arbors.map((a) => [a.id, a]));
  const distance = (a, b) => Math.hypot(a.x - b.x, a.y - b.y);
  const tip = (w) => w.radius ?? (w.module * (w.teeth + 2)) / 2;
  const overlap = (a, b) => a[0] < b[1] && b[0] < a[1];
  const meshed = new Set(
    [...design.meshes, ...design.contacts].flatMap(([a, b]) => [
      `${a} ${b}`,
      `${b} ${a}`,
    ]),
  );

  for (const w of design.wheels) {
    if (w.teeth !== undefined && !Number.isInteger(w.teeth))
      out.push(`${w.id}: fractional teeth`);
    if (w.z[0] < 0 || w.z[1] > official.height)
      out.push(`${w.id}: outside the height`);
    const a = arbor.get(w.arbor);
    if (Math.hypot(a.x, a.y) + tip(w) > design.radius)
      out.push(`${w.id}: outside the plate`);
    const midway = w.z[0] >= 3.4 && w.z[1] <= 6.6;
    if (midway && Math.hypot(a.x, a.y) + tip(w) > design.gongInnerRadius)
      out.push(`${w.id}: reaches the gongs`);
  }
  for (const [p, q] of design.meshes) {
    const [u, v] = [wheel.get(p), wheel.get(q)];
    if (Math.abs(u.module - v.module) > 1e-9)
      out.push(`${p} / ${q}: modules differ`);
    const wanted = (u.module * (u.teeth + v.teeth)) / 2;
    const actual = distance(arbor.get(u.arbor), arbor.get(v.arbor));
    if (Math.abs(wanted - actual) > 2e-3)
      out.push(
        `${p} / ${q}: centres ${actual.toFixed(3)}, gears need ${wanted.toFixed(3)}`,
      );
    if (!overlap(u.z, v.z)) out.push(`${p} / ${q}: not in one plane`);
  }
  for (const [i, u] of design.wheels.entries())
    for (const v of design.wheels.slice(i + 1)) {
      if (
        u.arbor === v.arbor ||
        meshed.has(`${u.id} ${v.id}`) ||
        !overlap(u.z, v.z)
      )
        continue;
      const gap =
        distance(arbor.get(u.arbor), arbor.get(v.arbor)) - tip(u) - tip(v);
      if (gap < 0)
        out.push(`${u.id} collides with ${v.id} by ${(-gap).toFixed(3)}`);
    }
  // A staff runs from pivot to pivot, over everything its arbor carries.
  for (const a of design.arbors) {
    const own = design.wheels.filter((w) => w.arbor === a.id);
    if (!own.length) continue;
    const span = [
      Math.min(...own.map((w) => w.z[0])) - PIVOT,
      Math.max(...own.map((w) => w.z[1])) + PIVOT,
    ];
    for (const w of design.wheels) {
      if (w.arbor === a.id || !overlap(w.z, span)) continue;
      const partner = own.some(
        (o) => meshed.has(`${o.id} ${w.id}`) && overlap(o.z, w.z),
      );
      if (partner) continue;
      const gap = distance(a, arbor.get(w.arbor)) - tip(w) - a.staff;
      if (gap < STAFF_GAP)
        out.push(`${w.id} meets the ${a.id} staff (${gap.toFixed(3)})`);
    }
  }

  // Rates, as exact integer fractions.
  const ratio = (stages) =>
    stages.reduce(
      ([n, d], [driver, driven]) => [
        n * wheel.get(driver).teeth,
        d * wheel.get(driven).teeth,
      ],
      [1, 1],
    );
  const { going, strike, motion } = design.trains;
  const [cn, cd] = ratio(going.stages.slice(2));
  const beats = 2 * going.escapeTeeth * going.centreTurnsPerHour * cn;
  if (beats !== going.vibrationsPerHour * cd)
    out.push(`going train beats ${beats / cd}/h`);
  if (going.vibrationsPerHour !== official.vibrationsPerHour)
    out.push("wrong rate");
  const [bn, bd] = ratio(going.stages.slice(0, 2));
  if (bn !== going.barrelHoursPerTurn * going.centreTurnsPerHour * bd)
    out.push(`going barrel turns once in ${bn / bd} h`);
  if (
    going.barrelTurnsUsed * going.barrelHoursPerTurn !==
    official.goingReserveHours
  )
    out.push("going reserve");
  const [mn, md] = ratio(motion);
  if (md !== 12 * mn) out.push("motion work is not 12 to 1");
  const [sn, sd] = ratio(strike.stages.slice(0, 1));
  const blows = (strike.barrelTurnsUsed * strike.liftsPerLifterTurn * sn) / sd;
  const needed = (strike.blowsPerDay * strike.reserveHours) / 24;
  if (blows < needed)
    out.push(`strike barrel gives ${blows} blows, needs ${needed}`);

  const layers = design.layers;
  if (layers[0].z[0] !== 0 || layers.at(-1).z[1] !== official.height)
    out.push("layers height");
  layers.slice(1).forEach((l, i) => {
    if (l.z[0] !== layers[i].z[1]) out.push(`gap below layer ${l.id}`);
  });
  return out;
}

export const load = () =>
  JSON.parse(readFileSync(new URL("movement.json", import.meta.url)));

// Each planted fault must be reported, so a check cannot pass by looking at nothing.
const faults = {
  "one tooth more": (d) =>
    d.design.wheels.find((w) => w.id === "third-wheel").teeth++,
  "arbor moved": (d) =>
    (d.design.arbors.find((a) => a.id === "fourth").x += 0.1),
  "wheel raised into another": (d) =>
    (d.design.wheels.find((w) => w.id === "lifter-wheel").z = [2.6, 2.9]),
  "springs too wide": (d) =>
    (d.design.wheels.find((w) => w.id === "going-springs").radius = 7),
  "small strike barrel": (d) => (d.design.trains.strike.barrelTurnsUsed = 5),
  height: (d) => (d.design.layers.at(-1).z[1] = 11),
};

if (process.argv[1] === new URL(import.meta.url).pathname) {
  const found = problems(load());
  for (const [name, plant] of Object.entries(faults)) {
    const data = load();
    plant(data);
    if (!problems(data).length) found.push(`planted fault not seen: ${name}`);
  }
  console.log(found.join("\n") || "no problems");
  process.exitCode = found.length ? 1 : 0;
}
