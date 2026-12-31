import * as THREE from 'three/webgpu';
import { pass, mrt, normalWorld, roughness, metalness, screenUV, screenCoordinate, vec2, vec3, vec4, ivec2, int, float, context, texture3D, textureLoad, Fn, If, Loop, Break, uniform, uniformArray, getViewPosition, pmremTexture, reflect, cross, rtt, fract, select, packNormalToOctahedral, unpackOctahedralToNormal, positionView, positionLocal, normalLocal, transformNormalToView, fwidth, smoothstep, exp, texture, userData } from 'three/tsl';
import { HDRLoader } from 'three/addons/loaders/HDRLoader.js';
import { MeshoptDecoder } from 'meshoptimizer/decoder';
import { build, pack } from './bvh.js';
import { clock, hebrew, iso, abroad, raw, pose, twist, balance } from './motion.js';
import { BACK_WINDOWS, FRONT_WINDOWS } from './params.js';
import { sound, toggle, audible, log } from './sound.js';
import { strike, joints, clockwork, DRAWN_AT, state, striking } from './strike.js';

const Q = new URLSearchParams(location.search), TEST = Q.has('w'), $ = s => document.querySelector(s), info = window.info = { frames: 0 }, get = (u, k) => fetch('data/' + u).then(r => { if (!r.ok) throw Error(u); return r[k](); });
const renderer = new THREE.WebGPURenderer({ antialias: false, forceWebGL: !Q.has('webgpu') }); $('#stage').append(renderer.domElement); renderer.toneMapping = THREE.NoToneMapping;
const [J, bin, lut, glyphs, hdr] = await Promise.all([get('watch.json', 'json'), get('watch.bin', 'arrayBuffer'), get('lut.bin', 'arrayBuffer'), get('glyphs.json', 'json'), new HDRLoader().setDataType(THREE.FloatType).loadAsync('data/env.hdr'), MeshoptDecoder.ready, renderer.init()]);
const scene = new THREE.Scene(), camera = new THREE.PerspectiveCamera(2 * Math.atan(18 / 70) * 180 / Math.PI, 1, 1, 1200), watch = new THREE.Group(); watch.matrixAutoUpdate = false; scene.add(watch);
scene.background = new THREE.Color().setRGB(.022, .027, .036, THREE.LinearSRGBColorSpace); hdr.mapping = THREE.EquirectangularReflectionMapping; scene.environment = hdr;

// ---- metal
const wave = (x, period) => smoothstep(2, 4, float(period).div(fwidth(x).max(1e-6)));
function stripes() { const x = positionLocal.x, u = x.div(3.2).fract().sub(.5), flat = normalLocal.z.abs().greaterThan(.7); return [transformNormalToView(select(flat, normalLocal.add(vec3(u.mul(.55 / 3.2).mul(wave(x, 3.2)).mul(normalLocal.z.sign()), 0, 0)), normalLocal)).normalize(), u.mul(.16).mul(wave(x, 3.2)).add(.27)]; }      // Cotes de Geneve
const mats = J.mats.map(m => { const o = new THREE.MeshPhysicalNodeMaterial({ metalness: m.metal, roughness: Math.max(m.rough, .02) }); o.color.setRGB(...m.color, THREE.LinearSRGBColorSpace); if (m.name === 'plate') [o.normalNode, o.roughnessNode] = stripes(); if (m.name === 'ruby') { o.ior = 1.77; o.color.multiplyScalar(.35); } if (m.name === 'ink') o.specularIntensity = 0; o.name = m.name; return o; });
const matte = m => m.metal < .5 && m.name !== 'ruby';

// ---- geometry
const unpack = g => { const v = new Int16Array(g.n * 8), i = new Uint32Array(g.m), p = new Float32Array(g.n * 3), n = new Int16Array(g.n * 4); MeshoptDecoder.decodeVertexBuffer(new Uint8Array(v.buffer), g.n, 16, new Uint8Array(bin, ...g.v)); MeshoptDecoder.decodeIndexBuffer(new Uint8Array(i.buffer), g.m, 4, new Uint8Array(bin, ...g.i)); for (let k = 0; k < g.n; k++) for (let a = 0; a < 3; a++) { p[k * 3 + a] = v[k * 8 + a] / 32767 * g.s + g.c[a]; n[k * 4 + a] = v[k * 8 + 4 + a]; } return { p, n, i }; };
const spring = [], trees = []; let t0 = performance.now();
for (const P of J.inst) {
  P.node = new THREE.Group(); P.node.matrixAutoUpdate = false; watch.add(P.node); const V = [], N = [], M = [];
  for (const q of P.prims) { const g = unpack(q.fine), G = new THREE.BufferGeometry(); G.setAttribute('position', new THREE.BufferAttribute(g.p, 3)); G.setAttribute('normal', new THREE.BufferAttribute(g.n, 4, true)); G.setIndex(new THREE.BufferAttribute(g.i, 1)); const o = new THREE.Mesh(G, mats[q.mat]); o.userData.quick = 0; P.node.add(o); if (P.id === 'hairspring') { o.frustumCulled = false; spring.push([G, g.p.slice(), g.n.slice()]); }
    if (q.ray && P.id !== 'hairspring') { const r = unpack(q.ray); for (let k = 0; k < r.i.length; k++) { const v = r.i[k]; V.push(r.p[v * 3], r.p[v * 3 + 1], r.p[v * 3 + 2]); N.push(r.n[v * 4] / 32767, r.n[v * 4 + 1] / 32767, r.n[v * 4 + 2] / 32767); if (k % 3 === 0) M.push(q.mat); } } }
  if (M.length) { P.tree = trees.length; trees.push(build(V, N, M)); P.box = trees.at(-1).nodes[0].slice(0, 6); }
}
// ---- the calendar windows of the front dial, written anew when the day changes
const face1 = J.inst.find(p => p.id === 'static_E').node, ink = mats[J.mats.findIndex(m => m.name === 'ink')]; let words = null, written = '';
const inner = (q, l) => { let n = false; for (let i = 0, j = l.length - 1; i < l.length; j = i++) if ((l[i][1] > q[1]) !== (l[j][1] > q[1]) && q[0] < l[j][0] + (q[1] - l[j][1]) * (l[i][0] - l[j][0]) / (l[i][1] - l[j][1])) n = !n; return n; };
function word(t, font, x, y, z, cap, wide) {                              // t from left to right as seen
  const F = [...t].map(c => c === ' ' ? { a: .42, l: [] } : font[c]).filter(Boolean), sum = F.reduce((s, g) => s + g.a, 0), k = Math.min(cap, wide / sum), S = []; let u = -sum * k / 2;
  for (const g of F) { const depth = g.l.map(l => g.l.filter(o => o !== l && inner(l[0], o)).length), P2 = l => l.map(q => new THREE.Vector2(x + u + q[0] * k, y + (q[1] - .5) * k)); g.l.forEach((l, i) => { if (depth[i] % 2) return; const s = new THREE.Shape(P2(l)); g.l.forEach((h, j) => { if (depth[j] === depth[i] + 1 && inner(h[0], l)) s.holes.push(new THREE.Path(P2(h))); }); S.push(s); }); u += g.a * k; }
  const G = new THREE.ShapeGeometry(S, 1); G.translate(0, 0, z); const o = new THREE.Mesh(G, ink); o.userData.quick = 0; return o;
}
// the back dial is written as seen from the back and then turned over
const flat = (l, m) => { const o = new THREE.Mesh(new THREE.ShapeGeometry(new THREE.Shape(l.map(q => new THREE.Vector2(...q))), 1), m); o.userData.quick = 0; return o; };
const rear = new THREE.Group(); rear.rotation.y = Math.PI; face1.add(rear); const lines = (cx, cy, r0, r1, list) => { for (const [a, w, r = r0] of list) { const c = Math.cos(a * Math.PI / 180), s = Math.sin(a * Math.PI / 180), h = w * .625, at = (q, v) => [cx + s * q + c * v, cy + c * q - s * v], o = flat([at(r, h), at(r, -h), at(r1, -h), at(r1, h)], ink); o.position.z = 17.66; rear.add(o); } };
for (const sx of [-1, 1]) { const m = a => sx > 0 ? a : 360 - a; lines(11 * sx, -10.5, 12.33, 13.34, Array.from({ length: 38 }, (_, i) => [m(95 + 1.6 * i), i % 6 ? .09 : .16])); lines(11 * sx, -10.5, 6.6, 7.36, Array.from({ length: 23 }, (_, i) => [m(97 + 2.5 * i), i % 6 ? .09 : .16])); }
let shade = null, shaded = -1; const night = mats[J.mats.findIndex(m => m.name === 'navy')];
function daylight(h) {                                                    // gold by day, dark by night, the edge crossing the round window from 5 to 7 and from 17 to 19
  const f = Math.round(60 * (h < 12 ? Math.min(1, Math.max(0, (7 - h) / 2)) : Math.min(1, Math.max(0, (h - 17) / 2)))) / 60; if (f === shaded) return; shaded = f; if (shade) { rear.remove(shade); shade.geometry.dispose(); shade = null; } if (!f) return;
  const e = Math.acos(2 * f - 1), l = []; for (let i = 0; i <= 40; i++) { const a = e + (2 * Math.PI - 2 * e) * i / 40; l.push([BACK_WINDOWS.daynight[0] - 1.53 * Math.cos(a), BACK_WINDOWS.daynight[1] + 1.53 * Math.sin(a)]); } shade = flat(l, night); shade.position.z = 17.735; rear.add(shade);
}
let numbers = null;
function windows(j, d) {
  daylight(abroad(+d)); const key = d.toDateString(); if (key === written) return; written = key; if (words) { face1.remove(words); for (const o of words.children) o.geometry.dispose(); rear.remove(numbers); for (const o of numbers.children) o.geometry.dispose(); } numbers = new THREE.Group(); rear.add(numbers); numbers.add(word(String(iso(d).day), glyphs.B, ...BACK_WINDOWS.day, 17.75, 1.6, 2), word(String(d.getFullYear() % 4 || 4), glyphs.B, ...BACK_WINDOWS.leap, 17.75, 1.6, 2)); words = new THREE.Group(); face1.add(words); const turn = s => [...s].reverse().join('');
  const { hebrew: { at: [hx, hy], size: [hw] }, year: { at: [yx, yy], size: [cw] } } = FRONT_WINDOWS;
  words.add(word(turn(j.day), glyphs.H, -hx, hy, 17.62, 1.6, hw - .8), word(turn(j.month), glyphs.H, hx, hy, 17.62, 1.6, hw - .8)); [...String(j.year)].forEach((c, i) => words.add(word(c, glyphs.R, yx + cw * (i - 1.5), yy, 17.68, 2.25, 2)));
}
const packed = pack(trees); info.buildMs = Math.round(performance.now() - t0); info.tris = packed.tris;
const tex = (d, w, h) => { const t = new THREE.DataTexture(d, w, h, THREE.RGBAFormat, THREE.FloatType); t.needsUpdate = true; return t; }, nodeTex = tex(packed.nd, packed.W, packed.nh), triTex = tex(packed.td, packed.W, packed.th), at = (t, i) => textureLoad(t, ivec2(i.mod(packed.W), i.div(packed.W)));
// which parts are where, renewed every frame: a small tree over the parts (row 0) and one row of matrices per part
const cast = J.inst.filter(p => p.tree !== undefined), WI = 512, iData = new Float32Array(WI * 8 * 4), instTex = tex(iData, WI, 8), ia = i => textureLoad(instTex, ivec2(i.mod(WI), i.div(WI))), IB = 2 * WI, uTop = uniform(0, 'int');
function arrange() {
  const A = cast.filter(p => p.node.visible); let k = 0;
  for (const p of A) { const m = p.node.matrix.elements, b = p.box; p.slot = k++; p.w ??= new Float32Array(6); for (let a = 0; a < 3; a++) { let lo = m[12 + a], hi = lo; for (let c = 0; c < 3; c++) { const x = m[c * 4 + a] * b[c], y = m[c * 4 + a] * b[c + 3]; lo += Math.min(x, y); hi += Math.max(x, y); } p.w[a] = lo; p.w[a + 3] = hi; }
    const o = (IB + p.slot * 4) * 4; for (let r = 0; r < 3; r++) { iData[o + r * 4] = m[r]; iData[o + r * 4 + 1] = m[4 + r]; iData[o + r * 4 + 2] = m[8 + r]; iData[o + r * 4 + 3] = m[12 + r]; } const R = packed.range[p.tree]; iData[o + 12] = R[0]; iData[o + 13] = R[1]; }
  let n = 0; (function rec(L) { const at = n++, b = [1e9, 1e9, 1e9, -1e9, -1e9, -1e9]; for (const p of L) for (let a = 0; a < 3; a++) { b[a] = Math.min(b[a], p.w[a]); b[a + 3] = Math.max(b[a + 3], p.w[a + 3]); } if (L.length > 1) { const s = [0, 1, 2].map(a => b[a + 3] - b[a]), ax = s.indexOf(Math.max(...s)); L.sort((p, q) => p.w[ax] + p.w[ax + 3] - q.w[ax] - q.w[ax + 3]); const h = L.length >> 1; rec(L.slice(0, h)); rec(L.slice(h)); } iData.set([b[0], b[1], b[2], n, b[3], b[4], b[5], L.length > 1 ? -1 : L[0].slot], at * 8); })(A);
  uTop.value = n; instTex.needsUpdate = true;
}

// ---- the rays: each pixel of metal looks along its reflection for the part it would see; matte dials look for the light that reaches them
const uEye = uniform(camera.matrixWorld), uSkin = uniform(.05), uCol = uniformArray(J.mats.map(m => { const k = m.metal >= .5 ? 1 : m.name === 'ruby' ? .3 : 1, d = m.name === 'ruby' ? .08 : 0; return new THREE.Vector4(m.color[0] * k + d, m.color[1] * k + d, m.color[2] * k + d, matte(m) ? .9 : m.rough); }), 'vec4');
const LV = [{ s: 1, b: 3 }, { s: .7, b: 3 }, { s: .5, b: 3 }, { s: .4, b: 2 }], uB = uniform(2, 'int'), uLit = uniform(new THREE.Vector2(1, 1)), uPre = uniform(new THREE.Vector2(1, 1)), uProjInv = uniform(camera.projectionMatrixInverse), uIn = uniform(new THREE.Matrix4()), uOut = uniform(new THREE.Matrix4()), snap = uv => uv.mul(uPre).floor().add(.5).div(uPre), slab = (lo, hi, o, id, best) => { const x = lo.sub(o).mul(id).toVar(), y = hi.sub(o).mul(id).toVar(), a = x.min(y), b = x.max(y); return a.x.max(a.y).max(a.z).max(0).lessThanEqual(b.x.min(b.y).min(b.z).min(best)); }, safe = d => vec3(1).div(select(d.abs().lessThan(1e-7), vec3(1e-7), d));
const CAP = +(Q.get('cap') || 4000), TILE = +(Q.get('tile') || 64), uTurn = uniform(0, 'int'), uAll = uniform(1), uBr = uniform(2, 'int'), old = texture(new THREE.DataTexture(new Float32Array(4), 1, 1, THREE.RGBAFormat, THREE.FloatType));      // slow and still parts are traced again every fourth frame, tile by tile; quick ones and a turning watch every frame
const rays = (depthTex, guide) => Fn(() => {                             // all in watch coordinates; uIn / uOut lead from and to the room
  const out = vec4(0).toVar(), uv0 = snap(screenUV).toVar(), depth = depthTex.sample(uv0).r.toVar(), g = guide.sample(uv0).toVar(), cell = ivec2(screenCoordinate.xy.div(TILE)).toVar(), due = uAll.greaterThan(.5).or(g.z.greaterThan(3.5)).or(cell.x.mod(2).add(cell.y.mod(2).mul(2)).equal(uTurn)).toVar();
  g.z.assign(g.z.mod(4)); If(due.not(), () => { out.assign(textureLoad(old, ivec2(screenCoordinate.xy))); });
  If(depth.lessThan(1).and(due), () => {
    const PV = getViewPosition(uv0, depth, uProjInv).toVar(), P = uIn.mul(vec4(uEye.mul(vec4(PV, 1)).xyz, 1)).xyz.toVar(), N = uIn.mul(vec4(unpackOctahedralToNormal(g.xy).normalize(), 0)).xyz.normalize().toVar(), V = uIn.mul(vec4(uEye.mul(vec4(PV, 0)).xyz, 0)).xyz.normalize().toVar(), soft = g.z.greaterThan(1.5).toVar(), rough = select(soft, g.z.sub(2), g.z).toVar();
    const T = cross(N, select(N.y.abs().lessThan(.9), vec3(0, 1, 0), vec3(1, 0, 0))).normalize().toVar(), B = cross(N, T).toVar(), u = fract(fract(screenCoordinate.xy.dot(vec2(.06711056, .00583715))).mul(52.9829189)).toVar(), v = fract(u.mul(7.13).add(screenCoordinate.x.mul(.754877666)).add(screenCoordinate.y.mul(.569840291))).toVar(), a = select(rough.lessThan(.06), float(0), rough.mul(rough)), c2 = select(soft, v.oneMinus(), v.oneMinus().div(v.mul(a.mul(a).sub(1)).add(1))).toVar(), s = c2.oneMinus().max(0).sqrt(), ph = u.mul(6.2831853);
    const Hn = T.mul(ph.cos().mul(s)).add(B.mul(ph.sin().mul(s))).add(N.mul(c2.sqrt())).normalize().toVar(), ro = P.add(N.mul(.03)).toVar(), rd = select(soft, Hn, reflect(V, Hn)).toVar(), thr = vec3(1).toVar(), blur = select(soft, float(.6), float(0)).toVar(), hit = float(0).toVar(), col = vec3(0).toVar(), sky = () => pmremTexture(hdr, uOut.mul(vec4(rd, 0)).xyz.normalize(), blur).rgb;
    const legs = select(rough.greaterThan(.12), uBr, uB).toVar(); Loop({ start: 0, end: legs, type: 'int', name: 'b' }, ({ b }) => {
      const best = float(1e6).toVar(), tri = int(-1).toVar(), part = int(0).toVar(), bu = float(0).toVar(), bv = float(0).toVar(), top = int(0).toVar(), iw = safe(rd).toVar();
      // one loop for both levels (parts, then boxes inside a part): neighbours on the card wait for each other, so nested loops would add up everyone's longest stay
      const node = int(0).toVar(), end = int(0).toVar(), w = int(0).toVar(), o = vec3(0).toVar(), d = vec3(0).toVar(), id = vec3(0).toVar();
      Loop({ start: 0, end: CAP, type: 'int', name: 'p' }, () => {
        If(node.lessThan(end), () => {
          const E = at(nodeTex, node.mul(2)).toVar(), F = at(nodeTex, node.mul(2).add(1)).toVar();
          If(slab(E.xyz, F.xyz, o, id, best).not(), () => { node.assign(int(E.w)); }).Else(() => {
            If(F.w.greaterThanEqual(0), () => { const code = int(F.w).toVar(), first = code.div(16).toVar(), cnt = code.mod(16).toVar();
              Loop({ start: 0, end: cnt, type: 'int', name: 'q' }, ({ q }) => { const i = first.add(q).mul(6).toVar(), v0 = at(triTex, i).xyz, e1 = at(triTex, i.add(1)).xyz.toVar(), e2 = at(triTex, i.add(2)).xyz.toVar(), pv = cross(d, e2).toVar(), det = e1.dot(pv).toVar(), f = float(1).div(select(det.abs().lessThan(1e-12), float(1e-12), det)).toVar(), tv = o.sub(v0).toVar(), U = tv.dot(pv).mul(f).toVar(), qv = cross(tv, e1).toVar(), W = d.dot(qv).mul(f).toVar(), t = e2.dot(qv).mul(f).toVar();
                    If(U.greaterThanEqual(0).and(W.greaterThanEqual(0)).and(U.add(W).lessThanEqual(1)).and(t.greaterThan(uSkin)).and(t.lessThan(best)), () => { best.assign(t); tri.assign(i); part.assign(w); bu.assign(U); bv.assign(W); }); }); });
            node.addAssign(1);
          });
        }).Else(() => {
          If(top.greaterThanEqual(uTop), () => { Break(); }); const A = ia(top.mul(2)).toVar(), C = ia(top.mul(2).add(1)).toVar();
          If(slab(A.xyz, C.xyz, ro, iw, best).not(), () => { top.assign(int(A.w)); }).Else(() => {
            If(C.w.greaterThanEqual(0), () => { w.assign(int(C.w).mul(4).add(IB)); const r0 = ia(w).toVar(), r1 = ia(w.add(1)).toVar(), r2 = ia(w.add(2)).toVar(), R = ia(w.add(3)).toVar(), q = ro.sub(vec3(r0.w, r1.w, r2.w)).toVar(), into = k => r0.xyz.mul(k.x).add(r1.xyz.mul(k.y)).add(r2.xyz.mul(k.z)); o.assign(into(q)); d.assign(into(rd)); id.assign(safe(d)); node.assign(int(R.x)); end.assign(int(R.y)); });
            top.addAssign(1);
          });
        });
      });
      If(tri.lessThan(0), () => { If(soft.or(b.greaterThan(0)), () => { col.assign(thr.mul(sky())); hit.assign(1); }); Break(); });
      hit.assign(1); const m = uCol.element(int(at(triTex, tri).w)).toVar(), nl = at(triTex, tri.add(3)).xyz.mul(bu.add(bv).oneMinus()).add(at(triTex, tri.add(4)).xyz.mul(bu)).add(at(triTex, tri.add(5)).xyz.mul(bv)).toVar(), n = vec3(ia(part).xyz.dot(nl), ia(part.add(1)).xyz.dot(nl), ia(part.add(2)).xyz.dot(nl)).normalize().toVar();
      n.mulAssign(select(n.dot(rd).greaterThan(0), float(-1), float(1))); thr.mulAssign(m.xyz); blur.assign(blur.max(m.w)); ro.assign(ro.add(rd.mul(best)).add(n.mul(.03))); rd.assign(select(m.w.greaterThan(.8), n, reflect(rd, n)));
      If(soft, () => { col.assign(thr.mul(sky()).mul(.6)); Break(); });      // a dial only needs to know what stands over it
      If(b.equal(legs.sub(1)), () => { col.assign(thr.mul(sky()).mul(.15)); });      // still among parts after the last leg: little light gets that deep
    });
    out.assign(vec4(col.min(select(rough.lessThan(.06), float(12), float(8))), hit));
  }); return out;
})();

// smoothing: single rays of brushed metal and dial melt into a soft picture; polished pixels stay untouched
const uZ = uniform(3);
const smooth = (src, guide, step) => Fn(() => {
  const g0 = guide.sample(snap(screenUV)).toVar(); g0.z.assign(g0.z.mod(4)); const out = src.sample(screenUV).toVar();
  If(g0.z.greaterThan(.06).and(g0.w.greaterThan(0)), () => { const n0 = unpackOctahedralToNormal(g0.xy).normalize().toVar(), sum = vec4(0).toVar(), ws = float(0).toVar();
    Loop({ start: 0, end: 9, type: 'int', name: 'g' }, ({ g }) => { const cx = float(g.mod(3)).sub(1), cy = float(g.div(3)).sub(1), o = vec3(cx, cy, cx.abs().mul(-.4).add(1).mul(cy.abs().mul(-.4).add(1))).toVar(), uv = screenUV.mul(uLit).add(o.xy.mul(step)).floor().add(.5).div(uLit).toVar(), q = guide.sample(snap(uv)).toVar(); q.z.assign(q.z.mod(4)); const k = o.z.mul(exp(unpackOctahedralToNormal(q.xy).normalize().dot(n0).sub(1).mul(60))).mul(exp(q.w.sub(g0.w).abs().mul(uZ.negate()))).mul(exp(q.z.sub(g0.z).abs().min(1).mul(select(g0.z.greaterThan(1.5).and(q.z.greaterThan(1.5)), float(0), float(-60))))).toVar(); sum.addAssign(src.sample(uv).mul(k)); ws.addAssign(k); });
    out.assign(sum.div(ws.max(1e-5))); }); return out;
})();
// a tight little edge mirrors half the room within one pixel: it counts as brushed, so it shimmers less
const bend = fwidth(normalWorld).length(), dull = roughness.max(bend.sub(.05).max(0).mul(.45).min(.32)), TAPN = 13, spot = i => { const f = float(i), a = f.mul(2.399963); return vec2(a.cos(), a.sin()).mul(f.div(12).sqrt()); }, isMatte = metalness.lessThan(.5).and(roughness.greaterThan(.06));
const TAPS = +(Q.get('taps') || TAPN), gather = (lit, guide, mine) => Fn(() => {      // `mine`: only the material that wants this answer pays for it
  const sum = vec4(0).toVar(), ws = float(0).toVar(), n0 = normalWorld.toVar(), z0 = positionView.z.negate().toVar(), rad = dull.mul(uLit.y).mul(.004).clamp(1, 3).toVar();
  // a surface that lies behind what the first pass saw, here and at the corners of the pixel, will not be visible: nothing to gather
  const px = vec2(1).div(uPre), far = (x, y) => { const w = guide.sample(screenUV.add(px.mul(vec2(x, y)))).w; return select(w.equal(0), float(1e6), w); }, seen = far(-.9, -.9).max(far(.9, -.9)).max(far(-.9, .9)).max(far(.9, .9)).add(.25).greaterThan(z0).toVar();
  If(seen.and(mine), () => { Loop({ start: 0, end: TAPS, type: 'int', name: 'g' }, ({ g }) => { const at = spot(g).toVar(), uv = screenUV.mul(uLit).add(at.mul(rad)).floor().add(.5).div(uLit).toVar(), q = guide.sample(snap(uv)).toVar(); q.z.assign(q.z.mod(4)); const k = exp(unpackOctahedralToNormal(q.xy).normalize().dot(n0).sub(1).mul(90)).mul(exp(q.w.sub(z0).abs().mul(uZ.mul(-1.7)))).mul(exp(at.length().mul(select(dull.lessThan(.06), float(-1.6), float(-.7))))).mul(select(q.z.greaterThan(1.5).equal(isMatte), float(1), float(1e-3))).add(1e-6).toVar(); sum.addAssign(lit.sample(uv).mul(k)); ws.addAssign(k); }); });
  return sum.div(ws.max(1e-9));
})();
const table = new THREE.Data3DTexture(new Uint8Array(lut), 64, 64, 64); table.format = THREE.RGBAFormat; table.type = THREE.UnsignedByteType; table.minFilter = table.magFilter = THREE.LinearFilter; table.unpackAlignment = 1; table.needsUpdate = true;     // Blender's AgX, High Contrast
const view = Fn(([c]) => vec4(texture3D(table, c.rgb.max(1e-10).log2().add(12).div(20).clamp(0, 1).mul(63 / 64).add(.5 / 64), 0).rgb, 1)), pipe = new THREE.RenderPipeline(renderer); pipe.outputColorTransform = false;
// last frame's rays, kept apart: copied after every picture
let fresh = null, kept = null; const from = texture(old.value), copy = new THREE.QuadMesh(new THREE.NodeMaterial()); copy.material.fragmentNode = textureLoad(from, ivec2(screenCoordinate.xy));
function keep() { if (!fresh || level > 4) return; const p = renderer.getRenderTarget(); from.value = fresh.renderTarget.texture; renderer.setRenderTarget(kept); copy.render(renderer); renderer.setRenderTarget(p); }
const FX = Q.get('fx') === '1';      // traced reflections only on request: the plain picture was preferred
let settle = 2, chain = [], level = +(Q.get('level') || 1), traced = null;
function enhanced() {
  const pre = pass(scene, camera); pre.setMRT(mrt({ output: vec4(packNormalToOctahedral(normalWorld), dull.add(select(isMatte, float(2), float(0))).add(userData('quick', 'float').mul(4)), positionView.z.negate()) })); const nt = pre.getTexture('output'); nt.type = THREE.FloatType; nt.minFilter = nt.magFilter = THREE.NearestFilter;
  const guide = pre.getTextureNode(), target = n => { const x = rtt(n, 16, 16, { minFilter: THREE.NearestFilter, magFilter: THREE.NearestFilter }); chain.push(x); return x; };
  let lit = fresh = target(rays(pre.getTextureNode('depth'), guide)); for (const s of Q.get('clean') === '0' ? [] : [1, 2, 4, 8]) lit = target(smooth(lit, guide, s));
  const spec = gather(lit, guide, isMatte.not()), diff = gather(lit, guide, isMatte).toVar(), beauty = pass(scene, camera, { samples: 4 }); beauty.contextNode = context(null, { indirectSpecular: spec, indirectDiffuse: diff.mul(vec4(Math.PI, Math.PI, Math.PI, 1)) }); return beauty;
}
function wire() { pipe.outputNode = view(level < 5 && FX ? (traced ??= enhanced()) : pass(scene, camera, { samples: 4 })); pipe.needsUpdate = true; }
function fit() {
  const w = TEST ? +Q.get('w') : innerWidth, h = TEST ? w : innerHeight; renderer.setPixelRatio(TEST ? +(Q.get('ss') || 1) : level > 3 ? 1 : Math.min(2, Math.max(1.5, devicePixelRatio || 1))); renderer.setSize(w, h); camera.aspect = w / h; camera.updateProjectionMatrix();
  const v = renderer.getDrawingBufferSize(new THREE.Vector2()), L = LV[Math.min(level, 3)]; uPre.value.copy(v); uLit.value.set(Math.round(v.x * L.s), Math.round(v.y * L.s)); uB.value = Q.has('legs') ? +Q.get('legs') : L.b; uBr.value = Math.min(L.b, +(Q.get('br') || 3)); settle = 2; for (const x of chain) x.setSize(uLit.value.x, uLit.value.y);
  kept?.dispose(); kept = new THREE.RenderTarget(uLit.value.x, uLit.value.y, { type: THREE.HalfFloatType, minFilter: THREE.NearestFilter, magFilter: THREE.NearestFilter, depthBuffer: false }); renderer.initRenderTarget(kept); old.value = kept.texture;
}
wire(); fit();

// ---- looking around: the studio stands still, the watch is turned in it, as in the film
const VIEWS = { front: { yaw: -18, pitch: 8, at: [0, 15, 0], h: 84, w: 57 }, back: { yaw: 162, pitch: 8, at: [0, 15, 0], h: 84, w: 57 }, tourbillon: { yaw: 186, pitch: 12, at: [0, -18.6, -14], h: 16, w: 16 }, inside: { yaw: -20, pitch: 14, at: [0, 0, 0], h: 54, w: 52 }, strike: { yaw: 30, pitch: 21, at: [-4, -13, -4], h: 29, w: 37 } };
const f = Math.tan(camera.fov * Math.PI / 360), far = v => Math.max(v.h / f, v.w / (f * camera.aspect)), go = { yaw: 0, pitch: 0, D: 400, at: [0, 0, 0] }, now = { yaw: 0, pitch: 0, D: 400, at: [0, 0, 0] }; let bare = Q.get('hide') ||'', open = Q.get('open') === '1', where = 'front', live = true, held = Date.now();
function look(n, jump) { where = n; const v = VIEWS[n]; let y = v.yaw; while (y - go.yaw > 180) y -= 360; while (y - go.yaw < -180) y += 360; Object.assign(go, { yaw: y, pitch: v.pitch, D: far(v), at: [...v.at] }); if (jump) Object.assign(now, go, { at: [...go.at] }); }
if (TEST) { const [yaw, pitch, D, ...a] = (Q.get('cam') || '-18,8,450,0,8,0').split(',').map(Number); Object.assign(go, { yaw, pitch, D, at: a }); Object.assign(now, go, { at: [...a] }); } else look(VIEWS[Q.get('view')] ? Q.get('view') : 'front', true);
const el = renderer.domElement, P = new Map(); let gap = 0; el.style.touchAction = 'none';
el.addEventListener('pointerdown', e => { el.setPointerCapture(e.pointerId); P.set(e.pointerId, [e.clientX, e.clientY]); gap = 0; }); for (const n of ['pointerup', 'pointercancel']) el.addEventListener(n, e => { P.delete(e.pointerId); gap = 0; });
el.addEventListener('pointermove', e => { const q = P.get(e.pointerId); if (!q) return; if (P.size === 1) { go.yaw += (e.clientX - q[0]) * .35; go.pitch = Math.min(85, Math.max(-85, go.pitch + (e.clientY - q[1]) * .35)); } P.set(e.pointerId, [e.clientX, e.clientY]); if (P.size === 2) { const [a, b] = [...P.values()], d = Math.hypot(a[0] - b[0], a[1] - b[1]); if (gap) zoom(gap / d); gap = d; } });
const zoom = k => { go.D = Math.min(900, Math.max(75, go.D * k)); }; el.addEventListener('wheel', e => { e.preventDefault(); zoom(Math.exp(e.deltaY * .001)); }, { passive: false });
// buttons are pictures; their names stay for the pointer's hint and for screen readers
const CASE = '<path d="M10 5.2V3.6a2 2 0 0 1 4 0v1.6"/><circle cx="12" cy="13.5" r="8"/>', ICON = {
  front: CASE + '<path d="M12 9v4.5l3 2"/>', back: CASE + '<circle cx="12" cy="17.3" r="2.1"/><path d="M8.2 11.8a4 4 0 0 1 7.6 0"/>',
  tourbillon: '<circle cx="12" cy="12" r="9.6" stroke-linecap="butt" stroke-width="2" stroke-dasharray="1.676 1.676"/><circle cx="12" cy="12" r="8"/><circle cx="12" cy="12" r="1.9"/><path d="M12.0 10.1Q14.8 8.4 13.0 5.1M13.6 12.9Q13.7 16.3 17.5 16.3M10.4 13.0Q7.4 11.4 5.5 14.6"/>',
  open: '<circle cx="8.6" cy="14.6" r="6.3" stroke-linecap="butt" stroke-width="2" stroke-dasharray="1.649 1.649"/><circle cx="8.6" cy="14.6" r="4.9"/><circle cx="8.6" cy="14.6" r="1.2"/><circle cx="17.2" cy="6.9" r="4.2" stroke-linecap="butt" stroke-width="1.9" stroke-dasharray="1.649 1.649"/><circle cx="17.2" cy="6.9" r="2.9"/>',
  pause: '<path d="M8.5 5v14M15.5 5v14"/>', play: '<path d="M8 5l11 7-11 7z"/>',
  loud: '<path d="M4 9.5v5h3.5L12 18.5v-13L7.500 9.500z"/><path d="M15.500 9a4.200 4.200 0 0 1 0 6M18 6.500a7.800 7.800 0 0 1 0 11"/>', mute: '<path d="M4 9.500v5h3.500L12 18.500v-13L7.500 9.500z"/><path d="M16 9.500l5 5M21 9.500l-5 5"/>',
  parts: '<path d="M12 2.500l8 3.500-8 3.500-8-3.500z"/><path d="M4 12l8 3.500 8-3.500M4 18l8 3.500 8-3.500"/>',
  strike: '<path d="M5.500 17h13c-1.500-1.700-2-3-2-6.500a4.500 4.500 0 0 0-9 0c0 3.500-.5 4.800-2 6.500z"/><path d="M12 6V4M10 19.500a2.100 2.100 0 0 0 4 0"/>' };
if (!Q.has('bare')) {
  const bar = document.createElement('div'); bar.id = 'panel'; bar.setAttribute('role', 'toolbar'); document.body.append(bar);
  const dress = (b, icon, name, on) => { if (b.name_ !== icon) { b.name_ = icon; b.innerHTML = `<svg viewBox="0 0 24 24" aria-hidden="true">${ICON[icon]}</svg>`; } if (b.title !== name) { b.title = name; b.setAttribute('aria-label', name); } if (on !== undefined) b.setAttribute('aria-pressed', on); }, B = fn => { const b = document.createElement('button'); b.type = 'button'; b.onclick = () => { fn(); draw(); }; bar.append(b); return b; };
  const V = [['front', '正面'], ['back', '背面'], ['tourbillon', '陀飞轮']].map(([k, n]) => [B(() => look(k)), k, n]), bell = B(() => { live = true; look('strike'); if (!audible()) toggle(true); strike(Date.now()); });
  const gap = bar.appendChild(document.createElement('i')), o = B(() => { open = !open; if (open && where !== 'tourbillon') look('inside'); else if (!open && (where === 'inside' || where === 'strike')) look('front'); }), s = B(() => { live = !live; }), a = B(() => { toggle(); });
  const apart = bar.appendChild(document.createElement('a')); apart.href = './parts.html'; dress(apart, 'parts', '零件分解');
  const draw = () => { for (const [b, k, n] of V) dress(b, k, n, where === k); dress(bell, 'strike', '报时', where === 'strike'); dress(o, 'open', open ? '合上' : '开壳', open); dress(s, live ? 'pause' : 'play', live ? '定格' : '继续走时'); dress(a, audible() ? 'loud' : 'mute', audible() ? '静音' : '声音'); }; draw();
}
if (!TEST) addEventListener('resize', () => { fit(); look(where, true); }); $('#load')?.remove();
let ft = performance.now() + 3000, fn = 0; document.addEventListener('visibilitychange', () => { ft = performance.now() + 2000; });
const known = {}; let was = where, stirred = 0;
function pace() {
  const t = performance.now(), auto = !Q.has('level'); if (auto && where !== was) { was = where; const l = known[where] ?? 1; if (l !== level) { const re = l === 5 || level === 5; level = l; if (re) wire(); fit(); } ft = t + 1500; }
  if (uAll.value > .5) stirred++; if (t < ft) { fn = stirred = 0; return; } fn++; if (t - ft < 1500) return; const fps = fn * 1000 / (t - ft), handled = stirred > fn / 3; info.fps = Math.round(fps); fn = stirred = 0; ft = t;
  if (auto && !document.hidden && fps < (handled ? 24 : 42) && level < (FX ? 5 : 4)) { level = FX ? level + 1 : 4; if (level === 5) wire(); fit(); ft = t + 1500; } if (auto) known[where] = level; info.level = level;
}
const R = new THREE.Matrix4(), X = new THREE.Matrix4(); let last = performance.now(), past = null, layers = ''; info.sound = log; info.strike = () => state(held);
renderer.setAnimationLoop(() => {
  const t = performance.now(), k = 1 - Math.exp(-(t - last) / 160); last = t; for (const n of ['yaw', 'pitch', 'D']) now[n] += (go[n] - now[n]) * k; for (let a = 0; a < 3; a++) now.at[a] += (go.at[a] - now.at[a]) * k; if (Math.abs(go.yaw - now.yaw) + Math.abs(go.pitch - now.pitch) + Math.abs(go.D - now.D) < .02) Object.assign(now, go, { at: [...go.at] });
  if (live) held = Date.now(); const when = Q.has('film') ? raw : clock(Q.has('at') ? +Q.get('at') : held); { const d = new Date(Q.has('at') ? +Q.get('at') : held); windows(hebrew(d), d); } info.when = when.t; const quarter = Math.floor(when.t / 900); if (live && past !== null && quarter === past + 1 && audible() && !striking(held)) strike(held, false, false); past = quarter;
  R.makeRotationX(now.pitch * Math.PI / 180).multiply(X.makeRotationY(now.yaw * Math.PI / 180)).multiply(X.makeTranslation(-now.at[0], -now.at[1], -now.at[2])); const turned = R.elements.reduce((s, v, i) => s + Math.abs(v - watch.matrix.elements[i]), 0) + Math.abs(now.D - camera.position.z) > 1e-5, shown = (where === 'strike') + ' ' + open; if (turned || shown !== layers || Q.get('every') === '1') settle = 2; layers = shown; uAll.value = settle > 0 ? 1 : 0; if (settle > 0) settle--; uTurn.value = info.frames % 4; watch.matrix.copy(R); watch.matrixWorldNeedsUpdate = true; uOut.value.copy(R); uIn.value.copy(R).invert(); uZ.value = 3 * Math.min(1, 90 / now.D);
  for (const p of J.inst) { p.node.visible = !(where === 'strike' ? 'ECDRATW' : (open ? 'E' : '') + bare).includes(p.layer); if (p.chain.length) { if (when.hands) { const J = p.layer === 'B' && joints(p.id, held, when.t); if (J) J.forEach((a, k) => { p.chain[k][2] = a; }); else if (p.layer === 'B' && clockwork.test(p.id)) p.chain[0][2] = -p.chain[0][3] * DRAWN_AT; } const m = pose(p, when), e = p.node.matrix.elements, off = p.box ? Math.max(...[0, 1, 2].map(a => Math.max(Math.abs(p.box[a]), Math.abs(p.box[a + 3])))) : 3; let d = 0; for (let i = 0; i < 12; i++) d = Math.max(d, Math.abs(m[i] - e[i]) * (i > 11 ? 1 : off)); const quick = p.id === 'hairspring' || d > .05 ? 1 : 0; if (quick) p.calm = 0; else p.calm = (p.calm ?? 0) + 1; for (const o of p.node.children) o.userData.quick = p.calm < 4 ? 1 : 0; p.node.matrix.fromArray(m); p.node.matrixWorldNeedsUpdate = true; } }
  const a = balance(when.t); for (const [g, p, n] of spring) { twist(p, n, a, g.attributes.position.array, g.attributes.normal.array); g.attributes.position.needsUpdate = g.attributes.normal.needsUpdate = true; }
  const face = R.elements[10]; sound(held, when.t, Math.min(1, Math.max(0, (110 / now.D - .2) / .8)), Math.min(1, Math.max(open || where === 'strike' ? .6 : 0, .5 - face * .6)), where + open, live); if (FX) arrange(); camera.position.set(0, 0, now.D); camera.near = Math.max(1, now.D - 130); camera.far = now.D + 160; camera.updateProjectionMatrix(); camera.updateMatrixWorld(); pipe.render(); keep();
  info.frames++; if (info.frames === 60) info.t60 = t; if (info.frames > 60) info.ms = +((t - info.t60) / (info.frames - 60)).toFixed(1); pace();
});
