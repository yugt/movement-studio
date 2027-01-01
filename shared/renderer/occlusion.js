import * as T from "three";

// Which parts no pixel of the picture can show. Every still, opaque mesh is
// drawn in a colour of its own at the size the picture is drawn at; a part that
// wins no sample is behind the others. Moving parts neither hide nor are hidden,
// and a part with anything see-through on it is always kept.
export function occlusion(renderer, scene) {
  const flats = new WeakMap();
  const target = new T.WebGLRenderTarget(1, 1);
  let pixels = new Uint8Array(4);
  function flat(mesh, index) {
    let material = flats.get(mesh);
    if (!material) {
      const { side, polygonOffset, polygonOffsetFactor, polygonOffsetUnits } =
        mesh.userData.metal;
      material = new T.MeshBasicMaterial({
        side,
        polygonOffset,
        polygonOffsetFactor,
        polygonOffsetUnits,
        toneMapped: false,
      });
      material.color.setRGB((index & 255) / 255, (index >> 8) / 255, 0);
      flats.set(mesh, material);
    }
    return material;
  }
  return (camera, parts, moving, width, height) => {
    const restore = [],
      still = new Set();
    parts.forEach((part, index) => {
      const { pivot } = part;
      if (!pivot.visible) return;
      const meshes = pivot.children[0].children;
      const opaque = meshes.every((m) => !m.material.transparent);
      if (moving(part) || !opaque) {
        pivot.visible = false;
        restore.push(() => (pivot.visible = true));
        return;
      }
      still.add(index + 1);
      for (const mesh of meshes) {
        const { material } = mesh;
        restore.push(() => (mesh.material = material));
        mesh.material = flat(mesh, index + 1);
      }
    });
    const colour = renderer.getClearColor(new T.Color()),
      alpha = renderer.getClearAlpha(),
      previous = renderer.getRenderTarget();
    target.setSize(width, height);
    if (pixels.length !== 4 * width * height)
      pixels = new Uint8Array(4 * width * height);
    renderer.setClearColor(0, 0);
    renderer.setRenderTarget(target);
    renderer.render(scene, camera);
    renderer.readRenderTargetPixels(target, 0, 0, width, height, pixels);
    renderer.setRenderTarget(previous);
    renderer.setClearColor(colour, alpha);
    for (const undo of restore) undo();
    for (let i = 0; i < pixels.length; i += 4)
      still.delete(pixels[i] + 256 * pixels[i + 1]);
    return [...still].map((index) => parts[index - 1]);
  };
}
