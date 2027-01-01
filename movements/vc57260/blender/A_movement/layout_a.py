"""Shared data for module A: arbor positions and bridge outlines (pure python; gen.py and module.py both read it)."""
import math
from kit import *

def mat_mesh(a, b, na, nb): return 2*math.dist(a, b)/(na+nb)
def toward(a, b, d): u = math.dist(a, b); return (a[0]+(b[0]-a[0])*d/u, a[1]+(b[1]-a[1])*d/u)

# ---- arbors (mm, seen from front)
C = AX['centre']; D = AX['drive']
BG = B(10.7, 9.2); BS = B(-10, 12)                      # great (going) barrel and small (striking) barrel
P3 = (-6.9, -2.0); P4 = (-13.75, -5.45)
# going train: centre 68 -> P3(8 | 40) -> P4(10 | 36) -> drive 12 : 8.5 * 4 * 3 = 102
m0 = mat_mesh(BG, C, 84, 20); m1 = mat_mesh(C, P3, 68, 8); m2 = mat_mesh(P3, P4, 40, 10); m3 = mat_mesh(P4, D, 36, 12)
PE = toward(P4, (-22.6, -9.6), m3*(36+15)/2)             # extra train wheel seen on the photo
# striking train
S1 = (10.5, 1.0); S2 = (17.5, -6.5); S3 = (22.8, -11.3); S4 = (18.3, -13.8); S5 = (19.0, -20.0)
k0 = mat_mesh(BS, S1, 96, 14); k1 = mat_mesh(S1, S2, 36, 18); k2 = mat_mesh(S2, S3, 40, 12); k3 = mat_mesh(S3, S4, 36, 10); k4 = mat_mesh(S4, S5, 24, 10)
SI = toward(BS, B(-3.5, 2.4), k0*(96+16)/2)              # idle wheel under the centre jewel
# winding: crown wheel meshing both ratchet rings
WM, NW, NS, NL = .275, 44, 67, 90
def _isect(a, r, b, s):
    d = math.dist(a, b); x = (r*r-s*s+d*d)/(2*d); h = math.sqrt(r*r-x*x); ex, ey = (b[0]-a[0])/d, (b[1]-a[1])/d
    return max(((a[0]+x*ex-h*ey*k, a[1]+x*ey+h*ex*k) for k in (1, -1)), key=lambda q: q[1])
W = _isect(BG, WM*(NL+NW)/2, BS, WM*(NS+NW)/2)

CROSS1 = B(-21.2, 3.2); CROSS2 = (-18.6, -20.9)

# ---- bridge outlines, traced on the back photo (grid units, converted with B)
def g(pts): return [(*B(p[0], p[1]), *p[2:]) for p in pts]
def arc_g(r, a0, a1, n=24): return [(r*math.cos(math.radians(a0+(a1-a0)*i/n)), r*math.sin(math.radians(a0+(a1-a0)*i/n))) for i in range(n+1)]
_low = [(-23.6, 8.6), (-19.5, 9.0), (-17.2, 6.8), (-15.0, 4.3), (-12.0, 4.4), (-9.5, 3.3), (-6.0, 3.4), (-3.6, 5.0), (-1.8, 6.6), (.4, 6.3), (2.6, 5.7), (4.6, 3.3), (7.2, 1.6), (11.0, .9), (15.5, 1.3), (17.8, 2.6), (20.6, 3.4), (20.6, 6.2), (24.6, 5.6)]
BARREL_BRIDGE = [B(*p) for p in arc_g(26.6, 14, 161, 40)] + smooth([B(*p) for p in _low], 5, closed=False)
def px(X, Y, *c): return ((600-X)*.0891, (603-Y)*.0891, *c)   # pixel of rev/ref/tt_back.jpg -> mm, seen from the front
CENTRE_BRIDGE = smooth([px(*q) for q in ((363, 556), (385, 551), (410, 562), (440, 571), (483, 568), (510, 556), (532, 543), (562, 537), (600, 537), (640, 546), (662, 567), (690, 586),
    (728, 599), (800, 595), (846, 577, 'c'), (870, 590), (888, 611, 'c'), (856, 652, 'c'), (822, 640), (790, 634), (756, 635), (718, 647), (690, 662), (660, 674), (625, 678),
    (589, 679), (540, 674), (500, 652), (461, 634), (411, 626), (368, 618, 'c'), (360, 590))], 6)
# screw positions (tt_back.jpg pixels, radius mm)
SCREWS_BB = [(560, 229, 1.05), (510, 247, 1.3), (722, 250, 1.7), (766, 275, 1.2), (287, 409, 1.25), (268, 443, 1.45), (648, 234, .85), (944, 468, 1.15), (954, 506, 1.35), (342, 385, 1.0)]
SCREWS_CB = [(386, 586, 1.3), (486, 620, 1.15), (850, 601, 1.35)]
# footprint of the tourbillon bridge block (module T) stands on this seat
SEAT = [(11.75, TB[1]-4.8), (14.5, TB[1]-4.8), (14.5, TB[1]+5.0), (11.75, TB[1]+5.0)]

# lower bridge under the tourbillon (between the hammers), and the screws / jewels on it
def _sec(r0, r1, a0, a1): return circ(0, 0, r1, 48, a0, a1)+circ(0, 0, r0, 48, a0, a1)[::-1]
LOWER = _sec(23.5, 35.4, 232, 305)
LOWER_SCREWS = [(-14.0, -28.0, 1.5), (-4.8, -32.6, 1.2), (4.3, -32.4, 1.0), (14.2, -27.8, 1.5)]
LOWER_JEWELS = [(-9.2, -31.2), (9.0, -31.2), (17.4, -24.8)]

STRIKE_PLATE = _sec(25.6, 35.2, 307, 343)
STRIKE_PLATE_SCREWS = [((28.4, -18.9+4.2), 1.6), ((20.6, -26.0), 1.4)]
