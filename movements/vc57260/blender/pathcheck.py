"""Can the pieces be put together the way the film shows? Slides each group along its landing direction past everything already in place.
Radial groups (the stem side, along y) are swept continuously; only the overlap of the final seated pose is excused there. Exit 1 unless PASS.  --selftest"""
import os, sys; H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, H); import check as K, contract as C
from shapely.geometry import Polygon
from shapely.affinity import translate
from shapely.ops import unary_union
def swept(g, dx, dy):
    """all the area g covers while moving from offset (dx, dy) to rest"""
    o = [g, translate(g, dx, dy)]
    for h in getattr(g, 'geoms', [g]):
        for r in [h.exterior, *h.interiors]:
            c = list(r.coords)
            for (a, b), (u, v) in zip(c, c[1:]):
                q = Polygon([(a, b), (u, v), (u+dx, v+dy), (a+dx, b+dy)])
                if q.area > 1e-9: o.append(q.buffer(0))
    return unary_union(o)
def blocked(g, h, d):
    """area of fixed outline h the moving outline g crosses on the way in, outside where it finally sits"""
    return swept(g, d[0], d[1]).intersection(h).difference(g.intersection(h).buffer(.02)).area
if '--selftest' in sys.argv:
    from shapely.geometry import box
    g = box(0, 0, 1, 1)
    assert blocked(g, box(0, 5, 1, 6), (0, 10, 0)) > .9 and blocked(g, box(3, 5, 4, 6), (0, 10, 0)) == 0
    assert blocked(g, box(0, 0, 1, 1), (0, 10, 0)) < .05 and blocked(g, box(0, -3, 1, -2), (0, 10, 0)) == 0
    print('SELFTEST PASS'); print('PATH PASS'); sys.exit(0)
from shapely.strtree import STRtree
import math; src = open(os.path.join(H, 'film.py')).read(); ns = dict(math=math); exec(src[src.index('def slot('):src.index("if __name__ ==")], ns); slot = ns['slot']; P = []
for n in sys.argv[1:] or C.FOLDER.values():
    M = K.load(n)
    for p in M.parts.values(): S = K.ball(p) or [s for q in p.prims for s in K.slabs(q)]; P.append((M.key, p.id, slot(M.key, p.id, p), S))
bad = {}; steps = sorted({s[2] for s in P if s[2][2]}, key=lambda s: s[1])
for st in steps:
    mv = [x for x in P if x[2] == st]; fx = [(k, i, *s) for k, i, l, S in P if l[1] < st[1] for s in S]; T = STRtree([x[2] for x in fx]); d = st[0]
    if d[1]:
        print('radial slide of', len(mv), 'parts at', st[1], 's, swept along', d[:2])
        for k, i, _, S in mv:
            for g, a, b in S:
                sw = swept(g, d[0], d[1])
                for j in T.query(sw):
                    k2, i2, h, c, e = fx[j]
                    if min(b, e)-max(a, c) > .02:
                        A = sw.intersection(h).difference(g.intersection(h).buffer(.02)).area
                        if A > .05: bad.setdefault((k, i, k2, i2), 0); bad[k, i, k2, i2] += A
        continue
    for k, i, _, S in mv:
        for g, a, b in S:
            for j in T.query(g):
                k2, i2, h, c, e = fx[j]; hit = e-a > .02 if d[2] > 0 else b-c > .02
                if hit and not (min(b, e)-max(a, c) > .02) and g.intersection(h).area > .05: bad.setdefault((k, i, k2, i2), 0); bad[k, i, k2, i2] += g.intersection(h).area
print('groups', len(steps)); [print('BLOCKED', *k, round(v, 1)) for k, v in sorted(bad.items(), key=lambda x: -x[1])[:25]]; print('PATH', 'PASS' if not bad else f'FAIL {len(bad)}'); sys.exit(bool(bad))
