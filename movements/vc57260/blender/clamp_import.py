"""The finished split-seconds clamp (clamp.json) as kit parts. add(M) -> dict name -> Part. Turned CL degrees about its wheel axis so it stays on the plate; true position unknown."""
import json, math, os
from kit import F, Part, CHRONO_RATE, circ
DZ, CL = 5.75, 64.; W = F(14, -.5)
BORE = .23                        # the chronograph arbor is hollow: the split-seconds inner arbor (C split_drive_wheel, r .2) runs through it
def _holes(n, pts, holes):
    """add the through bore to every solid of the chronograph wheel that covers its axis"""
    inside = sum((a[1] > W[1]) != (b[1] > W[1]) and W[0] < a[0]+(W[1]-a[1])*(b[0]-a[0])/(b[1]-a[1]) for a, b in zip(pts, pts[1:]+pts[:1])) % 2
    in_hole = any(sum((a[1] > W[1]) != (b[1] > W[1]) and W[0] < a[0]+(W[1]-a[1])*(b[0]-a[0])/(b[1]-a[1]) for a, b in zip(h, h[1:]+h[:1])) % 2 for h in holes)
    return holes+[circ(*W, BORE, 32)] if n == 'chrono' and inside and not in_hole else holes
G = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'clamp.json')))['parts']; cw = G['column']['pivot']; Q = F(13, 15.5)
TH = math.atan2(Q[1]-W[1], Q[0]-W[0])-math.atan2(cw[1], cw[0])+math.radians(CL); c, s = math.cos(TH), math.sin(TH)
put = lambda q: (W[0]+q[0]*c-q[1]*s, W[1]+q[0]*s+q[1]*c)
ZH = dict(plate='夹钳底板', chrono='计时轮', split='追针轮', lever62='追针杠杆', spring64='追针弹簧', bridge='夹钳桥板', column='导柱轮', column_screw='导柱轮螺丝', control='控制杠杆', pawl='棘爪', control_screw='控制杠杆螺丝', clamp_a='夹臂甲', clamp_b='夹臂乙', pivot_screw='夹臂轴螺丝', spring_a='夹臂弹簧甲', spring_b='夹臂弹簧乙', spring_a_screws='弹簧甲螺丝', spring_b_screws='弹簧乙螺丝', cock='小桥板', cock_screw='小桥板螺丝')
# the only pairs whose solids are meant to share space; every other pair is checked
SEATS = (('split', 'lever62'),                    # lever 62 turns on a stud (r .2) standing on the split wheel
         ('split', 'spring64'),                   # root of spring 64 let into its boss on the split wheel
         ('control', 'pawl'),                     # pawl pivot stud
         ('column', 'column_screw'),              # screw through the column wheel bore
         ('bridge', 'control_screw'),             # control lever screw seated in the bridge
         ('bridge', 'pivot_screw'),               # clamp pivot screw seated in the bridge
         ('a', 'pivot_screw'), ('b', 'pivot_screw'),                   # both clamp arms turn on that screw
         ('a', 'spring_a_screws'), ('b', 'spring_b_screws'),           # spring screws tapped into the arms
         ('spring_a', 'spring_a_screws'), ('spring_b', 'spring_b_screws'))   # and passing through the spring feet
def add(M, skip=('plate',)):      # the original sample plate is larger than the space here: C makes its own
    out = {}
    for n, p in G.items():
        if n in skip: continue
        q = M.part('clamp_'+n if not n.startswith('clamp') else n, ZH.get(n, n), 'patent', axis=put(p['pivot'])); q.group = 'clamp'; out[n] = q
        if n == 'chrono': q.rate = CHRONO_RATE
        for x in p['solids']:
            m = x['mat'] if x['mat'] in ('steel','polish','spring','gold','plate','cock','perlage','ruby','blue','silver') else 'steel'; e = [put(v) for v in x['ext']]; q.prism(e, x['z0']+DZ, x['z1']+DZ, _holes(n, e, [[put(v) for v in h] for h in x['holes']]), m, .03)
    name = lambda n: n if n in out else 'clamp_'+n                    # the arms are clamp_a / clamp_b in clamp.json
    for a, b in SEATS:
        if name(a) in out and name(b) in out: M.fits(out[name(a)].id, out[name(b)].id)
    return out
