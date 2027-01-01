import * as T from "three";

// A dark room with a few hard-edged soft boxes. The shared stage's broad sky
// keeps flat plates free of stripes, but leaves polished gold looking like putty.
function room(renderer) {
  const sky = new T.Mesh(
    new T.SphereGeometry(10, 64, 32),
    new T.ShaderMaterial({
      side: T.BackSide,
      vertexShader:
        "varying vec3 d; void main(){d=position; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}",
      fragmentShader: `
        varying vec3 d;
        float box(vec3 at,float from,float to){return smoothstep(from,to,dot(normalize(d),normalize(at)));}
        void main(){
          vec3 n=normalize(d);
          vec3 c=vec3(.025,.027,.03);
          c+=vec3(.75)*box(vec3(0.,.15,1.),.55,.98);
          c+=vec3(3.2,3.1,2.9)*box(vec3(-.6,.65,.45),.86,.93);
          c+=vec3(2.,2.05,2.2)*box(vec3(.85,-.15,.5),.9,.94);
          c+=vec3(1.4)*box(vec3(.1,-.95,.3),.88,.95);
          c+=vec3(.9)*smoothstep(.07,.02,abs(n.z-.12));
          c+=vec3(1.2)*box(vec3(-.2,.3,-1.),.8,.95);
          gl_FragColor=vec4(c,1.);
        }`,
    }),
  );
  const generator = new T.PMREMGenerator(renderer);
  const map = generator.fromScene(new T.Scene().add(sky), 0.01).texture;
  generator.dispose();
  sky.geometry.dispose();
  sky.material.dispose();
  return map;
}

// Gives every material marked `userData.polished` that room to reflect.
export function polish(parts, { renderer }) {
  const map = room(renderer);
  for (const part of parts)
    for (const mesh of part.pivot.children[0].children)
      if (mesh.userData.metal.userData.polished)
        mesh.userData.metal.envMap = map;
}
