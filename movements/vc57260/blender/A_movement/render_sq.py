"""preview.py with a square frame, to compare with the square photo. blender -b --python-exit-code 1 -P preview.py -- OUT.png VIEW MODULE [MODULE ...]
VIEW: front | back | iso | isoback, optionally :x,y,width to zoom (mm, seen-from-front coordinates), e.g. back:-14,-12,20"""
import bpy, bmesh, sys, os, math, importlib.util
from mathutils import Matrix, Vector
H = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0, H)
COL = dict(steel=((.42,.44,.47),.38,.8), polish=((.72,.73,.75),.14,1), spring=((.30,.33,.38),.3,.9), gold=((.80,.50,.16),.28,.9), plate=((.50,.51,.53),.5,.7), cock=((.58,.59,.61),.42,.8), perlage=((.46,.47,.49),.45,.8), ruby=((.55,.02,.12),.15,0), blue=((.03,.09,.42),.25,.7), dial=((.82,.81,.77),.6,0), ink=((.03,.03,.04),.6,0), glass=((1,1,1),.02,0), silver=((.70,.71,.72),.35,.9))
def materials():
    o = {}
    for n, (c, r, k) in COL.items():
        m = bpy.data.materials.new(n); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value = (*c, 1); b.inputs['Roughness'].default_value = r; b.inputs['Metallic'].default_value = k; o[n] = m
        if n == 'glass': b.inputs['Transmission Weight'].default_value = 1; b.inputs['IOR'].default_value = 1.05
    return o
def bake(d, T=Matrix()):
    o = bpy.data.objects.new('t', d); bpy.context.scene.collection.objects.link(o); me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(o); me.transform(T); return me
def mesh_of(p):
    k = p['k']
    if k == 'lathe':
        n = p['n']; x, y = p['xy']; P = p['prof']; bm = bmesh.new(); R = [[bm.verts.new((x+max(r, 1e-4)*math.cos(2*math.pi*i/n), y+max(r, 1e-4)*math.sin(2*math.pi*i/n), z)) for i in range(n)] for r, z in P]
        for a, b in zip(R, R[1:]+R[:1]):
            for i in range(n): bm.faces.new((a[i], a[(i+1) % n], b[(i+1) % n], b[i]))
        bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=5e-4); bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); me = bpy.data.meshes.new('l'); bm.to_mesh(me); bm.free(); return me
    if k == 'text':
        h = p['z1']-p['z0']; f = bpy.data.curves.new('f', 'FONT'); f.body = p['s']; f.size = p['size']; f.align_x = 'CENTER'; f.align_y = 'CENTER'; f.extrude = h/2; f.resolution_u = 3
        me = bake(f, Matrix.Translation((*p['xy'], p['z0']+h/2)) @ Matrix.Rotation(math.radians(p['deg']), 4, 'Z') @ Matrix.Diagonal((-1 if p['mirror'] else 1, 1, 1, 1))); 
        if p['mirror']: me.flip_normals()
        return me
    cu = bpy.data.curves.new('c', 'CURVE')
    if k == 'prism':
        h = p['z1']-p['z0']; b = min(p['bev'], h*.4); cu.dimensions = '2D'; cu.fill_mode = 'BOTH'; cu.bevel_depth = b; cu.bevel_resolution = 1; cu.offset = -b; cu.extrude = h/2-b; T = Matrix.Translation((0, 0, (p['z0']+p['z1'])/2)); R = [(r, True) for r in [p['ext'], *p['holes']]]
    else: cu.dimensions = '3D'; cu.bevel_depth = p['r']; cu.bevel_resolution = 3; cu.use_fill_caps = True; T = Matrix(); R = [(p['pts'], p['closed'])]
    for ring, cyc in R: sp = cu.splines.new('POLY'); sp.points.add(len(ring)-1); sp.use_cyclic_u = cyc; sp.points.foreach_set('co', [v for q in ring for v in ((*q, 0, 1) if len(q) == 2 else (*q, 1))])
    return bake(cu, T)
def pose(p, t, extra=None):
    """p.chain = [(pivot, axis, angle0, rate), ...] from the outside in; prims of such a part are local to the last joint"""
    M = Matrix()
    for i, (q, ax, a0, r) in enumerate(p.chain): M = M @ Matrix.Translation(q) @ Matrix.Rotation(math.radians(a0+r*t+(extra(p, t) if extra and i == len(p.chain)-1 else 0)), 4, ax.upper())
    return M
def build(names, mats, parent=None):
    out = {}
    for n in names:
        s = importlib.util.spec_from_file_location('mod_'+n, f'{H}/{n}/module.py'); m = importlib.util.module_from_spec(s); s.loader.exec_module(m)
        for p in m.M.parts.values():
            bm = bmesh.new(); used = []
            for q in p.prims:
                me = mesh_of(q)
                for ax, dg in q.get('rot', ()): me.transform(Matrix.Rotation(math.radians(dg), 4, ax.upper()))
                if q.get('at'): me.transform(Matrix.Translation(q['at']))
                if q['mat'] not in used: used.append(q['mat'])
                me.polygons.foreach_set('material_index', [used.index(q['mat'])]*len(me.polygons)); bm.from_mesh(me); bpy.data.meshes.remove(me)
            me = bpy.data.meshes.new(p.id); bm.to_mesh(me); bm.free(); [me.materials.append(mats[u]) for u in used]; me.shade_smooth(); me.set_sharp_from_angle(angle=math.radians(32))
            if p.axis and not getattr(p, 'chain', None): me.transform(Matrix.Translation((-p.axis[0], -p.axis[1], 0)))
            o = bpy.data.objects.new(f'{m.M.key}:{p.id}', me); bpy.context.scene.collection.objects.link(o); o.parent = parent
            if p.axis: o.location = (*p.axis, 0)
            if getattr(p, 'chain', None): o.matrix_world = pose(p, 0)
            out[m.M.key, p.id] = (o, p)
    return out
def area(sc, loc, sx, sy, pw): l = bpy.data.lights.new('a', 'AREA'); l.shape = 'RECTANGLE'; l.size, l.size_y, l.energy = sx, sy, pw; o = bpy.data.objects.new('a', l); o.location = loc; o.rotation_mode = 'QUATERNION'; o.rotation_quaternion = (-Vector(loc)).to_track_quat('-Z', 'Y'); sc.collection.objects.link(o); o.visible_camera = False
if __name__ == '__main__':
    out, view, *names = sys.argv[sys.argv.index('--')+1:]; bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; O = build(names, materials()); view, _, z = view.partition(':'); s = -1 if 'back' in view else 1
    if view == 'front':                                                   # look through crystals in the straight views only when zoomed out of the way
        pass
    x, y, w = map(float, z.split(',')) if z else (0, 0, 190 if any('E' == k[0] for k in O) else 140); cd = bpy.data.cameras.new('c'); cam = bpy.data.objects.new('c', cd); sc.collection.objects.link(cam); sc.camera = cam; cd.type = 'ORTHO'; cd.ortho_scale = w; cd.clip_end = 2000; cd.clip_start = 1
    d = Vector((0, 0, s)) if 'iso' not in view else Vector((s*.55, -.62, s*.72)).normalized(); t = Vector((x, y, 0)); cam.location = t+d*400; f = -d; r = f.cross(Vector((0, 1, 0))).normalized(); u = r.cross(f); cam.matrix_world = Matrix.Translation(cam.location) @ Matrix((r, u, -f)).transposed().to_4x4()
    W = bpy.data.worlds.new('w'); sc.world = W; W.use_nodes = True; W.node_tree.nodes['Background'].inputs[0].default_value = (.12,.13,.15,1); W.node_tree.nodes['Background'].inputs[1].default_value = 1.4
    for l in ((-190,160,s*260,260,160,2.2e6), (230,60,s*160,90,260,9e5), (0,-260,s*140,340,90,8e5)): area(sc, l[:3], *l[3:])
    sc.render.resolution_x, sc.render.resolution_y = 1100, 1100; sc.view_settings.view_transform = 'AgX'; sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = 12; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 5; sc.render.threads_mode = 'FIXED'; sc.render.threads = 2; sc.render.filepath = os.path.abspath(out); bpy.ops.render.render(write_still=True); print('WROTE', out)
