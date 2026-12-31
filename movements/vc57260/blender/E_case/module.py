"""Module E: case middle and brackets, band, bezels, crystals, crown/pendant/bow/stem, both dials and hands."""
from kit import *
import json, os

M = Module('E')
RAD = math.radians
P2 = lambda r, a: (r*math.cos(RAD(a)), r*math.sin(RAD(a)))
def arc(r, a0, a1, step=2.):
    n = max(2, int(math.ceil(abs(a1-a0)/step-1e-6))+1); return [P2(r, a0+(a1-a0)*i/(n-1)) for i in range(n)]
def asec(r0, r1, a0, a1, step=2., xy=(0, 0)):
    return [(x+xy[0], y+xy[1]) for x, y in arc(r1, a0, a1, step)+arc(r0, a1, a0, step)]
def full(r, n=180, xy=(0, 0)): return circ(*xy, r, n)

# ============================================================ case middle (openwork ring), r 45..46.8, z -14..14
cm = M.part('case_middle', '表壳中圈', 'photo')
for z0, z1 in ((9.0, 14.0), (-14.0, -9.0)): cm.prism(full(46.8), z0, z1, [full(45.0)], 'steel', .3)
STRUTS = PAD_ANGLES + [69.0, 160.0, 232.0, 312.0]                      # none at 90 deg: the stem passes there
for a in STRUTS:
    h = 3.2 if a in PAD_ANGLES else 1.7
    cm.prism(asec(45.0, 46.8, a-h, a+h), -9.3, 9.3, (), 'steel', .25)

for z0, z1, up, angs in ((10.4, 12.2, 1, (20, 58, 122, 171, 246, 284, 318)), (-10.6, -9.2, -1, (13, 90+28, 171, 226, 268, 345))):
    for a in angs:
        cm.prism(asec(42.9, 45.05, a-2.4, a+2.4, .8), z0, z1, (), 'steel', .2)
        cm.screw(P2(43.9, a), z1 if up > 0 else z0, .72, up, a, .7)

# ============================================================ ten brackets resting on the movement plate
for i, a in enumerate(PAD_ANGLES):
    b = M.part(f'bracket_{i+1}', f'机芯托架{i+1}', 'photo')
    c, s = math.cos(RAD(a)), math.sin(RAD(a))
    T = lambda u, v: (u*c-v*s, u*s+v*c)                                  # u radial, v tangential
    b.prism([T(*q) for q in ((33.7, -1.3), (34.3, -1.8), (37.3, -1.8), (37.3, 1.8), (34.3, 1.8), (33.7, 1.3))], 0.0, 1.0, (), 'steel', .12)
    w = 3.6 if a in (47.4, 102.8) else 4.3
    end = [T(math.sqrt(44.98**2-v*v), v) for v in [-w+2*w*k/12 for k in range(13)]]
    b.prism([T(36.9, -1.8), T(39.0, -2.3), T(41.6, -2.3), T(42.4, -w)] + end + [T(42.4, w), T(41.6, 2.3), T(39.0, 2.3), T(36.9, 1.8)], 0.0, 2.0, [circ(*T(40.6, 0), .75, 24)], 'steel', .18)
    b.screw(T(38.6, 0), 2.0, .95, 1, a+25, .9)
    for v in (-1, 1): b.screw(T(43.5, v*(w-1.25)), 2.0, .85, 1, a+70*v, .9)

# ============================================================ radial posts seen through the openwork
def post(n, zh, a, z, src='photo'):
    p = M.part(n, zh, src)
    for r0, r1, rr in ((38.2, 39.9, 1.15), (39.9, 40.5, .6), (40.5, 43.6, .85), (43.6, 44.96, 1.35)):
        p.tube([(*P2(r0, a), z), (*P2(r1, a), z)], rr, 'polish' if rr < 1.2 else 'steel')
    M.fits(n, 'case_middle')
# angles seen from the front, estimates from both movement photographs: a post belongs to the face that shows it in front of the gongs (back +-.6 deg, front +-1.5)
for i, a in enumerate((125.7, 157.6, 234.7, 309.6, 332.9, 356.4)): post(f'post_back_{i+1}', f'后侧圆柱{i+1}', a, -11.2)
for i, a in enumerate((14.7, 210.4, 257.5, 277.6, 324.8, 340.8)): post(f'post_front_{i+1}', f'前侧圆柱{i+1}', a, 11.2)

# ============================================================ band: barrel r 49.4, groove and rounded rib at both ends, stem passage at 12
RI = 46.83
RB = 49.4
def rband(z):
    a = abs(z)
    return RB if a <= 3 else 46.9+(RB-46.9)*math.sqrt(1-((a-3)/11.8)**2)
def half_prof(s, z_in):
    """closed profile of one half of the band, s = +-1, from z = s*z_in out to the rib"""
    zz = [z_in, 3.0]+[3+10.4*i/14 for i in range(1, 15)]
    out = [(rband(z), s*z) for z in zz]
    out += [(47.35, s*13.55), (47.2, s*13.75)]
    out += [(47.45+.75*math.sin(RAD(a)), s*(14.45-.7*math.cos(RAD(a)))) for a in range(0, 181, 18)]     # rounded rib
    return [(RI, s*z_in)]+out+[(RI, s*15.15)]
band = M.part('case_band', '表壳壳身', 'photo')
band.lathe(half_prof(-1, -.2), mat='polish', a=180); band.lathe(half_prof(1, 2.8), mat='polish', a=180)
# the middle course of the barrel stops at the stem (90) and at the slot in which the repeater slide's finger travels, hidden under the slide
RP = dict(arm=299.6, z=(1.65, 2.3), pin=(35.85, 291.3), pin_r=.3, half=.4, travel=math.degrees(.6/RB))     # finger of the repeater slide; travel = the slide's .6 mm of play in its recess
SLOT = (RP['arm']-math.degrees((RP['half']+.1)/RI), RP['arm']+math.degrees((RP['half']+.1)/RI)+RP['travel'])
for a0, a1 in ((92, SLOT[0]), (SLOT[1], 448)): band.prism(arc(RB, a0, a1)+arc(RI, a1, a0), 0.2, 2.8, (), 'polish', 0)

# ---- slides, pushers, crown-position window and flush crown on the band; angles measured on photographs (checks/landmarks.json "band")
def onband(a, pts, dr=0.):
    """pts = [(u along the band, v above it)] -> outline in x, y"""
    return [((RB+dr+v)*math.cos(RAD(a)+u/RB), (RB+dr+v)*math.sin(RAD(a)+u/RB)) for u, v in pts]
def dense(pts, n=6):
    out = []
    for (a, b), (c, d) in zip(pts, pts[1:]+pts[:1]): out += [(a+(c-a)*i/n, b+(d-b)*i/n) for i in range(n)]
    return out
def recess(p, a, L, h):
    """the dark gap round a part let into the band, with its polished lip"""
    p.prism(onband(a, dense([(-L-.6, -.3), (L+.6, -.3), (L+.6, .05), (-L-.6, .05)], 12)), -h-.6, h+.6, (), 'dark', .06)
def slide(n, zh, a, L=5.9, h=3.25):
    p = M.part(n, zh, 'photo'); recess(p, a, L, h)
    top = [(L, .65), (L-.45, 1.14), (L*.74, 1.22), (L*.5, 1.06), (L*.28, .94), (.8, .92), (.45, 1.2), (0, 1.22)]
    top = top+[(-u, v) for u, v in top[::-1][1:]]
    p.prism(onband(a, [(-L, -.1), (L, -.1)]+top), -h, h, (), 'polish', .6)
    M.fits(n, 'case_band')
for n, zh, a in (('slide_repeater', '报时拨柄', 295), ('slide_strike', '大自鸣/小自鸣选择拨柄', 138), ('slide_night', '闹铃响/静选择拨柄', 49), ('slide_alarm', '闹铃普通/编钟选择拨柄', 24.5), ('slide_side', '报时/夜间/静音选择拨柄', 183.5)):
    slide(n, zh, a)
# the repeater trigger: a finger fixed to the slide reaches in, passes outside bracket 5, turns along the rim of the movement and drops a pin beside the tail of
# B:release_lever. The slide moves counterclockwise (seen from the front); the pin turns the lever the same way, which lifts the rack hook. All inferred.
rf = M.part('repeater_finger', '报时拨柄推杆', 'inferred'); (z0, z1), h = RP['z'], RP['half']
u, v = (math.cos(RAD(RP['arm'])), math.sin(RAD(RP['arm']))), (-math.sin(RAD(RP['arm'])), math.cos(RAD(RP['arm'])))
on = lambda r, t: (u[0]*r+v[0]*t, u[1]*r+v[1]*t)                     # along the arm, across it (+ = counterclockwise)
half = math.degrees(math.asin(h/36.15))
rf.prism(arc(35.55, RP['pin'][1], RP['arm'], .5)+[on(35.55, h), on(RB-.1, h), on(RB-.1, -h)]+arc(36.15, RP['arm']-half, RP['pin'][1], .5), z0, z1, (), 'steel', .08)      # one flat piece
rf.disc(P2(*RP['pin']), RP['pin_r'], 1.2, z0, 0, 'polish', .03)        # the pin under its end
rf.travel = RP['travel']
M.fits('repeater_finger', 'slide_repeater')
p = M.part('pusher_split', '追针按钮', 'photo'); recess(p, 115, 5.2, 2.7)          # the chronograph's own button is in the winding crown
p.prism(onband(115, dense([(-5.2, -.1), (5.2, -.1), (5.2, .55), (4.5, 1.17), (-4.5, 1.17), (-5.2, .55)], 4)), -2.7, 2.7, (), 'polish', .9)
M.fits('pusher_split', 'case_band')

# window showing the position of the winding stem, between the pendant and the slides: R rewinding, C sky chart and alarm, M time setting
WA, WU, WZ = 77., 1.75, 1.6
def atband(u, z, v): x, y = onband(WA, [(u, v)])[0]; return (x, y, z)
win = M.part('crown_window', '柄位视窗', 'photo')
win.prism(onband(WA, dense([(-WU, -.1), (WU, -.1), (WU, .04), (-WU, .04)], 6)), -WZ-1.2, WZ+1.2, (), 'dark', .02)
win.tube([atband(WU*math.cos(RAD(t)), s*WZ+WU*math.sin(RAD(t)), .1) for s, t0 in ((1, 0), (-1, 180)) for t in range(t0, t0+181, 15)], .4, 'polish', True)
for stroke in ([(-.6, -1.4), (-.6, 1.4)], [(-.6, 1.4), (.15, 1.4), (.55, 1.15), (.65, .75), (.55, .35), (.15, .1), (-.6, .1)], [(-.1, .1), (.7, -1.4)]):     # the R
    win.tube([atband(u, z, .12) for u, z in stroke], .2, 'gold')
M.fits('crown_window', 'case_band')

# secret alarm crown, pushed home: flush in a bore of the band, double-fluted; its collar stops against the inner face of the band
KA, KR, BORE = 320., 4.4, 4.65
KC = math.sqrt(RI**2-4.85**2)                                                    # collar face: the rim touches the curved inner face
def rad(r): return (r*math.cos(RAD(KA)), r*math.sin(RAD(KA)), 0.)
band.bore(KA, BORE)
kn = M.part('knob_setting', '下部调校钮', 'photo')
def turned(prof, flute):                                                          # (radius, distance from the watch axis)
    kn.lathe(prof, (0, 0), 'polish', 144, axis='y', flute=flute); kn.revs[-1]['rot'] = [('z', KA-90)]
turned([(0, 44.9), (1.5, 44.9), (1.5, 45.9), (4.85, 45.9), (4.85, KC), (KR, KC), (KR, 46.75), (KR, 47.75), (3.9, 47.75), (3.9, 48.1), (0, 48.1)], (36, .35, 4.2, 46.7, 47.8))
turned([(0, 48.1), (KR, 48.1), (KR, 49.15), (4.15, 49.4), (0, 49.4)], (36, .35, 4.2, 48.05, 49.2))
for r0, r1, rr in ((44.9, 45.9, 1.5), (45.9, KC, 4.85), (KC, 49.4, KR)): kn.tube([rad(r0), rad(r1)], rr, 'polish'); kn.prims[-1]['proxy'] = True
M.fits('knob_setting', 'case_band'); M.fits('winding_stem', 'A:winding_pinion')
for i, (a, z) in enumerate(((12, -9), (160, 9), (200, -9), (222, 9), (250, 4), (305, -8), (352, 9))):
    p = M.part(f'corrector_{i+1}', f'调校孔钉{i+1}', 'photo'); r = rband(z)
    p.tube([(*P2(r-.7, a), z), (*P2(r+.1, a), z)], 1.15, 'polish'); p.tube([(*P2(r+.1, a), z), (*P2(r+.14, a), z)], .72, 'dark'); p.tube([(*P2(r+.14, a), z), (*P2(r+.3, a), z)], .45, 'polish')
    M.fits(f'corrector_{i+1}', 'case_band')

# ============================================================ wide rounded bezels and domed crystals
def bezel(ci, a, lip):
    """ci = centre radius of the elliptical dome, a = its half width, lip = crystal radius"""
    b = 6.2
    out = [(46.65, 14.5), (46.8, 14.5), (46.8, 15.2), (ci+a-.25, 15.2), (ci+a, 15.45)]
    out += [(ci+a*math.cos(RAD(t)), 15.45+(b-.35)*math.sin(RAD(t))) for t in range(6, 91, 6)]
    vis = lip-.8
    return out+[(lip+.35, 21.5), (lip+.02, 21.3), (lip+.02, 20.1), (vis, 20.1), (vis, 19.3), (lip+.7, 18.2), (43.0, 18.2), (43.0, 17.55), (46.65, 17.55)]
BEZEL = dict(front=bezel(43.6, 5.05, 42.2), back=bezel(42.3, 6.35, 40.4))
for side, zh, s in (('front', '前表圈', 1), ('back', '后表圈', -1)):
    M.part(f'bezel_{side}', zh, 'photo').lathe([(r, s*z) for r, z in BEZEL[side]], mat='polish', a=180)
sag = lambda r: 228. - math.sqrt(228.**2 - r*r)
def dome(rc):
    RR = [rc*i/24 for i in range(25)]
    return [(r, 25.27-sag(r)) for r in RR] + [(r, max(20.11, 24.2-sag(r))) for r in RR[::-1]]
for side, zh, s, rc in (('front', '前表镜', 1, 42.2), ('back', '后表镜', -1, 40.4)):
    M.part(f'crystal_{side}', zh, 'photo').lathe([(r, s*z) for r, z in dome(rc)], mat='glass', a=144)

# ============================================================ stem, pendant, crown, bow (axis along +y at x 0, z 1.5)
ZS = 1.5
# turned bodies: rev() makes the visible solid; yt()/shell() give check.py proxy tubes over the same space (not meshed)
def proxy(p): p.prims[-1]['proxy'] = True
def yt(p, y0, y1, r, mat): p.tube([(0, y0, ZS), (0, y1, ZS)], r, mat); proxy(p)
def shell(p, prof, rho, n, mat, ph=0.):
    """hollow body of revolution about the stem axis, built from n meridian tubes; prof = [(y, outer radius)]"""
    for k in range(n):
        t = RAD(360*k/n+ph); p.tube([((R-rho)*math.cos(t), y, ZS+(R-rho)*math.sin(t)) for y, R in prof], rho, mat); proxy(p)
def hoop(p, y, R, rho, mat): p.tube([(R*math.cos(2*pi*i/60), y, ZS+R*math.sin(2*pi*i/60)) for i in range(60)], rho, mat, True)
def rev(p, prof, mat, a=96):
    """prof = closed [(radius, y), ...] about the stem axis"""
    p.lathe(prof, (0, ZS), mat, a, axis='y')
def hollow(prof, wall): return [(R, y) for y, R in prof]+[(max(R-wall, .2), y) for y, R in prof[::-1]]
def solid(steps):
    """steps = [(y0, y1, r)] end to end -> closed profile on the axis"""
    out = [(0, steps[0][0])]
    for y0, y1, r in steps: out += [(r, y0), (r, y1)]
    return out+[(0, steps[-1][1])]

st = M.part('winding_stem', '柄轴', 'inferred', axis=None)
STEM = [(36.3, 38.6, .75), (38.6, 40.2, 1.12), (40.2, 46.0, .9), (46.0, 47.0, 1.12), (47.0, 60.5, .95)]
for (y0, y1, r), m in zip(STEM, ('steel', 'polish', 'steel', 'polish', 'steel')): yt(st, y0, y1, r, m)
rev(st, solid(STEM), 'steel', 48)

# sleeve guiding the stem at 12 o'clock, hung from the front rim (large cylinder in the front photo)
sl = M.part('stem_sleeve', '柄轴套筒', 'photo')
SL = [(38.4, 2.8), (38.9, 3.2), (43.6, 3.2)]
shell(sl, SL, .6, 40, 'steel'); rev(sl, hollow(SL, 1.2), 'steel'); hoop(sl, 38.6, 2.6, .45, 'polish'); hoop(sl, 43.4, 2.65, .45, 'steel')
sl.prism([(-3.2, 43.3), (-1.6, 43.3), (-1.6, 44.85), (-3.2, 44.85)], -.5, 9.6, (), 'steel', .2).prism([(1.6, 43.3), (3.2, 43.3), (3.2, 44.85), (1.6, 44.85)], -.5, 9.6, (), 'steel', .2)
sl.prism([(-3.2, 43.3), (3.2, 43.3), (3.2, 44.85), (-3.2, 44.85)], 4.2, 9.6, (), 'steel', .2)
M.fits('stem_sleeve', 'case_middle')

pd = M.part('pendant', '表把颈', 'photo')
NECK = [(48.9, 6.8), (49.5, 7.1), (50.15, 6.6), (50.6, 5.7), (51.4, 4.9), (52.4, 4.45), (53.4, 4.55), (54.2, 5.3)]
shell(pd, NECK, 1.0, 40, 'polish'); rev(pd, hollow(NECK, 2.6), 'polish', 128); hoop(pd, 50.05, 6.2, .42, 'polish')
RC = [(x+1.3*math.cos(RAD(t)), y+1.3*math.sin(RAD(t))) for x, y, a in ((8.5, 55.6, 0), (-8.5, 55.6, 90), (-8.5, 54.9, 180), (8.5, 54.9, 270)) for t in range(a, a+91, 15)]
pd.prism(RC, ZS-3.0, ZS+3.0, (), 'polish', 1.25)                                 # saddle collar across the neck, the bow ends go into it
M.fits('pendant', 'case_band'); M.fits('pendant', 'winding_stem')

cr = M.part('crown', '表冠', 'photo')
ONION = [(57.0, 4.2), (57.4, 5.5), (58.3, 6.5), (59.4, 7.1), (60.4, 7.2), (61.4, 6.95), (62.4, 6.3), (63.3, 5.3), (64.0, 4.2), (64.25, 3.5)]
rev(cr, [(0, 57.0)]+[(R-.95, y) for y, R in ONION]+[(0, 64.25)], 'steel', 104)
for k in range(26):                                                              # deep round gadroons
    t = RAD(360*(k+.5)/26); rr = lambda R: min(.78, R*.13)
    cr.revs.append(dict(k='tube', pts=[((R-rr(R))*math.cos(t), y, ZS+(R-rr(R))*math.sin(t)) for y, R in ONION[2:]], r=.74, mat='polish', closed=False))
for y0, y1, r in ((57.25, 58.0, 4.0), (58.0, 63.0, 6.6), (63.0, 64.2, 4.2)): yt(cr, y0, y1, r, 'polish')
M.fits('crown', 'winding_stem')

# chronograph start/stop/reset: a button in the middle of the winding crown
pc = M.part('pusher_chrono', '计时按钮', 'photo')
rev(pc, [(0, 64.25), (3.7, 64.25), (3.7, 66.35), (3.3, 66.75), (0, 66.75)], 'polish', 72); yt(pc, 64.25, 66.75, 3.7, 'polish')
M.fits('pusher_chrono', 'crown')

bw = M.part('bow', '表环', 'photo')
BC, BX, BY, BR_ = 64.5, 16.1, 13.5, 1.7
a0 = math.degrees(math.asin((55.5-BC)/BY))
bw.tube([(BX*math.cos(RAD(a)), BC+BY*math.sin(RAD(a)), ZS) for a in [a0+(180-2*a0)*i/96 for i in range(97)]], BR_, 'polish')
for s in (-1, 1):
    x = s*BX*math.cos(RAD(a0))
    bw.tube([(x, 55.5, ZS), (s*8.6, 55.5, ZS)], BR_, 'polish')                   # ends let into the collar
M.fits('bow', 'pendant')

# ============================================================ dial seats
RING = [(40.0, 14.0), (46.6, 14.0), (46.6, 14.9), (46.0, 15.2), (43.2, 15.2), (42.5, 15.8), (42.5, 17.0), (40.0, 17.0)]
M.part('dial_ring_front', '前盘座圈', 'inferred').lathe(RING, mat='steel', a=180)
RINGB = RING[:6] + [(42.5, 17.2), (40.0, 17.2)]
M.part('dial_ring_back', '后盘座圈', 'inferred').lathe([(r, -z) for r, z in RINGB], mat='steel', a=180)

DIALS = os.path.dirname(os.path.abspath(__file__))+'/dials.py'
exec(compile(open(DIALS).read(), DIALS, 'exec'))
