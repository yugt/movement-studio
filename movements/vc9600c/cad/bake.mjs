// node cad/bake.mjs [--ensure] [--only Group[,Module]] [--step]
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { join, resolve } from "node:path";
import { elmLoader } from "../../../shared/cad/elm.mjs";
import { bake, bundleHash, isCurrent, solidKey } from "./lib.mjs";

process.chdir(resolve(import.meta.dirname, ".."));
const data = await elmLoader(process.cwd())("CadExport");
const option = process.argv.indexOf("--only");
const only = option > 0 ? process.argv[option + 1]?.split(",") : null;
if (option > 0 && !only) throw Error("--only needs a group or module name");

if (
  process.argv.includes("--ensure") &&
  isCurrent(bundleHash(data), "public")
) {
  console.log("CAD up to date");
} else {
  const cache = "elm-stuff/cad-cache";
  const { problems, parts } = await bake(data, { out: "public", cache, only });
  if (problems.length) process.exitCode = 1;
  if (process.argv.includes("--step")) {
    const { default: initOC } = await import("replicad-opencascadejs");
    const { readBrep } = await import("../../../shared/cad/brep.mjs");
    const { exportStep } = await import("../../../shared/cad/kernel.mjs");
    const oc = await initOC();
    const ids = new Set(parts.map((p) => p.id));
    const shapes = data.parts
      .filter((p) => ids.has(p.id))
      .map((p) =>
        readBrep(oc, readFileSync(join(cache, solidKey(p.solid) + ".brep"))),
      );
    mkdirSync("dist", { recursive: true });
    writeFileSync("dist/vc9600c.step", exportStep(oc, shapes));
  }
}
