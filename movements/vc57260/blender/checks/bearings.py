"""Journals and bearings. FAIL: a pivot bigger than the bore it enters (negative clearance).
REVIEW: rotating parts without two demonstrable seats; the two-bridge arbors (A strike_wheel_*, B train_1..3, fly) are listed first."""
import json, math, re
from collections import defaultdict
import numpy as np
from scipy.spatial.transform import Rotation
from shapely.geometry import Point, Polygon
from shapely.ops import unary_union
from shapely.strtree import STRtree
from common import *
import check as CK
import kit

TWO_ENDED = re.compile(r'A:strike_wheel_\d+|B:train_[123]|B:fly')
# Use the project's .08 mm proximity only as an upper bound on *radial*
# play. A pivot has to enter the bore (.02 mm axial resolution of check.py).
# .01 mm centring as in toothcheck.drive; allow .005 mm polygon sag (r=1,
# n=32 -> .00482). Do not mistake two touching layers for two bearings.
PLAY, ZMIN, CENTER, SAG = .08, .02, .01, .005


def rows(name,p,axis='z',shift=(0,0,0)):
    # For nested joints transform the immediate carrier and its child into
    # one local frame, with journal along z. Arbitrary oblique stock skipped.
    idx = 'xyz'.index(axis)
    for q in p.prims:
        if q['k']!='prism':
            continue
        rot = np.eye(3)
        for ax,a in q.get('rot',()):
            rot = Rotation.from_euler(ax,a,degrees=True).as_matrix() @ rot
        if abs(rot[idx,2]) < .999999:
            continue
        t = np.asarray(q.get('at') or (0,0,0))+shift
        basis = np.delete(rot[:,:2],idx,axis=0)
        def xy(ring):
            return np.asarray(ring)@basis.T + np.delete(t,idx)
        outer = xy(q['ext'])
        a,b = sorted(float(t[idx]+rot[idx,2]*q[k]) for k in ('z0','z1'))
        poly = Polygon(outer,[xy(h) for h in q['holes']]).buffer(0)
        # Identify actual circular rods/tubes, not a wheel's pitch circle.
        c = outer.mean(axis=0)
        rr = np.linalg.norm(outer-c,axis=1)
        rod = len(rr)>=12 and np.ptp(rr)<.001
        yield name,poly,a,b,c,rr.mean() if rod else None


def seats(xy,r,a,b,hosts):
    """Union tiled bridge material per z interval. Require a complete rim."""
    c = Point(xy)
    slices = defaultdict(list)
    for name,g,u,v,*_ in hosts:
        l,h = max(a,u),min(b,v)
        if h-l >= ZMIN-1e-7 and r-SAG <= c.distance(g) <= r+PLAY:
            slices[name,l,h].append(g)
    out = []
    for (name,l,h),polys in slices.items():
        g = unary_union(polys)
        # Closed circle inside bearing wall, not just something nearby.
        if any(g.covers(c.buffer(r+d,32).exterior) for d in (.01,.04,.081)):
            out.append((l,h,name))
    return out


def groups(spans):
    merged = []
    for l,h,name in sorted(spans):
        if not merged or l-merged[-1][1] > ZMIN:
            merged.append([l,h,{name}])
        else:
            merged[-1][1] = max(h,merged[-1][1])
            merged[-1][2].add(name)
    return merged


def inspect(name,xy,near,carriers):
    own = [row for row in near if row[0]==name]
    hosts = [row for row in near if row[0] in carriers]
    def centred(row):
        return row[-1] is not None and math.dist(row[-2],xy)<=CENTER
    rods = [v for v in own if centred(v) and v[3]-v[2] >= v[-1]]
    # A short boss is not proof of an axle. When multiple coaxial sections
    # exist (stepped pivots, cages), accumulate their support intervals.
    found = []
    for _,_,a,b,c,r in rods:
        found += seats(c,r,a,b,hosts)
    spans = groups(found)
    if len(spans)>=2:
        return 'two seats',spans
    # Hollow wheel or lever on a separate spindle/pin. A male pin inside
    # its bore proves a local journal only, not that the pin itself is fixed.
    pins = sorted({n for n,g,a,b,c,r in near if n!=name and r is not None
                   and math.dist(c,xy)<=CENTER and b-a>=r
                   and seats(c,r,a,b,own)})
    if pins and not spans:
        return 'pin only',pins
    return ('one seat' if spans else 'no seat' if rods else 'no shaft'),spans


def interference(name, xy, near, hosts):
    """a round section of the moving part against a concentric round bore of anything it moves relative to"""
    seen = {}
    for k, shaft, a, b, c, r in near:
        if k != name or r is None or r > 2.5 or math.dist(c, xy) > CENTER: continue
        for host, g, u, v, *_ in near:
            entry = min(b, v)-max(a, u)
            if host not in hosts or entry <= ZMIN: continue
            for piece in getattr(g, 'geoms', [g]):
                for ring in piece.interiors:
                    rr = [math.dist(x, c) for x in ring.coords]
                    if max(rr)-min(rr) < CENTER and r-max(rr) > SAG and shaft.intersection(piece).area > 1e-3:
                        d = (r-max(rr), r, max(rr), max(a, u), entry)
                        if host not in seen or d > seen[host]: seen[host] = d
    return [F(f'bearings {name} / {h}: shaft r={r:.4f} in bore r={hr:.4f}, interference {d:.4f} mm (limit {SAG}) at z={z:.3f}, entry {e:.4f} mm')
            for h, (d, r, hr, z, e) in sorted(seen.items())]

def audit():
    mods = modules(); P = parts(mods)
    kin = json.loads((MOD/'B_strike/strike_kin.json').read_text())
    moving = {n for n, p in P.items() if p.rate or getattr(p, 'swing', None) or getattr(p, 'chain', None) or n[0] == 'B' and p.id in kin['angles']}
    edges = mods['B'].meshes                                   # the close-up's driven train, from the declared meshes
    for _ in edges:
        for x, y, *_ in edges:
            if {'B:'+x, 'B:'+y} & moving: moving.update(('B:'+x, 'B:'+y))
    moving.discard('T:hairspring')                             # a spring needs end anchors, not a journal (escapement.py)
    flat = [s for n, p in P.items() if not getattr(p, 'chain', None) for s in rows(n, p)]
    tree = STRtree([s[1] for s in flat])
    found, stats = [], defaultdict(int)
    for n in sorted(moving):
        p = P[n]; chain = getattr(p, 'chain', None)
        if chain and len(chain) > 1:
            shift, ax, *_ = chain[-1]
            carrier = {k for k, v in P.items() if getattr(v, 'chain', None) == chain[:-1]}
            near = [s for k in carrier for s in rows(k, P[k], ax)]
            near += list(rows(n, p, ax, shift))
            xy = np.delete(shift, 'xyz'.index(ax)); hosts = carrier
        elif p.axis:
            xy = p.axis
            near = [flat[i] for i in tree.query(Point(xy).buffer(2))]
            if chain: near += list(rows(n, p, 'z', chain[0][0]))
            carrier = set(P)-moving
            same = lambda q: q.rate == p.rate and q.axis and math.dist(q.axis, p.axis) < CENTER and (p.rate or n[0] == 'B')
            hosts = {s[0] for s in near if s[0] != n and not same(P[s[0]])}
            if not p.rate: hosts &= carrier                      # levers sharing an arbor turn together
        else:
            found.append(R(f'bearings {n}: no pivot axis')); continue
        found += interference(n, xy, near, hosts)
        status, detail = inspect(n, xy, near, carrier)
        stats[status] += 1
        if status in ('two seats', 'pin only'): continue
        where = '; '.join(f'z {l:.2f}..{h:.2f} in {"+".join(sorted(who))}' for l, h, who in detail) or 'none'
        if TWO_ENDED.fullmatch(n):
            found.insert(0, R(f'bearings {n}: two-bridge arbor, needs a seat at both ends, found {len(detail)} ({status}): {where}'))
        else:
            found.append(R(f'bearings {n}: {status}, {len(detail)} seat(s): {where}'))
    print('moving parts', len(moving), dict(stats))
    return sorted(found, key=lambda x: x[0] != 'FAIL')

def selftest():
    c = (0, 0)
    shaft = kit.Part('s', '', 'inferred', c, 1).arbor(-2, 2, .3)
    frame = kit.Part('b', '', 'inferred').ring(c, .33, 1, -2, -1)
    near = lambda: list(rows('s', shaft))+list(rows('b', frame))
    sample = lambda: inspect('s', c, near(), {'b'})[0]
    assert sample() == 'one seat'
    frame.ring(c, .33, 1, 1, 2); assert sample() == 'two seats'
    assert not interference('s', c, near(), {'b'})
    frame.prims.pop(); frame.disc(c, 1, 1, 2); assert sample() == 'one seat'
    frame.ring(c, .24, 1, 1, 2); assert len(interference('s', c, near(), {'b'})) == 1
    assert TWO_ENDED.fullmatch('B:train_2') and not TWO_ENDED.fullmatch('A:strike_idle_wheel')

if __name__ == '__main__': main(audit, selftest)
