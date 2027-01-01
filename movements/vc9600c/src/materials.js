// A part's colour (src/Finish.elm) selects its material. Brushing, perlage and
// lacquer are drawn from model coordinates, so they stay on a moving part.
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
};

function grained(material, name) {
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
        if(vFace>0.9){ float shade; ${pattern[name]} diffuseColor.rgb*=shade; }`,
      );
  };
  material.customProgramCacheKey = () => name;
  return material;
}

const standard = (color, metalness, roughness, extra) =>
  new T.MeshStandardMaterial({ color, metalness, roughness, ...extra });

const clear = (color, opacity, roughness) =>
  standard(color, 0.1, roughness, {
    transparent: true,
    opacity,
    depthWrite: false,
  });

const finishes = {
  0xb9bdc2: (c) => grained(standard(c, 0.85, 0.36), "brushed"),
  0xa9aeb5: (c) => grained(standard(c, 0.8, 0.34), "perlage"),
  0xd6dadf: (c) => standard(c, 0.95, 0.14),
  0x27418f: (c) => standard(c, 0.85, 0.2),
  0xe3c27e: (c) => standard(c, 0.95, 0.17),
  0xc9a45c: (c) => grained(standard(c, 0.85, 0.36), "brushed"),
  0xddebff: (c) => clear(c, 0.07, 0.03),
  0x3a5ba8: (c) => clear(c, 0.4, 0.08),
  0x14151a: (c) => standard(c, 0.1, 0.12),
  0xf1eee6: (c) => standard(c, 0.02, 0.22),
  0xdcdbd6: (c) => standard(c, 0.3, 0.55),
  0x5a5368: (c) => standard(c, 0.5, 0.2),
  0x8d9096: (c) => standard(c, 0.6, 0.45),
  0xe4e2da: (c) => standard(c, 0.95, 0.16),
  0x2db486: (c) => standard(c, 0.1, 0.14),
  0x2a2d31: (c) => clear(c, 0.45, 0.06),
};

export function finish(entry, color) {
  if (color === 0xb0163f) {
    const ruby = rubies.bearing;
    const material = standard(0xc01f55, ruby.metalness, ruby.roughness, {
      ...rubyBlend(ruby.through),
    });
    material.userData.isRuby = true;
    return material;
  }
  return finishes[color]?.(color) ?? null;
}
