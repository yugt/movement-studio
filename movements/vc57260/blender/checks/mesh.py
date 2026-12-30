"""Mesh integrity of the built watch, judged per kit primitive (solids of one object may touch or overlap, so the object is never welded as a whole).
Face -> primitive: face attribute 'prim' if the builder writes one, else build()'s append order (each primitive's face count), else connected shells.
FAIL: open edges, wire edges, micro faces, winding conflicts, edges with 3+ faces, folded bevel strips, primitives without UV. REVIEW: inside-out shells."""
import math, sys
from collections import Counter, defaultdict
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from common import *
import bpy, bmesh
from mathutils import Matrix

# 80 mm * 2^-23 ~ 1e-5 mm at float32 precision; a face of one weld cell squared has no reliable normal
EPS = 1e-5
NAMES = dict(open='open boundary edges (unwelded or holed)', wire='wire edges without a face', tiny=f'micro faces (area <= {EPS**2:g} mm2)',
             winding='edges with conflicting winding after welding the primitive', multi='edges shared by 3+ faces after welding the primitive',
             fold='folded-over bevel quads', uv='primitives without usable UVs', inverted='closed shells with negative volume')

def measure(verts, faces, uvs=None):
    """one primitive: coordinates, faces as index lists, per-face uv lists"""
    bm = bmesh.new()
    V = [bm.verts.new(v) for v in verts]
    for f in faces:
        try: bm.faces.new([V[i] for i in f])
        except ValueError: pass                       # the very same face twice
    bm.edges.ensure_lookup_table()
    r = Counter(open=sum(e.is_boundary for e in bm.edges), tiny=sum(f.calc_area() <= EPS**2 for f in bm.faces))
    # a folded strip has its two horizontal sides running the SAME way round the face (a reversed offset, not a sharp corner)
    for f in bm.faces:
        if len(f.verts) != 4: continue
        a, b, c, d = [v.co for v in f.verts]
        if abs(a.z-b.z) > EPS: a, b, c, d = b, c, d, a
        if abs(a.z-b.z) < EPS and abs(c.z-d.z) < EPS and abs(a.z-c.z) > EPS and (b-a).dot(d-c) > EPS**2: r['fold'] += 1
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=EPS)
    r['holes'] = sum(e.is_boundary for e in bm.edges)
    r['multi'] = sum(len(e.link_faces) > 2 for e in bm.edges)
    r['winding'] = sum(e.is_manifold and not e.is_contiguous for e in bm.edges)
    bm.normal_update()
    seen = set()
    for f0 in bm.faces:
        if f0 in seen: continue
        seen.add(f0); stack = [f0]; vol = 0.; closed = True; ref = f0.verts[0].co
        while stack:
            f = stack.pop(); a = f.verts[0].co-ref
            for x, y in zip(f.verts[1:], f.verts[2:]): vol += a.dot((x.co-ref).cross(y.co-ref))
            for e in f.edges:
                if not e.is_manifold or not e.is_contiguous: closed = False
                for g in e.link_faces:
                    if g not in seen: seen.add(g); stack.append(g)
        if closed and vol < -6*EPS**3: r['inverted'] += 1
    bm.free()
    if uvs is None or not any(max(u[k] for u in f)-min(u[k] for u in f) > 1e-6 for f in uvs for k in (0, 1)): r['uv'] = 1
    return r

def shells(me):
    parent = list(range(len(me.vertices)))
    def root(i):
        while parent[i] != i: parent[i] = parent[parent[i]]; i = parent[i]
        return i
    for f in me.polygons:
        a = root(f.vertices[0])
        for v in f.vertices[1:]: parent[root(v)] = a
    return [root(f.vertices[0]) for f in me.polygons]

def split(me, p=None):
    """-> {primitive label: [face indices]}, how"""
    out = defaultdict(list)
    att = me.attributes.get('prim')
    if att and att.domain == 'FACE':
        for i, d in enumerate(att.data): out[d.value].append(i)
        return out, 'attribute'
    if p and all(id(q) in FACES for q in p.prims):
        counts = [FACES[id(q)] for q in p.prims]
        if sum(counts) == len(me.polygons):
            start = 0
            for i, n in enumerate(counts): out[i] = list(range(start, start+n)); start += n
            return out, 'order'
    for i, s in enumerate(shells(me)): out['shell%d' % s].append(i)
    return out, 'shell'

def inspect(me, p=None):
    """-> {label: Counter} and the split method"""
    groups, how = split(me, p)
    co = [v.co.copy() for v in me.vertices]
    uv = me.uv_layers.active.data if me.uv_layers else None
    faces = [(list(f.vertices), f.loop_start, f.loop_total) for f in me.polygons]
    res = {}
    for label, ids in groups.items():
        used = {}; local = []
        for i in ids: local.append([used.setdefault(v, len(used)) for v in faces[i][0]])
        U = [[tuple(uv[k].uv) for k in range(faces[i][1], faces[i][1]+faces[i][2])] for i in ids] if uv else None
        res[label] = measure([co[v] for v in used], local, U)
    wire = sum(1 for e in me.edges if e.is_loose)
    if wire: res['(object)'] = Counter(wire=wire)
    return res, how

def audit():
    total, where, how = Counter(), defaultdict(Counter), Counter()
    for (k, i), (o, p) in build().items():
        res, h = inspect(o.data, p); how[h] += 1
        for label, r in res.items():
            for name, n in r.items():
                if n:
                    key = 'open' if name == 'holes' else name
                    if name == 'holes': total['holes'] += n; continue
                    total[key] += n; where[key][f'{k}:{i}'] += n
    print('face->primitive mapping by', dict(how), 'totals', dict(total))
    found = []
    for name, text in NAMES.items():
        if not total[name]: continue
        top = ', '.join(f'{o}({n})' for o, n in where[name].most_common(8))
        extra = f'; {total["holes"]} edges stay open even after welding each primitive' if name == 'open' else ''
        found.append((R if name == 'inverted' else F)(f'mesh {name}: {total[name]} {text} in {len(where[name])} objects{extra}; worst: {top}'))
        for must in ('A:main_plate', 'A:going_cock'):
            if where[name][must] and must not in top: found[-1] = (found[-1][0], found[-1][1]+f', {must}({where[name][must]})')
    return found

def selftest():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    def cube(flip=False, uv=True):
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=2)
        if flip: bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
        if uv:
            lay = bm.loops.layers.uv.new()
            for f in bm.faces:
                for l, q in zip(f.loops, ((0, 0), (1, 0), (1, 1), (0, 1))): l[lay].uv = q
        me = bpy.data.meshes.new('c'); bm.to_mesh(me); bm.free(); return me
    faults = lambda me: {k for r in inspect(me)[0].values() for k, v in r.items() if v}
    assert not faults(cube()), faults(cube())
    assert faults(cube(flip=True)) == {'inverted'} and faults(cube(uv=False)) == {'uv'}
    # two cubes sharing a face position stay two shells: no false 3-face edges
    bm = bmesh.new(); bm.from_mesh(cube()); b = cube(); b.transform(Matrix.Translation((2, 0, 0))); bm.from_mesh(b)
    me = bpy.data.meshes.new('two'); bm.to_mesh(me); bm.free(); assert not faults(me), faults(me)
    r = measure([(0, 0, 0), (1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1)], [[0, 1, 2], [1, 0, 3], [0, 1, 4]])
    assert r['multi'] == 1 and r['open'] == 6

if __name__ == '__main__': main(audit, selftest)
