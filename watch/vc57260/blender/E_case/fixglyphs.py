"""Run after mkglyphs.py (venv python, needs shapely): emboldening leaves a few outlines crossing themselves -> drop the little loops."""
import json, os
from shapely.geometry import Polygon
from shapely.ops import unary_union
from shapely.validation import make_valid
H = os.path.dirname(os.path.abspath(__file__)); d = json.load(open(H+'/glyphs.json'))
for font in d.values():
    for ch, g in font.items():
        for i, l in enumerate(g['l']):
            if Polygon(l).is_valid: continue
            v = make_valid(Polygon(l)); parts = [p for p in getattr(v, 'geoms', [v]) if p.geom_type == 'Polygon']
            big = max(parts, key=lambda p: p.area).simplify(.002)
            g['l'][i] = [(round(x, 4), round(y, 4)) for x, y in big.exterior.coords[:-1]]; print('fixed', ch, len(l), '->', len(g['l'][i]))
json.dump(d, open(H+'/glyphs.json', 'w'), separators=(',', ':'))
