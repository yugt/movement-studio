// A part's colour (src/Finish.elm, or a module's own) selects its material. Brushing
// and perlage are drawn from model coordinates, so they stay on a moving part.
import * as T from "three";
import { rubies, rubyBlend } from "../../../shared/renderer/ruby.js";

const pattern = {
  // Straight grain along y.
  brushed: `float u=vModel.x*38.;
    float n=fract(sin(floor(u)*91.7)*4375.5);
    shade=0.9+0.2*mix(n,fract(sin((floor(u)+1.)*91.7)*4375.5),fract(u));`,
  // Overlapping round grain on a 1.1 mm pitch; each spot covers the one before.
  perlage: `vec2 p=vModel.xy/1.1;
    shade=1.;
    for(int row=-1;row<=0;row++) for(int col=-1;col<=0;col++){
      vec2 cell=floor(p)+vec2(col,row)+1.;
      vec2 d=p-cell;
      float r=length(d);
      if(r<0.82){
        float a=atan(d.y,d.x);
        shade=0.94+0.12*sin(a*2.+1.)*smoothstep(0.1,0.5,r)+0.05*sin(r*55.);
      }
    }`,
  // Basket weave on a 0.55 mm pitch: rounded threads, turning over and under.
  fabric: `vec2 p=vModel.xy/0.55;
    vec2 c=floor(p);
    vec2 f=fract(p);
    bool across=mod(c.x+c.y,2.)>0.5;
    float t=across?f.y:f.x, u=across?f.x:f.y;
    shade=(0.35+1.3*sin(3.14159*t))*(0.75+0.25*sin(3.14159*u))*(across?1.25:0.8);`,
  // Separate stitches 1.5 mm long, each a twisted cord.
  stitch: `float t=fract(abs(vModel.y)/1.6);
    if(t>0.86) discard;
    shade=(0.5+0.5*sin(3.14159*t/0.86))*(1.+0.3*sin(vModel.y*11.+vModel.x*14.));`,
};

// \`faces\` limits a pattern to the faces it is drawn for.
function grained(material, name, faces = "vFace>0.9") {
  material.onBeforeCompile = (shader) => {
    shader.vertexShader = shader.vertexShader
      .replace(
        "#include <common>",
        "#include <common>\nvarying vec3 vModel;\nvarying float vFace;",
      )
      .replace(
        "#include <begin_vertex>",
        "#include <begin_vertex>\nvModel=position;\nvFace=abs(normal.z);",
      );
    shader.fragmentShader = shader.fragmentShader
      .replace(
        "#include <common>",
        "#include <common>\nvarying vec3 vModel;\nvarying float vFace;",
      )
      .replace(
        "#include <color_fragment>",
        `#include <color_fragment>
        if(${faces}){ float shade; ${pattern[name]} diffuseColor.rgb*=shade; }`,
      );
  };
  material.customProgramCacheKey = () => name;
  return material;
}

const standard = (color, metalness, roughness, extra) =>
  new T.MeshStandardMaterial({ color, metalness, roughness, ...extra });

// Polished metal reflects its own room, see `shared/renderer/polish.js`.
function polished(color, roughness = 0.12) {
  const material = standard(color, 1, roughness);
  material.userData.polished = true;
  return material;
}

const clear = (color, opacity, roughness) =>
  standard(color, 0.1, roughness, {
    transparent: true,
    opacity,
    depthWrite: false,
  });

// A watch glass only adds its reflections; any body colour veils the dial.
const glass = () =>
  standard(0x000000, 0, 0.03, {
    transparent: true,
    opacity: 0.6,
    blending: T.AdditiveBlending,
    depthWrite: false,
  });

// Black and the dark blues of the counters and flange: satin, not a mirror.
const dark = (c) => standard(c, 0.2, 0.55);

const finishes = {
  0xb9bdc2: (c) => grained(standard(c, 0.9, 0.34), "brushed"),
  0xa9aeb5: (c) => grained(standard(c, 0.85, 0.34), "perlage"),
  0xd6dadf: (c) => polished(c),
  0x27418f: (c) => polished(c, 0.18),
  0xe3c27e: (c) => polished(c),
  0xc9a45c: (c) => grained(standard(c, 0.9, 0.32), "brushed"),
  0x3a5ba8: (c) => clear(c, 0.4, 0.08),
  0x14151a: (c) => standard(c, 0, 0.6),
  // the strap and its stitching
  0x202124: (c) => grained(standard(c, 0, 0.8), "fabric", "true"),
  0x299262: (c) => grained(standard(c, 0, 0.55), "stitch", "true"),
  0x1b1c20: dark,
  0x2e2f33: () => dark(0x0c0d0f),
  0x26272b: () => dark(0x101113),
  0x45464a: dark,
  0xf1eee6: (c) => standard(c, 0.02, 0.35),
  0xdcdbd6: (c) => standard(c, 0.3, 0.55),
  0x5a5368: (c) => standard(c, 0.5, 0.2),
  0x8d9096: (c) => standard(c, 0.6, 0.45),
  // the case: neutral with a little warmth, as the press pictures measure
  0xe4e2da: () => polished(0xd1d0cd),
  0xd9dce1: (c) => polished(c, 0.2),
  0xdadde2: (c) => polished(c, 0.2),
  0x2db486: (c) => standard(c, 0.1, 0.14),
  0x2a2d31: (c) => clear(c, 0.45, 0.06),
};

const sapphire = 0xddebff;

export function finish(entry, color) {
  if (color === 0xb0163f) {
    const ruby = rubies.bearing;
    const material = standard(0xc01f55, ruby.metalness, ruby.roughness, {
      ...rubyBlend(ruby.through),
    });
    material.userData.isRuby = true;
    return material;
  }
  // The star face's sapphires are smoke dark; the crystals are only glass.
  if (color === sapphire)
    return entry.module === "Exterior.Back"
      ? clear(0x030406, 0.56, 0.2)
      : glass();
  return finishes[color]?.(color) ?? null;
}
