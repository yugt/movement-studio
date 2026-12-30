"""Module B: striking work. Hammers, gongs, alarm: geo.json (gen.py). Working strike linkage: strike.json (gen_strike.py), motion: strike_kin.json (strike_kin.py)."""
import json, os
from kit import *
M = Module('B'); D = os.path.dirname(os.path.abspath(__file__)); G = json.load(open(D+'/geo.json')); S = json.load(open(D+'/strike.json'))
_K = json.load(open(D+'/strike_kin.json'))['angles']; SW = {f'hammer_{i}': (min(_K[f'hammer_{i}'])-.1, max(_K[f'hammer_{i}'])+.1) for i in range(5)}      # really used range
for d in G['parts']:
    if d['id'] not in S['keep']: continue
    p = M.part(d['id'], d['zh'], d['src'], axis=tuple(d['axis']) if d['axis'] else None, rate=d['rate'])
    if d['swing']: p.swing = SW.get(d['id'], tuple(d['swing']))
    for m, a, k in d['prims']: getattr(p, m)(*a, **k)
for d in S['parts']: p = M.part(d['id'], d['zh'], d['src'], axis=tuple(d['axis']) if d['axis'] else None, rate=d['rate']); p.prims, p.teeth = d['prims'], d['teeth']
for i, qs in S['add'].items():                                   # the arbor runs through the plate to the front; its front arm is pressed on from there
    h = M.parts['hammer_'+i]; h.prims.append(qs[0]); q = M.part('hammer_arm_'+i, '音锤前臂', 'inferred', axis=h.axis); q.swing = h.swing; q.prims += qs[1:]; M.fits('hammer_arm_'+i, 'hammer_'+i); M.fits('hammer_arm_'+i, 'trip_'+i)
for a, b in G['fits']+S['fits']:
    if a in M.parts and b in M.parts: M.fits(a, b)
for a, b, ia, ib in S['mesh']: M.mesh(a, b, ia, ib)
for a, b, ia, ib in G['mesh']:
    if a in M.parts and b in M.parts: M.mesh(a, b, ia, ib)

# ---------------- looks only (same pivots, same outlines, same z range): two-step mirror hammer heads (upper tier from gen_look.py), gun-steel gongs
if os.path.exists(D+'/hammer_look.json'):
    for i, L in json.load(open(D+'/hammer_look.json')).items():
        h = M.parts[i]; q = h.prims[L['prim']]; h.prims[L['prim']] = dict(q, z0=-12.95, bev=.42)
        h.prims.append(dict(q, ext=L['ext'], holes=[], z0=-13.65, z1=-12.93, bev=.3))
        for p in h.prims:                                             # white faces also outside film.py's own swap
            if p['k'] == 'prism' and p['z1']-p['z0'] > .5: p['mat'] = 'brushed'
for i in range(6):
    for q in M.parts[f'gong_{i}'].prims: q['mat'] = 'spring'
