"""Cuts clearance holes (r .66) for the hammer arbors 0-4 out of A's plates -> arbor_cut.json"""
import json, os, sys; os.environ['NO_ARBOR_CUT'] = '1'; H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.dirname(H))
import check as K, contract as C
from shapely.geometry import Polygon, Point
from shapely.ops import unary_union
A = K.load('A_movement'); cut = unary_union([Point(h).buffer(.66, 16) for h, z in C.HAMMER_FEET[:5]]); out = {}
for n in ('main_plate', 'lower_bridge'):
    for i, q in enumerate(A.parts[n].prims):
        if q['k'] != 'prism': continue
        g = Polygon(q['ext'], q['holes']).buffer(0)
        if not g.intersects(cut): continue
        d = g.difference(cut); out.setdefault(n, {})[str(i)] = [(list(x.exterior.coords)[:-1], [list(h.coords)[:-1] for h in x.interiors]) for x in (d.geoms if hasattr(d, 'geoms') else [d]) if x.area > .02]
json.dump(out, open(H+'/arbor_cut.json', 'w')); print({k: list(v) for k, v in out.items()})
