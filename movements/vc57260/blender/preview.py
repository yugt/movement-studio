"""Quick look, CPU, 480p. blender -b --python-exit-code 1 -P preview.py -- OUT.png VIEW MODULE [MODULE ...]
VIEW: front | back | iso | isoback, optionally :x,y,width to zoom (mm, seen-from-front coordinates), e.g. back:-14,-12,20"""
import bpy, bmesh, sys, os, math, importlib.util
import numpy as np
from mathutils.geometry import delaunay_2d_cdt
from mathutils import Matrix, Vector
H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, H)
def materials():
    import look
    return look.materials()
def bake(d, T=Matrix()):
    o = bpy.data.objects.new('t', d); bpy.context.scene.collection.objects.link(o); me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(o); me.transform(T); return me
# ---------------------------------------------------------------- meshing: every prim is its own welded solid with UVs
WELD, SHARP = 1e-5, math.radians(32)
def clean_loop(pts, tol=2e-3):
    out = []
    for q in pts:
        if not out or math.dist(q, out[-1]) > tol: out.append((q[0], q[1]))
    while len(out) > 2 and math.dist(out[0], out[-1]) <= tol: out.pop()
    return out
def straighten(P, tol=1e-4):
    """drop vertices that lie on the straight line between their neighbours (they only breed sliver triangles)"""
    keep = list(range(len(P))); i = 0
    while i < len(keep) and len(keep) > 3:
        a, b, c = P[keep[i-1]], P[keep[i]], P[keep[(i+1) % len(keep)]]; u = c-a; L = math.hypot(*u)
        if L > tol and abs(cross2(u, b-a))/L < tol and 0 < float(np.dot(b-a, u)) < L*L: del keep[i]
        else: i += 1
    return P[keep]
def area2(P): return float(np.sum(P[:, 0]*np.roll(P[:, 1], -1)-np.roll(P[:, 0], -1)*P[:, 1]))
def miters(P):
    """inward offset direction per vertex (solid on the left of the loop) and the turn angle there"""
    e = np.roll(P, -1, 0)-P; e /= np.linalg.norm(e, axis=1)[:, None]; n = np.stack((-e[:, 1], e[:, 0]), 1); m = np.roll(n, 1, 0)
    c = np.clip((n*m).sum(1), -.9, 1.); ep = np.roll(e, 1, 0)
    return (n+m)/(1+c)[:, None], np.arctan2(ep[:, 0]*e[:, 1]-ep[:, 1]*e[:, 0], (ep*e).sum(1))
def cross2(a, b): return a[..., 0]*b[..., 1]-a[..., 1]*b[..., 0]
def bad_edges(A, B, A0, B0, nxt):
    """edges of the offset outline that flipped, or cross another edge"""
    bad = ((B-A)*(B0-A0)).sum(1) <= 0; d = B-A; lo = np.minimum(A, B); hi = np.maximum(A, B)
    for k in range(0, len(A), 256):
        i = slice(k, k+256)
        near = (lo[i, None, 0] <= hi[None, :, 0]) & (hi[i, None, 0] >= lo[None, :, 0]) & (lo[i, None, 1] <= hi[None, :, 1]) & (hi[i, None, 1] >= lo[None, :, 1])
        I, J = np.nonzero(near); I = I+k
        keep = (I != J) & (nxt[I] != J) & (nxt[J] != I); I, J = I[keep], J[keep]
        if not len(I): continue
        x = (cross2(d[I], A[J]-A[I])*cross2(d[I], B[J]-A[I]) < 0) & (cross2(d[J], A[I]-A[J])*cross2(d[J], B[I]-A[J]) < 0)
        bad[I[x]] = True; bad[J[x]] = True
    return bad
def bevel_widths(P, M, T, nxt, b):
    """per-vertex chamfer width: b, narrowed where the outline is locally thin (tooth tips: 2*b <= .7*tip width)"""
    d = np.full(len(P), b); L = np.linalg.norm(P[nxt]-P, axis=1)
    sharp = (T > math.radians(30)) & (T[nxt] > math.radians(30))
    np.minimum.at(d, np.nonzero(sharp)[0], .35*L[sharp]); np.minimum.at(d, nxt[sharp], .35*L[sharp])
    for _ in range(14):
        Q = P+M*(d/.7)[:, None]; bad = bad_edges(Q, Q[nxt], P, P[nxt], nxt) & ((d > .002) | (d[nxt] > .002))
        if not bad.any(): break
        i = np.nonzero(bad)[0]; k = np.unique(np.concatenate((i, nxt[i]))); d[k] *= .6
    return np.maximum(d, min(.002, b))
def new_mesh(verts, faces, uvs, sharp=()):
    """verts, faces (index lists), uvs (per face corner); sharp = vertex index pairs, None = by angle"""
    bm = bmesh.new(); uv = bm.loops.layers.uv.new('UVMap'); V = [bm.verts.new(v) for v in verts]
    for f, u in zip(faces, uvs):
        if len(set(f)) < 3: continue
        face = bm.faces.new([V[i] for i in f]); face.smooth = True
        for l, c in zip(face.loops, u): l[uv].uv = c
    if sharp is not None:
        for i, j in sharp:
            e = bm.edges.get((V[i], V[j]))
            if e: e.smooth = False
    return finish_mesh(bm, sharp is None)
def finish_mesh(bm, by_angle):
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=WELD)
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges[:], dist=WELD)
    bmesh.ops.delete(bm, geom=[e for e in bm.edges if not e.link_faces], context='EDGES')
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_edges], context='VERTS')
    bm.normal_update()
    if by_angle:
        for f in bm.faces: f.smooth = True
        for e in bm.edges: e.smooth = not (e.is_manifold and e.calc_face_angle(0) > SHARP)
    me = bpy.data.meshes.new('t'); bm.to_mesh(me); bm.free(); return me
def prism_mesh(p):
    z0, z1 = p['z0'], p['z1']; loops = []
    for i, ring in enumerate([p['ext'], *p['holes']]):
        P = straighten(np.array(clean_loop(ring), float))
        if len(P) < 3: continue
        if (area2(P) < 0) != (i > 0): P = P[::-1]
        loops.append(P)
    P = np.concatenate(loops); n = len(P); nxt = np.arange(n); M = np.zeros((n, 2)); T = np.zeros(n); s = np.zeros(n); k = 0
    for q in loops:
        i = slice(k, k+len(q)); nxt[i] = np.roll(np.arange(k, k+len(q)), -1); M[i], T[i] = miters(q)
        s[i] = np.concatenate(([0], np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1)))); k += len(q)
    b = min(p['bev'], (z1-z0)*.4)
    if b > 1e-4:
        d = bevel_widths(P, M, T, nxt, b); c = math.cos(math.pi/4)
        prof = [(P+M*(d*w)[:, None], z0+d*h) for w, h in ((1, 0), (1-c, 1-c), (0, 1))]
        prof += [(q, z0+z1-z) for q, z in prof[::-1]]
    else: prof = [(P, np.full(n, z0)), (P, np.full(n, z1))]
    R = len(prof); verts = [(x, y, z) for q, zz in prof for (x, y), z in zip(q.tolist(), zz.tolist())]; faces, uvs, sharp = [], [], []
    length = np.linalg.norm(P[nxt]-P, axis=1)
    for r in range(R-1):
        for i in range(n):
            j = int(nxt[i]); a = r*n; c_ = a+n; u0, u1 = float(s[i]), float(s[i]+length[i])
            faces.append((a+i, a+j, c_+j, c_+i)); uvs.append(((u0, prof[r][1][i]), (u1, prof[r][1][j]), (u1, prof[r+1][1][j]), (u0, prof[r+1][1][i])))
            if abs(T[i]) > SHARP: sharp.append((a+i, c_+i))
    for r in ({0, 2, R-3, R-1} if R > 2 else {0, R-1}): sharp += [(r*n+i, r*n+int(nxt[i])) for i in range(n)]
    for r, up in ((0, False), (R-1, True)):
        Q = prof[r][0]; E = [(i, int(nxt[i])) for i in range(n)]
        v, _, F, orig, *_ = delaunay_2d_cdt([Vector(q) for q in Q.tolist()], E, [], 0, 1e-7)
        back = [o[0] if o else None for o in orig]; V2 = np.array([tuple(q) for q in v])
        F = [f for f in F if all(back[i] is not None for i in f)]
        if not F: continue
        Fa = np.array(F); F = [f for f, a in zip(F, np.abs(cross2(V2[Fa[:, 1]]-V2[Fa[:, 0]], V2[Fa[:, 2]]-V2[Fa[:, 0]]))) if a > 1e-7]   # collinear hull slivers
        cen = V2[np.array(F)].mean(1); A, B = Q, Q[nxt]; inside = np.zeros(len(F), bool)
        for k in range(0, len(F), 512):
            c2 = cen[k:k+512]; hit = (A[None, :, 1] > c2[:, None, 1]) != (B[None, :, 1] > c2[:, None, 1])
            x = A[None, :, 0]+(c2[:, None, 1]-A[None, :, 1])/np.where(B[:, 1] == A[:, 1], 1, B[:, 1]-A[:, 1])[None, :]*(B[:, 0]-A[:, 0])[None, :]
            inside[k:k+512] = (hit & (x > c2[:, None, 0])).sum(1) % 2 == 1
        for f, ok in zip(F, inside):
            if not ok: continue
            f = [back[i] for i in f]
            if (cross2(Q[f[1]]-Q[f[0]], Q[f[2]]-Q[f[0]]) > 0) != up: f = f[::-1]
            faces.append([r*n+i for i in f]); uvs.append([tuple(Q[i]) for i in f])
    return new_mesh(verts, faces, uvs, sharp)
def lathe_mesh(p):
    n = p['n']; x, y = p['xy']; P = clean_loop(p['prof'], 1e-4); verts, rows, faces, uvs = [], [], [], []; rmax = max(r for r, z in P)
    for r, z in P:
        k = 1 if r < 1e-6 else n; rows.append(list(range(len(verts), len(verts)+k)))
        flute = p.get('flute')                        # (count, depth, r_min, z0, z1): knurling on a turned grip
        for i in range(k):
            a = 2*math.pi*i/n; rr = r
            if flute and r >= flute[2] and flute[3] <= z <= flute[4]: rr -= flute[1]*(1-math.cos(flute[0]*a))/2
            verts.append((x, y, z) if k == 1 else (x+rr*math.cos(a), y+rr*math.sin(a), z))
    s = [0.]
    for a, b in zip(P, P[1:]+P[:1]): s.append(s[-1]+math.dist(a, b))
    for j in range(len(P)):
        a, b = rows[j], rows[(j+1) % len(P)]
        if len(a) == 1 and len(b) == 1: continue
        for i in range(n):
            u0, u1 = 2*math.pi*rmax*i/n, 2*math.pi*rmax*(i+1)/n; f, u = [], []
            for v, c in ((a[i % len(a)], (u0, s[j])), (a[(i+1) % len(a)], (u1, s[j])), (b[(i+1) % len(b)], (u1, s[j+1])), (b[i % len(b)], (u0, s[j+1]))):
                if v not in f: f.append(v); u.append(c)
            faces.append(f); uvs.append(u)
    me = new_mesh(verts, faces, uvs, ())
    bm = bmesh.new(); bm.from_mesh(me); bpy.data.meshes.remove(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    return finish_mesh(bm, True)
def drill(me, bores):
    """radial holes (kit's bore), cut with the exact solver"""
    o = bpy.data.objects.new('t', me); bpy.context.scene.collection.objects.link(o); tools = []
    for deg, z, r, r0, r1 in bores:
        bm = bmesh.new(); bm.loops.layers.uv.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=72, radius1=r, radius2=r, depth=r1-r0, calc_uvs=True)
        d = bpy.data.meshes.new('b'); bm.to_mesh(d); bm.free()
        d.transform(Matrix.Rotation(math.radians(deg), 4, 'Z') @ Matrix.Translation(((r0+r1)/2, 0, z)) @ Matrix.Rotation(math.pi/2, 4, 'Y'))
        t = bpy.data.objects.new('b', d); bpy.context.scene.collection.objects.link(t); tools.append(t)
        m = o.modifiers.new('b', 'BOOLEAN'); m.operation, m.solver, m.object = 'DIFFERENCE', 'EXACT', t
    out = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    for x in [o, *tools]: d = x.data; bpy.data.objects.remove(x); bpy.data.meshes.remove(d)
    bm = bmesh.new(); bm.from_mesh(out); bpy.data.meshes.remove(out); return finish_mesh(bm, True)
def mesh_of(p):
    return drill(solid_mesh(p), p['bore']) if p.get('bore') else solid_mesh(p)
def solid_mesh(p):
    k = p['k']
    if k == 'prism': return prism_mesh(p)
    if k == 'lathe':
        me = lathe_mesh(p)
        if p.get('axis') == 'y':                      # profile (r, y) turned about the axis through (x, z) = p['at_xz']
            me.transform(Matrix.Translation((p['at_xz'][0], 0, p['at_xz'][1])) @ Matrix.Rotation(-math.pi/2, 4, 'X'))
        return me
    if k == 'text':
        h = p['z1']-p['z0']; f = bpy.data.curves.new('f', 'FONT'); f.body = p['s']; f.size = p['size']; f.align_x = 'CENTER'; f.align_y = 'CENTER'; f.extrude = h/2; f.resolution_u = 3
        me = bake(f, Matrix.Translation((*p['xy'], p['z0']+h/2)) @ Matrix.Rotation(math.radians(p['deg']), 4, 'Z') @ Matrix.Diagonal((-1 if p['mirror'] else 1, 1, 1, 1)))
        if p['mirror']: me.flip_normals()
    else:
        cu = bpy.data.curves.new('c', 'CURVE'); cu.dimensions = '3D'; cu.bevel_depth = p['r']; cu.bevel_resolution = 4; cu.use_fill_caps = True
        sp = cu.splines.new('POLY'); sp.points.add(len(p['pts'])-1); sp.use_cyclic_u = p['closed']; sp.points.foreach_set('co', [v for q in p['pts'] for v in (*q, 1)])
        me = bake(cu)
    bm = bmesh.new(); bm.from_mesh(me); bpy.data.meshes.remove(me); return finish_mesh(bm, True)
def pose(p, t, extra=None):
    """p.chain = [(pivot, axis, angle0, rate), ...] from the outside in; prims of such a part are local to the last joint"""
    M = Matrix()
    for i, (q, ax, a0, r) in enumerate(p.chain): M = M @ Matrix.Translation(q) @ Matrix.Rotation(math.radians(a0+r*t+(extra(p, t) if extra and i == len(p.chain)-1 else 0)), 4, ax.upper())
    return M
def build(names, mats, parent=None):
    out = {}
    for n in names:
        s = importlib.util.spec_from_file_location('mod_'+n, f'{H}/{n}/module.py'); m = importlib.util.module_from_spec(s); s.loader.exec_module(m)
        import phase; phase.apply(m.M)
        for p in m.M.parts.values():
            bm = bmesh.new(); used = []
            for q in [q for q in p.prims if not q.get('proxy')]+p.revs:
                me = mesh_of(q)
                for ax, dg in q.get('rot', ()): me.transform(Matrix.Rotation(math.radians(dg), 4, ax.upper()))
                if q.get('at'): me.transform(Matrix.Translation(q['at']))
                if q['mat'] not in used: used.append(q['mat'])
                me.polygons.foreach_set('material_index', [used.index(q['mat'])]*len(me.polygons)); bm.from_mesh(me); bpy.data.meshes.remove(me)
            me = bpy.data.meshes.new(f'{m.M.key}:{p.id}'); bm.to_mesh(me); bm.free(); [me.materials.append(mats[u]) for u in used]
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
    sc.render.resolution_x, sc.render.resolution_y = 854, 480; sc.view_settings.view_transform = 'AgX'; sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = 12; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 5; sc.render.threads_mode = 'FIXED'; sc.render.threads = 2; sc.render.filepath = os.path.abspath(out); bpy.ops.render.render(write_still=True); print('WROTE', out)
