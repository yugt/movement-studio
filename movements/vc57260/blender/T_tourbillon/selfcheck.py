"""Nested motion check: every carried part must stay in its cage's shell except inside the bearing on its own joint axis; escapement and spring clear the balance."""
import sys, os, math, numpy as np; H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.dirname(H)); import check as K
M = K.load('T_tourbillon'); bad = 0
def Rm(ax, d): a = math.radians(d); c, s = math.cos(a), math.sin(a); return np.array(dict(x=[[1,0,0],[0,c,-s],[0,s,c]], y=[[c,0,s],[0,1,0],[-s,0,c]], z=[[c,-s,0],[s,c,0],[0,0,1]])[ax])
def pts(q, st=.12):
    if q['k'] == 'tube': return np.array(q['pts'])
    from shapely.geometry import Polygon, Point
    g = Polygon(q['ext'], q['holes']); x0, y0, x1, y1 = g.bounds; P = [g.exterior.interpolate(d).coords[0] for d in np.arange(0, g.exterior.length, st)]+[h.interpolate(d).coords[0] for h in g.interiors for d in np.arange(0, h.length, st)]
    P += [(x, y) for x in np.arange(x0, x1, st*2) for y in np.arange(y0, y1, st*2) if g.contains(Point(x, y))]; P = np.array(P); n = max(2, int((q['z1']-q['z0'])/st)); return np.concatenate([np.c_[P, np.full(len(P), z)] for z in np.linspace(q['z0'], q['z1'], n)])
def cloud(p):
    o = []
    for q in p.prims:
        if q.get('proxy'): continue
        a = pts(q)
        for ax, d in q.get('rot', ()): a = a @ Rm(ax, d).T
        if q.get('at'): a = a+np.array(q['at'])
        o.append(a)
    return np.concatenate(o)
W = {n: cloud(p) for n, p in M.parts.items() if getattr(p, 'chain', None)}; r = lambda a: np.linalg.norm(a, axis=1)
def lim(n, a, lo, hi, axis, br):
    global bad; d = r(a); k = np.delete(a, 'xyz'.index(axis), 1) if axis else None; out = (d < lo-1e-3)|(d > hi+1e-3)
    if axis: out &= np.linalg.norm(k, axis=1) > br
    print(f'{n:13s} r {d.min():.2f}..{d.max():.2f} shell {lo}..{hi}', 'OK' if not out.any() else f'FAIL {out.sum()} e.g. {a[out][0].round(2)}'); bad += out.any()
# radial shells: inner structure <= 7.12 < middle 7.25..8.15 < outer 8.25..9.3 (the y/x pivots on their own axis excepted)
o = W['cage_outer']; rz_o = np.hypot(o[:,0], o[:,1]); lim('outer (ribs)', o[np.linalg.norm(o, axis=1) < 9.62], 8.24, 9.62, 'z', 1.2)
g = o[rz_o >= 9.62]; print('outer ring z', g[:,2].min().round(2), g[:,2].max().round(2))
mid = W['cage_middle']; cock = (mid[:,2] < -2.0) & (mid[:,0] > 5.5); lim('middle', mid[~cock], 7.19, 8.2, 'x', .2); lim('middle pinion cock', mid[cock], 7.19, 9.0, None, 0)
for n in ('cage_inner', 'cage_inner_top'): lim(n, W[n], 0, 7.18, 'y', .2)
INN = {}
for n in ('escape_wheel', 'pallet_fork', 'balance', 'hairspring'):
    p = M.parts[n]; a = W[n]+np.array(p.chain[-1][0]); INN[n] = a; lim(n, a, 0, 6.85, None, 0)
# side parts: the pinion rides on the middle cage and must clear the inner cage; gear and bridge stay outside the middle cage
pin = W['side_pinion']+np.array(M.parts['side_pinion'].chain[-1][0]); lim('side_pinion', pin, 7.18, 9.15, None, 0)
for n in ('side_gear', 'side_bridge'):
    a = W[n]; a = a[np.hypot(a[:,1], a[:,2]) > .6]; lim(n, a, 8.2, 9.75, None, 0)
from scipy.spatial import cKDTree as T
i = np.concatenate([W['cage_inner'], W['cage_inner_top']])
def rx(a): return np.c_[a[:,0], np.hypot(a[:,1], a[:,2])]          # the middle cage turns about x inside the outer cage: compare in (x, radius from x)
inside = np.concatenate([W['cage_middle'], pin]); fixed = np.concatenate([W['cage_outer'], W['side_bridge']]); inside, fixed = inside[np.hypot(inside[:,1], inside[:,2]) > .5], fixed[np.hypot(fixed[:,1], fixed[:,2]) > .5]
d, k = T(rx(fixed)).query(rx(inside)); v = d.min(); print('middle cage + pinion to outer cage and side bridge', v.round(3), 'at', inside[d.argmin()].round(2)); bad += v < .05
def rz(a): return np.c_[np.hypot(a[:,0], a[:,1]), a[:,2]]         # the balance sweeps a full circle: compare in (radius, height)
B = T(rz(INN['balance']))
pin_ = [q for q in M.parts['balance'].prims if q['mat'] == 'ruby']; assert len(pin_) == 1      # the impulse pin works in the lever's slot: judged over time by checks/escapement.py
B_ = T(rz(np.concatenate([(lambda a: a)(np.concatenate([(lambda a: (a if not q.get('rot') else __import__('functools').reduce(lambda b, r_: b @ Rm(*r_).T, q['rot'], a))+np.array(q.get('at') or (0,0,0)))(pts(q)) for q in M.parts['balance'].prims if q is not pin_[0]]))])))
# The only intended contacts near the balance axis, judged prim by prim as fits (bore vs shaft radius), never by excluding a region:
# the two ruby jewels of the inner cage (running fit) and the hairspring collet (rides on the shaft).
from shapely.geometry import Polygon
def circle(ring): a = np.array(ring); c = a.mean(0); return c, np.linalg.norm(a-c, axis=1)
def shaft(z0, z1, zoff):
    r = [circle(q['ext'])[1].max() for q in M.parts['balance'].prims if not q.get('rot') and not q.get('at') and np.hypot(*circle(q['ext'])[0]) < 1e-3 and min(q['z1'], z1)-max(q['z0'], z0) > 1e-6]
    return max(r) if r else 0.
def fit(q, n):
    if q['k'] != 'prism' or len(q['holes']) != 1 or q.get('rot') or q.get('at'): return None
    c, r = circle(q['holes'][0])
    if np.hypot(*c) > 1e-3 or r.max() > .25: return None
    off = M.parts[n].chain[-1][0][2]-M.parts['balance'].chain[-1][0][2]
    return r.min()*math.cos(math.pi/len(r))-shaft(q['z0']+off, q['z1']+off, off)     # radial clearance, polygon flats
seats = 0
for n in ('cage_inner', 'cage_inner_top', 'escape_wheel', 'pallet_fork', 'hairspring'):
    cage = n.startswith('cage_inner'); p = M.parts[n]; off = 0 if cage else np.array(p.chain[-1][0]); rest = []; fits = []
    for q in p.prims:
        g = None if q.get('proxy') else fit(q, n)
        if g is not None and (n == 'hairspring' or (cage and q['mat'] == 'ruby')): fits.append(g); continue
        a = pts(q)
        for ax, d in q.get('rot', ()): a = a @ Rm(ax, d).T
        rest.append(a+(np.array(q['at']) if q.get('at') else 0)+off)
    a = np.concatenate(rest); d, k = (B if n != 'pallet_fork' else B_).query(rz(a)); v = d.min(); name = n.replace('cage_', ''); print('balance clearance to', name, v.round(3)); bad += v < .08
    if v < .08: print('   at', a[d.argmin()].round(2))
    for g in fits:
        lo, hi = (.01, .03) if cage else (0., .03); ok = lo-1e-3 <= g <= hi+1e-3; print('balance fit in', name, 'radial clearance', round(g, 4), f'allowed {lo}..{hi}', 'OK' if ok else 'FAIL'); bad += not ok
    if cage: seats += len(fits)
if seats != 2: print('FAIL balance needs two jewel seats, found', seats); bad += 1
for a, b in (('escape_wheel', 'inner'), ('pallet_fork', 'inner')): d = T(i).query(INN[a])[0]; j = d.argmin(); print(a, 'to inner cage', d.min().round(3), 'at', INN[a][j].round(2))
# the fixed bridge against everything that turns: clearance in (radius from the watch-parallel cage axis, height), valid for any phase of the cages
br = M.parts['bridge']; pts_ = []
for q in br.revs:
    a = pts(q)
    for ax, d in q.get('rot', ()): a = a @ Rm(ax, d).T
    pts_.append(a+np.array(q['at'])-np.array((0., -18.6, -7.95)))
for q in br.prims:
    if not q.get('proxy'): pts_.append(pts(q)-np.array((0., -18.6, -7.95)))
pts_ = np.concatenate(pts_); R = np.linalg.norm(pts_, axis=1)
jewel = (np.hypot(pts_[:,0], pts_[:,1]) < 1.7) & (pts_[:,2] < -9.0)          # the jewel setting around the outer cage pivot
def turning(n):
    a = W[n]; return a[np.hypot(a[:,0], a[:,1]) < 9.9]
o_ = np.concatenate([turning(n) for n in ('cage_outer', 'side_gear', 'side_bridge')]); o_ = o_[~((np.hypot(o_[:,0], o_[:,1]) < .3) & (o_[:,2] < -8.6))]
d, k = T(rz(o_)).query(rz(pts_[~jewel])); v = d.min(); print('bridge clearance to the turning cages', v.round(3), 'at', pts_[~jewel][d.argmin()].round(2)); bad += v < .1
d, k = T(rz(o_)).query(rz(pts_[jewel])); v = d.min(); print('jewel setting clearance to the cage top hub', v.round(3)); bad += v < .05
print('RESULT', 'FAIL' if bad else 'PASS'); sys.exit(bool(bad))
