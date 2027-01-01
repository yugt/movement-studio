"""kit parts -> exact solids (Open CASCADE through build123d). Rings of points that lie on a circle become true circles and arcs. Edge bevels are left out, so the stock is never
smaller than the model's. Printed ink, stars and lettering are paint, not stock, and are skipped. A tube is kept as its centre line and radius: distances to it are exact."""
import json, math, runpy, sys
from pathlib import Path
import build123d as b
from shapely.geometry import Polygon
from nanocct.BRepExtrema import BRepExtrema_DistShapeShape
from nanocct.BRepAlgoAPI import BRepAlgoAPI_Common
from nanocct.BRepGProp import BRepGProp
from nanocct.GProp import GProp_GProps
ROOT = Path(__file__).resolve().parent.parent; SRC = ROOT/'blender'; sys.path[:0] = [str(SRC), str(SRC/'T_tourbillon')]
PAINT = {'ink', 'red', 'sky'}
DENSITY = dict(gold=15.6, polish=7.8, steel=7.8, spring=7.8, silver=8.5, cock=8.5, plate=8.5, brushed=15.6, perlage=8.5, dial=8.5, sunray=8.5, blue=7.8, dark=7.8, navy=8.5, well=8.5, ruby=4.0, glass=4.0)   # g/cm3, estimates

def circle_of(p, q, r):
    ax, ay, bx, by = q[0]-p[0], q[1]-p[1], r[0]-p[0], r[1]-p[1]; d = 2*(ax*by-ay*bx)
    if abs(d) < 1e-9: return None
    A, B = ax*ax+ay*ay, bx*bx+by*by; x, y = (by*A-ay*B)/d, (ax*B-bx*A)/d; return p[0]+x, p[1]+y, math.hypot(x, y)
def wire(pts, tol=3e-5):
    P = [pts[0]]
    for q in pts[1:]:
        if math.dist(q, P[-1]) > 1e-6: P.append(q)
    if math.dist(P[0], P[-1]) < 1e-6: P.pop()
    n = len(P); cx, cy = sum(x for x, _ in P)/n, sum(y for _, y in P)/n; R = [math.dist(q, (cx, cy)) for q in P]; seg = [math.dist(P[i], P[i-1]) for i in range(n)]
    if n >= 10 and max(R)-min(R) < tol and max(seg)-min(seg) < 2e-4: return b.Wire([b.Edge.make_circle(sum(R)/n, b.Plane((cx, cy, 0)))])
    E = []; i = 0
    while i < n:
        j = i+1
        if i+4 <= n:
            c = circle_of(P[i], P[i+1], P[i+2])
            if c and c[2] < 200:
                s0 = math.dist(P[i], P[i+1]); k = i+1
                while k+1 <= n and abs(math.dist(P[(k+1) % n], c[:2])-c[2]) < tol and abs(math.dist(P[k % n], P[(k+1) % n])-s0) < 2e-4: k += 1
                if k-i >= 5: j = k
        if j-i >= 5: E.append(b.Edge.make_three_point_arc((*P[i], 0), (*P[(i+j)//2 % n], 0), (*P[j % n], 0)))
        else: E.append(b.Edge.make_line((*P[i], 0), (*P[j % n], 0)))
        i = j
    return b.Wire(E)
def raw(s): return s.wrapped
class Solid:                                     # one piece of stock
    __slots__ = 'shape r mat vol box flat pts tree'.split()
    def __init__(s, shape, mat, r=0., vol=None, flat=None): s.flat = flat; s.pts = s.tree = None; s.shape, s.mat, s.r = shape, mat, r; bb = shape.bounding_box(); s.box = [bb.min.X-r, bb.min.Y-r, bb.min.Z-r, bb.max.X+r, bb.max.Y+r, bb.max.Z+r]; s.vol = shape.volume if vol is None else vol
def solid(q):
    if q['k'] == 'text' or q['mat'] in PAINT or q.get('proxy'): return None
    if q['k'] == 'prism': g = b.Solid.extrude(b.Face(wire(q['ext']), [wire(h) for h in q['holes']]), b.Vector(0, 0, q['z1']-q['z0'])).moved(b.Location((0, 0, q['z0'])))
    elif q['k'] == 'lathe':
        P = [(max(0., x), z) for x, z in q['prof']]; f = b.Face(b.Wire.make_polygon([(x, 0, z) for x, z in P], close=True)); g = b.Solid.revolve(f, 360, b.Axis.Z)
        if q.get('axis') == 'y': g = g.moved(b.Location((0, 0, 0), (1, 0, 0), -90)).moved(b.Location((q['at_xz'][0], 0, q['at_xz'][1])))
        else: g = g.moved(b.Location((*q['xy'], 0)))
    else:
        P = q['pts']; w = b.Wire.make_polygon([tuple(v) for v in P], close=bool(q.get('closed'))); return Solid(w, q['mat'], q['r'], math.pi*q['r']**2*w.length)
    for ax, d in q.get('rot', ()): g = g.moved(b.Location((0, 0, 0), dict(x=(1, 0, 0), y=(0, 1, 0), z=(0, 0, 1))[ax], d))
    if q.get('at'): g = g.moved(b.Location(tuple(q['at'])))
    for deg, z, r, r0, r1 in q.get('bore', ()):
        u = (math.cos(math.radians(deg)), math.sin(math.radians(deg)), 0); g = g-b.Solid.make_cylinder(r, r1-r0, b.Plane(origin=(r0*u[0], r0*u[1], z), z_dir=u))
    return Solid(g, q['mat'], flat=Polygon(q['ext'], q['holes']) if q['k'] == 'prism' and not q.get('rot') and not q.get('at') and not q.get('bore') else None)
def load():
    import phase                                 # turns the gears into mesh, as the export does
    M = [phase.apply(runpy.run_path(str(f))['M']) for f in sorted(SRC.glob('*/module.py'))]; return M, {f'{m.key}:{p.id}': p for m in M for p in m.parts.values()}
def pose(p, a=0., t=0., beat=0.):
    """place of a part: `a` degrees about its own axis, or its cage chain at time t"""
    if getattr(p, 'chain', None):
        L = b.Location()
        for k, (c, ax, a0, w) in enumerate(p.chain): L = L*b.Location(tuple(c))*b.Location((0, 0, 0), dict(x=(1, 0, 0), y=(0, 1, 0), z=(0, 0, 1))[ax], a0+w*t+(beat if k == len(p.chain)-1 else 0))
        return L
    if not a or not p.axis: return b.Location()
    c = p.axis[:2]; return b.Location((*c, 0))*b.Location((0, 0, 0), (0, 0, 1), a)*b.Location((-c[0], -c[1], 0))
def gap(A, B, la=None, lb=None, cut=True):
    """(distance, common volume); negative distance only for tubes"""
    x = A.shape.moved(la) if la else A.shape; y = B.shape.moved(lb) if lb else B.shape; e = BRepExtrema_DistShapeShape(raw(x), raw(y)); assert e.IsDone(); d = e.Value(); v = 0.
    if cut and d < 1e-7 and not A.r and not B.r:
        c = BRepAlgoAPI_Common(raw(x), raw(y)); g = GProp_GProps(); BRepGProp.VolumeProperties_s(c.Shape(), g) if hasattr(BRepGProp, 'VolumeProperties_s') else BRepGProp.VolumeProperties(c.Shape(), g); v = abs(g.Mass())
    return d-A.r-B.r, v
