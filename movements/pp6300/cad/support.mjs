// What holds each part. Two parts hold each other where they touch and one of
// them stands still or both move alike: a pivot in its hole, a pin, a screw, a
// wheel on its arbor. A gear mesh or a follower on its cam is not a hold. Pure
// apart from `apart({ a, b, rel })`, whether two solids are proved not to touch
// (near.mjs: further apart than its margin), so that planted faults can test it.
import { compose, inverse, movedBox, poseKey, still } from "./pose.mjs";

export const TOUCH = 0.03; // mm: how far apart near.mjs proves parts apart

// parts: { id, shape, at }; boxes: shape -> box; samples: { poses };
// roots: ids of the parts that hold the rest; enclosed: [id, holder] pairs that
// hold without touching, such as a spring in its drum.
export async function checkSupport({
  parts,
  boxes,
  samples,
  roots,
  apart,
  enclosed = [],
}) {
  const motion = parts.map((p) =>
    samples.map(({ poses }) => poseKey(poses[p.id] ?? still)).join(";"),
  );
  const rigid = samples.map(() => poseKey(still)).join(";");
  const bounds = parts.map((p) => movedBox(p.at, boxes.get(p.shape)));
  const boxesApart = (a, b) =>
    [0, 1, 2].some((k) => a[k] > b[k + 3] + TOUCH || b[k] > a[k + 3] + TOUCH);

  const pairs = [];
  for (let i = 0; i < parts.length; i++)
    for (let j = i + 1; j < parts.length; j++)
      if (!boxesApart(bounds[i], bounds[j])) pairs.push([i, j]);
  const touching = parts.map(() => []);
  await Promise.all(
    pairs.map(async ([i, j]) => {
      const rel = compose(parts[j].at, inverse(parts[i].at));
      if (await apart({ a: parts[i].shape, b: parts[j].shape, rel })) return;
      touching[i].push(j);
      touching[j].push(i);
    }),
  );

  const at = new Map(parts.map((p, i) => [p.id, i]));
  const within = new Set();
  for (const [id, holder] of enclosed) {
    const i = at.get(id),
      j = at.get(holder);
    if (i === undefined || j === undefined) continue;
    within.add(`${i} ${j}`).add(`${j} ${i}`);
    touching[i].push(j);
    touching[j].push(i);
  }
  const holds = (i, j) =>
    within.has(`${i} ${j}`) ||
    motion[i] === rigid ||
    motion[j] === rigid ||
    motion[i] === motion[j];
  const reach = (edge) => {
    const reached = new Set(
      parts.flatMap((p, i) => (roots.includes(p.id) ? [i] : [])),
    );
    for (const i of reached)
      for (const j of touching[i]) if (edge(i, j)) reached.add(j);
    return reached;
  };
  const held = reach(holds),
    met = reach(() => true);
  return {
    // Touches nothing that leads back to the frame.
    floating: parts.filter((_, i) => !met.has(i)).map((p) => p.id),
    // Reaches the frame only through a mesh or a follower's contact.
    unheld: parts.filter((_, i) => met.has(i) && !held.has(i)).map((p) => p.id),
  };
}
