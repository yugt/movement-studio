"""The patent split-seconds clamp moved to the dial centre, under the black chronograph wheel: scaled S in plan, ZS in height, turned TURN deg.
add(M) -> dict name -> Part. The wheel arbors are dropped and every solid over the axis is bored for the centre tubes."""
import math
import clamp_import
from kit import circ
S, ZS, TURN, Z0, BORE = .62, .8, 325., 5.75, 1.07
W0 = clamp_import.W
c, s = math.cos(math.radians(TURN)), math.sin(math.radians(TURN))
def put(q):
    x, y = q[0]-W0[0], q[1]-W0[1]; return (S*(x*c-y*s), S*(x*s+y*c))
DROP = ('cock', 'cock_screw')
def _inside(q, poly): return sum((a[1] > q[1]) != (b[1] > q[1]) and q[0] < a[0]+(q[1]-a[1])*(b[0]-a[0])/(b[1]-a[1]) for a, b in zip(poly, poly[1:]+poly[:1])) % 2
def add(M):
    out = clamp_import.add(M, skip=('plate',)+DROP)
    for n, p in out.items():
        p.axis = tuple(round(v, 6) for v in put(p.axis)); keep = []
        for q in p.prims:
            q['ext'] = [put(v) for v in q['ext']]; q['holes'] = [[put(v) for v in h] for h in q['holes']]
            q['z0'], q['z1'] = Z0+(q['z0']-Z0)*ZS, Z0+(q['z1']-Z0)*ZS; q['bev'] = q['bev']*S
            if n in ('chrono', 'split'):
                if max(math.hypot(*v) for v in q['ext']) < 1.25: continue          # arbor, hub jewel: the centre tubes take their place
                near = [h for h in q['holes'] if _inside((0, 0), h) and max(math.hypot(*v) for v in h) < BORE]
                out_ = lambda v, r=math.hypot: v if r(*v) >= BORE+.2 else (v[0]*(BORE+.2)/r(*v), v[1]*(BORE+.2)/r(*v))
                q['holes'] = [[out_(v) for v in h] for h in q['holes'] if h not in near]      # spoke windows stop short of the bore
                if _inside((0, 0), q['ext']) and not any(_inside((0, 0), h) for h in q['holes']): q['holes'].append(circ(0, 0, BORE, 40))
            keep.append(q)
        p.prims = keep
    return out
