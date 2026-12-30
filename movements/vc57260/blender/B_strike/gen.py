"""Builds geo.json for module B. Run: $PY B_strike/gen.py (needs shapely). Every outline is cut against everything placed before it, swept by both swings."""
import sys, os, math, json
H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.dirname(H)); import check as K, contract as C
from shapely.geometry import Polygon, Point, LineString, box, MultiPoint
from shapely.ops import unary_union
from shapely.affinity import rotate, translate

PARTS, ORDER, FITS, MESH = {}, [], [], []
def part(id, zh, src='photo', axis=None, rate=0., swing=None):
    PARTS[id] = dict(id=id, zh=zh, src=src, axis=axis, rate=rate, swing=swing, prims=[]); ORDER.append(id); return id
def emit(id, m, *a, **k): PARTS[id]['prims'].append([m, a, k])
P = lambda px, py: ((px-700)/14.17, (700-py)/14.17)
pol = lambda r, a, c=(0, 0): (c[0]+r*math.cos(math.radians(a)), c[1]+r*math.sin(math.radians(a)))
disc = lambda q, r, n=40: Polygon([pol(r, 360*i/n, q) for i in range(n)])
def cr(pts, n=8, closed=False):
    N = len(pts); out = []
    for i in range(N if closed else N-1):
        a, b = pts[i], pts[(i+1) % N]; p0 = pts[i-1] if closed or i else a; p3 = pts[(i+2) % N] if closed or i+2 < N else b
        for j in range(n):
            t = j/n; out.append(tuple(.5*(2*a[k]+(b[k]-p0[k])*t+(2*p0[k]-5*a[k]+4*b[k]-p3[k])*t*t+(3*a[k]-p0[k]-3*b[k]+p3[k])*t**3) for k in (0, 1)))
    return out if closed else out+[pts[-1]]
def taper(pts, widths, n=10):
    """curved arm of varying width through pts"""
    s = cr(pts, n); m = len(s)-1; W = []
    for i in range(len(s)):
        t = i/m*(len(widths)-1); j = min(int(t), len(widths)-2); W.append(widths[j]+(widths[j+1]-widths[j])*(t-j))
    return unary_union([MultiPoint(list(disc(s[i], W[i]/2, 16).exterior.coords)+list(disc(s[i+1], W[i+1]/2, 16).exterior.coords)).convex_hull for i in range(m)])
U = lambda *g: unary_union(list(g))
blob = lambda pts, n=8: Polygon(cr(pts, n, True)).buffer(0)

# ---------------- obstacles
OBS = []                                                                       # (shape, z0, z1, owner)
def occupy(g, z0, z1, own): OBS.append((g, z0, z1, own))
for q in C.C_FEET+C.D_FEET: occupy(disc(q, C.FOOT_R+.22), 0, 4.4, '-')
occupy(disc((0, 0), .76), 0, 4.4, '-'); occupy(disc(C.TB, 11.6, 96), -1, 1.55, '-'); occupy(box(-4.15, 25.3, 4.15, 37), -1, 3.35, '-')
for M in (K.load('E_case'), K.load('T_tourbillon')):
    for p in M.parts.values():
        if getattr(p, 'ball', None): continue
        for q in p.prims:
            for g, a, b in K.slabs(q):
                if b > .02 and a < 4.4 and g.distance(Point(0, 0)) < 36.5: occupy(g, a, b, '-')
FIELD = disc((0, 0), 36.45, 180)
def blockers(z0, z1, own, gap):
    g = [s for s, a, b, o in OBS if o != own and min(b, z1)-max(a, z0) > -.02]
    return unary_union(g).buffer(gap, 6) if g else Polygon()
def rings(g): return dict(ext=[(round(x, 3), round(y, 3)) for x, y in g.exterior.coords[:-1]], holes=[[(round(x, 3), round(y, 3)) for x, y in r.coords[:-1]] for r in g.interiors])
def swept(g, axis, swing, inv=False, n=12):
    if not swing: return g
    s = -1 if inv else 1
    return unary_union([rotate(g, s*(swing[0]+(swing[1]-swing[0])*i/n), origin=axis) for i in range(n+1)])
def add(id, g, z0, z1, mat='steel', bev=.12, anchor=None, gap=.12, field=FIELD, open_=.1, sweep=True, zh=None, loose=False):
    p = PARTS[id]; ob = blockers(z0, z1, id, gap)
    if p['swing']: ob = swept(ob.simplify(.03), p['axis'], p['swing'], True)
    g = g.intersection(field).difference(ob)
    if open_: g = g.buffer(-open_, 6).buffer(open_, 6)
    g = g.simplify(.045)
    L = [q for q in (g.geoms if hasattr(g, 'geoms') else [g]) if q.area > .35]
    if not L: print('  EMPTY', id, z0); return None
    anchor = anchor or p['axis']
    best = min(L, key=lambda q: (q.distance(Point(anchor)) > .5, -q.area)) if anchor else max(L, key=lambda q: q.area)
    if loose:
        for q in L:
            if q is not best and q.area > 5: LOOSE.append((id, zh, z0, z1, mat, bev, q)); occupy(q, z0, z1, id)
    if best.area < .5*sum(q.area for q in L): print('  SPLIT', id, z0, [round(q.area, 1) for q in L])
    emit(id, 'prism', rings(best)['ext'], z0, z1, rings(best)['holes'], mat, bev)
    occupy(swept(best, p['axis'], p['swing']) if sweep and p['swing'] else best, z0, z1, id)
    return best
def post(id, q, r, top, mat='polish'):
    """pivot / foot standing on the main plate; reserved before any plate is cut"""
    emit(id, 'disc', q, r, 0, top, 0, mat, .06); occupy(disc(q, r), 0, top, id)
SCREWS = []; LOOSE = []
def lite(sid, q, z, r, deg, seg=20, bv=.05):
    """slotted screw head with few faces: a collar and the two halves beside the slot"""
    h = r*.42; ci = lambda rr, a0, a1, n: [(round(q[0]+rr*math.cos(math.radians(a0+(a1-a0)*i/n)), 3), round(q[1]+rr*math.sin(math.radians(a0+(a1-a0)*i/n)), 3)) for i in range(n+(0 if a1-a0 >= 360 else 1))]
    emit(sid, 'prism', ci(r, 0, 360, seg), z-.03, z+h*.5, [], 'polish', bv)
    t = math.degrees(math.asin(.13))
    for o in (0, 180): emit(sid, 'prism', ci(r*.96, deg+t+o, deg+180-t+o, 8), z+h*.5, z+h, [], 'polish', .025)
def screw(on, q, z, r=.55, deg=30):
    """separate screw seated on top of part `on`"""
    sid = f'screw_{len(SCREWS)+1}'; SCREWS.append(sid); part(sid, '螺钉'); lite(sid, q, z, r, deg); occupy(disc(q, r), z, z+r*.42+.02, on); FITS.append((sid, on))
def jewel(id, q, z, r=.55): emit(id, 'jewel', q, z, r); occupy(disc(q, r*1.3), z-.07, z+.07, id)

L1, L2, L3, L4 = (.30, 1.05), (1.35, 2.25), (2.45, 3.25), (3.45, 4.0)
exec(open(os.path.join(H, 'gen_front.py')).read())
exec(open(os.path.join(H, 'gen_back.py')).read())
json.dump(dict(parts=[PARTS[i] for i in ORDER if PARTS[i]['prims']], fits=FITS, mesh=MESH), open(os.path.join(H, 'geo.json'), 'w'), separators=(',', ':'))
print('parts', len(ORDER))
