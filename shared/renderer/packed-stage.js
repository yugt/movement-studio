import * as T from "three";
import "../styles/packed-stage.css";
import { mount } from "./shell.js";
import { mountLoader } from "./loader.js";
import { loadMeshes, pieceGeometry } from "./meshes.js";
import { prepareContactPass } from "./contact.js";
import { lightStudio } from "./lighting.js";
import { gather } from "./motion.js";

// Parts listed with a `shape` share that shape's geometry and say where they
// rest as `at`: [qx, qy, qz, qw, x, y, z].
function buildPart(entry, pieces, buffer, metal, geometries) {
  const pivot = new T.Group(),
    model = new T.Group();
  pivot.add(model);
  const box = new T.Box3(),
    center = new T.Vector3();
  for (const [piece, part] of pieces.entries()) {
    const { color } = part;
    let geo = geometries.get(part.offset);
    if (!geo) geometries.set(part.offset, (geo = pieceGeometry(buffer, part)));
    const mesh = new T.Mesh(
      geo,
      metal(entry.id, color, geo.boundingBox, piece, entry.turnings, entry),
    );
    mesh.userData.preview = geo;
    mesh.userData.part = entry;
    mesh.userData.metal = mesh.material;
    mesh.userData.illustration = new T.MeshStandardMaterial({
      color: mesh.material.userData.isRuby ? 0xffa1b6 : mesh.material.color,
      roughness: 0.93,
      metalness: 0.04,
    });
    if (entry.at) {
      mesh.quaternion.fromArray(entry.at);
      mesh.position.fromArray(entry.at, 4);
      mesh.updateMatrix();
      box.union(geo.boundingBox.clone().applyMatrix4(mesh.matrix));
    } else box.union(geo.boundingBox);
    model.add(mesh);
  }
  box.getCenter(center);
  model.position.copy(center).negate();
  const size = Math.max(...box.getSize(new T.Vector3()).toArray());
  return { entry, pivot, center, bounds: box, size };
}

// Elm starts before the meshes arrive. Its latest message waits for the stage.
function latest(port) {
  let value, listener;
  port.subscribe((next) => {
    value = next;
    listener?.(next);
  });
  return {
    subscribe(next) {
      queueMicrotask(() => {
        listener = next;
        if (value !== undefined) next(value);
      });
    },
  };
}

export async function loadStage({
  describe,
  metal,
  flags,
  connect,
  minPixelRatio,
}) {
  const response = await fetch("./cad-nominal.json");
  if (!response.ok) throw Error("Missing CAD metadata");
  const meta = await response.json();
  const entries = meta.parts.map(describe);
  const app = mount(flags(entries, meta));
  connect?.(app);
  const render = latest(app.ports.render);
  const animate = app.ports.animate && latest(app.ports.animate);
  const motion = app.ports.pose && gather(app.ports.pose);
  const host = document.querySelector("#viewport"),
    labels = document.querySelector("#labels");
  const loader = mountLoader(host);
  let buffer, studio;
  try {
    [buffer, studio] = await Promise.all([
      loadMeshes(meta, (part) => loader.update(part)),
      createStudio(minPixelRatio),
    ]);
    const geometries = new Map();
    const parts = entries.map((entry, i) => {
      const { pieces } = meta.shapes?.[meta.parts[i].shape] ?? meta.parts[i];
      return buildPart(entry, pieces, buffer, metal, geometries);
    });
    const { renderer, scene, light } = studio;
    const camera = new T.OrthographicCamera(),
      root = new T.Group();
    scene.add(root);
    parts.forEach((p) => root.add(p.pivot));
    const finish = await prepareContactPass(renderer, scene, camera);
    host.append(renderer.domElement);
    return {
      app,
      parts,
      meta,
      render,
      animate,
      motion,
      host,
      labels,
      renderer,
      scene,
      light,
      camera,
      root,
      finish,
    };
  } finally {
    loader.remove();
  }
}

async function createStudio(minPixelRatio = 1.25) {
  // Paint the controls before generating the environment map during the download.
  await new Promise((resolve) =>
    requestAnimationFrame(() => setTimeout(resolve, 0)),
  );
  const renderer = new T.WebGLRenderer({ antialias: true, alpha: true });
  renderer.setPixelRatio(
    Math.min(2, Math.max(minPixelRatio, devicePixelRatio)),
  );
  const scene = new T.Scene();
  return { renderer, scene, light: lightStudio(scene, renderer).orient };
}

export function project(camera, w, h, scale, dx = 0, dy = 0) {
  camera.position.set(0, 0, 100);
  camera.rotation.set(0, 0, 0);
  camera.near = 0.1;
  camera.far = 5000;
  camera.left = (-w / 2 - dx) / scale;
  camera.right = (w / 2 - dx) / scale;
  camera.top = (h / 2 + dy) / scale;
  camera.bottom = (-h / 2 + dy) / scale;
  camera.updateProjectionMatrix();
}
