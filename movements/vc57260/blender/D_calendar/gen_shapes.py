"""Offline (numpy venv): unions and cut-outs for the plates and bridges -> shapes.json"""
import json, math, os
from shapely.geometry import Point, Polygon, LineString, box
from shapely.ops import unary_union
from layout import *
from contract import TB
D_FEET = [pol((0, 0), 34.6, a) for a in (75, 10, -50, -125, 155)]
disc = lambda q, r: Point(q).buffer(r, 24)
def smooth(pts, n=6):
    P = pts; N = len(P); out = []
    for i in range(N):
        a, b, p0, p3 = P[i], P[(i+1) % N], P[i-1], P[(i+2) % N]
        for j in range(n): t = j/n; out.append(tuple(.5*(2*a[k]+(b[k]-p0[k])*t+(2*p0[k]-5*a[k]+4*b[k]-p3[k])*t*t+(-p0[k]+3*a[k]-3*b[k]+p3[k])*t**3) for k in (0, 1)))
    return out
rd = lambda c: [(round(x, 3), round(y, 3)) for x, y in list(c.coords)[:-1]]
def polys(g, holes=True):
    return [dict(ext=rd(p.exterior), holes=[rd(h) for h in p.interiors]) for p in sorted(getattr(g, 'geoms', [g]), key=lambda p: -p.area) if p.area > .5]
def free(q, obst):
    """nearest point to q outside every obstacle"""
    U = unary_union(obst)
    for i in range(0, 90):
        r = i*.25
        for k in range(1 if i == 0 else 36):
            p = pol(q, r, k*10)
            if not U.intersects(Point(p)) and math.hypot(*p) < 34.0: return p
    raise ValueError(q)
# ---------------- front
wheels = [(HOUR, 5.7), (H24, 11.1), (IDL, 5.7), (W62, 9.6), (LEFT, 11.85), (RIGHT, 12.3)]
lay1 = [disc(c, r+1.4) for c, r, n, a in STARS.values()]+[disc(PROG[0], PROG[1]+.8), disc((0, 0), 2.4), disc(SIX, 1.8)]
jp = {}
for k, (d, side, L) in JUMPERS.items():
    c, r, n, a = STARS[k]; phi, P, F, w = jumper(c, r, n, a, d, side, L); jp[k] = (P, F)
    lay1 += [LineString([w(r+1.4, 0), w(r+1.3, L*.5), P]).buffer(1.6), disc(F, 1.4), LineString([F, w(r+1.8, 1)]).buffer(.6)]
for k, (line, hw, z, sw) in LEVERS.items(): lay1 += [LineString(line).buffer(max(hw)+.9)]
obst = [disc(c, r+1.5) for c, r in wheels]+lay1+[disc(q, 2.6) for q in D_FEET]+[disc(c, 2.2) for c in (BIG, SL, SH, SI)]
feet = {}
for k, b in BR.items():
    feet[k] = []
    for q in b['feet']:
        p = free(q, obst+[disc(x, 3.0) for v in feet.values() for x in v]); feet[k].append(p)
# bridges: branched arms from a hub to feet and nodes
extra = dict(bridge_24h=[SH], bridge_date=[SI], bridge_big=[], bridge_left=[])
keep = [disc((0, 0), 1.6), disc(HOUR, 1.0), disc(SIX, 1.0)]
posts_all = [p for v in feet.values() for p in v]
arbors = dict(H24=(H24, .42), IDL=(IDL, .42), W62=(W62, .42), LEFT=(LEFT, .53), RIGHT=(RIGHT, .53), BIG=(BIG, .47), SL=(SL, .42), SH=(SH, .42), SI=(SI, .42))
bridges = {}; taken = []
for k, b in BR.items():
    nodes = [tuple(n) for n in b['nodes']]+extra[k]; pts = nodes+feet[k]
    hub = (sum(p[0] for p in pts)/len(pts), sum(p[1] for p in pts)/len(pts)); parts = [disc(hub, 2.6)]
    for i, p in enumerate(pts):
        dx, dy = p[0]-hub[0], p[1]-hub[1]; bend = .14 if i % 2 else -.14; m = (hub[0]+dx*.5-dy*bend, hub[1]+dy*.5+dx*bend)
        line = [tuple((1-t)**2*hub[j]+2*t*(1-t)*m[j]+t*t*p[j] for j in (0, 1)) for t in [i/12 for i in range(13)]]
        for s in range(12): w0, w1 = 1.8-.8*s/12, 1.8-.8*(s+1)/12; parts.append(unary_union([disc(line[s], w0), disc(line[s+1], w1)]).convex_hull)
        parts.append(disc(p, 1.75 if p in nodes else 1.55))
    g = unary_union(parts).buffer(1.1).buffer(-1.1)
    g = g.difference(unary_union(keep+[disc(q, r) for q, r in arbors.values()]+[LineString(LEVERS[n][0]).buffer(max(LEVERS[n][1])+.5) for n in ('top_lever_low', 'top_lever_foot')]+taken)).intersection(disc((0, 0), 35.8))
    g = max(getattr(g, 'geoms', [g]), key=lambda p: p.area); taken.append(g.buffer(.25)); bridges[k] = polys(g.simplify(.04))[0]
    for q in pts:
        if not g.buffer(.3).intersects(disc(q, 1.0)): print('WARN bridge', k, 'lost', q)
# plate with openings
plate = disc((0, 0), 34.7).union(unary_union([LineString([pol((0, 0), 33, math.degrees(math.atan2(q[1], q[0]))), q]).buffer(1.75) for q in D_FEET])).buffer(1.0).buffer(-1.0).intersection(disc((0, 0), 36.45))
opens = [[(-7, -15.5), (-2.5, -17), (3, -15), (8.5, -21), (6, -24), (1, -22.5), (-4.5, -26), (-9, -22), (-6.5, -19)], [(12, -5), (22, -6), (31, -5), (32, -11), (24, -13), (19, -10)],
         [(-33, -6), (-27, -3), (-23, -10), (-26, -16), (-30, -14)], [(-2, 7), (3, 5), (8, 9), (6, 14.5), (1, 13), (-3, 15), (-4.5, 11)], [(-18, 24), (-9, 24), (-6, 29), (-10, 32.5), (-17, 30)],
         [(14, -27), (20, -23), (27, -20), (25, -26), (18, -31)], [(17, 23), (24, 16), (30, 15), (28, 23), (21, 28)], [(-33, 2), (-27, 8), (-29, 14), (-33, 10)]]
sup = [c for c, r, n, a in STARS.values()]+[PROG[0]]+[q for v in jp.values() for q in v]+posts_all+D_FEET+[H24, IDL, W62, LEFT, RIGHT, BIG, SL, SH, SI, (0, 0)]+[l[0][0] for l in LEVERS.values()]+[(-30.8, 6.6)]     # last: eccentric_1, which the left bridge's foot no longer holds up
R = [disc(q, 2.3) for q in sup]+[disc(HOUR, 3.0), disc(SIX, 1.6), disc((0, 0), 3.2)]+[LineString([HOUR, (0, 0)]).buffer(1.3)]
O = unary_union([Polygon(smooth(o)).difference(unary_union(R)).buffer(-.9).buffer(.9) for o in opens])
O = unary_union([p for p in getattr(O, 'geoms', [O]) if p.area > 6])
holes = [disc(HOUR, .6), disc(SIX, .75), disc((0, 0), 1.35)]+[disc(q, r) for q, r in ((H24, .4), (IDL, .4), (W62, .4), (LEFT, .53), (RIGHT, .53), (BIG, .47), (SL, .4), (SH, .4), (SI, .4))]
import random
random.seed(7); used = unary_union([disc(q, 2.6) for q in sup]+[O.buffer(1.2), disc(HOUR, 3)]); tap = []
while len(tap) < 34:
    p = pol((0, 0), random.uniform(5, 33), random.uniform(0, 360))
    if not used.intersects(disc(p, .9)): tap.append(p); used = used.union(disc(p, 3.0))
P = plate.difference(O).difference(unary_union(holes+[disc(p, .35) for p in tap[10:]])).buffer(-.12).buffer(.12).simplify(.03)
# ---------------- back
bwheels = dict(Q1=[(BI, 1.5), (WA, 5.3), (BSTAR, 1.8), (CL, .15*N_CL+.3), (BL, 10.8), (CR, .15*N_CR+.3), (M1, 9.2)], Q2=[(WA, 1.8), (BSTAR, 9.3), (M1, 2.1), (BR_, 9.3)])
bob = [disc(c, r+1.0) for v in bwheels.values() for c, r in v]+[disc(c, r+1.3) for c, r, n, a in BSTARS.values()]+[disc(TB, 13.0)]+[disc(q, 2.0) for q, z in BPOSTS]
bjp = {}
for k, (d, side, L) in BJUMPERS.items():
    c, r, n, a = BSTARS[k]; phi, Pv, F, w = jumper(c, r, n, a, d, side, L); bjp[k] = (Pv, F); bob += [LineString([w(r+1.4, 0), w(r+1.3, L*.5), Pv]).buffer(1.4), disc(F, 2.2), LineString([w(r+1.55, 1.0), w(r+2.2, L*.35), w(r+2.8, L*.65), F]).buffer(1.2)]
cocks = {}; cfeet = {}
def cock(name, nodes, want, hubw=1.9):
    f = []
    for q in want: f.append(free(q, bob+[disc(x, 2.8) for v in cfeet.values() for x in v]+[disc(x, 2.8) for x in f]))
    cfeet[name] = f; pts = nodes+f; hub = (sum(p[0] for p in pts)/len(pts), sum(p[1] for p in pts)/len(pts)); parts = [disc(hub, hubw)]
    for i, p in enumerate(pts):
        dx, dy = p[0]-hub[0], p[1]-hub[1]; bend = .16 if i % 2 else -.16; m = (hub[0]+dx*.5-dy*bend, hub[1]+dy*.5+dx*bend)
        line = [tuple((1-t)**2*hub[j]+2*t*(1-t)*m[j]+t*t*p[j] for j in (0, 1)) for t in [i/12 for i in range(13)]]
        parts += [unary_union([disc(line[s], 1.35-.5*s/12), disc(line[s+1], 1.35-.5*(s+1)/12)]).convex_hull for s in range(12)]+[disc(p, 1.4)]
    g = unary_union(parts).buffer(.9).buffer(-.9)
    g = g.difference(unary_union([disc(BSTAR, .57), disc(BL, .57), disc(BR_, .57), disc(WA, .42), disc(M1, .42), disc(CL, .42), disc(CR, .42), disc(BI, .55), disc(TB, 11.8)]+[disc(F, 1.05) for Pv, F in bjp.values()]+[c.buffer(.25) for c in done]))
    g = max(getattr(g, 'geoms', [g]), key=lambda p: p.area); done.append(g); cocks[name] = polys(g.simplify(.04))[0]
    for q in pts:
        if not g.buffer(.3).intersects(disc(q, .8)): print('WARN cock', name, 'lost', q)
done = []
cock('cock_star', [BSTAR], [(-12, 20), (10, 19), (0, 2)])
cock('cock_left', [BL], [(-27.5, 11), (-27, -11.5)])
cock('cock_right', [BR_, M1], [(30.5, 14), (27.5, -10.5)])
cock('cock_input', [WA], [(-4.5, -3.5), (10.5, -4.5)], 1.6)
bsup = [q for q, z in BPOSTS]+[c for c, r, n, a in BSTARS.values()]+[q for v in bjp.values() for q in v]+[q for v in cfeet.values() for q in v]+[BI, BSTAR, BL, BR_, WA, M1, CL, CR, ZA, ZB]
bopen = [[(-31, 9), (-26, 6), (-20, 13), (-22, 17), (-29, 15)], [(-8, 17), (-2, 19), (7, 18), (10, 23), (2, 25), (-5, 23)], [(-31, -5), (-26, -7), (-19, -12), (-22, -16), (-29, -12)],
         [(31, -5), (26, -7), (19, -12), (22, -16), (29, -12)], [(9, 2), (13, -1), (17, -3), (15, 3), (11, 6)], [(-9, -1), (-13, -2), (-16, -5), (-10, -6)], [(20, 17), (29, 14), (27, 21), (21, 23)]]
BO = unary_union([Polygon(smooth(o)).difference(unary_union([disc(q, 2.2) for q in bsup])).buffer(-.8).buffer(.8) for o in bopen])
BO = unary_union([p for p in getattr(BO, 'geoms', [BO]) if p.area > 5])
bholes = [disc(TB, 11.72), disc(BI, .5), disc(BSTAR, .55), disc(BL, .55), disc(BR_, .55), disc(WA, .4), disc(M1, .4), disc(CL, .4), disc(CR, .4)]
BP = disc((0, 0), 35.7).difference(BO).difference(unary_union(bholes))
json.dump(dict(feet=feet, bridges=bridges, plate=polys(P)[0], tap=tap[:10], jp=jp, cocks=cocks, cfeet=cfeet, bplate=polys(BP)[0], bjp=bjp), open(os.path.join(os.path.dirname(__file__), 'shapes.json'), 'w'))
print('feet', feet); print('cfeet', cfeet); print('plate pieces', len(polys(P)), len(polys(BP)))
