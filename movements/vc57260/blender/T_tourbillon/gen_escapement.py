"""Swiss lever escapement, 15 club teeth -> escapement.json: outlines and the running table. Needs shapely; module.py, the films and the page only read the result.
Local frame: wheel axis O at (0, 0), lever axis P at (0, C), balance staff S at (0, C+PS). The wheel runs clockwise (seen from +z). psi = clockwise angle of the lever.
Nothing about the wheel's motion is prescribed: at each lever angle it advances until a tooth touches a stone."""
import json, math, os
from shapely.affinity import rotate, translate
from shapely.geometry import LineString, Point, Polygon, box
from shapely.ops import unary_union as U
rad = math.pi/180
Z, R, RT = 15, 2.0, 1.955                        # teeth; heel and toe radius of the club teeth
C = R/math.cos(30*rad); PS = 2.141               # the stones span 2.5 teeth: tangents at 30 deg either side of the line of centres
PIN_R, PIN, CLR, LIFT = .36, .055, .008, 26.     # impulse pin: orbit, radius, clearance in the slot; half lift angle of the balance
psi_of = lambda b: math.degrees(math.atan2(PIN_R*math.sin(b*rad), PS-PIN_R*math.cos(b*rad)))
BANK = psi_of(LIFT)                              # the lever lies on its banking pins at +-BANK
LOCK, LAST, WIDE, DRAW = 1.9, .9, .205, 13.      # deg of lever from bank to unlocking; from release to the other bank; stone width mm; draw deg
ARM = .13; P = (0., C); S = (0., C+PS); pol = lambda r, a: (r*math.cos(a*rad), r*math.sin(a*rad)); cw = lambda g, a, o=(0, 0): rotate(g, -a, origin=o)

def tooth(a):                                    # clockwise is forward: toe in front, impulse face rising back to the heel, front flank undercut
    return Polygon([pol(1.52, a+5.0), pol(1.62, a+5.4), pol(RT, a), pol(R, a+4.6), pol(1.90, a+5.6), pol(1.66, a+9.4), pol(1.52, a+13.5)])
def wheel():
    rim = Point(0, 0).buffer(1.56, 32).difference(Point(0, 0).buffer(1.30, 32)); hub = Point(0, 0).buffer(.36, 16)
    arms = [rotate(box(-.085, .2, .085, 1.4), 90*k+20, origin=(0, 0)) for k in range(4)]
    return U([rim, hub, *arms, *[tooth(24*k) for k in range(Z)]]).difference(Point(0, 0).buffer(.12, 12))

def corner(rp, psi, rad_w, side):
    """point of the lever at distance rp from P that lies on the wheel circle rad_w when the lever stands at psi; given at psi = 0"""
    d = C; a = math.acos((d*d+rad_w**2-rp**2)/(2*d*rad_w)); q = Point(rad_w*math.sin(a)*side, rad_w*math.cos(a)); return cw(q, -psi, P)
def stone(side):                                 # side -1 entry (left), +1 exit (right)
    rl = C*math.sin(30*rad)
    if side < 0: L = corner(rl, -BANK+LOCK, RT, -1); D = corner(rl-WIDE, BANK-LAST, R, -1)
    else:        L = corner(rl, BANK-LOCK, RT, 1);   D = corner(rl+WIDE, -BANK+LAST, R, 1)
    # locking face from L outwards: along the wheel radius, turned by the draw angle so that the tooth pulls the stone in
    out = math.degrees(math.atan2(L.y, L.x)); f = out-DRAW
    ux, uy = pol(1, f); n = .72; bx, by = D.x-L.x, D.y-L.y; k = bx*ux+by*uy; wx, wy = bx-k*ux, by-k*uy
    return Polygon([(L.x, L.y), (D.x, D.y), (L.x+n*ux+wx, L.y+n*uy+wy), (L.x+n*ux, L.y+n*uy)])

def lever(stones):
    arms = []
    for g in stones:
        seat = g.difference(Point(0, 0).buffer(R+.13, 64)); m = seat.centroid
        arms += [LineString([P, (m.x, m.y)]).buffer(ARM), seat.buffer(.08, join_style=2).difference(Point(0, 0).buffer(R+.11, 64))]
    tail = Polygon([(-.10, C), (.10, C), (.065, C+1.35), (.25, C+PS-.42), (.21, C+PS-.255), (-.21, C+PS-.255), (-.25, C+PS-.42), (-.065, C+1.35)])
    body = U([Point(P).buffer(.24, 24), tail, *arms]); sweep = []
    for k in range(-1200, 1201):                 # everything the pin and the staff pass through, seen from the lever
        b = k*.1; a = psi_of(max(-LIFT, min(LIFT, b))); q = Point(S[0]+PIN_R*math.sin(b*rad), S[1]-PIN_R*math.cos(b*rad)).buffer(PIN+CLR, 12)
        sweep.append(cw(q, -a, P))
    sweep += [cw(Point(S).buffer(.235, 24), a, P) for a in (-BANK, 0, BANK)]
    g = body.difference(U(sweep)); g = max(g.geoms, key=lambda x: x.area) if g.geom_type == 'MultiPolygon' else g
    return g.difference(Point(P).buffer(.10, 12)).simplify(.002)

def block():
    """the raised end of the cock, over the hairspring and just clear of the wheel; a banking pin on the upper side of each arm"""
    g = box(-.74, C-.6, .74, C+.4).intersection(Point(S).buffer(2.62, 64)).difference(Point(S).buffer(1.99, 64)).difference(Point(0, 0).buffer(R+.07, 96)); pins = []
    for st, psi, side in ((ENTRY, BANK, -1), (EXIT, -BANK, 1)):
        m = st.difference(Point(0, 0).buffer(R+.13, 64)).centroid; a = math.atan2(m.y-C, m.x); q = (P[0]+.58*math.cos(a)-side*math.sin(a)*(ARM+PINB+.004), P[1]+.58*math.sin(a)+side*math.cos(a)*(ARM+PINB+.004)); q = cw(Point(q), psi, P); pins.append((q.x, q.y)); g = g.union(q.buffer(PINB+.06))
    return max(getattr(g, 'geoms', [g]), key=lambda x: x.area), pins
PINB = .05
W = wheel(); ENTRY, EXIT = stone(-1), stone(1); LEV = lever((ENTRY, EXIT)); BLOCK, PINS = block(); near = U([tooth(24*k) for k in range(-1, 10)])
EPS = 2e-6
def hit(th, psi): g = cw(near, th); return g.intersection(cw(U([ENTRY, EXIT]), psi, P)).area > EPS
def furthest(psi, th, most=14.):
    """wheel angle (clockwise) at which a tooth meets a stone, starting from a free position at or a little behind th"""
    while hit(th, psi): th -= .01                # draw: a stone on its way out pushes the wheel back
    lim = th+most
    while th < lim and not hit(th+.05, psi): th += .05
    lo, hi = th, th+.05
    for _ in range(12): m = (lo+hi)/2; lo, hi = (lo, m) if hit(m, psi) else (m, hi)
    return lo
def run(start=None, n=260):
    """one full swing there and back -> [(s, wheel)] for each half; s = balance angle / LIFT"""
    th = start; out = []
    for way in (1, -1):
        rows = []
        for k in range(n+1):
            s = way*(-1+2*k/n); psi = psi_of(LIFT*s); th = furthest(psi, th); rows.append((round(way*s, 5), th))
        out.append(rows)
    return out

if __name__ == '__main__':
    th0 = furthest(-BANK, 0.); A, B = run(run(th0)[1][-1][1]); base = A[0][1]
    for n, r in (('entry', A), ('exit', B)):
        w = [x[1]-r[0][1] for x in r]; j = max(range(1, len(w)), key=lambda i: w[i]-w[i-1]); u = next(i for i in range(1, len(w)) if w[i] > .02)
        print(f'{n}: advance {w[-1]:.3f} deg, recoil {min(w):.3f}, unlocks after {psi_of(LIFT*r[u][0])+BANK:.2f} of {2*BANK:.2f} deg, impulse until {psi_of(LIFT*r[j-1][0])+BANK:.2f}, drop {w[j]-w[j-1]:.2f} deg')
        assert abs(w[-1]-12) < .5 and min(w) < -.02 and .3 < w[j]-w[j-1] < 3.2, n
    assert abs(B[-1][1]-base-24) < 1e-2
    def table(r):                                # the drop is given a short time, always behind the contact angle; a few rows are enough
        w = [x[1]-r[0][1] for x in r]; s = [x[0] for x in r]; cap = 12/.45
        for i in range(1, len(w)): w[i] = min(w[i], w[i-1]+cap*(s[i]-s[i-1]))
        keep = [i for i in range(len(w)) if i % 4 == 0 or i == len(w)-1]
        return [[round(s[i], 4), round(w[i]-.004*(0 < i < len(w)-1), 4)] for i in keep]
    ring = lambda q: [[round(x, 4), round(y, 4)] for x, y in q.coords[:-1]]; poly = lambda g: [ring(g.exterior), [ring(h) for h in g.interiors]]
    lay = lambda g: poly(cw(g, base % 24))
    d = dict(about='Swiss lever escapement designed for this model (inferred); made by gen_escapement.py', C=round(C, 5), PS=PS, R=R, pin_r=PIN_R, pin=PIN, lift=LIFT, bank=round(BANK, 5),
             wheel=lay(W), block=ring(BLOCK.exterior), banks=PINS, pin_b=PINB, lever=poly(LEV), entry=ring(ENTRY.exterior), exit=ring(EXIT.exterior), there=table(A), back=table(B))
    json.dump(d, open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'escapement.json'), 'w'), separators=(',', ':')); print('BANK', round(BANK, 3), 'rows', len(d['there']), 'lever parts', LEV.geom_type)
