// Surface finishes as the pictures of the calibre show them: stripes on the
// bridges and cocks, perlage on the plates and circular graining on the larger
// wheels. They only change how the metal catches the light, on faces that look
// along z: no geometry, nothing to download, and holes stay holes.

const kinds = [
  ["stripes", /bridge|cock(?!.*screw)/],
  ["perlage", /^(main-plate|calendar-plate)$/],
  [
    "grain",
    /^(barrel-(upper|lower)(-cover)?|going-barrel|strike-barrel)$|-wheel(-\d)?$/,
  ],
];
const excluded = /screw|jewel|stud|pillar|post|pin\b/;

export function finishOf(id) {
  if (excluded.test(id)) return null;
  return kinds.find(([, pattern]) => pattern.test(id))?.[0] ?? null;
}

// Each returns a factor on the colour for a point of the face, millimetres.
const shaders = {
  // Côtes de Genève: wide bands across the bridge, each brushed to a sheen.
  stripes: `
    float across = dot(p, vec2(0.819, 0.574)) / 2.4;
    float band = fract(across);
    float brushed = hash(floor(vec2(across * 60.0, 0.0)));
    return 0.84 + 0.22 * sin(3.14159 * band) + 0.05 * brushed;`,
  // Overlapping grained spots, row by row.
  perlage: `
    float pitch = 1.5;
    float shade = 0.97;
    for (int j = -1; j <= 1; j++)
      for (int i = -1; i <= 1; i++) {
        vec2 cell = floor(p / pitch) + vec2(float(i), float(j));
        vec2 d = p - (cell + 0.5) * pitch;
        float r = length(d);
        if (r < 0.78 * pitch)
          shade = 0.97 + 0.045 * sin(2.0 * atan(d.y, d.x) + 5.0 * r)
            + 0.015 * sin(22.0 * r) - 0.05 * smoothstep(0.62, 0.78, r / pitch);
      }
    return shade;`,
  // Fine rings about the wheel's own centre.
  grain: `
    float r = length(p);
    float a = atan(p.y, p.x);
    return 0.92 + 0.07 * sin(34.0 * r) + 0.08 * sin(2.0 * a);`,
};

function decorate(material, kind, centre) {
  material.onBeforeCompile = (shader) => {
    shader.uniforms.finishCentre = { value: centre };
    shader.vertexShader = shader.vertexShader
      .replace(
        "#include <common>",
        "#include <common>\nvarying vec3 finishPoint;\nvarying vec3 finishNormal;",
      )
      .replace(
        "#include <begin_vertex>",
        "#include <begin_vertex>\nfinishPoint = position;\nfinishNormal = normal;",
      );
    shader.fragmentShader = shader.fragmentShader
      .replace(
        "#include <common>",
        `#include <common>
        uniform vec2 finishCentre;
        varying vec3 finishPoint;
        varying vec3 finishNormal;
        float hash(vec2 v) { return fract(sin(dot(v, vec2(12.9898, 78.233))) * 43758.5453); }
        float finishShade(vec2 p) {${shaders[kind]}
        }`,
      )
      .replace(
        "#include <color_fragment>",
        `#include <color_fragment>
        if (abs(finishNormal.z) > 0.9)
          diffuseColor.rgb *= finishShade(finishPoint.xy - finishCentre);`,
      );
  };
  material.customProgramCacheKey = () => "finish-" + kind;
}

// The case is white gold, polished; `polish` gives it a room to reflect.
function gild(part) {
  for (const mesh of part.pivot.children[0].children) {
    const metal = mesh.userData.metal;
    if (metal.transparent || metal.metalness < 0.5) continue;
    const gold = metal.clone();
    gold.metalness = 1;
    gold.roughness = 0.14;
    gold.userData.polished = true;
    mesh.material = mesh.userData.metal = gold;
  }
}

export function finish(part) {
  if (part.entry.group === "Case") return gild(part);
  const kind = finishOf(part.entry.id);
  if (!kind) return;
  for (const mesh of part.pivot.children[0].children) {
    const metal = mesh.userData.metal?.clone();
    if (!metal || metal.userData.isRuby) continue;
    const centre = mesh.geometry.boundingBox.getCenter(mesh.position.clone());
    decorate(
      metal,
      kind,
      kind === "grain" ? centre.clone().setZ(0) : { x: 0, y: 0 },
    );
    mesh.material = mesh.userData.metal = metal;
  }
}
