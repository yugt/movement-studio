// Which parts share volume, at rest and at every sample. Pure apart from
// `volume(a, b, rel)`, the exact intersection of two solids, so that planted
// faults can test it.
import { compose, inverse, movedBox, poseKey, still } from "./pose.mjs";

const NOTHING = 1e-5; // mm³
const CLEAR = 1e-5; // mm: boxes that overlap by less cannot share volume

// parts: { id, shape, at }; boxes: shape -> box; samples: { label, poses }.
export async function checkClearances({ parts, boxes, samples, fits, volume }) {
  const problems = [];
  const index = new Map(parts.map((p, i) => [p.id, i]));
  const allowed = new Map();
  for (const fit of fits) {
    const name = `fit ${fit.a} / ${fit.b}`;
    if (!fit.reason.trim()) problems.push(`${name}: no reason`);
    for (const id of [fit.a, fit.b])
      if (!index.has(id)) problems.push(`${name}: no part "${id}"`);
    allowed.set([fit.a, fit.b].sort().join("|"), { ...fit, used: false });
  }

  const asked = new Map(); // shape pair and placement -> { job, where }
  const rest = parts.map((p) => p.at);
  const restBoxes = parts.map((p) => movedBox(p.at, boxes.get(p.shape)));
  const restKeys = rest.map(poseKey);

  function look(i, j, placed, label) {
    const a = parts[i],
      b = parts[j];
    const rel = compose(placed[j], inverse(placed[i]));
    const key = `${a.shape} ${b.shape} ${poseKey(rel)}`;
    let found = asked.get(key);
    if (!found)
      asked.set(
        key,
        (found = { job: { a: a.shape, b: b.shape, rel }, where: new Map() }),
      );
    const pair = i < j ? [a.id, b.id] : [b.id, a.id];
    // Fits are looked up by their ids in order, whichever part comes first.
    const name = pair.sort().join("|");
    if (!found.where.has(name)) found.where.set(name, label);
  }

  function sweep(placed, bounds, moved, label) {
    const order = parts
      .map((_, i) => i)
      .sort((i, j) => bounds[i][0] - bounds[j][0]);
    for (let n = 0; n < order.length; n++) {
      const i = order[n],
        a = bounds[i];
      for (let m = n + 1; m < order.length; m++) {
        const j = order[m],
          b = bounds[j];
        if (b[0] > a[3] - CLEAR) break;
        if (
          (moved && !moved[i] && !moved[j]) ||
          Math.min(a[4], b[4]) - Math.max(a[1], b[1]) < CLEAR ||
          Math.min(a[5], b[5]) - Math.max(a[2], b[2]) < CLEAR
        )
          continue;
        look(Math.min(i, j), Math.max(i, j), placed, label);
      }
    }
  }

  sweep(rest, restBoxes, null, "at rest");
  const unknown = new Set();
  for (const { label, poses } of samples) {
    const placed = [...rest],
      bounds = [...restBoxes],
      moved = parts.map(() => false);
    for (const [id, pose] of Object.entries(poses)) {
      const i = index.get(id);
      if (i === undefined) {
        unknown.add(id);
        continue;
      }
      const next = compose(parts[i].at, pose ?? still);
      if (poseKey(next) === restKeys[i]) continue;
      placed[i] = next;
      bounds[i] = movedBox(next, boxes.get(parts[i].shape));
      moved[i] = true;
    }
    sweep(placed, bounds, moved, label);
  }
  for (const id of unknown) problems.push(`pose for unknown part "${id}"`);

  const worst = new Map();
  await Promise.all(
    [...asked].map(async ([key, { job, where }]) => {
      const shared = await volume(key, job);
      for (const [pair, label] of where) {
        const fit = allowed.get(pair);
        if (shared <= NOTHING) continue;
        if (fit) fit.used = true;
        if (fit && shared <= fit.volume) continue;
        if (!(worst.get(pair)?.volume >= shared))
          worst.set(pair, { volume: shared, label });
      }
    }),
  );
  for (const [pair, { volume: shared, label }] of [...worst].sort())
    problems.push(
      `${pair.replace("|", " / ")} share ${shared.toPrecision(3)} mm³ ${label}`,
    );
  for (const fit of allowed.values())
    if (!fit.used)
      problems.push(
        `fit ${fit.a} / ${fit.b}: they never share volume; remove it`,
      );
  return { problems, asked: asked.size };
}
