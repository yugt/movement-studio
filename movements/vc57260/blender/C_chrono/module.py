"""C: chronograph layer. The finished clamp comes from clamp_import (moved to the centre by clamp_place); every other part is written by gen.py into parts.json (Blender has no shapely)."""
import json, os, sys
from kit import *
sys.path.append(os.path.dirname(os.path.abspath(__file__)))
import clamp_place
M = Module('C')
clamp_place.add(M)
D = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'parts.json'), encoding='utf-8'))
for d in D['parts']:
    p = M.part(d['id'], d['zh'], d['src'], tuple(d['axis']) if d['axis'] else None, d['rate'], d['group'])
    p.prims, p.teeth = d['prims'], d['teeth']
    if d['swing']: p.swing = tuple(d['swing'])
for m in D['meshes']: M.meshes.append(tuple(m))
for a, b in D['touch']: M.fits(a, b)
