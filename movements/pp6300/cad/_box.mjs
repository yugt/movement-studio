import { buildShapes, describeParts } from "./model.mjs";
import { movedBox } from "./pose.mjs";
import { openPool } from "./pool.mjs";
const { parts, solids } = await describeParts();
const pool = openPool();
const { entries } = await buildShapes(pool, solids, {});
for (const p of parts)
  if (new RegExp(process.argv[2]).test(p.id))
    console.log(p.id, movedBox(p.at, entries.get(p.shape).box).map((v) => v.toFixed(2)).join(" "));
await pool.close();
