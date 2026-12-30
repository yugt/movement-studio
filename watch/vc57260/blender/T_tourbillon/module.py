"""Armillary (three-axis) tourbillon. Outer cage turns about the watch axis, middle cage about x inside it, inner cage about y inside that; balance beats in the inner cage.
Outlines from photos; axis layout, inner radii and all rates but the balance frequency are inferred. Back of the watch = -z (the side the tourbillon is seen from).
Radial shells about the centre C0: balance <= 6.83, inner cage 6.86..7.1, middle 7.25..8.15, outer 8.25..9.3, gold ring from 9.7, bridge outside all of them.
Prims flagged proxy=True are only for check.py (it ignores rot/at); the real geometry of static rotated solids is in part.revs, which only the mesher reads."""
from kit import *
import importlib.util, os
_s = importlib.util.spec_from_file_location('t_spring', os.path.join(os.path.dirname(os.path.abspath(__file__)), 'spring.py')); SPRING = importlib.util.module_from_spec(_s); _s.loader.exec_module(SPRING)
M = Module('T'); ZC = -7.95; C0 = (*TB, ZC); X, Y = TB
PHI, TH = 16., 14.                       # rest tilt of the middle and inner cages
A0 = 225.                                # rest azimuth of the outer cage: side gear front-right in the three-quarter view from the back
OUTER = [(C0, 'z', A0, CAGE_RATE)]; MID = OUTER+[((0,0,0), 'x', PHI, 8.)]; INN = MID+[((0,0,0), 'y', TH, -10.)]
cs = lambda d: (math.cos(math.radians(d)), math.sin(math.radians(d)))
def pol(r, a, w=0.): c, s = cs(a); return (r*c-w*s, r*s+w*c)          # radius r at azimuth a, offset w sideways
def turned(pts, a): c, s = cs(a); return [(x*c-y*s, x*s+y*c) for x, y in pts]
def add(p, rot=(), at=None, own=False):
    q = p.prims[-1]; q['rot'] = list(rot); q['at'] = at; q['own'] = own; return p
def nest(id, zh, src, chain, r): p = M.part(id, zh, src); p.chain = chain; p.ball = (TB, ZC, r); return p
def ring_proxy(p, r0, r1, z0, z1):
    """swept annulus (about the cage's z axis) of a side part, for check.py only"""
    p.disc((0,0), r1, z0, z1, r0); p.prims[-1].update(own=True, proxy=True)
def arc(p, r0, r1, a0, a1, w, rot, mat='polish', bev=.09, at=None, n=48):
    """circular arc band in the local xy plane, extruded w; rot puts it in space"""
    n = min(n, max(8, int((a1-a0)/5)+1))
    p.prism(circ(0, 0, r1, n, a0, a1)+circ(0, 0, r0, n, a0, a1)[::-1], -w/2, w/2, (), mat, bev); return add(p, rot, at)
def band(pts, t):
    """outline of a strip of width t along a polyline (mitred corners)"""
    N = []
    for a, b in zip(pts, pts[1:]): L = math.dist(a, b); N.append(((a[1]-b[1])/L, (b[0]-a[0])/L))
    left, right = [], []
    for i, p in enumerate(pts):
        a, b = N[max(0, i-1)], N[min(i, len(N)-1)]; m = (a[0]+b[0], a[1]+b[1]); k = (m[0]**2+m[1]**2)/2
        left.append((p[0]+t/2*m[0]/k, p[1]+t/2*m[1]/k)); right.append((p[0]-t/2*m[0]/k, p[1]-t/2*m[1]/k))
    return left+right[::-1]
def screw_at(p, r, rot, at, mat='polish'):
    """small slotted head whose axis is the local z of a rotated frame: two half discs with a slot between them"""
    t = math.degrees(math.asin(.14))
    for o in (0, 180): p.prism(circ(0, 0, r, 16, 30+t+o, 210-t+o), 0, r*.55, (), mat, .025); add(p, rot, at)
    p.prism(circ(0, 0, r*.96, 24), -.08, r*.2, (), mat, .02); add(p, rot, at)
def lyre(p, z, r):
    """gold shock spring over a jewel: three leaf arcs"""
    for a in (90, 210, 330): p.tube([(*pol(r*(1-.45*math.sin(math.pi*i/8)), a-52+104*i/8), z) for i in range(9)], .065, 'gold')
# ================================================================ fixed: gold ring with crown teeth, front spider
b = M.part('base_ring', '金色底圈', 'photo')
DRV = math.degrees(math.atan2(AX['drive'][1]-Y, AX['drive'][0]-X)); GAP = 28.; OPEN = (DRV+GAP, DRV-GAP+360)    # opening toward the driver wheel
def static_rot(p, rot, at):
    """move the last prim to revs: a rotated solid of a static part is mesh only"""
    add(p, rot, at); p.revs.append(p.prims.pop())
def sector(r0, r1, a0, a1, z0, z1, mat='gold', bev=.08):
    n = max(3, int((a1-a0)/5)+1); b.prism(circ(*TB, r1, n, a0, a1)+circ(*TB, r0, n, a0, a1)[::-1], z0, z1, (), mat, bev)
b.lathe([(9.75,-2.35),(9.95,-2.45),(11.2,-2.45),(11.42,-2.25),(11.42,1.05),(11.2,1.3),(10.0,1.3),(9.8,1.1),(9.8,.2),(9.75,0)], TB, 'gold', 144)
sector(10.72, 11.42, *OPEN, -4.55, -3.78); sector(10.72, 11.42, *OPEN, -3.02, -2.4); sector(10.72, 11.12, *OPEN, -3.85, -2.95, 'gold', .02)    # lip, sill, slot floor
a, k = OPEN[0], 0
while a < OPEN[1]-3:                                                  # oblong slots: the lands between them
    w_ = min(7.5, OPEN[1]-a); sector(10.9, 11.42, a, a+w_, -3.85, -2.95, 'gold', .06)
    if k % 3 == 1:                                                    # screws in every third land
        am = a+w_/2; t = math.degrees(math.asin(.14))
        for o_ in (0, 180): b.prism(circ(0, 0, .34, 16, 30+t+o_, 210-t+o_), 0, .14, (), 'polish', .025); static_rot(b, [("y", 90), ("z", am)], (X+11.34*cs(am)[0], Y+11.34*cs(am)[1], -3.4))
        b.prism(circ(0, 0, .33, 24), -.1, .06, (), 'polish', .02); static_rot(b, [('y', 90), ('z', am)], (X+11.34*cs(am)[0], Y+11.34*cs(am)[1], -3.4))
    a += 17.5; k += 1
cr = M.part('crown_ring', '冠齿圈（盖在笼架齿轮上）', 'photo')              # a part of its own: it can only go on after the cage gear is in
n = int((OPEN[1]-OPEN[0])/4); cr.prism(circ(*TB, 10.72, n, *OPEN)+circ(*TB, 9.72, n, *OPEN)[::-1], -4.2, -3.8, (), 'gold', .05)
M.fits('crown_ring', 'base_ring')
for k in range(150):
    a = 2.4*k
    if any(OPEN[0]+.8 < v < OPEN[1]-.8 for v in (a, a+360)):
        cr.prism([(X+x, Y+y) for x, y in (pol(9.82, a, -.075), pol(10.55, a, -.085), pol(10.55, a, .085), pol(9.82, a, .075))], -4.56, -4.18, (), 'gold', .035)
for a in (40, 100, 250, 320): b.screw((X+11.07*cs(a)[0], Y+11.07*cs(a)[1]), -4.55, .33, -1, a, .5)
for am in range(int(OPEN[0])+14, int(OPEN[1])-8, 35):                     # round spotfaces with screws in the plain lower band
    b.prism(circ(0, 0, .55, 24), -.1, .06, (), 'gold', .03); static_rot(b, [('y', 90), ('z', am)], (X+11.38*cs(am)[0], Y+11.38*cs(am)[1], -.75))
    for o_ in (0, 180): b.prism(circ(0, 0, .3, 16, 38+o_, 202+o_), 0, .1, (), 'polish', .02); static_rot(b, [('y', 90), ('z', am)], (X+11.36*cs(am)[0], Y+11.36*cs(am)[1], -.75))
b.prism(circ(*TB, 1.5, 48), .84, 1.35, [circ(*TB, .62, 24)], 'gold')
for a in (90, 210, 330): b.prism([(X+x, Y+y) for x, y in (pol(1.35, a, -.55), pol(9.95, a, -.8), pol(9.95, a, .8), pol(1.35, a, .55))], .84, 1.3, (), 'gold')
b.ring(TB, .24, .62, .84, 1.3, 'ruby', .03)
# ================================================================ fixed: bridge (C-shaped column at +x, two folded arms to the top jewel)
g = M.part('bridge', '陀飞轮桥板', 'photo')
W = lambda pts: [(X+x, Y+y) for x, y in pts]
def csec(r0, r1, a0, a1, z0, z1, mat='cock', bev=.12): g.prism(W(circ(0, 0, r1, 12, a0, a1)+circ(0, 0, r0, 12, a0, a1)[::-1]), z0, z1, (), mat, bev)
csec(10.9, 13.3, -25, 25, -11.4, -9.65, 'cock', .28)                                                              # foot
for s in (1, -1):
    q = (X+12.55*cs(s*16)[0], Y+12.55*cs(s*16)[1]); g.disc(q, 1.3, -11.42, -9.66, 0, 'cock', .2); g.disc(q, 1.0, -12.35, -11.4, 0, 'polish', .2)     # screw bosses
    g.screw(q, -12.35, .78, -1, 25*s, .9)
csec(10.35, 11.43, -27, 27, -12.0, -11.3, 'polish', .16); csec(10.35, 11.43, -27, 27, -13.9, -13.15, 'polish', .16)    # the two jaws of the C
for s in (1, -1): csec(10.75, 11.43, *sorted((s*16, s*27)), -13.2, -11.9, 'cock', .1)
csec(11.0, 11.4, -16, 16, -12.75, -12.35, 'cock', .08)
def arm(prof, az, w, t, mat='polish', bev=.13):
    """a flat bar following the profile [(rho, z)] in the vertical half-plane at azimuth az"""
    g.prism(band(prof, t), -w/2, w/2, (), mat, bev); static_rot(g, [('x', 90), ('z', az)], (X, Y, 0))
    for (r0, z0), (r1, z1) in zip(prof, prof[1:]):
        for i in range(10):                                            # stair proxies for check.py
            p, q = [(r0+(r1-r0)*u, z0+(z1-z0)*u) for u in (i/10, (i+1)/10)]
            g.prism(W([pol(p[0], az, -w/2), pol(q[0], az, -w/2), pol(q[0], az, w/2), pol(p[0], az, w/2)]), min(p[1], q[1])-t*.4, max(p[1], q[1])+t*.4, (), mat, 0)
            g.prims[-1]['proxy'] = True
for s in (1, -1):
    arm([(10.95,-12.9), (11.0,-14.0), (8.9,-16.25), (5.4,-17.26), (1.15,-17.26)], s*21, .9, .82)
    arm([(11.15,-13.6), (11.3,-15.1), (8.9,-16.25)], s*13, .55, .5, 'steel', .08)                  # short brace under the fold
    g.screw((X+9.0*cs(s*21)[0], Y+9.0*cs(s*21)[1]), -16.62, .36, -1, 40*s, .5)
g.prism(circ(*TB, 1.6, 48), -17.55, -16.98, [circ(*TB, .84, 32)], 'polish', .2); g.ring(TB, .6, .86, -17.68, -17.0, 'gold', .08); g.ring(TB, .215, .62, -17.6, -17.02, 'ruby', .14)
M.fits('base_ring', 'bridge')
# ================================================================ outer cage: two pairs of broad ribs with swallow-tail ends, on the 68-tooth ring
o = M.part('cage_outer', '外笼（一分钟一圈）', 'photo'); o.axis, o.rate, o.chain, o.ball = TB, CAGE_RATE, OUTER, (TB, ZC, 9.1)
z0, z1 = DRIVE_Z[0]-ZC, DRIVE_Z[1]-ZC
loc = Part('tmp', '', 'photo', (0,0)); loc.gear(CAGE_TEETH, DRIVE_M, z0, z1, 0, 'gold', bore=8.9)
loc.prims[0]['ext'] = turned(loc.prims[0]['ext'], -A0); loc.prims[0]['holes'] = [turned(h, -A0) for h in loc.prims[0]['holes']]     # same teeth in the world
for a in (70, 110, 250, 290): loc.prism([pol(6.85, a, -.45), pol(9.0, a, -.6), pol(9.0, a, .6), pol(6.85, a, .45)], z0+.1, z1-.1, (), 'gold', .08)
loc.disc((0,0), .2, 8.6, 9.2, 0, 'polish', .02)
for q in loc.prims: q['own'] = True
o.prims += loc.prims; o.teeth.append(dict(xy=TB, teeth=CAGE_TEETH, m=DRIVE_M, z0=DRIVE_Z[0], z1=DRIVE_Z[1], internal=False))
for pair in (90, 270):
    for s in (-1, 1):
        arc(o, 8.27, 8.82, -85, 85, .95, [('x', 90), ('z', pair+s*20)], 'polish', .2, n=40)
    # swallow-tail plate across the pair, tangent to the sphere (seen from the back it closes the Maltese cross arm)
    lat = 40.; rot = [('x', 90+lat), ('z', pair+90)]; c, sn = cs(pair); cl, sl = cs(lat); at = (8.55*cl*c, 8.55*cl*sn, -8.55*sl)
    o.prism([(-2.95,1.75), (-1.15,1.05), (0,.35), (1.15,1.05), (2.95,1.75), (2.45,.2), (1.95,-1.25), (-1.95,-1.25), (-2.45,.2)], -.18, .24,
            [[(-1.7,.75), (-.55,.02), (-.35,-.75), (-1.5,-.75)], [(.55,.02), (1.7,.75), (1.5,-.75), (.35,-.75)]], 'polish', .15); add(o, rot, at)
    for s in (-1, 1): o.prism(circ(s*2.1, -.45, .26, 20), .2, .38, (), 'steel', .03); add(o, rot, at)
    arc(o, 8.3, 8.75, pair-20, pair+20, .5, [], 'steel', .1)          # equatorial tie under the plate
# struts from the ribs to the two side bearings (the side gear and its bridge sit at +x)
for sx in (1, -1):
    for sy in (1, -1):
        o.prism(band(smooth([(sx*2.95, sy*8.1), (sx*5.4, sy*7.35), (sx*7.4, sy*6.15), (sx*8.55, sy*4.75), (sx*8.68, sy*3.45)], 5, closed=False), .52), -.64, .64, (), 'silver', .17); add(o)
CB = [('y', -90)]                                                      # local (x, y, z) -> (-z, y, x): counter-bearing plate in the plane x = const at -x
for a in (90, 270):
    o.prism(turned([(.7,-.45), (3.9,-1.05), (3.9,1.05), (.7,.45)], a), 8.36, 8.7, [turned([(1.4,-.14), (3.0,-.5), (3.0,.5), (1.4,.14)], a)], 'polish', .1); add(o, CB)
    screw_at(o, .42, CB, (-8.7, pol(3.45, a)[1], 0))
o.disc((0,0), 1.1, 8.33, 8.75, .42, 'polish', .12); add(o, CB); o.ring((0,0), .66, .92, 8.6, 8.85, 'gold', .08); add(o, CB); o.ring((0,0), .165, .45, 8.38, 8.82, 'ruby', .08); add(o, CB)
o.prism(turned([(1.0,-.5), (2.3,-.9), (2.3,.9), (1.0,.5)], 180), 8.36, 8.72, (), 'gold', .12); add(o, CB)     # poise weight
o.disc((0,0), 1.2, -8.8, -8.28, 0, 'polish', .14); o.ring((0,0), .45, .8, -8.86, -8.7, 'gold', .04); o.disc((0,0), .2, -9.45, -8.7, 0, 'polish', .02)   # top hub and pivot
o.disc((0,0), 1.0, 8.25, 8.7, 0, 'polish', .12)
M.fits('cage_outer', 'base_ring'); M.fits('cage_outer', 'bridge')
# ---------------------------------------------------------------- upright side gear (crown teeth), its openwork bridge; both ride on the outer cage
SX = [('y', 90)]                                                       # local (x, y, z) -> (z, y, -x): plane x = const, local x points to the back
def side(id, zh, r=.05): p = M.part(id, zh, 'photo'); p.axis, p.rate, p.chain, p.ball = TB, CAGE_RATE, OUTER, (TB, ZC, r); return p
sg = side('side_gear', '侧立齿圈（72 齿冠齿）')
loc = Part('tmp', '', 'photo', (0,0)); loc.gear(72, .115, 7.98, 8.28, 0, 'polish', bore=3.45); sg.prims += loc.prims; add(sg, SX)
PSI0 = math.degrees(math.atan2(math.sin(math.radians(PHI)), math.cos(math.radians(PHI))))    # angle (in the gear's local frame) of the pinion contact at rest
for k in range(72):
    a = PSI0+5*k
    sg.prism([pol(3.78, a, -.07), pol(4.2, a, -.085), pol(4.2, a, .085), pol(3.78, a, .07)], 7.68, 8.02, (), 'polish', .03); add(sg, SX)
for a in (90, 270, 0): sg.disc(pol(3.55, a), .3, 8.2, 8.42, 0, 'steel', .05); add(sg, SX)
ring_proxy(sg, 7.7, 9.25, -4.25, 4.25)
br = side('side_bridge', '侧齿圈镂空小桥（带避震宝石）')
for a in (0, 90, 270):
    br.prism(turned([(.7,-.55), (3.8,-1.38), (3.2,0), (3.8,1.38), (.7,.55)], a), 8.38, 8.72, [turned([(1.65,-.13), (2.9,-.6), (2.55,0), (2.9,.6), (1.65,.13)], a)], 'silver', .11); add(br, SX)
    screw_at(br, .36, SX, (8.72, pol(3.25, a)[1], -pol(3.25, a)[0]))
br.disc((0,0), 1.08, 8.36, 8.78, .42, 'polish', .13); add(br, SX); br.ring((0,0), .66, .92, 8.62, 8.9, 'gold', .09); add(br, SX)
br.ring((0,0), .165, .45, 8.38, 8.86, 'ruby', .09); add(br, SX)
for a in (30, 150, 270):                                               # three gold leaves of the shock spring
    br.tube([(8.93, *pol(.62-.36*math.sin(math.pi*i/10), a-55+110*i/10)) for i in range(11)], .075, 'gold')
screw_at(br, .34, SX, (8.72, pol(1.65, 180)[1], -pol(1.65, 180)[0]))
br.prism(turned([(.6,-.55), (2.1,-.42), (2.1,.42), (.6,.55)], 180), 8.4, 8.7, (), 'silver', .11); add(br, SX)
ring_proxy(br, 8.3, 9.4, -4.0, 4.0)
M.fits('side_gear', 'cage_outer'); M.fits('side_bridge', 'cage_outer'); M.fits('side_bridge', 'side_gear')
# ================================================================ middle cage: broad openwork ring + front half ring, turns about x
m = nest('cage_middle', '中笼', 'inferred', MID, 8.2)
def slot(r0, r1, a0, a1): return circ(0, 0, r1, 7, a0, a1)+circ(0, 0, r0, 7, a0, a1)[::-1]
for c in (0, 180):
    m.prism(circ(0, 0, 8.1, 40, c-84.5, c+84.5)+circ(0, 0, 7.27, 40, c-84.5, c+84.5)[::-1], -.34, .34,
            [slot(7.52, 7.84, c+a0, c+a1) for a0, a1 in ((-70,-46), (-36,-13), (13,36), (46,70))], 'polish', .13)
    add(m)
    m.prism(turned([(7.3,-1.5), (8.02,-1.15), (8.02,1.15), (7.3,1.5), (7.55,0)], c), -.3, .3, (), 'silver', .1); add(m)    # swallow-tail widening at the x bearings
arc(m, 7.55, 8.05, 2, 178, .85, [('x', 90)], 'polish', .18, n=64)
for s in (1, -1):
    m.disc((0,0), .85, 7.3, 8.05, .36, 'polish', .1); add(m, [('x', 90*s)]); m.ring((0,0), .16, .36, 7.34, 8.0, 'ruby', .06); add(m, [('x', 90*s)])
    m.disc((0,0), .72, 7.6, 8.15, 0, 'polish', .12); add(m, [('y', 90*s)]); m.disc((0,0), .155, 8.0, 8.6, 0, 'polish', .02); add(m, [('y', 90*s)])
    for a in (40, -40): screw_at(m, .28, [('x', 180)], (s*7.7*cs(a)[0], 7.7*cs(a)[1], -.34))
# pinion cock: post beside the pinion, then a plate behind it
PX, PZ = 7.02, -4.15
m.prism(band([(7.75, -.2), (7.4, -2.8), (7.05, -4.75)], .42), -.22, .22, (), 'polish', .08); add(m, [('x', 90)], (0, 1.42, 0))
m.prism([(PX-.4,-.4), (PX+.28,-.4), (PX+.3,1.6), (PX-.32,1.6)], -4.91, -4.61, (), 'silver', .09); add(m)
m.disc((PX, 0), .42, -5.01, -4.89, 0, 'ruby', .04); add(m); m.disc((PX, 0), .2, -4.65, -3.9, 0, 'polish', .02); add(m)
sp = M.part('side_pinion', '侧齿圈小钢轮（16 齿）', 'photo'); sp.chain = MID+[((PX, 0, PZ), 'z', 0., -36.)]; sp.ball = (TB, ZC, .05)
loc = Part('tmp', '', 'photo', (0,0)); loc.gear(16, .115, -.16, .16, 4, 'steel', hub=.34, rim=.82, phase=.5); sp.prims += loc.prims
sp.disc((0,0), .2, -.3, .16, 0, 'polish', .04); sp.disc((0,0), .09, -.55, .3, 0, 'polish', .02)
ring_proxy(sp, 7.2, 8.9, -4.6, 4.6)
M.fits('side_pinion', 'cage_middle'); M.fits('side_pinion', 'side_gear')
# ================================================================ inner cage: two Maltese bridges joined by semicircular pillars, turns about y
ZT, ZB = (-5.15, -4.8), (4.8, 5.15)
i = nest('cage_inner', '内笼', 'photo', INN, 7.15)
it = nest('cage_inner_top', '内笼上夹板（马耳他十字）', 'photo', INN, 7.15)
def maltese(p, z0, z1, mat):
    for a in (90, 270):                                                # trapezoid openwork arm with a swallow-tail notch
        out = [(1.0,-.9), (4.68,-1.68), (4.82,-1.0), (4.05,0), (4.82,1.0), (4.68,1.68), (1.0,.9)]
        holes = [[(1.95,-.62), (3.85,-1.18), (3.45,-.14), (1.95,-.14)], [(1.95,.14), (3.45,.14), (3.85,1.18), (1.95,.62)]]
        p.prism(turned(out, a), z0, z1, [turned(h, a) for h in holes], mat, .12)
for a in (90, 270):
    for p, lo, hi in ((it, -47, 2), (i, -2, 47)): arc(p, 6.86, 7.1, lo, hi, 1.15, [('x', 90), ('z', a)], 'polish', .09, n=32)
    for p, s, (u, v) in ((it, -1, ZT), (i, 1, ZB)):                     # joint feet of the pillars, with screws
        p.prism(turned([(4.2,-1.0), (4.95,-.6), (4.95,.6), (4.2,1.0)], a), u+.02, v-.02, (), 'polish', .08)
        p.screw(pol(4.42, a), u if s < 0 else v, .3, s, a+40, .25)
maltese(it, *ZT, 'silver'); maltese(i, *ZB, 'silver')
it.disc((0,0), 2.3, -5.2, -4.8, .42, 'silver', .14); it.ring((0,0), 1.0, 1.5, -5.3, -5.16, 'polish', .06); it.ring((0,0), .62, .94, -5.42, -5.16, 'gold', .09)
it.ring((0,0), .13, .42, -5.36, -4.86, 'ruby', .08); lyre(it, -5.46, .66)
for a in (55, 125, 270): it.screw(pol(1.85, a), -5.18, .27, -1, a, .2)
for a in (20, 160): it.ring(pol(1.85, a), .1, .24, -5.27, -5.16, 'polish', .03)
i.disc((0,0), 1.6, 4.76, 5.18, .42, 'silver', .14); i.ring((0,0), .44, .75, 5.14, 5.3, 'gold', .06); i.ring((0,0), .13, .42, 4.86, 5.34, 'ruby', .08)
for a in (20, 160, 270): i.screw(pol(1.2, a), 5.18, .24, 1, a, .2)
for s in (1, -1):                                                       # pivots on the y axis
    i.disc((0,0), .44, 6.98, 7.16, 0, 'polish', .06); add(i, [('x', 90*s)]); i.disc((0,0), .145, 7.12, 7.9, 0, 'polish', .02); add(i, [('x', 90*s)])
# escapement cock: a bar from the -y pillar over the escape wheel and fork
i.prism(band([(0, -6.95), (0, -4.3), (.25, -2.2)], .52), -1.0, -.68, (), 'cock', .09); i.disc((0, -4.3), .48, -1.06, -.66, 0, 'polish', .08); i.disc((0, -4.3), .3, -1.14, -1.0, 0, 'ruby', .04)
i.screw((0, -5.75), -1.0, .26, -1, 60, .2)
M.fits('cage_inner', 'cage_middle'); M.fits('cage_inner_top', 'cage_inner')
# ---------------------------------------------------------------- escapement: in the -y arm, seen through its window
ES, WXY = 1.15, (0., -4.3)
def esc(pts): return [(ES*x, ES*y) for x, y in turned(pts, -40.6)]
w = nest('escape_wheel', '擒纵轮', 'inferred', INN+[((*WXY, 0), 'z', 0., -60.)], 7.0)
w.gear(15, .19*ES, -.12, .06, 4, 'steel', ratchet=True, xy=(0,0)); w.teeth.pop(); w.disc((0,0), .13, -.62, .5, 0, 'polish', .02)
c_, s_ = cs(-40.6); FP = (WXY[0]+ES*(-1.5*c_-1.75*s_), WXY[1]+ES*(-1.5*s_+1.75*c_), 0.)   # same wheel/fork geometry as before, turned and scaled
f = nest('pallet_fork', '擒纵叉', 'inferred', INN+[(FP, 'z', 0., 0.)], 7.0)
f.prism(esc([(-0.899, -1.175), (-0.253, -0.153), (-0.241, -0.11), (-0.26, -0.004), (-0.254, 0.054), (-0.214, 0.147), (-0.141, 0.218), (-0.047, 0.255), (0.047, 0.255), (0.103, 0.238), (0.194, 0.179), (0.235, 0.172), (1.403, 0.278), (1.456, 0.263), (1.487, 0.228), (1.492, 0.16), (1.435, 0.103), (0.272, -0.104), (0.087, -0.25), (-0.373, -1.632), (-0.42, -1.688), (-0.465, -1.698), (-0.509, -1.683), (-0.54, -1.649), (-0.549, -1.603), (-0.406, -1.017), (-0.417, -0.954), (-0.47, -0.919), (-0.533, -0.934), (-0.755, -1.226), (-0.794, -1.255), (-0.846, -1.255), (-0.886, -1.224)]), .08, .23, (), 'polish', .03)
f.disc((0,0), .12, -.62, .45, 0, 'polish', .02)
for q in ([(-0.056, -1.744), (-0.122, -1.867), (-0.493, -1.67), (-0.427, -1.547)], [(1.381, -0.237), (1.244, -0.206), (1.339, 0.204), (1.475, 0.172)]): f.prism(esc(q), -.07, .15, (), 'ruby', .02)
u_ = math.degrees(math.atan2(-FP[1], -FP[0]))                           # the fork's tail points at the balance staff
f.prism([pol(.15, u_, -.11), pol(.85, u_, -.09), pol(1.12, u_, -.2), pol(1.14, u_, -.07), pol(.98, u_), pol(1.14, u_, .07), pol(1.12, u_, .2), pol(.85, u_, .09), pol(.15, u_, .11)], .1, .22, (), 'polish', .03)
# ================================================================ balance (gold, 8 spokes, 8 slotted screws) + spherical hairspring; 2.5 Hz is published
BAL = INN+[((0,0,0), 'z', 25., 0.)]
u = nest('balance', '金色摆轮（18000 次/时）', 'photo', BAL, 6.85); u.ring((0,0), 5.56, 6.3, .55, 1.28, 'gold', .13)
for k in range(8):
    a = 45*k; u.prism([pol(.55, a, -.21), pol(5.8, a, -.14), pol(5.8, a, .14), pol(.55, a, .21)], .78, 1.06, (), 'gold', .08)
    a += 22.5; t = math.degrees(math.asin(.16)); R_ = [('y', 90), ('z', a)]
    u.disc((0,0), .22, 6.2, 6.42, 0, 'gold', .03); add(u, R_, (0,0,.9))
    for o_ in (0, 180): u.prism(circ(0, 0, .4, 16, 90+t+o_, 270-t+o_), 6.32, 6.64, (), 'gold', .08); add(u, R_, (0,0,.9))
    u.disc((0,0), .4, 6.32, 6.46, 0, 'gold', .03); add(u, R_, (0,0,.9))
u.disc((0,0), .68, .72, 1.3, 0, 'gold', .1); u.disc((0,0), .2, -4.8, 4.8, 0, 'polish', .03); u.disc((0,0), .11, -5.3, -4.75, 0, 'polish', .02); u.disc((0,0), .11, 4.75, 5.3, 0, 'polish', .02); u.disc((0,0), .5, 1.3, 1.6, 0, 'polish', .08)
ZS = -2.1
s = nest('hairspring', '球形游丝', 'photo', INN+[((0,0,ZS), 'z', 0., 0.)], 6.9)
for k in range(SPRING.NS): s.tube(SPRING.points(0., k), SPRING.TUBE, 'silver')
ze = SPRING.ZEND
s.disc((0,0), .55, ze-.17, ze+.17, .21, 'gold', .05)                      # collet on the staff
s.prism(band([(.5, 0), (1.15, 0)], .4), -ze-.22, -ze+.2, (), 'polish', .06); s.prism(rect(1.12, 0, .42, .5), -ze-.28, -ze+.22, (), 'gold', .08)   # stud
# ================================================================ triangle budget: fewer facets on small round outlines (nobody sees 96 sides on a 0.3 mm pin)
def lighten(ring):
    if len(ring) < 17: return ring
    cx, cy = sum(v[0] for v in ring)/len(ring), sum(v[1] for v in ring)/len(ring); rr = [math.hypot(x-cx, y-cy) for x, y in ring]; r = max(rr)
    if r-min(rr) > 1e-6: return ring                                    # not a full circle (gears, arcs, outlines)
    n = 12 if r < .3 else 16 if r < .75 else 24 if r < 2.5 else 64
    return circ(cx, cy, r, n) if n < len(ring) else ring
for p_ in M.parts.values():
    for q_ in p_.prims+p_.revs:
        if q_['k'] == 'prism' and not q_.get('proxy'): q_['ext'] = lighten(q_['ext']); q_['holes'] = [lighten(h) for h in q_['holes']]
