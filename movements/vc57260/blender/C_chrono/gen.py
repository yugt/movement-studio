"""Generator of C (needs shapely): $PY C_chrono/gen.py  ->  parts.json, which module.py loads (Blender has no shapely).
Front chronograph layer laid out from the front photo: PX(px, py) turns its pixels into mm. Wheels and arbors go in first; every bridge and lever is then
cut around whatever already occupies its height, so the outlines can be traced freely. The narrow skeleton base plate is drawn last, under the feet used."""
import json, os, sys
H = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.dirname(H), H]
from kit import *
import clamp_place
from shapely.geometry import Polygon, LineString, Point, MultiPolygon
from shapely.ops import unary_union, nearest_points
from shapely.affinity import rotate
M = Module('C')
clamp = clamp_place.add(M)
C0, HR, SIX = AX['centre'], AX['hour'], AX['six']
PX = lambda x, y: (round((x-600)*.0891, 3), round((603-y)*.0891, 3))

# ---------------------------------------------------------------- levels
PZ0, PZ1 = 5.15, 5.70                          # base plate
U1 = (4.47, 4.76)                              # under the plate: cannon wheel and first meshes
U2 = (4.83, 5.10)                              # under the plate: split-seconds coupling
L1 = (5.78, 6.28)                              # toothed sectors, seconds wheel
L2 = (6.40, 6.90)                              # lower rails and rods
L3 = (7.10, 7.60)                              # middle levers
L4 = (7.95, 8.42)                              # upper levers
HI = (8.55, 9.00)                              # hour wheel, gold ring
L5 = (9.08, 9.38)                              # the large wheels (black, 8-spoke)
L6 = (9.47, 9.66)                              # bridges over the wheels
ZTOP = 9.79

# ---------------------------------------------------------------- occupancy
REG = []                                        # (outline swept by the motion, z0, z1, part id)
def sweep(g, p):
    if p.rate and p.axis:
        c = Point(p.axis); r0 = g.distance(c); r1 = max(math.dist(v, p.axis) for h in getattr(g, 'geoms', [g]) for v in h.exterior.coords)
        return c.buffer(r1, 48).difference(c.buffer(r0, 48)) if r0 > 1e-3 else c.buffer(r1, 48)
    if getattr(p, 'swing', None): return unary_union([rotate(g, p.swing[0]+(p.swing[1]-p.swing[0])*i/6, origin=p.axis) for i in range(7)])
    return g
def reg(p, since=0):
    for q in p.prims[since:]:
        if q['k'] == 'lathe': z = [v[1] for v in q['prof']]; REG.append((Point(q['xy']).buffer(max(v[0] for v in q['prof'])), min(z), max(z), p.id))
        else: REG.append((sweep(Polygon(q['ext'], q['holes']).buffer(0), p), q['z0'], q['z1'], p.id))
def taken(z0, z1, grow=.1, own=None):
    return unary_union([g for g, a, b, k in REG if min(b, z1)-max(a, z0) > -.02 and k != own]).buffer(grow, 6)
def free(q, r, z0, z1, own=None):
    d = Point(q).buffer(r+.06, 12)
    return not any(min(b, z1)-max(a, z0) > -.02 and k != own and g.intersects(d) for g, a, b, k in REG)
for p in clamp.values(): reg(p)
for q in D_FEET: REG.append((Point(q).buffer(1.55), 0., 9.9, '-'))
for q in C_FEET: REG.append((Point(q).buffer(1.15), 0., 6.2, '-'))

# ---------------------------------------------------------------- helpers
def on(o, d, deg): a = math.radians(deg); return (o[0]+d*math.cos(a), o[1]+d*math.sin(a))
def inter(a, ra, b, rb, side):
    """point at ra from a and rb from b; side +1 = left of a->b"""
    dx, dy = b[0]-a[0], b[1]-a[1]; d = math.hypot(dx, dy); u = (ra*ra-rb*rb+d*d)/(2*d); h = math.sqrt(ra*ra-u*u)
    return (a[0]+(u*dx-side*h*dy)/d, a[1]+(u*dy+side*h*dx)/d)
def phase_to(xa, na, pa, xb, nb):
    """tooth phase for wheel b so that its space meets the tooth of a"""
    th = math.atan2(xb[1]-xa[1], xb[0]-xa[0]); fa = th/(2*pi/na)-pa
    return ((th+pi)/(2*pi/nb)-(.5-fa)) % 1
def wheel(p, xy, n, m, z, spokes=5, mat='gold', bore=0., phase=0., hub=.2, rim=.84):
    p.gear(n, m, *z, spokes, mat, hub, rim, 0, xy=xy, phase=phase)
    if bore: p.prims[-1]['holes'].append(circ(*xy, bore, 32))
    return p
def ringpts(r): return [(round(x, 3), round(y, 3)) for x, y in r.simplify(.012).coords][:-1]
def pieces(g, amin=.5):
    return [h for h in getattr(g, 'geoms', [g]) if h.geom_type == 'Polygon' and h.area > amin]
def emit(p, g, z0, z1, mat, bev, hmin=.06):
    p.prism(ringpts(g.exterior), z0, z1, [ringpts(h) for h in g.interiors if Polygon(h).area > hmin], mat, bev)
def toothring(c, r_tip, depth, n, ph=0.):
    """outline of n decorative (never meshed) teeth"""
    o = []
    for i in range(n):
        for f, r in ((0, r_tip-depth), (.3, r_tip), (.55, r_tip), (.85, r_tip-depth)): o.append(on(c, r, (i+f+ph)*360/n))
    return o
def windows(c, r0, r1, n, w, a0=0., round_=0.):
    """the openings left between n straight spokes of width w"""
    out = []
    for k in range(n):
        g = Point(c).buffer(r1, 48).difference(Point(c).buffer(r0, 48))
        a, b = a0+360*k/n, a0+360*(k+1)/n
        g = g.intersection(Polygon([c, on(c, 2*r1, a), on(c, 2*r1, (a+b)/2), on(c, 2*r1, b)]))
        g = g.difference(unary_union([LineString([c, on(c, 1.2*r1, t)]).buffer(w/2) for t in (a, b)]))
        if round_: g = g.buffer(-round_).buffer(round_, 6)
        out.append(ringpts(max(getattr(g, 'geoms', [g]), key=lambda x: x.area).exterior))
    return out
def flat_screw(p, q, z, r, deg=None, h=.13):
    """slotted screw head standing h proud of the face at z; the whole head stays under the layer ceiling"""
    deg = (q[0]*71+q[1]*37) % 180 if deg is None else deg
    p.disc(q, r, z-.04, z+h*.45, 0, 'polish', .025); w = r*.14; t = math.degrees(math.asin(w/r))
    for o in (0, 180): p.prism(circ(*q, r, 24, deg+t+o, deg+180-t+o), z+h*.45, z+h, (), 'polish', .025)
def jewel(p, q, z, r=.62, hole=0.):
    """ruby in a gold chaton on top of the face at z"""
    p.ring(q, max(hole, .16), r, z-.06, z+.1, 'ruby', .05); p.ring(q, r, r+.3, z-.06, z+.06, 'gold', .025)
def pin(p, q, z, r=.3): p.disc(q, r, z-.04, z+.12, 0, 'polish', .06)

# ================================================================ wheel centres
mA, mB, mH = .245, .235, .177
I = inter(C0, mA*(80+96)/2, HR, mH*(10+100)/2, -1)
S = inter(C0, mA*(80+10)/2, SIX, mB*(75+10)/2, +1)
CW = on(HR, mH*(100+36)/2, 124.5)
MC = PX(800, 380)                                           # ratchet star, top right
W = (18.1, -.35)                                            # right 8-spoke wheel
P8 = (8.1, -11.4)                                           # lower 8-spoke wheel
NB, ND = 120, 118; mD = 2*math.dist(C0, P8)/(NB+ND)          # black wheel <-> lower wheel: the main chronograph mesh
mC = .30
IS = inter(C0, mC*(30+40)/2, W, mC*(40+30)/2, +1)
NL = 28; L1x = on(C0, mA*(80+2*NL+16)/2, 178.8); IDL = on(C0, mA*(80+NL)/2, 178.8)     # cannon wheel -> idler -> left wheel
L2x = on(L1x, .2*(44+12)/2, 88.)
mE = .2; NP, NE = 12, 32
IC = on(P8, mE*(NP+NE)/2, -20.)                             # small gold idler under the lower wheel

# ================================================================ (a) motion work: centre -> hour, 80/96 x 10/100 = 1/12
p80 = 0.
cannon = M.part('cannon_wheel', '中心分轮', 'inferred', C0, CENTRE_RATE)
wheel(cannon, C0, 80, mA, U1, 6, 'gold', bore=.556, phase=p80, hub=.2, rim=.86)
pI = phase_to(C0, 80, p80, I, 96)
mw = M.part('motion_wheel', '过渡轮与过渡齿轴', 'inferred', I, -CENTRE_RATE*80/96)
wheel(mw, I, 96, mA, U1, 6, 'gold', phase=pI, hub=.16, rim=.88)
wheel(mw, I, 10, mH, HI, 0, 'steel', phase=0.); mw.arbor(U1[0], 9.40, .42)
# hour wheel: the big solid gold disc with circular graining
hr = M.part('drive_hour', '时轮与时针传动轴', 'photo', HR, HOUR_RATE)
p100 = phase_to(I, 10, 0., HR, 100)
hr.gear(100, mH, *HI, 0, 'gold', xy=HR, phase=p100)
face = hr.prims[-1]
for a in (33, 153, 273): face['holes'].append(rect(*on(HR, 6.1, a), 1.55, .8, a+90))
for a in (93, 213, 333): face['holes'].append(circ(*on(HR, 6.3, a), .26, 16))
hr.ring(HR, 7.55, 7.7, HI[1]-.02, HI[1]+.035, 'gold', .01).ring(HR, 1.95, 2.25, HI[1]-.02, HI[1]+.09, 'gold', .03)
hr.disc(HR, 1.3, HI[1]-.02, 9.32, 0, 'gold', .1).disc(HR, .85, 9.30, 9.7, 0, 'gold', .12).arbor(4.85, 16.97, .5, mat='gold')
M.mesh('cannon_wheel', 'motion_wheel', 0, 0); M.mesh('motion_wheel', 'drive_hour', 1, 0)
# small gold wheel top left
cw = M.part('top_idle_wheel', '上方小金轮', 'photo', CW, -HOUR_RATE*100/36)
wheel(cw, CW, 36, mH, HI, 0, 'gold', phase=phase_to(HR, 100, p100, CW, 36))
cw.ring(CW, 1.55, 2.15, HI[1]-.02, 9.14, 'gold', .05).ring(CW, .4, 1.3, HI[1]-.02, 9.3, 'polish', .08)
flat_screw(cw, CW, 9.3, 1.0, 62, .28); cw.arbor(PZ0, 9.12, .4)
M.mesh('drive_hour', 'top_idle_wheel', 0, 0)

# ================================================================ (b) seconds: centre -> six, 80/10 x 75/10 = 60  (hidden low)
sw = M.part('seconds_wheel', '秒传动大轮', 'photo', S, -CENTRE_RATE*80/10)
wheel(sw, S, 10, mA, U1, 0, 'steel', phase=phase_to(C0, 80, p80, S, 10))
wheel(sw, S, 75, mB, L1, 6, 'gold', phase=0., hub=.16, rim=.9); sw.arbor(U1[0], 6.55, .42)
six = M.part('drive_six', '秒针传动轴', 'inferred', SIX, SECONDS_RATE)
wheel(six, SIX, 10, mB, L1, 0, 'steel', phase=phase_to(S, 75, 0., SIX, 10)); six.arbor(4.85, 16.97, .5)
M.mesh('cannon_wheel', 'seconds_wheel', 0, 0); M.mesh('seconds_wheel', 'drive_six', 1, 0)

# ================================================================ left side running wheels
ci = M.part('chrono_idler', '计时过轮', 'inferred', IDL, -CENTRE_RATE*80/NL)
pid = phase_to(C0, 80, p80, IDL, NL); wheel(ci, IDL, NL, mA, U1, 0, 'steel', phase=pid); ci.arbor(U1[0], PZ1+.05, .35)
l1 = M.part('left_wheel', '左侧金色过轮', 'photo', L1x, CENTRE_RATE*80/16)
wheel(l1, L1x, 16, mA, U1, 0, 'steel', phase=phase_to(IDL, NL, pid, L1x, 16)); wheel(l1, L1x, 44, .2, L4, 5, 'gold', phase=0.)
l1.arbor(U1[0], 9.10, .4).ring(L1x, .3, .95, L4[1]-.02, 8.6, 'polish', .03)
l2 = M.part('left_pinion_wheel', '左侧小金轮', 'photo', L2x, -CENTRE_RATE*80/16*44/12)
wheel(l2, L2x, 12, .2, L4, 0, 'steel', phase=phase_to(L1x, 44, 0., L2x, 12)); wheel(l2, L2x, 30, .2, (7.62, 7.9), 4, 'gold')
l2.arbor(PZ0, 8.9, .35)
M.mesh('cannon_wheel', 'chrono_idler', 0, 0); M.mesh('chrono_idler', 'left_wheel', 0, 0); M.mesh('left_wheel', 'left_pinion_wheel', 1, 0)

# ================================================================ (c) chronograph: black wheel on the chronograph tube, driven by the lower 8-spoke wheel
ct = M.part('chrono_wheel', '中央黑轮（松套在计时管上）', 'photo', C0, CHRONO_RATE)
p120 = 0.
ct.gear(NB, mD, *L5, 0, 'steel', xy=C0, phase=p120)
RB = mD*NB/2
def drop(a):
    """one rounded teardrop window of the black wheel, centred on direction a"""
    g = Polygon([on(C0, r, a+t) for r, t in ((5.75, -29), (5.95, -14), (5.98, 0), (5.95, 14), (5.75, 29), (4.3, 20), (2.55, 16), (2.35, 0), (2.55, -16), (4.3, -20))])
    return ringpts(g.buffer(-.55).buffer(.55, 8).exterior)
ct.prims[-1]['holes'] = [drop(90+72*k) for k in range(5)]+[circ(*C0, 1.02, 40)]+[circ(*on(C0, 1.95, 54+180*k), .17, 12) for k in (0, 1)]
ct.ring(C0, 6.25, 6.45, L5[1]-.02, L5[1]+.05, 'polish', .02)
ct.ring(C0, 1.02, 2.3, L5[1]-.02, 9.44, 'steel', .03)
for a in (90+36, 270, 18): flat_screw(ct, on(C0, 1.78, a), 9.44, .42)
ct.ring(C0, 1.02, 1.42, 9.42, 9.66, 'gold', .08)
tb = M.part('chrono_tube', '计时管', 'photo', C0, 0.); tb.ring(C0, .86, 1.0, 5.78, 19.0, 'steel', .03).ring(C0, .80, .9, 5.78, 6.6, 'steel', .02)      # turns with the retrograde hand
cd = M.part('chrono_drive_wheel', '计时传动齿轮', 'photo', P8, -CHRONO_RATE*NB/ND)
cd.gear(ND, mD, *L5, 0, 'steel', xy=P8, phase=phase_to(C0, NB, p120, P8, ND))
cd.prims[-1]['holes'] = windows(P8, 1.45, 6.15, 8, .34, 12., .12)+[circ(*P8, .4, 24)]
cd.ring(P8, .4, 1.1, L5[1]-.02, 9.44, 'polish', .05).arbor(7.62, 9.62, .4)
pNP = 0.
wheel(cd, P8, NP, mE, (7.62, 7.9), 0, 'steel', phase=pNP)
ck = M.part('chrono_pinion_idler', '计时小过轮', 'inferred', IC, CHRONO_RATE*NB/ND*NP/NE)
wheel(ck, IC, NE, mE, (7.62, 7.9), 5, 'gold', phase=phase_to(P8, NP, pNP, IC, NE)); ck.arbor(PZ0, 8.1, .35).ring(IC, .25, .8, 7.88, 8.05, 'polish', .03)
M.mesh('chrono_wheel', 'chrono_drive_wheel', 0, 0); M.mesh('chrono_drive_wheel', 'chrono_pinion_idler', 1, 0)

# ================================================================ (d) split coupling, 30 -> 40 -> 30; the right 8-spoke wheel stands on its arbor
p30 = 0.
sd = M.part('split_drive_wheel', '追针传动轮与右侧八辐轮', 'photo', W, SPLIT_RATE)
wheel(sd, W, 30, mC, U2, 5, 'steel', phase=p30); sd.arbor(U2[0], ZTOP, .42)
sd.prism(toothring(W, 7.05, .24, 132), *L5, windows(W, 1.95, 6.45, 8, .3, 3., .1)+[circ(*W, .4, 24)], 'steel', .02)
sd.ring(W, .4, 2.15, L5[1]-.02, 9.47, 'steel', .06)
for a in (45, 135, 225, 315): pin(sd, on(W, 1.6, a), 9.47, .24)
sd.lathe([(.4, 9.45), (1.0, 9.45), (1.0, 9.62), (.62, 9.66), (.62, ZTOP), (.4, ZTOP)], W, 'polish', 40)
sd.prism(toothring(W, 4.95, .34, 72), 8.55, 8.9, windows(W, 1.1, 4.0, 6, .5, 10., .2)+[circ(*W, .4, 24)], 'gold', .03)
pIS = phase_to(W, 30, p30, IS, 40)
si = M.part('split_idler', '追针过轮', 'inferred', IS, -SPLIT_RATE*30/40)
wheel(si, IS, 40, mC, U2, 5, 'steel', phase=pIS); si.arbor(U2[0], PZ1+.05, .35)
st = M.part('split_wheel', '追针轮（松套在追针管上）', 'inferred', C0, SPLIT_RATE)
wheel(st, C0, 30, mC, U2, 5, 'steel', bore=.80, phase=phase_to(IS, 40, pIS, C0, 30))
st = M.part('split_tube', '追针管', 'inferred', C0, 0.); st.ring(C0, .62, .78, U2[0], 19.45, 'polish', .02)
M.mesh('split_drive_wheel', 'split_idler'); M.mesh('split_idler', 'split_wheel', 0, 0)

# ---------------------------------------------------------------- ratchet star with the oversize screw, top right
mc = M.part('minute_counter', '分钟计数轮(棘齿星轮)', 'photo', MC)
mS = 4.3/8.9
mc.gear(16, mS, *HI, 0, 'steel', xy=MC, ratchet=True)
mc.disc(MC, 2.55, HI[1]-.02, 9.18, 0, 'steel', .08); flat_screw(mc, MC, 9.18, 1.95, 108, .42); mc.arbor(PZ1, HI[0]+.02, .7)

for p in list(M.parts.values()):
    if not p.id.startswith('clamp'): reg(p)
NEED = []                                                               # points where the base plate has to be
# ---------------------------------------------------------------- the gold ring with five broad scallops, under the black wheel
gr = M.part('centre_gold_ring', '中央金色齿圈', 'photo')
def inner_r(t): u = ((t-54) % 72)/72*2-1; return 7.35+.75*max(0., 1-(u/.62)**2)**.5
gr.prism(toothring(C0, 9.1, .25, 116), *HI, [[on(C0, inner_r(i*2.), i*2.) for i in range(180)]], 'gold', .03)
feet = []
for a0 in (200, 320, 80):
    for d in sorted(range(-55, 56, 4), key=abs):
        q = on(C0, 8.45, a0+d)
        if free(q, .42, PZ1+.02, HI[0]-.02) and math.dist(q, P8) > 1.: feet.append(q); break
for q in feet: gr.disc(q, .3, PZ1, HI[0]+.02, 0, 'polish', .03).disc(q, .5, PZ1, PZ1+.12, 0, 'polish', .03)
print('ring feet', len(feet))

reg(gr); NEED += feet
# ================================================================ small bridges holding the low arbors
FS = (12.6, -19.3); FS2 = (-7.6, -18.2)
def seat(p, q, r, z): jewel(p, q, z, r+.36, r)
def arm(pts, w): return LineString(smooth(pts, 8, False) if len(pts) > 2 else pts).buffer(w/2, 8)
def lowbridge(k, zh, g, z, seats, feet, src='photo'):
    g = g.difference(unary_union([Point(q).buffer(r, 8) for q, r in seats]))
    g = g.difference(taken(*z, .11, k)).union(unary_union([Point(q).buffer(r+.66).difference(Point(q).buffer(r, 8)) for q, r in seats]))
    p = M.part(k, zh, src)
    for h in pieces(g, .8): emit(p, h, *z, 'cock', .12)
    for q, r in seats: seat(p, q, r, z[1])
    for q in feet: p.disc(q, .7, PZ1, z[0]+.02, 0, 'steel', .08); flat_screw(p, q, z[1], .55); NEED.append(q)
    reg(p); return p
lowbridge('seconds_bridge', '秒轮系桥板', unary_union([arm([FS, (6, -20.0), SIX, (-3.5, -20), FS2], 2.0), arm([SIX, (1.8, -15.5), S], 1.8), Point(S).buffer(1.5), Point(SIX).buffer(1.7), Point(FS).buffer(1.4), Point(FS2).buffer(1.4)]),
          (6.40, 6.90), [(S, .42), (SIX, .5)], [FS, FS2])
for k in ('seconds_wheel', 'drive_six'): M.fits(k, 'seconds_bridge')
FL = on(L1x, 5.6, 232.)
lowbridge('left_bridge', '左侧轮系桥板', unary_union([arm([L2x, L1x, FL], 1.5), Point(L1x).buffer(1.2), Point(L2x).buffer(1.1), Point(FL).buffer(1.1)]), (8.92, 9.22), [(L1x, .4), (L2x, .35)], [FL])
for k in ('left_wheel', 'left_pinion_wheel'): M.fits(k, 'left_bridge')

# decorative arbors and posts seen standing tall in the photograph
def post_free(k, zh, q, z1, r=.42, cap=.85):
    p = M.part(k, zh, 'photo'); p.disc(q, cap, PZ1, PZ1+.2, 0, 'polish', .04).arbor(PZ1, z1-.4, r, q).ring(q, .16, r+.16, z1-.42, z1, 'polish', .05)
    reg(p); return p

# ================================================================ bridges and levers
def spline(pts, n=6, closed=True): return Polygon(smooth([p if len(p) < 3 else (p[0], p[1], 'c') for p in pts], n, closed)).buffer(0)
def outline(px):
    """closed smooth outline from photo pixels; a third element keeps that corner sharp"""
    return spline([PX(*p[:2])+tuple(p[2:]) for p in px])
def strip(px, w0, w1=None, n=8):
    """smooth arm along photo pixels, width w0 -> w1 mm, rounded ends"""
    q = smooth([PX(*p) for p in px], n, False); N = len(q)-1; w1 = w0 if w1 is None else w1; L, R = [], []
    for i, (x, y) in enumerate(q):
        a, b = q[max(i-1, 0)], q[min(i+1, N)]; dx, dy = b[0]-a[0], b[1]-a[1]; d = math.hypot(dx, dy) or 1; w = (w0+(w1-w0)*i/N)/2
        L.append((x-w*dy/d, y+w*dx/d)); R.append((x+w*dy/d, y-w*dx/d))
    return unary_union([Polygon(L+R[::-1]).buffer(0), Point(q[0]).buffer(w0/2), Point(q[-1]).buffer(w1/2)])
def saw(px, n, depth, side=1):
    """sawtooth fringe along a pixel path; side +1 = to the left of the direction of travel (in mm, y up)"""
    q = smooth([PX(*p) for p in px], 10, False); d = [0.]
    for a, b in zip(q, q[1:]): d.append(d[-1]+math.dist(a, b))
    def at(s):
        for i in range(len(q)-1):
            if d[i+1] >= s:
                f = (s-d[i])/max(d[i+1]-d[i], 1e-9); a, b = q[i], q[i+1]; t = math.atan2(b[1]-a[1], b[0]-a[0])
                return (a[0]+f*(b[0]-a[0]), a[1]+f*(b[1]-a[1])), t
        return q[-1], math.atan2(q[-1][1]-q[-2][1], q[-1][0]-q[-2][0])
    out = []
    for i in range(n):
        (a, ta), (b, tb) = at(d[-1]*i/n), at(d[-1]*(i+.92)/n); (m, tm) = at(d[-1]*(i+.68)/n)
        nx, ny = -math.sin(tm)*side, math.cos(tm)*side
        out.append(Polygon([(a[0]-nx*.25, a[1]-ny*.25), (m[0]+nx*depth, m[1]+ny*depth), (m[0]+nx*depth+.12*math.cos(tm), m[1]+ny*depth+.12*math.sin(tm)), (b[0]-nx*.25, b[1]-ny*.25)]).buffer(0))
    return unary_union(out)

def bridge(k, zh, shape, z, mat='steel', screws=(), jewels=(), pins=(), src='photo', swing=None, pivot=None, bev=.12, amin=.8, hole=.45):
    """one traced bridge / lever / spring at layer z. Whatever already stands in that height is cut out of it (with a small clearance); each surviving piece gets a column
    to the base plate. screws/jewels = photo pixels, or (px, py, r_mm). swing + pivot: a moving lever on its own post."""
    z0, z1 = z; piv = PX(*pivot) if pivot else None
    p = M.part(k, zh, src, piv)
    g = shape.intersection(Point(0, 0).buffer(35.7, 128))
    marks = [(PX(*s[:2]), s[2] if len(s) > 2 else d, t) for t, lst, d in (('s', screws, .62), ('j', jewels, .6), ('p', pins, .3)) for s in lst]
    if swing:
        p.swing = swing; lo, hi = swing
        blocked = taken(z0, z1, .12, k)
        cut = unary_union([rotate(blocked, -(lo+(hi-lo)*i/4), origin=piv) for i in range(5)])
        g = g.difference(cut)
    else: g = g.difference(taken(z0, z1, .11, k))
    g = g.buffer(-.09).buffer(.09, 6)
    if piv: g = g.difference(Point(piv).buffer(hole, 12))
    parts = pieces(g, amin)
    if piv: parts = sorted(parts, key=lambda h: h.distance(Point(piv)))[:1]
    kept = []
    for h in parts:
        if not swing:
            for cr, m in ((.34, .36), (.22, .14)):
                foot = column(h, z0, k, [m[0] for m in marks if h.distance(Point(m[0])) < .6], m, cr+.2)
                if foot: break
            if foot is None: continue
            p.disc(foot, cr, PZ1, z0+.02, 0, 'polish', .03); p.disc(foot, cr+.2, PZ1, PZ1+.12, 0, 'polish', .03); NEED.append(foot)
        emit(p, h, z0, z1, mat, bev); kept.append(h)
    if not kept: del M.parts[k]; print('  dropped', k, [round(h.area, 1) for h in parts]); return None
    body = unary_union(kept)
    for q, r, t in marks:
        h = .14 if t == 's' else .1
        if body.buffer(.15).contains(Point(q)):
            rr = r
            ex = .3 if t == 'j' else 0
            while rr > .24 and not free(q, rr+ex, z1-.04, z1+h, k): rr -= .08
            if not free(q, rr+ex, z1-.04, z1+h, k) or z1+h > 9.8: continue
            if swing and math.dist(q, piv) > .1: continue
            if t == 's': flat_screw(p, q, z1, rr)
            elif t == 'j': jewel(p, q, z1, rr)
            else: pin(p, q, z1, rr)
    reg(p)
    if swing:
        ps = M.part(k+'_pivot', zh+'轴', 'inferred'); ps.disc(piv, hole+.3, PZ1, PZ1+.14, 0, 'polish', .04).arbor(PZ1, z1+.03, hole, piv)
        flat_screw(ps, piv, z1+.03, max(.7, hole+.3)); M.fits(k+'_pivot', k); reg(ps); NEED.append(piv)
    return p
def column(h, z0, own, prefer, m, clear):
    inner = h.buffer(-m)
    if inner.is_empty: return None
    x0, y0, x1, y1 = inner.bounds; cand = []
    nx, ny = int((x1-x0)/.3)+1, int((y1-y0)/.3)+1
    for i in range(nx+1):
        for j in range(ny+1):
            q = (round(x0+(x1-x0)*i/max(nx, 1), 3), round(y0+(y1-y0)*j/max(ny, 1), 3))
            if inner.contains(Point(q)): cand.append(q)
    cand += [ringpts(c.exterior)[0] for c in getattr(inner, 'geoms', [inner]) if c.geom_type == 'Polygon']
    c = h.centroid
    cand.sort(key=lambda q: min([math.dist(q, m) for m in prefer] or [math.dist(q, (c.x, c.y))]))
    for q in cand:
        if free(q, clear, PZ1+.02, z0-.02, own) and math.hypot(*q) < 35.5: return q
    return None

# ---------------- L6: bridges over the wheels
bridge('centre_bridge', '中央齿圈C形弯桥', outline([(495,518),(508,524),(496,562),(490,605),(496,650),(514,688),(546,718),(586,731),(634,730),(668,716),(692,716),(700,730),(690,744),(644,748),(592,751),(556,743),(526,718),(496,686),(474,646),(468,602),(474,558),(486,528)]),
       L6, 'steel', screws=[(563,741,.6),(590,760,.55),(505,532,.6)], jewels=[(690,730,.72),(596,724,.55)], pins=[(559,724),(608,766)])
bridge('top_bridge', '上方宝石长桥', outline([(512,484),(526,476),(548,484),(575,490),(600,478),(622,472),(645,480),(672,486),(696,468),(710,478),(694,498),(664,507),(636,502),(606,505),(576,512),(546,505),(518,500)]),
       L6, 'steel', screws=[(526,489,.6),(690,488,.45)], jewels=[(617,488,.68)])
bridge('motion_cock', '过渡轮小夹板', unary_union([strip([(690,262),(712,305),(722,345)], 1.9, 1.5), Point(I).buffer(1.35)]), L6, 'cock', screws=[(690,262,.55)], jewels=[])
M.fits('motion_wheel', 'motion_cock')
bridge('right_wheel_cock', '右侧大轮压板', outline([(862,607),(884,600),(915,605),(948,608),(960,628),(950,652),(915,652),(886,645),(866,628)]), L6, 'steel', screws=[(930,627,.85)], pins=[(892,612),(892,644)])
bridge('left_top_cock', '左侧弯夹板', outline([(372,480),(384,462),(404,458),(425,466),(434,483),(418,488),(408,476),(394,474),(386,482),(396,496),(410,506),(408,520),(392,530),(382,545),(370,560),(352,556),(344,538),(358,520),(378,506),(380,492)]),
       L6, 'steel', screws=[(358,548,.5)], jewels=[(393,487,.6),(362,544,.62)])

cb = M.parts['centre_bridge']; _n = len(cb.prims)      # the jewel on the lower wheel's arbor, seen from the front
cb.ring(P8, .48, .76, 9.62, 9.76, 'ruby', .05).ring(P8, .76, 1.02, 9.62, 9.70, 'gold', .025); reg(cb, _n)

# ---------------- L5: at the height of the big wheels, around them
bridge('coupling_lever', '离合杆(黑轮右侧弧杆)', outline([(694,474),(712,482),(712,512),(701,545),(707,580),(721,610),(728,640),(740,658),(726,668),(708,645),(690,602),(684,548),(692,512)]),
       L5, 'steel', screws=[(702,490,.55),(718,645,.5)], pins=[(698,530)])
bridge('right_frame', '右侧大轮外框弧', outline([(745,535),(766,540),(750,558),(734,582),(727,615),(732,650),(748,678),(770,696),(760,712),(736,696),(718,668),(708,630),(710,590),(724,558)]), L5, 'steel', screws=[(722,682,.5),(750,546,.45)])
bridge('right_upper_frame', '右侧大轮上框', outline([(742,452),(790,462),(840,482),(872,510),(896,545),(905,590),(893,598),(880,560),(858,530),(826,507),(786,492),(740,478),(722,462)]), L5, 'steel', screws=[(748,462,.55),(884,532,.55)])
bridge('right_lower_frame', '右侧大轮下框弧', strip([(722,720),(760,724),(805,720),(848,708),(878,680),(898,645),(905,600),(897,545),(872,505)], 1.7, 1.45), L5, 'steel', screws=[(806,719,.5),(892,540,.55)], pins=[(760,724,.45)])
bridge('mid_right_jewel_bridge', '中右宝石小桥', outline([(840,392),(856,390),(864,408),(856,434),(864,456),(886,462),(906,464),(914,480),(910,495),(932,498),(940,514),(932,530),(912,535),(904,558),(902,594),(890,596),(884,560),(864,550),(856,534),(864,512),(852,482),(838,456),(832,428)]),
       L5, 'steel', screws=[(922,515,.62),(848,405,.45)], jewels=[(898,478,.82),(876,535,.7)])
bridge('top_right_rail', '右上外缘长板', unary_union([strip([(640,212),(690,232),(735,258),(770,285),(800,300),(840,318),(866,348),(885,390)], 1.7, 1.5), outline([(640,218),(668,222),(682,246),(660,256),(636,244)])]),
       L5, 'cock', screws=[(660,236,1.2),(745,262,.55),(866,352,.55),(884,388,.5)], pins=[(708,244)])
bridge('star_arm', '棘轮拨杆', outline([(742,298),(772,296),(784,312),(772,336),(752,358),(744,392),(746,428),(764,446),(752,458),(734,440),(728,402),(734,354),(712,342),(690,334),(694,318),(720,312)]),
       L5, 'steel', screws=[(762,322,1.15),(740,448,.5)])
bridge('star_hoop', '棘轮外圈弧杆', strip([(772,300),(815,306),(846,328),(866,362),(870,402),(860,432),(845,448)], 1.25, 1.0), L5, 'steel', screws=[(848,446,.6)], pins=[(806,305)])
bridge('top_left_cock', '左上腰形夹板', outline([(378,340),(384,318),(404,298),(430,284),(450,282),(458,297),(446,314),(430,321),(416,336),(396,345)]), L5, 'cock', screws=[(421,312,.95)], pins=[(392,328),(453,294)])
lv = bridge('start_lever', '起停长杠杆(左上大弯臂)', outline([(314,372),(380,372),(430,374),(455,362),(476,368),(478,388),(462,398),(434,408),(396,424),(352,434),(302,440),(296,480),(290,540),(276,584),(264,578),(272,530),(276,468),(270,430),(272,408),(310,414),(370,412),(416,392),(428,380),(380,398),(314,400)]),
            L5, 'steel', screws=[(458,378,.8)], swing=(-.3, .3), pivot=(458,378))
bridge('left_flat_bar', '左上扁条', outline([(318,371,1),(452,372,1),(452,398,1),(318,398,1)]), L4, 'cock', screws=[(322,385,.55),(440,385,.45)])

# ---------------- tall posts
for k, zh, q, z1 in (('front_post_1', '左上立柱', PX(311,436), 9.75), ('front_post_2', '右上立柱', PX(901,458), 9.75)):
    for d, a in [(0, 0)]+[(d*.25, a) for d in range(1, 12) for a in range(0, 360, 30)]:
        c = on(q, d, a)
        if free(c, .9, PZ1+.02, z1): post_free(k, zh, c, z1); NEED.append(c); break
    else: print('  no room', k)

# ---------------- the toothed sectors (strike racks of the photograph): on top of the lower left quarter, so they go in first
sec = unary_union([strip([(314,738),(326,772),(350,806),(386,836),(428,856),(478,868),(520,868),(556,864),(592,884),(626,900)], 1.9, 1.7),
                   saw([(316,742),(330,778),(354,810),(390,838),(432,857),(474,866)], 13, 2.25, 1),
                   strip([(556,864),(560,830),(552,790),(540,746),(532,736)], 1.5, 1.2), strip([(380,832),(410,790),(414,756),(398,744)], 1.3, .9),
                   outline([(520,850),(566,848),(600,872),(636,886),(626,906),(590,898),(552,884),(520,874)]), saw([(568,892),(600,906),(640,906),(668,894)], 9, 1.7, -1),
                   strip([(626,900),(668,894),(702,874)], 1.6, 1.1)])
bridge('sector_lever_a', '左下大齿扇杠杆', sec, L4, 'steel', screws=[(553,792,.9),(540,866,.7)], pins=[(398,744,.45)])
bridge('sector_lever_b', '第二齿扇', unary_union([strip([(352,818),(372,856),(396,894),(424,930),(450,946)], 1.5, 1.2), saw([(352,818),(372,856),(396,894),(424,930),(448,946)], 15, 1.7, 1),
       strip([(668,894),(700,850),(712,812),(690,806)], 1.2, 1.0), saw([(690,810),(678,842),(656,870),(624,888)], 9, 1.65, -1), strip([(690,810),(678,842),(656,870),(624,888)], 1.3, 1.1)]),
       L4, 'steel', screws=[(396,894,.6),(700,842,.6)])
# ---------------- gold wheels standing still under the levers, as the photograph shows them between the bridges
for k, zh, c, r, n, sp in (('deco_wheel_ul', '左上金轮', (462,352), 4.6, 66, 5), ('deco_wheel_ur', '右中金轮', (786,496), 3.9, 48, 4), ('deco_wheel_r', '右侧小金轮', (862,556), 2.8, 34, 4),
                           ('deco_wheel_low', '中下金轮', (512,798), 3.6, 44, 4)):
    q = PX(*c)
    for z in ((7.62, 7.9), (6.95, 7.06), (8.45, 8.52)):
        ring_g = Point(q).buffer(r, 32)
        if free(q, .95, PZ1+.02, z[1]+.2): break
    else: print('  no room', k); continue
    g = Polygon(toothring(q, r, .3, n), windows(q, .95, r-.85, sp, .5, 20.)).buffer(0).difference(taken(*z, .1))
    if not pieces(g, 2.): print('  no room', k); continue
    w = M.part(k, zh, 'photo'); emit(w, max(pieces(g, 2.), key=lambda h: h.area), *z, 'gold', .025)
    w.disc(q, .34, PZ1, z[1]+.12, 0, 'polish', .03).ring(q, .3, .9, z[1]-.02, z[1]+.1, 'gold', .03); jewel(w, q, z[1]+.1, .34); reg(w); NEED.append(q)

# ---------------- L4
bridge('fork_lever', '归零叉形杠杆', unary_union([strip([(262,558),(282,578),(294,620),(306,655),(318,674),(300,684)], 2.2, 1.0), strip([(290,600),(268,610),(250,640),(252,668)], 1.3, .8)]), L4, 'steel',
       screws=[(283,588,.7)], swing=(-.4, .4), pivot=(283,588))
bridge('left_s_plate', '左侧S形大夹板', outline([(300,440),(340,438),(372,452),(360,470),(372,488),(350,515),(336,545),(352,572),(390,580),(430,566),(452,540),(478,532),(490,548),(470,566),(448,590),(420,608),(410,640),(384,636),(380,606),(352,600),(322,580),(306,548),(316,505),(318,470)]),
       L4, 'cock', screws=[(318,510,.75),(452,556,.6),(400,622,.55)], jewels=[(398,598,.6)])
bridge('left_mid_lever', '左中连杆', strip([(300,474),(345,455),(392,436),(440,420),(498,410),(520,424)], 1.5, 1.0), L4, 'steel', screws=[(498,410,.55),(312,470,.5)])
bridge('left_star_bridge', '左中弯桥', outline([(440,470),(462,462),(474,484),(490,500),(516,508),(528,530),(510,544),(486,528),(464,520),(448,500)]), L4, 'steel', screws=[(516,524,.75),(456,476,.55)])
bridge('governor_frame', '左侧调速轮座', outline([(348,658),(374,648),(404,653),(424,668),(432,694),(428,720),(414,736),(400,746),(360,748),(336,736),(342,724),(368,732),(396,730),(410,716),(414,694),(404,678),(388,668),(368,668),(354,676)]),
       L4, 'steel', screws=[(381,664,.75),(414,690,.55),(420,715,.55)], pins=[(424,736)])
bridge('governor_wheel', '调速小轮', unary_union([Point(PX(370,708)).buffer(2.55).difference(Point(PX(370,708)).buffer(1.9)), Point(PX(370,708)).buffer(1.25),
       *[LineString([PX(370,708), on(PX(370,708), 2.2, a)]).buffer(.22) for a in (10, 130, 250)]]), L3, 'steel', screws=[(358,696,.28),(384,718,.28)], jewels=[(370,708,.5)], hole=.3)
bridge('governor_bar', '调速轮座横臂', strip([(262,724),(300,720),(340,718),(352,716)], 1.45, 1.1), L4, 'steel', screws=[(270,724,.55)])
bridge('lower_left_rail', '左下外缘弧板', strip([(236,640),(246,700),(266,762),(298,822),(344,880),(398,930),(440,956)], 2.0, 1.5), L4, 'cock', screws=[(248,712,.6),(300,822,.55),(356,890,.6),(432,950,.55)], pins=[(272,772,.4),(330,864,.4)])
bridge('right_cock_top', '右缘小板', outline([(900,488),(942,484),(968,504),(962,536),(940,552),(918,545),(938,526),(936,506),(906,504)]), L4, 'cock', screws=[(950,520,.75),(912,494,.5)])
bridge('right_wave_bridge', '右下波形桥板', outline([(898,685),(920,672),(946,682),(968,680),(978,700),(966,716),(972,734),(950,746),(932,738),(918,750),(896,742),(904,722),(894,706)]), L4, 'cock', screws=[(918,724,.75),(962,704,.55)], pins=[(942,688),(950,736),(904,690)])
bridge('right_c_lever', '右下C形大弯臂', outline([(826,736),(846,740),(844,758),(832,782),(846,798),(876,800),(902,797),(910,806),(900,816),(864,824),(830,818),(810,800),(808,776),(818,750)]), L5, 'steel', screws=[(903,806,.4)], pins=[(874,781,.95),(826,760,.35)])
bridge('stop_lever', '停止杠杆(丁字拨爪)', outline([(700,430),(730,426),(762,434),(792,422),(818,430),(810,452),(776,452),(760,470),(750,520),(736,546),(720,536),(728,500),(736,468),(718,456),(700,450)]), L4, 'polish', screws=[(712,441,.6),(730,534,.45)], swing=(-.3, .3), pivot=(712,441))
bridge('right_mid_plate', '右中承板', outline([(712,520),(760,505),(820,515),(862,545),(880,590),(866,600),(846,564),(806,540),(764,534),(728,546),(740,580),(724,600),(706,570)]), L4, 'cock', screws=[(724,556,.6),(862,578,.5)], jewels=[(752,520,.6),(846,665,.6)])
bridge('right_low_plate', '右下承板', outline([(742,646),(772,656),(808,662),(842,650),(866,622),(886,632),(874,668),(842,694),(800,704),(760,694),(736,672)]), L4, 'cock', screws=[(866,640,.55),(748,664,.45)], jewels=[(786,676,.62),(858,655,.55),(857,682,.45)])
bridge('lower_mid_cock', '中下小夹板', outline([(782,832),(800,820),(818,798),(832,802),(830,824),(814,850),(796,866),(782,852)]), L4, 'steel', screws=[(801,838,.7)], pins=[(824,806)])

# ---------------- L3
lv = bridge('reset_hammer', '归零锤(中下Y形大弯臂)', unary_union([strip([(538,742),(540,780),(552,822),(570,856),(598,868),(636,856),(668,830),(690,810)], 1.6, 1.7),
            strip([(552,822),(520,846),(476,862),(432,858),(398,840),(372,816)], 1.7, 1.0), strip([(548,800),(568,780),(600,772),(626,780)], 1.0, .7)]),
            L3, 'steel', screws=[(566,846,.9)], swing=(-.3, .3), pivot=(566,846))
lv = bridge('flyback_lever', '飞返长杠杆(右下长弧)', outline([(694,940),(702,952),(732,943),(766,931),(798,919),(821,920),(835,910),(856,894),(884,872),(910,844),(931,816),(937,798),(925,793),(910,814),(888,840),(862,864),(836,882),(814,892),(796,901),(764,914),(730,926),(702,934)]),
            L3, 'steel', screws=[(821,908,.75)], swing=(-.3, .3), pivot=(821,908))
bridge('outer_rail_right', '右下外缘导轨', strip([(960,640),(950,720),(922,795),(878,862),(822,920),(752,962),(680,985)], 1.5, 1.3), L4, 'cock', screws=[(944,742,.55),(860,882,.5),(752,962,.55)], pins=[(915,808,.35),(790,942,.35)])
bridge('bottom_cock_a', '下缘小夹板甲', outline([(470,946),(482,924),(506,918),(534,930),(540,944),(520,950),(506,950),(502,968),(484,970)]), L3, 'cock', screws=[(504,935,.7)], pins=[(480,940),(526,936)])
bridge('bottom_cock_b', '下缘小夹板乙', outline([(590,944),(608,950),(636,946),(652,954),(644,972),(618,982),(598,974)]), L3, 'cock', screws=[(615,962,.75)], pins=[(596,952),(640,958)])
bridge('bottom_cock_c', '下缘小夹板丙', outline([(434,950),(456,952),(490,972),(496,988),(470,990),(440,976)]), L3, 'cock', screws=[(468,970,.65)])
bridge('bottom_arc_lever', '下部长弧杆', strip([(408,862),(444,884),(486,890),(530,896),(576,918),(612,946),(660,958),(708,948)], 1.5, 1.0), L3, 'steel', screws=[(444,884,.55),(612,944,.5)])
bridge('left_low_lever', '左下勾形杆', unary_union([strip([(272,690),(300,720),(318,760),(352,800),(372,816),(412,826)], 1.4, 1.0), outline([(258,650),(286,648),(292,668),(276,676),(262,670)])]), L3, 'steel', screws=[(275,662,.55),(318,760,.45)])
bridge('left_hook', '左下羊角扣', outline([(296,812),(314,798),(336,806),(332,826),(316,838),(298,832),(312,820)]), L4, 'polish', pins=[(316,810,.45)])
bridge('mid_web', '中下叉形夹板', outline([(616,756),(650,772),(668,796),(690,802),(722,790),(742,800),(730,820),(700,826),(682,848),(660,858),(650,836),(666,818),(646,798),(622,790),(606,772)]), L4, 'steel', screws=[(668,806,.55),(718,806,.45)])
bridge('left_inner_arc', '左下内弧臂', strip([(436,628),(420,668),(442,716),(474,762),(494,810),(490,850),(466,880)], 1.55, 1.1), L4, 'steel', screws=[(440,712,.5),(490,846,.55)])
bridge('left_cross_arc', '左下交叉弧臂', strip([(522,682),(510,730),(478,772),(436,792),(396,790),(370,770)], 1.2, .9), L3, 'steel', screws=[(478,772,.45)])

# ---------------- L2: long thin rods and springs, rails
def spring(k, zh, px, z, foot, w=.38, mat='polish', swing=None):
    g = unary_union([strip(px, w), Point(PX(*foot)).buffer(1.0)])
    p = bridge(k, zh, g, z, mat, screws=[(foot[0], foot[1], .55)], bev=.06, amin=.5)
    if p and swing: pass
    return p
spring('lever_spring', '中下长簧杆', [(560,752),(590,792),(640,862),(690,940),(712,975)], L4, (712,975), .42)
spring('hammer_spring', '右下长簧杆', [(742,742),(764,790),(790,862),(814,915),(822,935)], L2, (822,935), .42)
spring('counter_jumper', '计数轮定位簧', [(776,318),(800,342),(836,352),(852,346)], L4, (852,346), .36, 'spring')
spring('rim_spring', '右缘长簧', [(968,648),(952,700),(930,752),(902,790),(886,800)], L5, (968,648), .24)
spring('low_wire', '下部细钢丝簧', [(418,888),(470,906),(530,924),(600,936),(652,938)], L4, (418,888), .22)
spring('left_wire', '左侧细钢丝簧', [(300,548),(316,590),(336,634),(350,664)], L5, (300,548), .24)
spring('star_wire', '左侧星形白钢丝', [(322,640),(318,692),(350,706),(388,686),(384,648),(400,620)], L6, (322,640), .26)
spring('start_spring', '起停簧(右侧长弧簧)', [(905,452),(938,505),(952,575),(946,650)], L2, (905,452), .4)
# lower rails that fill the depth under the wheels
bridge('deep_rail_a', '中层弧架甲', strip([(462,560),(452,620),(462,690),(500,742),(520,800),(512,850)], 1.7), L2, 'cock', screws=[(456,640,.55),(510,768,.5)])
bridge('deep_rail_b', '中层弧架乙', strip([(318,560),(360,620),(420,640),(470,600),(520,560)], 1.6), L2, 'cock', screws=[(360,620,.55)], jewels=[(470,600,.55)])
bridge('deep_rail_c', '中层弧架丙', strip([(640,740),(700,762),(760,760),(820,728),(890,700),(935,660)], 1.6), L2, 'cock', screws=[(700,762,.55),(890,700,.55)], jewels=[(756,760,.6)])
bridge('deep_rail_d', '中层弧架丁', strip([(330,330),(400,372),(470,420),(505,480),(520,540)], 2.0), L3, 'cock', screws=[(400,372,.6),(505,480,.55)])
bridge('deep_rail_e', '中层弧架戊', strip([(668,228),(690,300),(712,372),(706,450),(690,500)], 1.8), L3, 'cock', screws=[(690,300,.6),(708,420,.5)], jewels=[(700,470,.55)])
bridge('deep_rail_f', '中层弧架己', strip([(820,300),(866,378),(900,430),(934,452),(962,540)], 1.8), L3, 'cock', screws=[(866,378,.6),(934,452,.55)])
bridge('deep_rail_g', '中层弧架庚', strip([(640,880),(700,890),(760,866),(820,835),(880,790),(930,728)], 1.4), L2, 'steel', screws=[(760,866,.5),(880,790,.5)])

# ---------------- arbors with rubies scattered between the levers
nj = 0
for c in [(300,372),(315,463),(362,470),(775,447),(808,462),(880,540),(766,700),(905,470),(600,800),(628,838),(738,640),(852,700),(478,640),(455,700),(760,520),(540,480),(668,560),(350,612)]:
    q = PX(*c)
    for z1 in (9.45, 8.3, 7.5, 6.8):
        if free(q, .8, PZ1+.02, z1+.2):
            nj += 1; p = M.part(f'jewel_post_{nj:02d}', '宝石轴承柱', 'photo'); p.disc(q, .28, PZ1, z1-.04, 0, 'polish', .03); jewel(p, q, z1, .48); reg(p); NEED.append(q); break

# ================================================================ base plate: a narrow skeleton
plate = M.part('chrono_plate', '计时机构镂空夹板', 'inferred')
bore = [(C0, .80), (HR, .5), (SIX, .5), (I, .42), (S, .42), (W, .42), (IS, .35), (CW, .4), (L1x, .4), (L2x, .35), (IDL, .35), (IC, .35)]
def rib(pts, w=2.0): return arm(pts, w)
body = [rib([C_FEET[0], (-21, 23), CW, (2, 31.5), (15, 28.5), C_FEET[1]], 2.6), rib([C_FEET[1], (31, 2), C_FEET[2]], 2.4), rib([C_FEET[2], (14, -25.5), SIX], 2.4),
        rib([C_FEET[0], (-30, 4), C_FEET[3]], 2.4), rib([C0, IS, W, C_FEET[1]], 2.4), rib([W, C_FEET[2]], 2.2), rib([C0, IDL, L1x, C_FEET[3]], 2.2), rib([L1x, L2x, C_FEET[0]], 2.0),
        rib([C0, S, SIX], 2.4), rib([S, IC, W], 2.0), rib([C0, HR, CW], 2.2), rib([HR, I, MC, C_FEET[1]], 2.0),
        Point(C0).buffer(3.2), *[Point(q).buffer(r+1.0) for q, r in bore], *[Point(q).buffer(2.1) for q in C_FEET]]
base = unary_union(body)
ctr = Point(0, 0)
for p in clamp.values():
    for q in p.prims:
        if q['z0'] < 5.9 and Polygon(q['ext']).area > 6:
            g = Polygon(q['ext'], q['holes']).buffer(0); c = g.representative_point(); NEED.append((c.x, c.y))
for q in NEED:
    if not base.buffer(-.6).contains(Point(q)):
        a = nearest_points(base, Point(q))[0]; base = unary_union([base, rib([q, (a.x, a.y)], .8), Point(q).buffer(.75)])
    else: base = unary_union([base, Point(q).buffer(.6)])
shape = base.buffer(.7, 8).buffer(-.7, 8).intersection(Point(0, 0).buffer(36.0, 96))
shape = shape.difference(unary_union([Point(q).buffer(1.55, 24) for q in D_FEET]+[Point(q).buffer(r, 8) for q, r in bore]))
for g in pieces(shape, 1.0): emit(plate, g, PZ0, PZ1, 'well', .14, .08)
for q, r in bore:
    if q not in (C0, W): jewel(plate, q, PZ1-.02, r+.36, r)
for k in ('motion_wheel', 'drive_hour', 'drive_six', 'seconds_wheel', 'chrono_idler', 'split_idler', 'top_idle_wheel', 'split_drive_wheel', 'left_wheel', 'left_pinion_wheel', 'chrono_pinion_idler', 'minute_counter'): M.fits(k, 'chrono_plate')
M.fits('motion_wheel', 'motion_cock')

# ---------------------------------------------------------------- pillars and rim screws
nsc = [0]
def screw(q, z, r, host, depth=.5, also=()):
    nsc[0] += 1; k = f'screw_{nsc[0]:02d}'; p = M.part(k, '螺丝', 'photo'); p.screw(q, z, r, 1, (nsc[0]*47) % 180, depth)
    for h in (host,)+tuple(also): M.fits(k, h)
    return p
for i, q in enumerate(C_FEET):
    k = f'pillar_{i+1}'; p = M.part(k, '夹板支柱', 'inferred')
    p.lathe([(.01, 0), (1.15, 0), (1.15, .35), (.85, .65), (.8, 4.3), (.95, 4.55), (1.1, 4.65), (1.1, PZ0), (.01, PZ0)], q, 'polish', 32)
    screw(q, PZ1, .95, 'chrono_plate', depth=.9, also=(k,))
for q in ((-21, 23), (-13, 29), (2, 31.5), (15, 28.5), (31, 2), (14, -25.5), (-30, 4), (1.5, -16), (22, -13)):
    if shape.buffer(-.85).contains(Point(q)) and free(q, .8, PZ1+.02, PZ1+.45): screw(q, PZ1, .75, 'chrono_plate', depth=.45)

own = [dict(id=p.id, zh=p.zh, src=p.src, axis=p.axis, rate=p.rate, group=p.group, swing=getattr(p, 'swing', None), prims=p.prims, teeth=p.teeth) for p in M.parts.values() if not p.id.startswith('clamp')]
rnd = lambda o: round(o, 6) if isinstance(o, float) else [rnd(v) for v in o] if isinstance(o, (list, tuple)) else {k: rnd(v) for k, v in o.items()} if isinstance(o, dict) else o
json.dump(rnd(dict(parts=own, meshes=M.meshes, touch=sorted(sorted(f) for f in M.touch if not all(i.startswith('clamp') for i in f)))), open(os.path.join(H, 'parts.json'), 'w'), ensure_ascii=False, separators=(',', ':'))
from shapely.geometry import Polygon as _P
for k in ('sector_lever_a', 'sector_lever_b'): print(k, [round(_P(q['ext']).area) for q in M.parts[k].prims if len(q['ext']) > 60])
print('parts', len(M.parts), 'I', I, 'S', S, 'CW', CW, 'L1', L1x, 'L2', L2x, 'IDL', IDL, 'IC', IC, 'IS', IS, 'mD', mD)
