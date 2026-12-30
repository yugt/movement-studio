"""Film-only halves of the nested cages (module part lists and checks keep the whole parts) and the approach directions of the nested parts.
A half is the part cut by a plane, the cut capped, so that the two closed together cover exactly the original."""
import bpy, bmesh
from mathutils import Vector
ZC = -7.95
# part -> (frame the plane normal is taken from, local normal, point (watch))
SPLIT = {('T', 'cage_middle'): ('T:cage_middle', (0, 0, 1)), ('T', 'cage_outer'): (None, (0, 0, 1)), ('T', 'crown_ring'): (None, 'crown')}


def axis(ctx, name, local):
    k = tuple(name.split(':')); return (ctx['_rest'][k].to_3x3() @ Vector(local)).normalized()


def plane(ctx, key):
    frame, n = SPLIT[key]; tb = ctx['O']['T', 'cage_outer'][1].axis
    if n == 'crown':                       # two half rings sliding apart sideways: the plane holds the axis of the gap
        d = Vector((ctx['O']['A', 'drive_wheel'][1].axis[0]-tb[0], ctx['O']['A', 'drive_wheel'][1].axis[1]-tb[1], 0)).normalized()
        return Vector((tb[0], tb[1], ZC)), Vector((-d.y, d.x, 0))
    return Vector((tb[0], tb[1], ZC)), axis(ctx, frame, n) if frame else Vector(n)


def cut(me, co, no, keep):
    """the side of the plane (co, no) on the sign of keep, every solid cut and capped on its own"""
    bm = bmesh.new(); bm.from_mesh(me); bm.verts.ensure_lookup_table(); seen = set(); out = bmesh.new(); out.from_mesh(me); out.clear()
    islands = []
    for v in bm.verts:
        if v.index in seen: continue
        stack, isl = [v], []; seen.add(v.index)
        while stack:
            a = stack.pop(); isl.append(a.index)
            for e in a.link_edges:
                b = e.other_vert(a)
                if b.index not in seen: seen.add(b.index); stack.append(b)
        islands.append(set(isl))
    bm.free()
    for isl in islands:
        b = bmesh.new(); b.from_mesh(me); b.verts.ensure_lookup_table()
        bmesh.ops.delete(b, geom=[v for v in b.verts if v.index not in isl], context='VERTS')
        r = bmesh.ops.bisect_plane(b, geom=b.verts[:]+b.edges[:]+b.faces[:], plane_co=co, plane_no=no, clear_inner=keep > 0, clear_outer=keep < 0, dist=1e-6)
        edges = [e for e in b.edges if e.is_boundary]
        if edges and b.faces:
            fill = bmesh.ops.triangle_fill(b, edges=edges, use_beauty=True, use_dissolve=False, normal=no*(-keep))
            faces = [f for f in fill['geom'] if isinstance(f, bmesh.types.BMFace)]
            for f in faces:
                f.smooth = False
                near = [g for e in f.edges for g in e.link_faces if g not in faces]
                if near: f.material_index = near[0].material_index
                f.normal_update()
                if f.normal.dot(no)*keep > 0: f.normal_flip()
                for e in f.edges: e.smooth = False
        tmp = bpy.data.meshes.new('story:tmp'); b.to_mesh(tmp); b.free(); out.from_mesh(tmp); bpy.data.meshes.remove(tmp)
    new = bpy.data.meshes.new('story:half'); out.to_mesh(new); out.free()
    for m in me.materials: new.materials.append(m)
    return new


def make(ctx):
    """key -> dict(normal (watch), meshes (+, -) in the part's local coordinates, full)"""
    res = {}
    for key in SPLIT:
        o, p = ctx['O'][key]; co, no = plane(ctx, key); inv = ctx['_rest'][key].inverted()
        lco, lno = inv @ co, (inv.to_3x3() @ no).normalized()
        res[key] = dict(normal=no, full=o.data, meshes=[cut(o.data, lco, lno, k) for k in (1, -1)])
    return res


def directions(ctx):
    """code -> (unit vector in watch coordinates from the seat towards where the part comes from, names measured along it)"""
    O = ctx['O']; tb = O['T', 'cage_outer'][1].axis; D = {}
    inner = axis(ctx, 'T:cage_inner', (0, 0, 1)); mid = axis(ctx, 'T:cage_middle', (0, 0, 1))
    T = ['T:'+i for k, i in O if k == 'T']
    D['inn+'], D['inn-'] = (inner, T), (-inner, T)
    D['mid+'] = (mid, T+['T:cage_middle#+']); D['mid-'] = (-mid, T+['T:cage_middle#-'])
    for n in ('side_gear', 'side_bridge', 'side_pinion'):
        o, p = O['T', n]; c = sum((ctx['_rest']['T', n] @ v.co for v in o.data.vertices), Vector())/len(o.data.vertices)
        D['rad:'+n] = (Vector((c.x-tb[0], c.y-tb[1], 0)).normalized(), T)
    cr = plane(ctx, ('T', 'crown_ring'))[1]; D['cr+'], D['cr-'] = (cr, ['T:crown_ring#+']), (-cr, ['T:crown_ring#-'])
    return D
