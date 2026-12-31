"""shared data of the three renderers: tour.glb (own writer: positions, normals, radial tangents), scene.json (chains, camera, materials), env.hdr/env.exr, lut.bin
blender -b -P prep.py"""
import bpy, sys, os, json, math, struct
import numpy as np
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); SRC = ROOT+'/blender'; OUT = ROOT+'/build/light'; sys.path.insert(0, SRC)
import film_story as F, look, spring
from contract import TB
from mathutils import Matrix, Vector
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; ctx = F.setup(sc); O = ctx['O']; FR = 466
F.apply(ctx, FR); s = F.shot_at(ctx, FR); t = (FR-s['f0'])/30; root, loc, q = F.view(s, t); keys = [k for k in O if k in s['_on']]
U = Matrix(((1, 0, 0, 0), (0, 0, 1, 0), (0, -1, 0, 0), (0, 0, 0, 1)))                         # blender world (z up) -> web (y up)
# ---- geometry: corner normals, one tangent per corner = Cycles' radial-z tangent (about the middle of the part's box)
bufs = []; views = []; acc = []; meshes = []; nodes = []; used = []; tris = 0
def add(a, target, ctype, typ, mm=False):
    b = a.tobytes(); off = sum(len(x) for x in bufs); b += b'\0'*(-len(b) % 4); bufs.append(b); views.append(dict(buffer=0, byteOffset=off, byteLength=a.nbytes, target=target))
    d = dict(bufferView=len(views)-1, componentType=ctype, count=len(a) if typ != 'SCALAR' else a.size, type=typ)
    if mm: d.update(min=a.min(0).tolist(), max=a.max(0).tolist())
    acc.append(d); return len(acc)-1
F_ = ctx['hs']; F_.vertices.foreach_set('co', [c for v in ctx['rest'] for c in v]); F_.update()
for k in keys:
    o, p = O[k]; me = o.data; me.calc_loop_triangles(); n = len(me.loops)
    co = np.zeros(len(me.vertices)*3, 'f4'); me.vertices.foreach_get('co', co); co = co.reshape(-1, 3); vi = np.zeros(n, 'i4'); me.loops.foreach_get('vertex_index', vi)
    no = np.zeros(n*3, 'f4'); me.corner_normals.foreach_get('vector', no); no = no.reshape(-1, 3)
    lt = np.zeros(len(me.loop_triangles)*3, 'i4'); me.loop_triangles.foreach_get('loops', lt); lt = lt.reshape(-1, 3); mi = np.zeros(len(me.loop_triangles), 'i4'); me.loop_triangles.foreach_get('material_index', mi)
    lo, hi = co.min(0), co.max(0); g = (co-lo)/np.maximum(hi-lo, 1e-6)-.5; T = np.stack([-g[:, 1], g[:, 0], 0*g[:, 0]], 1)[vi]
    T -= no*(T*no).sum(1)[:, None]; L = np.linalg.norm(T, axis=1); alt = np.cross(no, np.array([1., .001, 0.])); T = np.where(L[:, None] > 1e-5, T/np.maximum(L, 1e-9)[:, None], alt/np.maximum(np.linalg.norm(alt, axis=1), 1e-9)[:, None]).astype('f4')
    at = me.attributes.new('tan', 'FLOAT_VECTOR', 'CORNER'); at.data.foreach_set('vector', T.ravel()); tris += len(lt); prims = []
    for m in range(len(me.materials)):
        L_ = lt[mi == m]
        if not len(L_): continue
        c = np.unique(L_); rows = np.concatenate([co[vi[c]], no[c], T[c]], 1); key = np.round(rows*np.array([1e4]*3+[1e3]*6)).astype('i8'); _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); r = rows[first].astype('f4')
        idx = np.zeros(n, 'u4'); idx[c] = inv.ravel(); name = me.materials[m].name.split('.')[0]
        if name not in used: used.append(name)
        nn = r[:, 3:6]/np.linalg.norm(r[:, 3:6], axis=1)[:, None]
        prims.append(dict(attributes=dict(POSITION=add(r[:, :3], 34962, 5126, 'VEC3', True), NORMAL=add(nn, 34962, 5126, 'VEC3'), TANGENT=add(np.concatenate([r[:, 6:9], np.ones((len(r), 1), 'f4')], 1).astype('f4'), 34962, 5126, 'VEC4')), indices=add(idx[L_].ravel(), 34963, 5125, 'SCALAR'), material=used.index(name)))
    meshes.append(dict(name=k[1], primitives=prims)); nodes.append(dict(name=k[1], mesh=len(meshes)-1))
MAT = {}
for m in used:
    c, r, metal = look.COL[m]; a = .5 if m == 'cock' else .4 if m in ('steel', 'gold', 'silver') else 0; MAT[m] = dict(color=c, rough=r, metal=metal, aniso=a)
def gmat(n):                               # Blender's anisotropic -> glTF: the same two GGX widths
    m = MAT[n]; r, a = m['rough'], m['aniso']; al = r*r; e = {}
    if a: asp = math.sqrt(1-.9*a); ax, ay = al/asp, al*asp; r = math.sqrt(ay); e['KHR_materials_anisotropy'] = dict(anisotropyStrength=math.sqrt((ax-ay)/(1-ay)), anisotropyRotation=0.)
    if n == 'ruby': e['KHR_materials_transmission'] = dict(transmissionFactor=.85); e['KHR_materials_ior'] = dict(ior=1.77)
    m['web'] = dict(rough=r, aniso=e.get('KHR_materials_anisotropy', {}).get('anisotropyStrength', 0)); d = dict(name=n, pbrMetallicRoughness=dict(baseColorFactor=[*m['color'], 1], metallicFactor=m['metal'], roughnessFactor=r))
    if e: d['extensions'] = e
    return d
bin_ = b''.join(bufs); G = dict(asset=dict(version='2.0'), scene=0, scenes=[dict(nodes=list(range(len(nodes))))], nodes=nodes, meshes=meshes, accessors=acc, bufferViews=views, buffers=[dict(byteLength=len(bin_))], materials=[gmat(n) for n in used], extensionsUsed=['KHR_materials_anisotropy', 'KHR_materials_transmission', 'KHR_materials_ior'])
js = json.dumps(G).encode(); js += b' '*(-len(js) % 4); open(OUT+'/tour.glb', 'wb').write(struct.pack('<4sII', b'glTF', 2, 28+len(js)+len(bin_))+struct.pack('<I4s', len(js), b'JSON')+js+struct.pack('<I4s', len(bin_), b'BIN\0')+bin_)
rc, bc = s['rc0']+F.turned(s, 'rot', t), s['bc0']+F.turned(s, 'beat', t); cam = U @ (Matrix.Translation(loc) @ q.to_matrix().to_4x4()); tgt = U @ (root @ F.camera(s, t)[0])
flat = lambda M: [M[r][c] for c in range(4) for r in range(4)]                                # column major
sj = dict(root=flat(U @ root), parts={k[1]: [[list(j[0]), j[1], j[2], j[3]] for j in O[k][1].chain] for k in keys}, camera=dict(matrix=flat(cam), target=list(tgt), fovy=math.degrees(2*math.atan(18/70)), near=1, far=500), freeze=dict(rc=rc, bc=bc),
  background=[.022, .027, .036], spring=dict(A=spring.A if hasattr(spring, 'A') else None), materials=MAT, tris=tris, check={k[1]: flat(U @ O[k][0].matrix_world) for k in keys})
json.dump(sj, open(OUT+'/scene.json', 'w'))
# ---- the light of the shot, baked from the middle of the tourbillon: world + lamps + travelling card
hero = {O[k][0] for k in O} | set(ctx['extra'].values())
for o in hero: o.hide_render = True
for o in sc.objects:
    if o.type == 'LIGHT' or o.name.startswith(('look:card', 'story:card')): o.visible_camera = True
W = sc.world.node_tree; lp = [n for n in W.nodes if n.type == 'LIGHT_PATH'][0]; mix = [n for n in W.nodes if n.type == 'MIX_SHADER'][0]
for l in list(mix.inputs[0].links): W.links.remove(l)
mix.inputs[0].default_value = 0.
cd = bpy.data.cameras.new('pano'); pc = bpy.data.objects.new('pano', cd); sc.collection.objects.link(pc); cd.type = 'PANO'; cd.panorama_type = 'EQUIRECTANGULAR'; pc.location = root @ Vector((*TB, -7.95)); pc.rotation_euler = (math.pi/2, 0, 0); cd.clip_start = .1; cd.clip_end = 4000; sc.camera = pc
r = sc.render; r.resolution_x, r.resolution_y = 2048, 1024; r.use_motion_blur = False; sc.cycles.samples = 32; sc.cycles.use_denoising = False; sc.cycles.pixel_filter_type = 'BOX'; r.image_settings.file_format = 'OPEN_EXR'; r.image_settings.color_depth = '32'; r.filepath = OUT+'/env.exr'; bpy.ops.render.render(write_still=True)
im = bpy.data.images.load(OUT+'/env.exr'); a = np.array(im.pixels[:], 'f4').reshape(1024, 2048, 4)[::-1, :, :3]; print('ENV max', a.max(), 'mean', a.mean((0, 1)))
def rgbe(a, fp):
    m = a.max(2); e = np.ceil(np.log2(np.maximum(m, 1e-32))); f = np.where(m > 1e-32, 256/2.**e, 0); d = np.concatenate([np.clip(a*f[..., None], 0, 255), np.where(m > 1e-32, e+128, 0)[..., None]], 2).astype('u1')
    open(fp, 'wb').write(b'#?RADIANCE\nFORMAT=32-bit_rle_rgbe\n\n-Y 1024 +X 2048\n'+d.tobytes())
rgbe(a, OUT+'/env.hdr')
# ---- the view transform (AgX, High Contrast) as one table over log2
import PyOpenColorIO as C
cf = C.Config.CreateFromFile(bpy.utils.resource_path('LOCAL')+'/datafiles/colormanagement/config.ocio'); n = 64; ax = 2.**(np.arange(n)/(n-1)*20-12); ax[0] = 0
v = C.LookTransform; g = C.GroupTransform(); looks = [l for l in cf.getLookNames()]; print('LOOKS', [l for l in looks if 'High' in l], list(cf.getViews('sRGB')))
g.appendTransform(C.LegacyViewingPipeline().getDisplayViewTransform() if False else C.DisplayViewTransform(src='Linear Rec.709', display='sRGB', view='AgX', looksBypass=True))
lk = [l for l in looks if l.endswith('AgX - High Contrast')]; vp = C.LegacyViewingPipeline(); vp.setDisplayViewTransform(C.DisplayViewTransform(src='Linear Rec.709', display='sRGB', view='AgX')); vp.setLooksOverrideEnabled(True); vp.setLooksOverride(lk[0]); cpu = vp.getProcessor(cf).getDefaultCPUProcessor()
B, G_, R = np.meshgrid(ax, ax, ax, indexing='ij'); px = np.stack([R, G_, B], 3).reshape(-1, 3).astype('f4').copy(order='C'); cpu.applyRGB(px); px = np.clip(px, 0, 1)
np.concatenate([px*255+.5, np.full((len(px), 1), 255)], 1).astype('u1').tofile(OUT+'/lut.bin'); np.save(OUT+'/lut.npy', px.reshape(n, n, n, 3)); g = np.array([[.18]*3], 'f4'); cpu.applyRGB(g); print('GREY', g, 'TRIS', tris, 'GLB', os.path.getsize(OUT+'/tour.glb'), used)
