"""Builds the plate and bridge outlines -> stripes.json. Run after editing layout_a.py:  $PY gen.py"""
import sys, os, json
H = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [H, os.path.dirname(H)]
from shapely.geometry import Polygon, Point, box
from layout_a import *
def cut(pts, holes):
    P = Polygon(pts).buffer(0)
    for h, r in holes: P = P.difference(Point(h).buffer(r, 12))
    for x, y, w, h, a in HAMMERS: P = P.difference(Polygon(rect(x, y, w+.3, h+.3, math.degrees(a))))
    return P
def whole(P, m):
    """one continuous prism per connected piece (the stripes and graining are drawn by the material)"""
    out = []
    for s in getattr(P, 'geoms', [P]):
        if s.geom_type == 'Polygon' and s.area > .3: s = s.simplify(.02); out.append(dict(m=m, e=list(s.exterior.coords)[:-1], h=[list(r.coords)[:-1] for r in s.interiors]))
    return out
HOLE = .39
def rim(P, w=.34):
    """polished chamfer strip along every edge of a bridge"""
    return whole(P.difference(P.buffer(-w, 8)), 'polish')
bb = cut(BARREL_BRIDGE, [(BG, 1.05), (BS, 1.05), (W, 1.25), (CROSS1, 5.3)])
cb = cut(CENTRE_BRIDGE, [(C, .54), (P3, HOLE), (S1, HOLE), (SI, HOLE)])
cb = cb.difference(bb.buffer(.55))
gap = Polygon(CENTRE_BRIDGE).buffer(0).intersection(bb.buffer(.9)).difference(Point(SI).buffer(1.2, 8))
lo = Polygon(LOWER).difference(Point(TB).buffer(11.9, 48)).difference(Point(CROSS2).buffer(1.0, 12)).difference(Point(12.9, -22.4).buffer(1.0, 12))
pl = Point(0, 0).buffer(36.0, 45).difference(Point(TB).buffer(11.6, 32)).difference(Point(C).buffer(.56, 8))
for q, r in [(BG, 1.02), (BS, 1.02)]+[(q, .38) for q in (P3, P4, D, PE, S1, S2, S3, S4, S5)]: pl = pl.difference(Point(q).buffer(r, 6))
sp = Polygon(STRIKE_PLATE)
for q, r in ((S3, 1.0), (S4, 1.0), (S5, 1.6), ((26.4, -18.9), 1.4), ((24.8, -23.2), 1.4), ((26.0, -15.0), 1.6), ((33.59, -8.13), 1.6), ((25.2, -3.4), 1.4), ((24.0, -18.0), 1.5), ((17.4, -24.8), 2.2)):
    sp = sp.difference(Point(q).buffer(r, 10))
json.dump(dict(strike_plate=whole(sp, 'plate'), rim_strike=rim(sp, .3), rim_barrel=rim(bb), rim_centre=rim(cb), rim_lower=rim(lo.difference(Polygon(SEAT).buffer(.4)), .3), gap=whole(gap, 'spring'), barrel=whole(bb, 'plate'), centre=whole(cb, 'plate'), lower=whole(lo, 'plate'), plate=whole(pl, 'perlage')), open(f'{H}/stripes.json', 'w'))
