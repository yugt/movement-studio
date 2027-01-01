import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { createHash } from "node:crypto";
import { deflateSync } from "node:zlib";
import initOC from "replicad-opencascadejs";
import { canonicalJson } from "../../../shared/cad/canonical.mjs";
import {
  kernelSource,
  verificationSource,
} from "../../../shared/cad/opencascade.mjs";
import { elmLoader } from "../../../shared/cad/elm.mjs";
import {
  boundingBox,
  buildSolid,
  exportStep,
  measureVolume,
  tessellateShape,
} from "../../../shared/cad/kernel.mjs";
import { interference } from "../../../shared/cad/verification.mjs";
import { packMeshes } from "../../../shared/cad/mesh-pack.mjs";

const load = elmLoader(process.cwd());
const parts = await load("CadExport");
const digest = (data) => createHash("sha256").update(data).digest("hex");
const hash = digest(
  kernelSource +
    verificationSource +
    readFileSync(import.meta.filename, "utf8") +
    readFileSync("../../shared/cad/mesh-pack.mjs", "utf8") +
    canonicalJson(parts),
);

function current() {
  try {
    const saved = JSON.parse(readFileSync("public/cad-nominal.json", "utf8"));
    return (
      saved.hash === hash &&
      saved.dataHash === digest(readFileSync("public/cad-nominal.bin"))
    );
  } catch (error) {
    if (error.code === "ENOENT" || error instanceof SyntaxError) return false;
    throw error;
  }
}

if (process.argv.includes("--ensure") && current()) {
  console.log("CAD up to date");
  process.exit(0);
}

const oc = await initOC();
const built = [];
const buffers = [];
let offset = 0;

const entries = parts.map(({ solid, ...part }, i) => {
  const shape = buildSolid(oc, solid);
  const box = boundingBox(oc, shape);
  const volume = measureVolume(oc, shape);
  if (!new oc.BRepCheck_Analyzer(shape).IsValid() || !(volume > 0))
    throw Error("Invalid solid: " + part.id);
  for (const other of built) {
    if (interference(oc, [{ shape, box }], [other]).volume > 1e-8)
      throw Error("Overlap: " + part.id + " and " + other.id);
  }
  built.push({ id: part.id, shape, box });
  const { positions, indices } = tessellateShape(oc, shape);
  const piece = {
    offset,
    positions: positions.length,
    indices: indices.length,
    volume,
    color: part.color,
  };
  buffers.push(Buffer.from(positions.buffer), Buffer.from(indices.buffer));
  offset += positions.byteLength + indices.byteLength;
  return { ...part, number: i + 1, pieces: [piece] };
});

const raw = Uint8Array.from(Buffer.concat(buffers)).buffer;
const bin = deflateSync(
  packMeshes(
    raw,
    entries.flatMap((p) => p.pieces),
  ),
);
const dataHash = digest(bin);
mkdirSync("public", { recursive: true });
writeFileSync("public/cad-nominal.bin", bin);
writeFileSync(
  "public/cad-nominal.json",
  JSON.stringify({ hash, size: bin.length, dataHash, parts: entries }),
);
console.log(entries.length + " valid components · static clearance checked");

if (process.argv.includes("--step")) {
  mkdirSync("dist", { recursive: true });
  writeFileSync(
    "dist/vc9600c.step",
    exportStep(
      oc,
      built.map((p) => p.shape),
    ),
  );
}
