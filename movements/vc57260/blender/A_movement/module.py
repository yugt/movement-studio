"""Module A: back half of the movement (main plate, barrels, bridges, going and striking trains)."""
import os, sys, json, math
H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, H)
from kit import *
sys.modules.pop('layout_a', None)
from layout_a import *

M = Module('A')
STR = json.load(open(os.path.join(H, 'stripes.json')))
BR0, BR1 = -12.2, -10.9          # back face, front face of the big bridges
CK0, CK1 = -12.7, -11.8          # train cocks
def polar(c, r, a): a = math.radians(a); return (c[0]+r*math.cos(a), c[1]+r*math.sin(a))

# ====================================================================== wheels on arbors
ARBORS = {}                      # id -> xy
DISCS = []                       # (xy, radius, z0, z1) of everything that turns, for placing pillars
def wheel(p, n, m, z0, z1, spokes=5, mat='gold', xy=None, **kw):
    xy = xy or p.axis; DISCS.append((xy, m*n/2+m, z0, z1))
    if n <= 20: return p.gear(n, m, z0, z1, 0, 'polish', xy=xy, **kw)
    p.gear(n, m, z0, z1, spokes, mat, xy=xy, rim=.82, **kw)
    if spokes: p.disc(xy, min(1.05, m*n*.11), z0-.12, z1+.12, 0, 'polish', .08)
    return p
def arbor(id, zh, src, xy, rate, top, bot=-1.2, r=.35):
    p = M.part(id, zh, src, axis=xy, rate=rate); p.arbor(top, bot, r)
    p.disc(xy, r+.22, -2.45, -2.06, 0, 'polish', .08); ARBORS[id] = xy; return p

rg = .1*20/84
r3 = .1*68/8; r4 = -r3*4; rd = -r4*3; re_ = -r4*36/15

# ---- going train
great = M.part('barrel_great', '走时发条盒与大钢轮', 'photo', axis=BG, rate=rg)
wheel(great, 84, m0, -9.6, -8.8, 0, 'gold', bore=1.05)
great.lathe([(1.05, -8.85), (8.5, -8.85), (9.0, -8.3), (9.0, -3.0), (8.5, -2.5), (1.05, -2.5)], BG, 'steel')
centre = arbor('centre_arbor', '中心轮轴', 'inferred', C, CENTRE_RATE, -12.32, 20.0, .5)      # meets D's back_input (top z -12.30)
wheel(centre, 20, m0, -9.9, -8.6); wheel(centre, 68, m1, -4.6, -3.8)
M.mesh('barrel_great', 'centre_arbor', 0, 0)
third = arbor('third_wheel', '过轮', 'inferred', P3, r3, -11.8)
wheel(third, 40, m2, -6.4, -5.6); wheel(third, 8, m1, -4.8, -3.6)
M.mesh('centre_arbor', 'third_wheel', 1, 1)
fourth = arbor('fourth_wheel', '秒轮', 'photo', P4, r4, -12.3)
wheel(fourth, 36, m3, -8.2, -7.4, 6); wheel(fourth, 10, m2, -6.6, -5.4)
M.mesh('third_wheel', 'fourth_wheel', 0, 1)
drive = arbor('drive_wheel', '陀飞轮驱动轮', 'photo', D, rd, -13.0)
wheel(drive, 12, m3, -8.4, -7.2); wheel(drive, DRIVE_TEETH, DRIVE_M, *DRIVE_Z, phase=.75)      # clocked to the cage gear along the turned line of centres
M.mesh('fourth_wheel', 'drive_wheel', 0, 0)
extra = arbor('train_wheel_outer', '外侧传动轮', 'photo', PE, re_, -12.3)
wheel(extra, 15, m3, -8.4, -7.2); wheel(extra, 40, .25, -11.3, -10.55, 5)
M.mesh('fourth_wheel', 'train_wheel_outer', 0, 0)

# ---- striking train
b2 = -.02                               # clockwise from the front: the sense its ratchet winds on the photograph of the back (below)
s1 = -b2*96/14; s2 = -s1*36/18; s3 = -s2*40/12; s4 = -s3*36/10; s5 = -s4*24/10; si = -b2*96/16
small = M.part('barrel_small', '报时发条盒与大钢轮', 'photo', axis=BS, rate=b2)
wheel(small, 96, k0, -8.2, -7.4, 0, 'gold', bore=1.05)
small.lathe([(1.05, -7.45), (7.0, -7.45), (7.5, -7.0), (7.5, -3.0), (7.0, -2.5), (1.05, -2.5)], BS, 'steel')
idler = M.part('strike_idle_wheel', '报时惰轮', 'photo', axis=SI, rate=si); idler.arbor(-11.4, -7.0, .35)   # stud hanging from the centre bridge, above the centre wheel
wheel(idler, 16, k0, -8.4, -7.2); wheel(idler, 40, .22, -10.75, -10.05, 5, 'steel')
M.mesh('barrel_small', 'strike_idle_wheel', 0, 0)
a1 = arbor('strike_wheel_1', '报时一轮', 'inferred', S1, s1, -11.6)
wheel(a1, 36, k1, -6.2, -5.4, 5, 'steel'); wheel(a1, 14, k0, -8.4, -7.2)
M.mesh('barrel_small', 'strike_wheel_1', 0, 1)
a2 = arbor('strike_wheel_2', '报时二轮', 'inferred', S2, s2, -12.3)
wheel(a2, 40, k2, -8.2, -7.4, 5, 'steel'); wheel(a2, 18, k1, -6.4, -5.2)
wheel(a2, 18, .2, -10.6, -9.9)
M.mesh('strike_wheel_1', 'strike_wheel_2', 0, 1)
a3 = arbor('strike_wheel_3', '报时三轮', 'photo', S3, s3, -12.3)
wheel(a3, 36, k3, -10.8, -10.0, 5, 'steel'); wheel(a3, 12, k2, -8.4, -7.2)
M.mesh('strike_wheel_2', 'strike_wheel_3', 0, 1)
a4 = arbor('strike_wheel_4', '报时四轮', 'photo', S4, s4, -12.3)
wheel(a4, 24, k4, -4.4, -3.6, 4, 'steel'); wheel(a4, 10, k3, -11.0, -9.8)
M.mesh('strike_wheel_3', 'strike_wheel_4', 0, 1)
gov = arbor('strike_governor', '报时调速风轮', 'inferred', S5, s5, -12.3)
wheel(gov, 10, k4, -4.6, -3.4)
for a in (20, 200):                                     # two fly vanes
    gov.sector(S5, .3, 3.3, a, a+62, -11.1, -10.6, 'gold', .08)
gov.disc(S5, .85, -11.3, -10.4, 0, 'polish', .1)
M.mesh('strike_wheel_4', 'strike_governor', 0, 0)

# ====================================================================== main plate
plate = M.part('main_plate', '主夹板', 'photo')
for q in STR['plate']: plate.prism(q['e'], -2.0, 0.0, q['h'], q['m'], .16)     # one continuous plate; the finish is in the material
for k, xy in ARBORS.items():
    if k != 'centre_arbor': plate.ring(xy, .66, 1.15, -2.07, -1.97, 'gold', .02)

def pscrew(id, zh, xy, z, r, part, deg, src='photo', depth=.9):
    p = M.part(id, zh, src); head(p, xy, z, r, deg, depth); M.fits(id, part); return p
def head(p, xy, z, r, deg, depth=.9, sink=True):
    """big mirror-polished slotted screw facing the back: countersink ring, chamfered head, open slot with a dark floor"""
    h = max(.3, r*.36); t = math.degrees(math.asin(min(.5, .12/r+.04)))
    p.disc(xy, r, z-h*.45, z, 0, 'polish', .05)
    for o in (0, 180): p.prism(circ(*xy, r, 24, deg+t+o, deg+180-t+o), z-h, z-h*.45, (), 'polish', min(.16, r*.13))
    p.prism(rect(*xy, 1.9*r, 2*r*math.sin(math.radians(t))*.7, deg), z-h*.47, z-h*.45-.001, (), 'spring', 0)
    if sink: p.ring(xy, r*1.08, r*1.3, z-.07, z+.03, 'polish', .04)
    p.disc(xy, r*.5, z, z+depth, 0, 'steel', .02)
def clear(xy, r, z0, z1, gap=.25):
    if math.dist(xy, TB) < 11.55+r+gap or math.hypot(*xy) > 36-r-.1: return False
    return all(math.dist(xy, c) > R+r+gap for c, R, a, b in DISCS if min(b, z1)-max(a, z0) > 0)

n = 0
for xy in [(-33, 2.5), (-30, -15.5), (33, 3), (31, -15), (-12, -33), (13, -32.5), (-26, -20), (0, -33)]:
    if clear(xy, 1.2, -13.0, -2.0):
        n += 1; pscrew(f'plate_screw_{n}', '主夹板螺钉', xy, -2.0, 1.15, 'main_plate', 25+47*n, depth=1.4)

# ====================================================================== bridges
def bridge(id, zh, strips, z0, z1):
    p = M.part(id, zh, 'photo')
    for s in strips: p.prism(s['e'], z0, z1, s['h'], s['m'], .12)
    return p
bb = bridge('barrel_bridge', '发条盒大夹板', STR['barrel'], BR0, BR1)
cb = bridge('centre_bridge', '中心轮系夹板', STR['centre'], BR0, BR1)
def rims(p, key, z):
    for q in STR[key]: p.prism(q['e'], z-.05, z+.2, q['h'], 'polish', .15)
rims(bb, 'rim_barrel', BR0); rims(cb, 'rim_centre', BR0)
for q in STR['gap']: cb.prism(q['e'], BR1+.02, BR1+.14, q['h'], 'spring', 0)       # dark floor of the seam between the two bridges
def chaton(p, q, z, r):
    """purple jewel in a polished countersink"""
    p.ring(q, r*1.3, r*1.75, z-.14, z+.02, 'polish', .12); p.jewel(q, z-.04, r, -1); p.disc(q, r*.3, z-.2, z, 0, 'polish', .1)
chaton(bb, B(0, 7.6), BR0, .72)
for q in (P3, S1, SI, px(548, 567)): chaton(cb, q, BR0, 1.15)
cb.ring(C, .52, 1.15, BR0-.07, BR0+.04, 'ruby', .03); cb.ring(C, 1.15, 1.5, BR0-.07, BR0+.04, 'gold', .01)   # open jewel: the centre arbor runs through
q = B(5.1, 25.8); bb.ring(q, .95, 1.7, -13.7, BR0, 'polish', .15); bb.jewel(q, -13.7, .85, -1)   # post with a jewel near 12 o'clock
for x, y in ((6.9, 22.4), (-20.6, 15.1)):                     # tube dowels
    bb.ring(B(x, y), .5, 1.05, BR0-.35, BR0, 'polish', .08)

def bridge_screws(lst, part, prefix):
    for n, (X, Y, r) in enumerate(lst, 1): pscrew(f'{prefix}_screw_{n}', '夹板螺钉', px(X, Y), BR0, r, part, (73*n) % 180)
bridge_screws(SCREWS_BB, 'barrel_bridge', 'barrel_bridge'); bridge_screws(SCREWS_CB, 'centre_bridge', 'centre_bridge')
def pillar(id, xy, r, top, hold, zh='夹板立柱'):
    p = M.part(id, zh, 'inferred')
    p.lathe([(0, top), (r, top), (r, top+.5), (r*.72, top+.9), (r*.72, -2.9), (r, -2.5), (r, -2.0), (0, -2.0)], xy, 'steel', 40)
    M.fits(id, hold); return p
n = 0
for gx, gy in [(-6.4, 25.4), (8.4, 24.0), (-23.0, 9.9), (23.8, 8.6), (-19.5, 15.4), (19.5, 16.5), (-14, 22.5), (15, 21.8), (23.0, 6.8), (17.2, .9), (-21.5, 13)]:
    xy = B(gx, gy)
    if clear(xy, 1.3, -10.9, -2.0): n += 1; pillar(f'pillar_{n}', xy, 1.3, BR1, 'barrel_bridge')
for gx, gy in [(-14.7, .7), (-8, -1.4), (4.6, -3.6), (-12.5, -2), (7, -1.5), (0, -3.8)]:
    xy = B(gx, gy)
    if clear(xy, 1.0, -10.9, -2.0): n += 1; pillar(f'pillar_{n}', xy, 1.0, BR1, 'centre_bridge')

# ---- lower bridge under the tourbillon
lo = bridge('lower_bridge', '下夹板', STR['lower'], -8.8, -7.6)
rims(lo, 'rim_lower', -8.8)
for q in LOWER_JEWELS: chaton(lo, q, -8.82, 1.05)
for i, (x, y, r) in enumerate(LOWER_SCREWS, 1):
    pscrew(f'lower_screw_{i}', '下夹板螺钉', (x, y), -8.8, r*1.12, 'lower_bridge', 37*i)
    pillar(f'lower_pillar_{i}', (x, y), 1.1, -7.6, 'lower_bridge', '下夹板立柱')

# ---- flat seat for the tourbillon bridge block of module T (its face is at z -9.6)
seat = M.part('tourbillon_seat', '陀飞轮桥支座', 'inferred')
seat.prism(SEAT, -9.6, -8.8, (), 'cock', .12)
for i, xy in enumerate([(12.6, -18.6), (12.9, -22.4)], 1): pillar(f'tourbillon_seat_pillar_{i}', xy, .75, -8.8, 'tourbillon_seat', '支座立柱')

# ====================================================================== train cocks (slim curved arms, polished flanks, grained top)
def stroke(pts, w, n=8):
    """constant-width strip along a smooth open centre line"""
    c = smooth(pts, n, closed=False); L, R = [], []
    for i, q in enumerate(c):
        a, b = c[max(0, i-1)], c[min(len(c)-1, i+1)]; dx, dy = b[0]-a[0], b[1]-a[1]; d = math.hypot(dx, dy) or 1
        L.append((q[0]-dy/d*w/2, q[1]+dx/d*w/2)); R.append((q[0]+dy/d*w/2, q[1]-dx/d*w/2))
    return L+R[::-1]
def arm(p, path, stops, w, z0, z1):
    """arm segments end inside the bosses (stops = [(xy, r)]) so pivot holes stay open: one strip per run between bosses"""
    runs = [[]]
    for q in smooth(path, 14, closed=False):
        if all(math.dist(q, b) > r-.45 for b, r in stops): runs[-1].append(q)
        elif runs[-1]: runs.append([])
    for seg in runs:
        if len(seg) > 2: p.prism(stroke(seg, w, 2), z0, z1, (), 'polish', min(.22, w*.18)); p.prism(stroke(seg, w*.42, 2), z0-.03, z0+.1, (), 'cock', 0)
def cock(id, zh, arms, pivots, feet, w=1.3, z0=CK0, z1=CK1, src='photo', bolts=()):
    p = M.part(id, zh, src)
    stops = [(q, 1.6) for q in pivots]+[(q, 1.45) for q in list(feet)+list(bolts)]
    for path in arms: arm(p, path, stops, w, z0, z1)
    for xy in pivots:
        p.disc(xy, 1.6, z0-.04, z1, .39, 'polish', .3); p.ring(xy, .39, 1.1, z0-.12, z0-.02, 'polish', .05); p.jewel(xy, z0-.1, .8, -1)
    for xy in list(feet)+list(bolts): p.disc(xy, 1.45, z0, z1, 0, 'polish', .3)
    for i, xy in enumerate(feet):
        pscrew(f'{id}_screw_{i+1}', '夹板螺钉', xy, z0, 1.05, id, 40+70*i)
        pillar(f'{id}_foot_{i+1}', xy, 1.0, z1, id)
    for i, xy in enumerate(bolts): pscrew(f'{id}_stud_{i+1}', '弯臂装饰螺钉', xy, z0, 1.0, id, 100+55*i)
    for k, xy in ARBORS.items():
        if xy in pivots: M.fits(k, id)
    return p
F1 = px(668, 661); F2 = px(892, 645); F3 = px(866, 768)
X0 = px(800, 733)                                            # where the arms of the going bridge cross
cock('going_cock', '走时轮系弯夹板', [[F1, px(706, 664), P4, px(778, 678), px(782, 710), X0, px(826, 750), F3],
                                [F2, px(870, 668), PE, px(828, 712), X0, px(766, 744), px(742, 745)]], [P4, PE], [F2], bolts=[px(742, 745), F3])
pscrew('going_cock_screw_end', '夹板螺钉', F1, CK0, .95, 'going_cock', 115); M.fits('going_cock_screw_end', 'centre_bridge'); M.fits('going_cock', 'centre_bridge')
F4 = (-23.6, -18.0); F4b = px(752, 806)
cock('drive_cock', '驱动轮夹板', [[F4, px(838, 810), px(806, 792), D, px(766, 796), F4b]], [D], [F4], 1.25, -13.45, -12.76, bolts=[F4b])
F6 = (26.4, -18.9); F5 = (25.2, -3.4)
cock('strike_cock', '报时轮系夹板', [[F5, (21.2, -6.4), S2, (19.5, -10.5), S4, (20.8, -11.4), S3, (24.0, -15.5), F6],
                                [S2, px(445, 663)], [S3, (22.9, -7.8), px(352, 650)],
                                [S4, (16.0, -12.9), px(428, 740)]],
     [S2, S4, S3], [F5, F6], 1.3, bolts=[px(445, 663), px(352, 650), px(428, 740)])
cock('governor_cock', '调速器夹板', [[(24.8, -23.2), (22.6, -21.0), S5]], [S5], [(24.8, -23.2)], 1.2)

# ---------------- more wheels to look at: each rides on an arbor that really turns, on a free level
def deco(p, n, m, z0, z1, spokes, mat): p.gear(n, m, z0, z1, spokes, mat, rim=.84); p.disc(p.axis, .8, z0-.1, z1+.1, 0, 'polish', .1)
deco(fourth, 48, .22, -10.35, -9.75, 6, 'gold'); deco(drive, 30, .22, -9.55, -8.95, 5, 'gold'); deco(extra, 52, .2, -7.05, -6.5, 5, 'gold')
deco(a2, 44, .16, -11.7, -11.2, 5, 'steel'); deco(a4, 30, .16, -11.7, -11.2, 4, 'steel')

# lower arbor seats in the plate and on the bridges
for k, host in (('centre_arbor', 'centre_bridge'), ('third_wheel', 'centre_bridge'), ('strike_wheel_1', 'centre_bridge'), ('strike_idle_wheel', 'centre_bridge')): M.fits(k, host)
for k in ARBORS: M.fits(k, 'main_plate')

# ---------------- striped lower plate under the striking train (fills the bare corner seen on the photo, lower left from the back)
sp_ = bridge('strike_lower_plate', '报时下层板', STR['strike_plate'], -9.6, -8.85)
rims(sp_, 'rim_strike', -9.6)
for i, (xy, r) in enumerate(STRIKE_PLATE_SCREWS, 1):
    pscrew(f'strike_plate_screw_{i}', '报时下层板螺钉', xy, -9.6, r, 'strike_lower_plate', 20+65*i)
    pillar(f'strike_plate_pillar_{i}', xy, .9, -8.85, 'strike_lower_plate', '下层板立柱')

# ====================================================================== barrels: arbors, ratchet rings, clicks
def round_gear(p, n, mat, bore, xy, z0, z1):
    """winding work: coarse teeth with rounded tips (module WM), declared like any other gear"""
    m = WM; rp = m*n/2; rf, pt = rp-1.1*m, 2*math.pi/n
    half = ((-.5, rf), (-.31, rf), (-.255, rf+.35*m), (-.235, rp), (-.19, rp+.55*m), (-.115, rp+.84*m))
    prof = half+((0, rp+.9*m),)+tuple((-f, r) for f, r in half[:0:-1])
    ext = [(xy[0]+r*math.cos((i+f)*pt), xy[1]+r*math.sin((i+f)*pt)) for i in range(n) for f, r in prof]
    p.teeth.append(dict(xy=xy, teeth=n, m=m, z0=z0, z1=z1, internal=False)); p.prism(ext, z0, z1, [circ(*xy, bore, 64)], mat, .09)
def sawtooth(xy, n, tip, root, w, at):
    """w = +1: the ratchet turns freely under its clicks counter-clockwise (seen from the front) and its steep flanks face clockwise; -1 the mirror. A root of a steep flank stands at `at` deg."""
    return [polar(xy, r, at-w*(i+f)*360/n) for i in range(n) for f, r in ((0, root), (.86, tip), (.93, tip-.06))]
# One-way work, read off the straight photograph of the back (checks/linkage.py proves it). The two winding wheels hang loose on their arbors, mesh the same winding wheel and
# carry the visible clicks (seats screwed to the wheel, springs running back from the other seat), so one crown direction winds one barrel and the other the other.
# w = the sense in which the click drives its ratchet = the sense the barrel drum runs. Angles from the front, deg. joint: where seat meets click; seat screws as (deg from the joint, head radius).
# The outline of a click, as (deg from the joint towards the nose, radius): from its round end out to the nose and back. amax: the most it rises over a tooth, deg. root: deg from the joint to the steep flank it holds.
CLICKS = dict(
    great=dict(w=1, joint=(35., 215.), seat=74., screw=(77, 257), amax=7.2, root=36.1,
               out=((3.6, 9.3), (15, 8.93), (31.7, 8.43), (34.5, 8.1)), tip=(35.7, .06), inn=((24, 7.47), (12, 7.9), (3.6, 8.1)), end=(3.6, 8.7, .6), spring=(8.75, 29.)),
    small=dict(w=-1, joint=(94.5, 274.5), seat=71.5, screw=(104, 284), amax=6.8, root=36.0,
               out=((4.8, 6.95), (18.4, 6.7), (33, 6.2)), tip=(35.5, .1), inn=((28.5, 5.22), (22, 5.43), (7.4, 5.64), (4.8, 5.75)), end=(4.8, 6.35, .6), spring=(6.68, 23.)))
# the clicks that hold each arbor against its spring are not on the photograph: they must be under the barrel bridge (inferred). at: joint deg.
HOLD = dict(great=dict(at=170., n=24), small=dict(at=20., n=24))
def barrel_top(tag, zh, xy, nring, bore, tip, root, ns):
    K = CLICKS[tag]; w, pt = K['w'], 360/ns; at = [lambda d, r, j=j: polar(xy, r, j+w*d) for j in K['joint']]
    phase = K['joint'][0]+w*K['root']                     # the second click stands half a turn on: with an even number of teeth it meets a flank alike
    ring = M.part(f'ratchet_ring_{tag}', f'{zh}上链大轮', 'photo', axis=xy)
    round_gear(ring, nring, 'steel', bore, xy, -13.1, BR0-.06)
    ring.ring(xy, bore, bore+.42, -13.2, -13.02, 'polish', .1); ring.ring(xy, bore+1.0, bore+1.1, -13.16, -13.08, 'polish', .03)
    ring.ring(xy, 1.6, bore+.05, -12.42, BR0, 'well', .02)                       # floor of the dark well
    M.mesh('winding_wheel', f'ratchet_ring_{tag}', 0, 0)
    ar = M.part(f'barrel_arbor_{tag}', f'{zh}条轴', 'inferred')
    ar.arbor(-13.0, -.8, 1.0, xy); ar.disc(xy, 1.55, -13.0, -12.55, 0, 'polish', .08)
    ar.prism(rect(*xy, 1.7, 1.7, K['screw'][0]-90), -14.25, -12.95, (), 'polish', .2)
    for h in ('main_plate', f'ratchet_{tag}', f'ratchet_ring_{tag}', 'barrel_bridge'): M.fits(f'barrel_arbor_{tag}', h)
    rat = M.part(f'ratchet_{tag}', f'{zh}棘轮', 'photo', axis=xy)
    rat.prism(sawtooth(xy, ns, tip, root, w, phase), -13.75, -12.55, [circ(*xy, 1.05, 32)], 'polish', .1)
    rat.ring(xy, 1.05, root-.22, -13.86, -13.72, 'sunray', .05)                    # sun-brushed face
    rat.wind = (w, pt)                                                              # free sense and tooth pitch, for the film and checks/linkage.py
    for i, a in enumerate(K['screw']):
        s = f'ratchet_screw_{tag}_{i+1}'; q = M.part(s, '棘轮螺钉', 'photo'); head(q, polar(xy, 1.55, a), -13.86, .55, a, .45, sink=False); M.fits(s, f'ratchet_{tag}'); M.fits(s, f'barrel_arbor_{tag}')
    for i, P in enumerate(at):                                                     # slim mirror pawl: round end on its seat, nose against a steep flank
        c = M.part(f'click_{tag}_{i+1}', '棘爪', 'photo'); M.fits(f'click_{tag}_{i+1}', f'ratchet_{tag}')
        nose = P(K['tip'][0], root+K['tip'][1]); da, ra, rr = K['end']; A = P(da, ra)
        c.prism([P(*q) for q in K['out']]+[nose]+[P(*q) for q in K['inn']], -13.4, -12.55, (), 'silver', .12)
        c.disc(A, rr, -13.55, -13.38, 0, 'silver', .14)
        c.click = (A, w, K['amax'])                                                 # pivot, sense of the ratchet it lets pass, rise
        sp = M.part(f'click_spring_{tag}_{i+1}', '棘爪簧', 'photo'); rs, d1 = K['spring']; Q = at[1-i]     # from the far end of the other seat, round to the back of this click
        d0 = (K['joint'][1-i]-w*K['seat']-K['joint'][i])*w % 360
        sp.tube([(*P(d0+(d1-d0)*j/24, rs), -12.95) for j in range(25)], .12, 'spring'); M.fits(sp.id, c.id); M.fits(sp.id, f'click_bar_{tag}_{2-i}')
    for i, P in enumerate(at, 1):                                                  # curved click seats on the wall of the well, a dowel hole at the click end
        p = M.part(f'click_bar_{tag}_{i}', '棘爪座', 'photo'); r0, r1 = bore-(1.35 if tag == 'small' else 1.6), bore-.08; j0 = K['joint'][i-1]
        p.sector(xy, r0, r1, *sorted((j0, j0-w*K['seat'])), -13.3, -12.42, 'silver', .26)
        for n, (d, r) in enumerate(((-9, .28), (-26, .56), (-65, .56))):
            a = j0+w*d; s = f'click_bar_screw_{tag}_{i}{n}'; q = M.part(s, '压板螺钉', 'photo'); head(q, polar(xy, (r0+r1)/2, a), -13.3, r, a+30+40*n, .4, sink=False); M.fits(s, p.id)
        M.fits(p.id, f'ratchet_ring_{tag}'); M.fits(f'click_{tag}_{i}', p.id)
    # behind the barrel bridge: the same work once more, on a seat that does not turn
    H = HOLD[tag]; j = H['at']; P = lambda d, r: polar(xy, r, j+w*d); hp = 360/H['n']
    hw = M.part(f'hold_ratchet_{tag}', f'{zh}止逆棘轮', 'inferred', axis=xy)
    hw.prism(sawtooth(xy, H['n'], 3.4, 2.9, w, j+w*41.), -10.65, -9.95, [circ(*xy, 1.0, 32)], 'steel', .06)
    M.fits(hw.id, f'barrel_arbor_{tag}'); hw.wind = (w, hp)
    c = M.part(f'hold_click_{tag}', f'{zh}止逆棘爪', 'inferred'); A = P(3, 4.75)
    c.prism([P(3, 5.35), P(20, 5.0), P(39, 3.9), P(40, 2.95), P(30, 3.62), P(14, 4.2), P(3, 4.2)], -10.65, -9.95, (), 'silver', .08)
    c.disc(A, .65, -10.65, -9.95, 0, 'silver', .08); c.disc(A, .3, BR1, -9.85, 0, 'polish', .05); c.click = (A, w, 9.5)
    sp = M.part(f'hold_spring_{tag}', f'{zh}止逆簧', 'inferred'); sp.disc(P(-14, 5.9), .4, BR1, -10.15, 0, 'polish', .05)
    sp.tube([(*P(-14+38*n/12, 5.9-.77*math.sin(math.pi/2*n/12)), -10.3) for n in range(13)], .12, 'spring')
    for a, b in ((c.id, 'barrel_bridge'), (sp.id, 'barrel_bridge'), (sp.id, c.id), (c.id, hw.id)): M.fits(a, b)
win = M.part('winding_wheel', '上链过轮', 'photo', axis=W)
round_gear(win, NW, 'steel', 1.2, W, -13.1, BR0-.06)
win.ring(W, 1.2, WM*NW/2-1.3, -13.62, -13.05, 'silver', .18); win.ring(W, 1.2, 1.9, -13.72, -13.6, 'polish', .06)
for i, a in enumerate((90, 210, 330)):
    pscrew(f'winding_screw_{i+1}', '上链轮螺钉', polar(W, 3.0, a), -13.62, .72, 'winding_wheel', 30+50*i, depth=.4)
ws = M.part('winding_core_screw', '上链轮轴金饰', 'photo'); ws.disc(W, 1.2, -14.0, -13.7, 0, 'gold', .2); ws.disc(W, .45, -14.12, -13.98, 0, 'gold', .1); ws.arbor(-13.75, -9.9, 1.15, W)
for h in ('winding_wheel', 'barrel_bridge'): M.fits('winding_core_screw', h)
g_ = M.part('winding_guard', '上链轮护板', 'photo')           # dark steel guard over the crown of the winding wheel
g_.prism(circ(*W, 7.7, 30, 58, 122)+circ(*W, 6.65, 30, 122, 58), -13.35, BR0, (), 'spring', .15); M.fits('winding_guard', 'barrel_bridge')
barrel_top('great', '走时', BG, NL, 9.5, 6.9, 6.3, 38)          # tip and root radius, teeth: measured on the photograph (38 counted on both)
barrel_top('small', '报时', BS, NS, 7.3, 5.2, 4.75, 38)

# ====================================================================== the two gold cross pieces
def cross(tag, xy, R, rot, z0, z1, top):
    p = M.part(f'gold_cross_{tag}', '金色十字轮', 'photo')
    pts = []
    for k in range(4):
        a = rot+90*k
        for da, r, c in ((-33, .54, 1), (-29, .90, 0), (-17, 1.0, 1), (0, .84, 0), (17, 1.0, 1), (29, .90, 0), (33, .54, 1), (45, .47, 0)):
            pts.append((*polar(xy, R*r, a+da), 'c') if c else polar(xy, R*r, a+da))
    jw = [polar(xy, R*.54, rot+90*k) for k in range(4)]     # jewel holes stay inside the outline (notch at .74 R)
    p.prism(smooth(pts, 5), z0, z1, [circ(*xy, .42, 16)]+[circ(*jw[k], R*.2, 24) for k in (0, 2)], 'gold', .18)
    for k in (0, 2): p.ring(jw[k], R*.07, R*.2, z0+.15, z1, 'ruby', .14)
    p.ring(xy, .42, R*.3, z0-.18, z0+.05, 'polish', .06)
    for i, k in enumerate((1, 3)):
        pscrew(f'gold_cross_{tag}_screw_{i+1}', '十字轮螺钉', jw[k], z0, R*.17, p.id, 20+90*i)
    ax = M.part(f'gold_cross_{tag}_arbor', '十字轮轴', 'inferred'); ax.arbor(top, -1.2, .4, xy); ax.disc(xy, .75, -2.5, -2.0, 0, 'polish', .08)
    for h in ('main_plate', p.id): M.fits(ax.id, h)
    return p
cross('1', CROSS1, 4.9, 20, -11.7, -10.8, -12.6)
rg_ = M.part('gold_cross_2', '玫瑰金小桥', 'photo')
jw = (px(826, 860), px(776, 850))
rg_.prism([px(X, Y-13) for X, Y in ((748, 846), (770, 836), (792, 828), (800, 846), (822, 832), (866, 842), (858, 874), (838, 884), (806, 886), (792, 874), (776, 884), (752, 868), (762, 858))],
          -11.7, -10.8, [circ(*CROSS2, .42, 16), circ(*jw[0], .5, 16)], 'gold', .26)
rg_.prism([px(X, Y-13) for X, Y in ((786, 850), (812, 840), (850, 848), (846, 866), (800, 860))], -11.95, -11.68, [circ(*CROSS2, .7, 16)], 'gold', .2)
rg_.ring(jw[0], .5, 1.25, -11.85, -11.4, 'ruby', .2); rg_.ring(CROSS2, .42, 1.0, -12.0, -11.65, 'polish', .12)
for i, q in enumerate((jw[1], px(850, 841))): pscrew(f'gold_cross_2_screw_{i+1}', '玫瑰金桥螺钉', q, -11.7 if i == 0 else -11.95, .75, 'gold_cross_2', 20+90*i, depth=.5)
ax2 = M.part('gold_cross_2_arbor', '玫瑰金桥轴', 'inferred'); ax2.arbor(-11.9, -1.2, .4, CROSS2); ax2.disc(CROSS2, .75, -2.5, -2.0, 0, 'polish', .08)
for h in ('main_plate', 'gold_cross_2'): M.fits(ax2.id, h)
ck = M.part('gold_cross_1_cock', '十字轮弯臂', 'photo')
e1, e2 = B(-25.2, 6.5), B(-24.4, -1.0)
ck.prism(stroke([e1, B(-22.4, 8.2), B(-20.4, 6.4), B(-20.1, 4.4)], 1.15), -13.2, -12.45, (), 'polish', .22)
ck.prism(stroke([B(-21.9, 2.3), B(-22.6, 1.0), B(-23.6, -.2), e2], 1.15), -13.2, -12.45, (), 'polish', .22)
ck.disc(CROSS1, 1.6, -13.25, -12.4, .4, 'polish', .2); ck.jewel(CROSS1, -13.27, .9, -1)
for q in (e1, e2): ck.disc(q, 1.35, -13.2, -12.45, 0, 'cock', .18)
M.fits('gold_cross_1_arbor', 'gold_cross_1_cock')
for i, q in enumerate((e1, e2)):
    pscrew(f'gold_cross_cock_screw_{i+1}', '弯臂螺钉', q, -13.2, 1.0, 'gold_cross_1_cock', 15+80*i)
    pillar(f'gold_cross_cock_foot_{i+1}', q, .9, -12.45, 'gold_cross_1_cock')

# ====================================================================== keyless works near 12 o'clock: stem -> right angle -> arbor through the plate -> winding wheel
# All inferred (the photographs only show toothed wheels under the stem). Hand-wound: every rate is 0; p.hand = (turns per turn of the stem about +y, axis, centre) is for the checks and the film.
Y0, ZS = 31.9, 1.5                                             # crown wheel axis (on the stem line, x = 0); stem height
MK, MC, NP, NC, NA, NL_W = .25, .2, 8, 16, 12, 21              # spur module, crown-pair module; teeth: stem pinion, crown, arbor pinion, lower winding wheel
ZP = ZS-MC*NP/2; CR = MC*NC/2                                  # pitch plane of the crown teeth and their pitch radius
KW1 = (-.4834, 27.9293)                                        # 4.0 from the crown wheel (16+16) and 4.125 from the winding wheel axis (12+21)
def kwheel(id, zh, xy, phase=0.):
    p = M.part(id, zh, 'inferred', axis=xy); p.gear(16, MK, .05, .35, 0, 'steel', bore=.47, xy=xy, phase=phase)
    s = M.part(id+'_post', '立轴螺钉', 'inferred'); s.disc(xy, 1.0, .35, .55, 0, 'polish', .05)
    t = math.degrees(math.asin(.13/1.0))                       # real screwdriver slot: two half heads with a gap
    for o in (0, 180): s.prism(circ(*xy, 1.0, 24, 35+t+o, 215-t+o), .55, .8, (), 'polish', .05)
    M.fits(s.id, id)
    return p, s
kw1, kw1s = kwheel('keyless_wheel_1', '上链小钢轮', KW1); kw2, kw2s = kwheel('keyless_wheel_2', '离合小钢轮', (0, Y0))
M.mesh('keyless_wheel_1', 'keyless_wheel_2')
kw2s.arbor(-.9, .37, .46, (0, Y0)); M.fits(kw2s.id, 'main_plate')                     # wheel 2 turns loose on a stud
kw1s.arbor(-.3, .37, .2, KW1); M.fits(kw1s.id, 'winding_arbor')                       # wheel 1 is screwed to the top of the arbor
def turned(q, rots, at): q.update(rot=rots, at=at); return q
def along_y(p, prof): p.lathe(prof, (0, ZS), 'polish', 48, axis='y')                  # profile (r, y) about the stem line; check.py reads the proxy tubes
def proxy(p, y0, y1, r): p.tube([(0, y0, ZS), (0, y1, ZS)], r, 'steel'); p.prims[-1]['proxy'] = True
# crown (contrate) teeth on wheel 2, standing on a rim: straight radial teeth of constant section (10 degree flanks, short addendum and thin, so the pinion's
# flanks clear them at every angle; found by trial with checks/linkage.py). check.py sees only the proxy ring.
kw2.ring((0, Y0), CR-.3, CR+.3, .35, ZP-1.1*MC, 'steel', .01)
pt = math.pi*MC; half = lambda z: .15*pt-(z-ZP)*math.tan(math.radians(10))             # half thickness of a crown tooth at height z
zr, zt = ZP-1.1*MC, ZP+.6*MC
tooth = [(-half(zt), -zt), (half(zt), -zt), (half(zr), -zr), (-half(zr), -zr)]         # drawn flat as (tangential, -height), stood up and turned into place
for k in range(NC):
    kw2.revs.append(turned(dict(k='prism', ext=tooth, holes=[], z0=CR-.15, z1=CR+.15, mat='steel', bev=0.), [('x', -90), ('z', 360*(k+.5)/NC)], (0, Y0, 0)))
kw2.ring((0, Y0), CR-.15, CR+.15, zr, zt); kw2.prims[-1]['proxy'] = True
kw2.crown = dict(xy=(0, Y0), teeth=NC, m=MC, width=.3)
# the winding pinion: on the inner end of the stem, turning about the stem line, over the crown teeth
wp = M.part('winding_pinion', '上链立齿轮', 'inferred')
tmp = Part('t', '', 'inferred').gear(NP, MC, Y0+CR-.15, Y0+CR+.15, 0, 'steel', xy=(0, 0), phase=1.2/45)      # clocked to the crown teeth
wp.revs.append(turned(tmp.prims[0], [('x', -90)], (0, 0, ZS)))
along_y(wp, [(0, 33.1), (.4, 33.1), (.4, 34.2), (.55, 34.2), (.55, 36.3), (0, 36.3)])  # its tail runs in the coupling and butts on the stem
proxy(wp, Y0+CR-.15, Y0+CR+.15, MC*(NP/2+.9)); proxy(wp, 33.1, 34.2, .4); proxy(wp, 34.2, 36.3, .55)
st = M.part('stem_coupling', '柄轴接头', 'inferred')                                    # the bearing of that tail, screwed down on the plate
along_y(st, [(.57, 34.25), (1.0, 34.25), (1.0, 36.2), (.57, 36.2)]); proxy(st, 34.25, 36.2, 1.0)
st.prism(rect(0, 34.825, 3.0, 1.15), 0., .55, (), 'steel', .1)
for a, b in (('stem_coupling', 'main_plate'), ('winding_pinion', 'stem_coupling')): M.fits(a, b)
# the arbor from wheel 1 through the main plate: its pinion drives a second wheel under the barrel bridge, on the winding wheel's own arbor
wa = M.part('winding_arbor', '上链传动轴', 'inferred', axis=KW1); wa.arbor(-11.6, .35, .45)
wa.gear(NA, MK, -10.7, -9.9, 0, 'steel', xy=KW1, phase=0.)
for h in ('main_plate', 'barrel_bridge', 'keyless_wheel_1'): M.fits('winding_arbor', h)
lw = M.part('winding_lower_wheel', '上链过轮下轮', 'inferred', axis=W); lw.gear(NL_W, MK, -10.7, -9.9, 0, 'steel', xy=W, bore=1.15, phase=.59)
M.mesh('winding_arbor', 'winding_lower_wheel', 0, 0); M.fits('winding_lower_wheel', 'winding_core_screw')
yk = M.part('keyless_yoke', '离合拨叉', 'inferred')
yk.prism(smooth([(2.0, 25.9), (3.4, 26.2), (3.7, 29.5), (3.2, 33.4), (2.6, 33.3), (2.8, 29.8), (2.4, 27.6), (2.1, 26.8)], 5), 0., .6, (), 'steel', .1)
yk.screw((2.7, 26.8), .6, .55, 1, 20, .5); M.fits('keyless_yoke', 'main_plate')

# turning by hand: stem -> crown wheel (NP:NC) -> wheel 1 (16:16) -> arbor -> winding wheel (NA:NL_W) -> ratchet wheels
kw = NP/NC; ww = kw*NA/NL_W
M.crown = [('winding_pinion', 'keyless_wheel_2')]
M.rigid = [('keyless_wheel_1', 'winding_arbor'), ('winding_lower_wheel', 'winding_core_screw'), ('winding_core_screw', 'winding_wheel')]
wp.hand = (1., 'y', (0., ZS))
for i, r, c in (('keyless_wheel_2', kw, (0, Y0)), ('keyless_wheel_1', -kw, KW1), ('keyless_wheel_1_post', -kw, KW1), ('winding_arbor', -kw, KW1),
                ('winding_lower_wheel', ww, W), ('winding_core_screw', ww, W), ('winding_wheel', ww, W), *[(f'winding_screw_{n}', ww, W) for n in (1, 2, 3)],
                ('ratchet_ring_great', -ww*NW/NL, BG), ('ratchet_ring_small', -ww*NW/NS, BS)): M.parts[i].hand = (r, 'z', c)
for tag, c in (('great', BG), ('small', BS)):                  # the click work on a winding wheel goes round with it
    for i, p in M.parts.items():
        if i.startswith((f'click_{tag}_', f'click_spring_{tag}_', f'click_bar_{tag}_', f'click_bar_screw_{tag}_')): p.hand = M.parts[f'ratchet_ring_{tag}'].hand

# screws that run down into the top of a pillar or foot
for a, p in list(M.parts.items()):
    if p.zh.endswith('立柱'):
        xy = p.prims[0]['xy']
        for b, q in M.parts.items():
            if b != a and 'screw' in b and any(k['k'] == 'prism' and math.dist((sum(v[0] for v in k['ext'])/len(k['ext']), sum(v[1] for v in k['ext'])/len(k['ext'])), xy) < .5 for k in q.prims): M.fits(a, b)



# holes for the hammer arbors that run through to the strike work on the front (cut by gen_arbor.py, the plates are tiled)
if not os.environ.get('NO_ARBOR_CUT'):
    for _n, _cut in json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'arbor_cut.json'))).items():
        _p = M.parts[_n]; _new = []
        for _i, _q in enumerate(_p.prims): _new += [dict(_q, ext=e, holes=h) for e, h in _cut[str(_i)]] if str(_i) in _cut else [_q]
        _p.prims[:] = _new

def Polygon_has(q, xy):
    """is xy inside the prism's outline, clear of its holes? (even-odd ray crossing: modules stay pure python)"""
    def inside(r): return sum((a[1] > xy[1]) != (b[1] > xy[1]) and xy[0] < a[0]+(xy[1]-a[1])/(b[1]-a[1])*(b[0]-a[0]) for a, b in zip(r, r[1:]+r[:1])) % 2 == 1
    return inside(q['ext']) and not any(inside(h) for h in q['holes'])
for n in ('main_plate', 'barrel_bridge'):                      # bores for the arbor, .02 clear: the bridge carries its foot, the plate its neck
    for q in M.parts[n].prims:
        if q['k'] == 'prism' and q['z1']-q['z0'] > .5 and Polygon_has(q, KW1): q['holes'] = q['holes']+[circ(*KW1, .47, 48)]
