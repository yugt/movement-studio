"""Positions shared by gen_shapes.py (offline, shapely) and module.py (Blender + checker). mm, seen from the front."""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__)))) if os.path.dirname(os.path.dirname(os.path.abspath(__file__))) not in sys.path else None
from contract import AX
def pol(c, r, a): return (round(c[0]+r*math.cos(math.radians(a)), 3), round(c[1]+r*math.sin(math.radians(a)), 3))
def meet(a, ra, b, rb, side=1):
    """point at distance ra from a and rb from b; side picks the intersection (+1 = left of a->b)"""
    d = math.dist(a, b); x = (ra*ra-rb*rb+d*d)/(2*d); h = math.sqrt(ra*ra-x*x); u = ((b[0]-a[0])/d, (b[1]-a[1])/d)
    return (round(a[0]+x*u[0]-side*h*u[1], 3), round(a[1]+x*u[1]+side*h*u[0], 3))
# ---------------- front train (module .30 everywhere)
MF = .30
HOUR, LEFT, RIGHT, SIX = (AX[k] for k in ('hour', 'left', 'right', 'six'))
H24 = meet(HOUR, MF*(36+72)/2, LEFT, MF*(11+77)/2, -1)                 # 24-hour wheel; 10/70 did not reach from HOUR to LEFT
IDL = pol(HOUR, MF*36, -10)                                           # date idler
W62 = meet(IDL, MF*(10+62)/2, RIGHT, MF*(8+80)/2, 1)                   # date reduction
BIG = pol(RIGHT, MF*(14+90)/2, -105)                                  # large spoked wheel, top plane
SL = pol(LEFT, MF*(14+48)/2, -130)                                    # steel wheel by the left arbor
SH = pol(H24, MF*(56+30)/2, 165)                                      # steel wheel by the 24-h wheel
SI = pol(IDL, MF*(40+24)/2, 68)
# front layer 1: star wheels (centre, radius, points, first point angle)
STARS = dict(star_month=((-9.5, -11.5), 4.8, 12, 8), star_week=((6.3, -9.6), 4.2, 7, 90), star_leap=((-13.5, -23.6), 4.6, 10, 0), star_moon=((5.4, -28.4), 4.2, 8, 20), star_year=((27.3, 8.6), 3.8, 8, 0))
PROG = ((-3.6, 27.8), 4.6)
# jumpers: star -> (direction of the valley it sits in, side of the arm, arm length)
JUMPERS = dict(star_month=(200, -1, 7.2), star_week=(250, 1, 7.0), star_leap=(265, 1, 6.4), star_moon=(42, -1, 6.0), star_year=(285, -1, 6.4))
# front bridges: pillars of each, main nodes (arbors)
BR = dict(
 bridge_24h=dict(nodes=[H24], feet=[(-15.5, 21.6), (-4.0, 5.6), (-21.3, 7.6)]),
 bridge_date=dict(nodes=[IDL, W62], feet=[(6.5, 27.5), (24.75, 22.9), (10.0, 8.0)]),
 bridge_big=dict(nodes=[BIG, RIGHT], feet=[(30.0, -12.5), (8.5, -25.5), (9.0, -3.6)]),
 bridge_left=dict(nodes=[LEFT, SL], feet=[(-32.2, 2.5), (-13.0, -5.0), (-18.0, -13.5)]))
# ---------------- back train
BI = AX['centre']; BSTAR, BL, BR_ = AX['back_star'], AX['back_left'], AX['back_right']          # params.json, back_dial
# The arbors come from params.json through contract.AX; the idlers only carry motion, so their size is chosen to reach (every ratio stays 1:1 through an idler).
N_CL, N_CR, N_Z = 51, 44, 32                                          # teeth: left idler, right idler, the two idlers of the second time zone
WA = meet(BI, .25*(10+40)/2, BSTAR, .30*(10+60)/2, -1)
CL = meet(BSTAR, .30*(10+N_CL)/2, BL, .30*(N_CL+70)/2, -1)
M1 = pol(BR_, .30*(12+60)/2, 90)
CR = meet(BSTAR, .30*(10+N_CR)/2, M1, .30*(N_CR+59)/2, 1)
def zigzag(a, b, end, mid):
    """two equal idlers between a and b: links end, mid, end, the middle one parallel to a-b, both idlers right of a->b (below)"""
    d = math.dist(a, b); u = ((b[0]-a[0])/d, (b[1]-a[1])/d); x = (d-mid)/2; h = math.sqrt(end*end-x*x)
    return tuple((round(p[0]+k*x*u[0]+h*u[1], 4), round(p[1]+k*x*u[1]-h*u[0], 4)) for p, k in ((a, 1), (b, -1)))
ZA, ZB = zigzag(BI, BR_, .25*(28+N_Z)/2, .25*N_Z)
BPOSTS = [((-27.0, 19.0), -12.2), ((-19.0, -8.0), -12.7), ((-6.0, 30.0), -12.2), ((15.0, 27.0), -12.2), ((24.0, 15.0), -12.2), ((26.0, -15.0), -12.7)]
BSTARS = dict(back_star_decl=((-13.4, 24.5), 4.0, 12, 10), back_star_zodiac=((5.5, 29.0), 3.8, 12, 0), back_star_equation=((-24.0, -17.5), 4.2, 10, 0), back_star_tide=((24.0, -20.5), 4.0, 8, 0))
BJUMPERS = dict(back_star_decl=(175, 1, 6.0), back_star_zodiac=(10, -1, 5.8), back_star_equation=(100, 1, 6.0), back_star_tide=(95, -1, 6.0))
# ---------------- levers: centre line, half widths, z, swing
LEVERS = dict(
 month_lever=(((-26.5, -9.5), (-22.0, -14.6), (-15.6, -16.6), (-9.0, -18.2), (-4.6, -17.0), (-2.0, -13.6)), (1.0, 1.25, .8, .75, .65, .3), (11.0, 11.62), (-.8, .8)),
 date_lever=(((28.0, -8.0), (22.8, -12.0), (20.6, -19.0), (14.0, -21.4), (8.0, -18.6), (3.4, -17.2)), (1.0, 1.3, .9, .7, .6, .3), (11.0, 11.62), (-.8, .8)),
 cam_lever=(((-10.8, 28.6), (-15.0, 27.6), (-19.2, 24.2), (-23.4, 19.4)), (1.0, .9, .7, .3), (11.0, 11.62), (-.8, .8)),
 top_lever_low=(((-23.5, -19.0), (-17.5, -20.5), (-11.0, -17.5), (-5.0, -13.5), (-1.0, -8.0)), (1.2, 1.0, .85, .7, .35), (14.9, 15.5), (-.7, .7)),
 top_lever_foot=(((20.0, -23.8), (15.0, -28.0), (8.5, -26.5), (3.5, -23.8), (-4.0, -26.0), (-10.0, -30.0)), (1.2, .9, .8, .9, .65, .3), (14.9, 15.5), (-.6, .6)))
def jumper(S, r, n, a0, d, side, L):
    """-> nose direction phi (nearest valley), pivot, spring foot, frame vectors"""
    step = 360/n; phi = a0+step/2+round((d-a0-step/2)/step)*step; c, s = math.cos(math.radians(phi)), math.sin(math.radians(phi)); t = (-s*side, c*side)
    w = lambda rad, tan: (S[0]+rad*c+tan*t[0], S[1]+rad*s+tan*t[1])
    return phi, w(r+1.15, L), w(r+3.4, L*.95), w
