// Lays every drawing of src/prints on its part as a textured patch.
import * as T from "three";
import "@fontsource-variable/jost";

const files = import.meta.glob(["./*.js", "!./kit.js", "!./paint.js"], {
  eager: true,
});
const drawings = Object.values(files).flatMap((file) => file.default);

// Fine enough for lettering of 0.5 mm at close zoom, within the device's textures.
const perMillimetre = 56;

function patch(drawing, part, layout, limits, anisotropy) {
  const [width, height] = drawing.box ?? [
    2 * drawing.radius,
    2 * drawing.radius,
  ];
  // A drawing's `resolution` (pixels per mm) may exceed the usual size, up to the device's.
  const density = Math.min(
    drawing.resolution ?? perMillimetre,
    (drawing.resolution ? limits.device : limits.usual) /
      Math.max(width, height),
  );
  const canvas = document.createElement("canvas");
  canvas.width = Math.ceil(width * density);
  canvas.height = Math.ceil(height * density);
  const ctx = canvas.getContext("2d");
  ctx.translate(canvas.width / 2, canvas.height / 2);
  ctx.scale(density, -density);
  drawing.draw(ctx, layout);
  const map = new T.CanvasTexture(canvas);
  map.colorSpace = T.SRGBColorSpace;
  map.anisotropy = anisotropy;
  // Paint, not metal: hardly any sheen, which would grey the black, and a lift
  // so that white lettering stays white.
  const material = new T.MeshPhysicalMaterial({
    map,
    color: new T.Color().setScalar(1.25),
    transparent: true,
    depthWrite: false,
    // Where nothing is painted, skip the lighting.
    alphaTest: 0.5 / 255,
    roughness: 0.8,
    specularIntensity: 0.15,
    metalness: 0,
    polygonOffset: true,
    polygonOffsetFactor: -2,
  });
  const mesh = new T.Mesh(new T.PlaneGeometry(width, height), material);
  const front = (drawing.side ?? 1) > 0;
  const { bounds } = part;
  const lift = drawing.z ?? 0.01;
  const [x, y] = drawing.center ?? [0, 0];
  mesh.position.set(x, y, front ? bounds.max.z + lift : bounds.min.z - lift);
  // Half a turn about y reads correctly from the back.
  if (!front) mesh.rotation.y = Math.PI;
  mesh.userData.metal = mesh.userData.illustration = material;
  mesh.raycast = () => {};
  return mesh;
}

export async function prints(parts, { renderer, meta }) {
  await document.fonts.load('400 100px "Jost Variable"');
  const byId = new Map(parts.map((p) => [p.entry.id, p]));
  const device = renderer.capabilities.maxTextureSize;
  const limits = { device, usual: Math.min(2048, device) };
  const anisotropy = renderer.capabilities.getMaxAnisotropy();
  for (const drawing of drawings) {
    const part = byId.get(drawing.part);
    if (part)
      part.pivot.children[0].add(
        patch(drawing, part, meta.layout, limits, anisotropy),
      );
  }
}
