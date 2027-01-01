import * as T from "three";
import { unpackMeshes } from "../cad/mesh-pack.mjs";
import { progressStream } from "./loader.js";
import { smoothNormals } from "./normals.js";

export function geometry(positions, indices) {
  const geo = new T.BufferGeometry();
  geo.setAttribute("position", new T.BufferAttribute(positions, 3));
  geo.setIndex(new T.BufferAttribute(indices, 1));
  geo.setAttribute(
    "normal",
    new T.BufferAttribute(smoothNormals(positions, indices), 3),
  );
  geo.computeBoundingBox();
  return geo;
}

export function pieceGeometry(buffer, { offset, positions, indices }) {
  return geometry(
    new Float32Array(buffer, offset, positions),
    new Uint32Array(buffer, offset + 4 * positions, indices),
  );
}

export async function loadMeshes(meta, progress = () => {}) {
  // The address changes with the data, so an old copy never meets a new layout.
  const res = await fetch("./cad-nominal.bin?" + meta.dataHash.slice(0, 12));
  if (!res.ok) throw Error("CAD meshes: " + res.status);
  const bytes = await new Response(
    progressStream(res, progress, meta.size).pipeThrough(
      new DecompressionStream("deflate"),
    ),
  ).arrayBuffer();
  return unpackMeshes(
    new Uint8Array(bytes),
    (meta.shapes ?? meta.parts).flatMap((p) => p.pieces),
  );
}
