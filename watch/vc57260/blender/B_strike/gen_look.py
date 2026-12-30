"""Upper step of the five-plus-one hammer heads -> hammer_look.json (needs shapely; module.py only reads the result). Rerun if geo.json's hammers change."""
import json, os
from shapely.geometry import Polygon, Point
D = os.path.dirname(os.path.abspath(__file__)); G = json.load(open(D+'/geo.json')); out = {}
for d in G['parts']:
    if d['id'] not in [f'hammer_{i}' for i in range(6)]: continue
    for k, (m, a, kw) in enumerate(d['prims']):
        if m == 'prism' and abs(a[1]+13.55) < .01 and abs(a[2]+11.0) < .01:
            U = Polygon(a[0], a[3]).buffer(0).buffer(-.75, join_style=2).difference(Point(d['axis']).buffer(2.3, 16))
            U = max(getattr(U, 'geoms', [U]), key=lambda g: g.area)
            out[d['id']] = dict(prim=k, ext=list(U.exterior.coords)[:-1]); print(d['id'], round(U.area, 1))
json.dump(out, open(D+'/hammer_look.json', 'w'))
