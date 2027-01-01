import * as T from "three";
import { loadStage, project } from "./packed-stage.js";
import { comparisonViews } from "./comparison.js";
import { layerFlash, selectionEmission } from "./selection-glow.js";
import { gestures, pickPart } from "./gestures.js";
import { orientStack, stackTilt } from "./stack.js";
import { trayLayout } from "./tray.js";
import { rubies, rubyBlend, rubyEmission, rubyIntensity } from "./ruby.js";

function material(color, surface) {
  const ruby = rubies[surface];
  if (ruby) {
    const mat = new T.MeshStandardMaterial({
      color: ruby.color,
      roughness: ruby.roughness,
      metalness: ruby.metalness,
      ...rubyBlend(ruby.through),
    });
    mat.userData.isRuby = true;
    return mat;
  }
  if (surface === "matte")
    return new T.MeshStandardMaterial({
      color,
      metalness: 0.08,
      roughness: 0.45,
    });
  if (surface === "glass")
    return new T.MeshStandardMaterial({
      color,
      roughness: 0.05,
      transparent: true,
      opacity: 0.14,
      depthWrite: false,
    });
  return new T.MeshStandardMaterial({ color, metalness: 0.74, roughness: 0.3 });
}

// `flip` is the axis of the half turn between back and dial. A wristwatch movement
// is turned over its stem; "y" keeps the pendant of a pocket watch at the top.
// A case that turns in its lugs names a point on that axis as `pivot`.
// A working model adds an Elm port `pose` (see `gather`), which then also says
// how far round the movement is. `decorate` sees each part once it is built.
export async function viewer({
  surfaces = {},
  flip = "x",
  pivot,
  flags = {},
  decorate,
} = {}) {
  const finishes = new Map();
  const axis = new T.Vector3(+(flip === "x"), +(flip === "y"), 0);
  const {
    app,
    parts,
    render,
    host,
    labels,
    renderer,
    scene,
    light,
    camera,
    root,
    finish,
    motion,
  } = await loadStage({
    describe: ({ pieces, ...entry }) => {
      finishes.set(entry.id, surfaces[entry.id] ?? entry.surface);
      return entry;
    },
    flags: (parts) => ({ ...flags, parts }),
    metal: (id, color) => material(color, finishes.get(id)),
  });
  if (decorate) parts.forEach(decorate);
  const byId = new Map(parts.map((p) => [p.entry.id, p]));
  let turn;
  const pivots = parts.map((p) => p.pivot);
  const flash = layerFlash();
  const bounds = new T.Box3();
  for (const part of parts) bounds.union(part.bounds);
  const center = bounds.getCenter(new T.Vector3());
  if (pivot) {
    const off = new T.Vector3(...pivot).sub(center);
    center.add(off.addScaledVector(axis, -off.dot(axis)));
  }
  const size = Math.max(...bounds.getSize(new T.Vector3()).toArray());
  const levels = parts.map((p) => p.entry.level);
  const low = Math.min(...levels),
    high = Math.max(...levels);
  let frame,
    width,
    height,
    queued = false;
  let rx, ry, dx, dy, zoom;
  function reset() {
    rx = ry = dx = dy = 0;
    zoom = 1;
  }
  function draw() {
    queued = false;
    if (!frame || !width || !height) return;
    const { mode, selected, visible, dial, layer } = frame;
    const tray = mode === "tray",
      stack = mode === "stack";
    const pulse = flash(layer);
    if (pulse) schedule();
    const place = tray ? trayLayout(labels, parts.length, width, height) : null;
    if (!tray) {
      labels.style.gridTemplateColumns = "";
      labels.style.gridTemplateRows = "";
    }
    const chosen = parts.filter((p) => selected.includes(p.entry.id));
    const focus = new T.Box3();
    for (const part of chosen) focus.union(part.bounds);
    const lift = stack ? (size * frame.spread) / 210 : 0;
    function view(rect, solo) {
      const w = rect?.width ?? width,
        h = rect?.height ?? height;
      const span = solo
        ? Math.max(...focus.getSize(new T.Vector3()).toArray())
        : size + (high - low) * lift;
      const scale = tray
        ? 1
        : (zoom * Math.min(w, h)) / ((solo ? 1.45 : 1.22) * span);
      project(camera, w, h, scale, tray ? 0 : dx, tray ? 0 : dy);
      if (tray) camera.position.z = 1500;
      if (stack) orientStack(root, stackTilt(w, h), rx, ry);
      else root.rotation.set(tray ? 0 : rx, tray ? 0 : ry, 0);
      const swing = turn ?? (dial ? 1 : 0);
      if (!tray && swing) root.rotateOnAxis(axis, swing * Math.PI);
      if (tray) root.position.setScalar(0);
      else
        root.position
          .copy(solo ? focus.getCenter(new T.Vector3()) : center)
          .negate()
          .applyQuaternion(root.quaternion);
      const shown = new Set(visible),
        picked = new Set(chosen);
      for (const p of parts) {
        const { pivot, entry } = p;
        pivot.visible = solo ? picked.has(p) : shown.has(entry.id);
        if (!pivot.visible) continue;
        pivot.rotation.set(0, 0, 0);
        pivot.scale.setScalar(1);
        pivot.position.copy(p.center);
        if (tray) place(pivot, entry.number - 1, p.size, false);
        else pivot.position.z += lift * (entry.level - (low + high) / 2);
        for (const mesh of pivot.children[0].children) {
          const mat =
            stack && !frame.metal
              ? mesh.userData.illustration
              : mesh.userData.metal;
          mesh.material = mat;
          const highlight = !solo && picked.has(p);
          const active = pulse && layer === entry.id;
          mat.emissive.setHex(
            highlight
              ? selectionEmission
              : active
                ? 0xe8efff
                : mat.userData.isRuby
                  ? rubyEmission
                  : 0,
          );
          mat.emissiveIntensity = active
            ? 0.31 * pulse
            : mat.userData.isRuby && !highlight
              ? rubyIntensity
              : 1;
        }
      }
      light(stack, root.quaternion);
      finish(
        scene,
        camera,
        scale,
        false,
        tray,
        null,
        rect,
        !solo && chosen.length ? chosen.map((p) => p.pivot) : null,
      );
    }
    if (chosen.length) {
      const [detail, context] = comparisonViews(width, height);
      view(detail, true);
      view(context, false);
    } else view(null, false);
  }
  function schedule() {
    if (!queued) {
      queued = true;
      requestAnimationFrame(draw);
    }
  }
  function magnify(factor) {
    if (!factor) reset();
    else {
      const next = T.MathUtils.clamp(zoom * factor, 0.48, 8);
      dx *= next / zoom;
      dy *= next / zoom;
      zoom = next;
    }
    schedule();
  }
  render.subscribe((next) => {
    if (frame?.mode !== next.mode || frame?.dial !== next.dial) reset();
    frame = next;
    schedule();
  });
  app.ports.camera.subscribe(magnify);
  // Each part's meshes hang from one group, so a motion replaces that group's
  // placement and leaves the layout around it alone.
  motion?.subscribe((moved, angle) => {
    for (const [id, pose] of moved) {
      const part = byId.get(id);
      if (!part) continue;
      const model = part.pivot.children[0];
      model.quaternion.fromArray(pose);
      model.position.fromArray(pose, 4).sub(part.center);
    }
    turn = angle;
    schedule();
  });
  gestures(host, {
    zoom: magnify,
    drag(x, y, pan) {
      if (pan) {
        dx += x;
        dy += y;
      } else {
        ry += x * 0.009;
        rx += y * 0.009;
        if (frame.mode === "face")
          app.ports.orbit.send({ x: rx + (frame.dial ? Math.PI : 0), y: ry });
      }
      schedule();
    },
    tap(event) {
      if (frame?.mode !== "stack") return;
      const hit = pickPart(event, host, camera, pivots);
      if (hit) app.ports.picked.send(hit.number);
    },
  });
  new ResizeObserver(() => {
    width = host.clientWidth;
    height = host.clientHeight;
    renderer.setSize(width, height);
    schedule();
  }).observe(host);
}
