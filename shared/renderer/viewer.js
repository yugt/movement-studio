import * as T from "three";
import { loadStage, project } from "./packed-stage.js";
import { comparisonViews } from "./comparison.js";
import { layerFlash, selectionEmission } from "./selection-glow.js";
import { gestures, pickPart } from "./gestures.js";
import { orientStack, stackTilt, fitStack } from "./stack.js";
import { trayLayout } from "./tray.js";
import { rubies, rubyBlend, rubyEmission, rubyIntensity } from "./ruby.js";
import { place as placePose } from "./pose.js";
import { occlusion } from "./occlusion.js";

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
  return new T.MeshStandardMaterial({ color, metalness: 0.74, roughness: 0.3 });
}

// `flip` is the axis of the half turn between back and dial. A wristwatch movement
// is turned over its stem; "y" keeps the pendant of a pocket watch at the top.
// `finishes(entry, color)` may return a part's own material, and `ready` may
// decorate the built parts. A movement whose Elm has an `animate` port sends
// {poses, rolls}: [angle, x, y, z] for each id in the render message's `moving`,
// and an angle for each id in `rolling` about the x axis at height `stemZ`. `connect` gets
// the app before the meshes, for a movement's own ports. `deform(parts, message)`
// may reshape parts, such as springs, on each animate message. `fit` frames the
// exploded stack by what it shows instead of by the assembled size. `cull` skips
// the parts no pixel can show while the assembled watch is still, and
// `minPixelRatio` lowers the 1.25 that a plain screen is otherwise drawn at.
export async function viewer({
  surfaces = {},
  flip = "x",
  finishes = () => null,
  ready,
  connect,
  deform,
  fit,
  cull,
  minPixelRatio,
  initialZoom = 1,
  flags = (parts) => ({ parts }),
} = {}) {
  const axis = new T.Vector3(+(flip === "x"), +(flip === "y"), 0);
  const {
    app,
    parts,
    meta,
    render,
    animate,
    host,
    labels,
    renderer,
    scene,
    light,
    camera,
    root,
    finish,
  } = await loadStage({
    describe: ({ pieces, ...entry }) => entry,
    flags,
    connect,
    minPixelRatio,
    metal: (id, color, box, piece, turnings, entry) =>
      finishes(entry, color) ?? material(color, surfaces[id]),
  });
  await ready?.(parts, { renderer, meta });
  const pivots = parts.map((p) => p.pivot);
  let poses, rolls;
  const flash = layerFlash();
  const bounds = new T.Box3();
  for (const part of parts) bounds.union(part.bounds);
  const center = bounds.getCenter(new T.Vector3());
  const size = Math.max(1, ...bounds.getSize(new T.Vector3()).toArray());
  const levels = parts.map((p) => p.entry.level);
  const low = Math.min(...levels),
    high = Math.max(...levels);
  let frame,
    width,
    height,
    queued = false;
  let rx, ry, dx, dy, zoom;
  // What the last picture was of, and the parts it turned out not to need.
  const unseen = cull && occlusion(renderer, scene);
  let drawn, hidden;
  function hideUnseen() {
    const size = renderer.getDrawingBufferSize(new T.Vector2());
    // The size the contact pass draws the surfaces at.
    if (2 * Math.max(size.x, size.y) <= renderer.capabilities.maxTextureSize)
      size.multiplyScalar(2);
    const deformed = (p) =>
      p.pivot.children[0].children.some(
        (m) => m.geometry.attributes.position.version > 0,
      );
    const moves = new Set([...(frame.moving ?? []), ...(frame.rolling ?? [])]);
    const moving = (p) => moves.has(p.entry.id) || deformed(p);
    const view = String([
      size.x,
      size.y,
      camera.projectionMatrix.elements,
      root.quaternion.toArray(),
      root.position.toArray(),
      frame.visible,
      [...moves],
      parts.filter(deformed).length,
    ]);
    // Only a view that holds still is worth looking through.
    if (view !== drawn) {
      drawn = view;
      hidden = null;
      return;
    }
    hidden ??= unseen(camera, parts, moving, size.x, size.y);
    for (const p of hidden) p.pivot.children[0].visible = false;
    host.dataset.culled = hidden.length;
  }
  function reset() {
    rx = ry = dx = dy = 0;
    zoom = initialZoom;
  }
  function draw() {
    queued = false;
    if (!frame || !width || !height) return;
    const { mode, selected, visible, dial, layer, stemZ } = frame;
    const posed = new Map(frame.moving?.map((id, i) => [id, 4 * i]));
    const rolled = new Map(frame.rolling?.map((id, i) => [id, i]));
    const tray = mode === "tray",
      stack = mode === "stack";
    const pulse = flash(layer);
    if (pulse) schedule();
    const slot = tray ? trayLayout(labels, parts.length, width, height) : null;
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
      if (!tray && dial) root.rotateOnAxis(axis, Math.PI);
      if (tray) root.position.setScalar(0);
      else
        root.position
          .copy(solo ? focus.getCenter(new T.Vector3()) : center)
          .negate()
          .applyQuaternion(root.quaternion);
      for (const p of parts) {
        const { pivot, entry } = p;
        pivot.visible = solo ? chosen.includes(p) : visible.includes(entry.id);
        pivot.children[0].visible = true;
        if (!pivot.visible) continue;
        pivot.scale.setScalar(1);
        const at = posed.get(entry.id);
        placePose(
          pivot,
          p.center,
          tray || at === undefined ? null : poses,
          at,
          tray ? 0 : rolls?.[rolled.get(entry.id)],
          { z: stemZ },
        );
        if (tray) slot(pivot, entry.number - 1, p.size, false);
        else pivot.position.z += lift * (entry.level - (low + high) / 2);
        for (const mesh of pivot.children[0].children) {
          const mat =
            stack && !frame.metal
              ? mesh.userData.illustration
              : mesh.userData.metal;
          mesh.material = mat;
          const highlight = !solo && chosen.includes(p);
          const active = pulse && (layer === entry.id || layer === entry.group);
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
      if (stack && fit && !solo) {
        // The parts' boxes, lifted as their pivots are.
        const boxes = parts
          .filter((p) => p.pivot.visible)
          .map(({ bounds, entry }) =>
            bounds
              .clone()
              .translate(
                new T.Vector3(0, 0, lift * (entry.level - (low + high) / 2)),
              ),
          );
        const framed = fitStack(boxes, root.quaternion, w, h);
        project(camera, w, h, zoom * framed.scale, dx, dy);
        const depth = root.position.z;
        root.position.copy(framed.center).negate().setZ(depth);
      }
      light(stack, root.quaternion);
      if (unseen) {
        delete host.dataset.culled;
        // `data-whole` on the host asks for everything, to compare pictures.
        if (!tray && !stack && !chosen.length && !("whole" in host.dataset))
          hideUnseen();
      }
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
  animate?.subscribe((next) => {
    ({ poses, rolls } = next);
    deform?.(parts, next);
    schedule();
  });
  app.ports.camera.subscribe(magnify);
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
