// The packed page model (public/data/watch.*) in the format of the shared viewer
// (public/cad-nominal.*). Only a change of container: no shape is made here.
import { createHash } from "node:crypto";
import { existsSync, readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { deflateSync } from "node:zlib";
import { MeshoptDecoder } from "meshoptimizer";
import { packMeshes } from "../../../shared/cad/mesh-pack.mjs";
import { pose, raw } from "../web/motion.js";

const root = join(import.meta.dirname, "..");
const file = (name) => join(root, name);
const digest = (...data) => {
  const hash = createHash("sha256");
  for (const item of data) hash.update(item);
  return hash.digest("hex");
};

// Exploded levels, from the front of the watch to its back; thin layers stand
// closer. The model does not
// record a service order, so removal runs from the outside in: an estimate.
const levels = {
  frontHands: 0,
  frontDial: 0.4,
  case: 1.1,
  frontCalendar: 2,
  chronograph: 2.6,
  strike: 3.2,
  movement: 3.9,
  tourbillon: 4.6,
  backCalendar: 5.2,
  backDial: 5.8,
  backHands: 6.2,
};
const removal = [
  "frontHands",
  "frontDial",
  "backHands",
  "backDial",
  "case",
  "frontCalendar",
  "backCalendar",
  "chronograph",
  "strike",
  "tourbillon",
  "movement",
];

// Parts that never move are merged by the packer. These names cover each lot.
const lots = {
  static_A: "主夹板、桥板与固定件",
  static_B: "音簧、报时桥板与固定件",
  static_C: "计时夹板、拨杆与固定件",
  static_D_front: "正面历法夹板、星轮与固定件",
  static_D_back: "背面历法夹板、星轮与固定件",
  static_E: "表壳、表圈与按钮",
  static_E_front: "正面表盘",
  static_E_back: "背面表盘",
  static_R: "边缘夹板",
  static_W: "闹铃装置",
};
const printed = new Set(["dial", "ink", "navy", "silver", "gold", "red"]);

function group(id, layer, front) {
  if (id === "static_E") return "case";
  if (id === "static_E_front") return "frontDial";
  if (id === "static_E_back") return "backDial";
  if (layer === "E") return front ? "frontHands" : "backHands";
  if (layer === "D") return front ? "frontCalendar" : "backCalendar";
  return {
    A: "movement",
    B: "strike",
    C: "chronograph",
    R: "strike",
    T: "tourbillon",
    W: "strike",
  }[layer];
}

const srgb = (c) =>
  Math.round(
    255 *
      Math.min(1, c <= 0.0031308 ? 12.92 * c : 1.055 * c ** (1 / 2.4) - 0.055),
  );
const hex = ([r, g, b]) => (srgb(r) << 16) | (srgb(g) << 8) | srgb(b);

function names(csv) {
  const found = new Map();
  for (const line of csv.trim().split("\n").slice(1)) {
    const [, id, name] = line.match(
      /^\w:([^,]+),(?:"[^"]*"|[^,]*),("[^"]*"|[^,]*),/,
    );
    found.set(id, name.replaceAll('"', ""));
  }
  return found;
}

function decode(bin, mesh) {
  const vertices = new Int16Array(mesh.n * 8);
  const indices = new Uint32Array(mesh.m);
  const bytes = ([offset, length]) => bin.subarray(offset, offset + length);
  MeshoptDecoder.decodeVertexBuffer(
    new Uint8Array(vertices.buffer),
    mesh.n,
    16,
    bytes(mesh.v),
  );
  MeshoptDecoder.decodeIndexBuffer(
    new Uint8Array(indices.buffer),
    mesh.m,
    4,
    bytes(mesh.i),
  );
  const positions = new Float32Array(mesh.n * 3);
  for (let i = 0; i < mesh.n; i++)
    for (let a = 0; a < 3; a++)
      positions[3 * i + a] = (vertices[8 * i + a] / 32767) * mesh.s + mesh.c[a];
  return { positions, indices };
}

function transform({ positions, indices }, m) {
  const out = new Float32Array(positions.length);
  for (let i = 0; i < positions.length; i += 3)
    for (let a = 0; a < 3; a++)
      out[i + a] =
        m[a] * positions[i] +
        m[4 + a] * positions[i + 1] +
        m[8 + a] * positions[i + 2] +
        m[12 + a];
  return { positions: out, indices };
}

// The connected bodies of a mesh. Corners split only by their normals are one.
function bodies({ positions, indices }) {
  const parent = [];
  const find = (a) => {
    while (parent[a] !== a) a = parent[a] = parent[parent[a]];
    return a;
  };
  const at = new Map();
  const corner = Array.from({ length: positions.length / 3 }, (_, i) => {
    const key = positions.subarray(3 * i, 3 * i + 3).join();
    if (!at.has(key)) {
      at.set(key, parent.length);
      parent.push(parent.length);
    }
    return at.get(key);
  });
  for (let t = 0; t < indices.length; t += 3) {
    const a = find(corner[indices[t]]);
    parent[find(corner[indices[t + 1]])] = a;
    parent[find(corner[indices[t + 2]])] = a;
  }
  const found = new Map();
  for (let t = 0; t < indices.length; t += 3) {
    const key = find(corner[indices[t]]);
    let body = found.get(key);
    if (!body)
      found.set(
        key,
        (body = { triangles: [], low: Infinity, high: -Infinity, radius: 0 }),
      );
    body.triangles.push(t);
    for (let k = t; k < t + 3; k++) {
      const [x, y, z] = positions.subarray(3 * indices[k], 3 * indices[k] + 3);
      body.low = Math.min(body.low, z);
      body.high = Math.max(body.high, z);
      body.radius = Math.max(body.radius, Math.hypot(x, y));
    }
  }
  return [...found.values()];
}

function take({ positions, indices }, triangles) {
  const map = new Map();
  const points = [];
  const corners = new Uint32Array(3 * triangles.length);
  triangles.forEach((t, n) => {
    for (let k = 0; k < 3; k++) {
      const i = indices[t + k];
      if (!map.has(i)) {
        map.set(i, map.size);
        points.push(...positions.subarray(3 * i, 3 * i + 3));
      }
      corners[3 * n + k] = map.get(i);
    }
  });
  return { positions: Float32Array.from(points), indices: corners };
}

// Two of the merged lots hold parts of both faces of the watch. Whole bodies are
// told apart: calendar work by its side, and what is printed or set on a dial.
function lotOf(id, material, body) {
  const side = body.low + body.high > 0 ? "_front" : "_back";
  if (id === "static_D") return id + side;
  const inner = Math.min(Math.abs(body.low), Math.abs(body.high));
  // nothing of a dial reaches the case band (the gold letter in its window does)
  const onDial = body.radius < 43 && (printed.has(material) || inner >= 17);
  return onDial ? id + side : id;
}

export async function build() {
  await MeshoptDecoder.ready;
  const source = JSON.parse(readFileSync(file("public/data/watch.json")));
  const bin = readFileSync(file("public/data/watch.bin"));
  const csv = names(readFileSync(file("docs/evidence.csv"), "utf8"));
  const parts = new Map();
  const add = (id, layer, material, mesh) => {
    if (!parts.has(id)) parts.set(id, { id, layer, meshes: [] });
    parts.get(id).meshes.push({ ...mesh, color: hex(material.color) });
  };
  for (const { id, layer, chain, prims } of source.inst) {
    const rest = pose({ id, chain }, raw);
    for (const prim of prims) {
      const material = source.mats[prim.mat];
      const mesh = transform(decode(bin, prim.fine), rest);
      if (id !== "static_D" && id !== "static_E") {
        add(id, layer, material, mesh);
        continue;
      }
      const split = new Map();
      for (const body of bodies(mesh)) {
        const lot = lotOf(id, material.name, body);
        if (!split.has(lot)) split.set(lot, []);
        for (const t of body.triangles) split.get(lot).push(t);
      }
      for (const [lot, triangles] of split)
        add(lot, layer, material, take(mesh, triangles));
    }
  }

  const all = [...parts.values()].map((part) => {
    let low = Infinity,
      high = -Infinity;
    for (const { positions } of part.meshes)
      for (let i = 2; i < positions.length; i += 3) {
        low = Math.min(low, positions[i]);
        high = Math.max(high, positions[i]);
      }
    const name = lots[part.id] ?? csv.get(part.id);
    if (!name) throw Error("No name for " + part.id);
    const middle = (low + high) / 2;
    return {
      ...part,
      name,
      middle,
      group: group(part.id, part.layer, middle > 0),
    };
  });
  // Outermost first within a group; the plates that carry the rest come last.
  const back = new Set(["backHands", "backCalendar", "tourbillon", "movement"]);
  const depth = (p) =>
    (p.id.startsWith("static_") ? 1000 : 0) +
    (back.has(p.group) ? p.middle : -p.middle);
  // A pawl rides on its trip lever and leaves with it.
  const carrier = (p) =>
    all.find((q) => q.id === p.id.replace("pawl_", "trip_")) ?? p;
  all.sort(
    (a, b) =>
      removal.indexOf(a.group) - removal.indexOf(b.group) ||
      depth(carrier(a)) - depth(carrier(b)) ||
      carrier(a).id.localeCompare(carrier(b).id) ||
      a.id.localeCompare(b.id),
  );

  const uses = Map.groupBy(
    all.toSorted((a, b) => a.id.localeCompare(b.id)),
    (p) => p.name,
  );
  const buffers = [];
  let offset = 0;
  const entries = all.map((part, i) => {
    const twins = uses.get(part.name);
    const pieces = part.meshes.map(({ positions, indices, color }) => {
      // The shared stage shows the dial from -z; a half turn about the upright
      // axis keeps twelve o'clock at the top on both sides.
      for (let k = 0; k < positions.length; k += 3) {
        positions[k] *= -1;
        positions[k + 2] *= -1;
      }
      const piece = {
        offset,
        positions: positions.length,
        indices: indices.length,
        color,
      };
      buffers.push(Buffer.from(positions.buffer), Buffer.from(indices.buffer));
      offset += positions.byteLength + indices.byteLength;
      return piece;
    });
    return {
      id: part.id,
      name:
        twins.length > 1
          ? part.name + " " + (twins.indexOf(part) + 1)
          : part.name,
      number: i + 1,
      level: levels[part.group],
      pieces,
    };
  });
  const bytes = Uint8Array.from(Buffer.concat(buffers)).buffer;
  return { parts: entries, bytes };
}

if (process.argv[1] === import.meta.filename) {
  const hash = digest(
    ...[
      "public/data/watch.json",
      "public/data/watch.bin",
      "docs/evidence.csv",
      "web/motion.js",
      "web/params.js",
      "tools/parts.mjs",
      "../../shared/cad/mesh-pack.mjs",
    ].map((name) => readFileSync(file(name))),
  );
  const json = file("public/cad-nominal.json"),
    data = file("public/cad-nominal.bin");
  const saved = existsSync(json) && JSON.parse(readFileSync(json));
  if (
    saved.hash === hash &&
    existsSync(data) &&
    saved.dataHash === digest(readFileSync(data))
  ) {
    console.log("Parts up to date");
  } else {
    const { parts, bytes } = await build();
    const bin = deflateSync(
      packMeshes(
        bytes,
        parts.flatMap((p) => p.pieces),
      ),
    );
    writeFileSync(data, bin);
    writeFileSync(
      json,
      JSON.stringify({ hash, size: bin.length, dataHash: digest(bin), parts }),
    );
    console.log(
      parts.length + " groups, " + (bin.length / 1e6).toFixed(1) + " MB",
    );
  }
}
