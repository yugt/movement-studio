"""check.py exempts meshed pairs completely. This reports their overlaps other than the two declared tooth rings."""
import sys, os, math; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import check
from shapely.geometry import Point
M = check.load('A_movement'); bad = 0
for a, b, ia, ib in M.meshes:
    P, Q = M.parts[a], M.parts[b]; ga, gb = P.teeth[ia], Q.teeth[ib]
    def S(p, g):
        for q in p.prims:
            isg = q['k'] == 'prism' and abs(q['z0']-g['z0']) < 1e-6 and abs(q['z1']-g['z1']) < 1e-6 and any(abs(math.dist(v, g['xy'])-(g['teeth']/2-1.1)*g['m']) < .02 for v in q['ext'][:8])
            for s, u, v in check.slabs(q): yield (check.sweep(s, p.axis) if p.rate else s), u, v, isg
    for s, u, v, i in S(P, ga):
        for t, c, d, j in S(Q, gb):
            if i and j: continue
            if min(v, d)-max(u, c) > .02 and s.intersection(t).area > .03: bad += 1; print(a, b, 'overlap', round(s.intersection(t).area, 2), 'z', round(max(u, c), 2), 'gear/gear' if i or j else '')
print('mesh-pair overlaps:', bad)
