# both dials and every hand, exec'd at the end of module.py (same namespace).
# Everything is laid out in VIEWER coordinates of its own face (x right, y up as that face is looked at); Face mirrors x for the back.
# Angles "a" are clockwise degrees from 12 o'clock as the viewer sees them.

GL = json.load(open(os.path.dirname(os.path.abspath(__file__))+'/glyphs.json'))
WEIGHT = os.environ.get('DIAL_FONT', 'R')                      # R = regular (slightly emboldened), B = bold
STUB = .5
INK = 1.25                                                        # line weight: fine close up, still there in a 480p whole-watch frame

def Q(c, r, a): return (c[0]+r*math.sin(RAD(a)), c[1]+r*math.cos(RAD(a)))
def sec(c, r0, r1, a0, a1, step=3.):
    n = max(2, int(math.ceil(abs(a1-a0)/step))+1); A = [a0+(a1-a0)*i/(n-1) for i in range(n)]
    return [Q(c, r1, a) for a in A]+[Q(c, r0, a) for a in A[::-1]]
def inside(q, loop):
    x, y = q; n = False
    for (x0, y0), (x1, y1) in zip(loop, loop[1:]+loop[:1]):
        if (y0 > y) != (y1 > y) and x < x0+(y-y0)*(x1-x0)/(y1-y0): n = not n
    return n
def glyph(ch, font):
    """-> (advance, [(outline, holes)]) in cap heights"""
    g = GL[font][ch]; L = g['l']; depth = [sum(inside(l[0], o) for o in L if o is not l) for l in L]
    return g['a'], [(l, [h for h, e in zip(L, depth) if e == d+1 and inside(h[0], l)]) for l, d in zip(L, depth) if d % 2 == 0]
GC = {}

class Face:
    def __init__(s, part, z, sg): s.p, s.z, s.s = part, z, sg
    def P(s, q): return (s.s*q[0], q[1])
    def zz(s, h0, h1): return tuple(sorted((s.z+s.s*h0, s.z+s.s*h1)))
    def poly(s, pts, mat='ink', h=.07, holes=(), h0=0., bev=0.):
        s.p.prism([s.P(q) for q in pts], *s.zz(h0, h), [[s.P(q) for q in l] for l in holes], mat, bev)
    def disc(s, c, r, mat='ink', h=.07, h0=0., n=24): s.poly(circ(*c, r, n), mat, h, h0=h0)
    def ring(s, c, r, w=.15, mat='ink', h=.07, h0=0.):
        w *= INK if mat == 'ink' else 1
        n = 144 if r > 20 else 96 if r > 8 else 48; s.poly(circ(*c, r+w/2, n), mat, h, [circ(*c, r-w/2, n)], h0)
    def arc(s, c, r, a0, a1, w=.15, mat='ink', h=.07, h0=0.): w *= INK if mat == 'ink' else 1; s.poly(sec(c, r-w/2, r+w/2, a0, a1), mat, h, h0=h0)
    def line(s, p, q, w=.15, mat='ink', h=.07, h0=0.):
        w *= INK if mat == 'ink' else 1
        d = math.dist(p, q); nx, ny = -(q[1]-p[1])/d*w/2, (q[0]-p[0])/d*w/2
        s.poly([(p[0]+nx, p[1]+ny), (p[0]-nx, p[1]-ny), (q[0]-nx, q[1]-ny), (q[0]+nx, q[1]+ny)], mat, h, h0=h0)
    def outline(s, pts, w=.15, mat='ink', h=.07, h0=0.):
        for p, q in zip(pts, pts[1:]+pts[:1]):
            if math.dist(p, q) > 1e-3: s.line(p, q, w, mat, h, h0)
    def tick(s, c, r0, r1, a, w=.14, mat='ink', h=.06, h0=0.): s.line(Q(c, r0, a), Q(c, r1, a), w, mat, h, h0)
    # ---- type ----
    def glyphs(s, t, font, cap, place, mat, h0, h1, wide=1.):
        """place(u, v) -> viewer point; u runs along the baseline from the middle of the word, v up from mid cap height; wide < 1 condenses the letters"""
        adv = [.42 if ch == ' ' else GL[font][ch]['a']*(.62 if ch in '.|' else 1) for ch in t]
        u = -sum(adv)*cap*wide/2
        for ch, a in zip(t, adv):
            if ch != ' ':
                key = (ch, font)
                if key not in GC: GC[key] = glyph(ch, font)
                for o, holes in GC[key][1]:
                    f = lambda l: [s.P(place(u+x*cap*wide, (y-.5)*cap)) for x, y in l]
                    z0, z1 = s.zz(h0, h1)
                    s.p.revs.append(dict(k='prism', ext=f(o), holes=[f(l) for l in holes], z0=z0, z1=z1, mat=mat, bev=0.))
            u += a*cap*wide
        return sum(adv)*cap*wide
    def proxy(s, t, c, cap, rot, mat):
        """the label as the checker sees it (numbers and month names only; not meshed)"""
        z0, z1 = s.zz(0, .07); s.p.text(t, s.P(c), cap*1.4, z0, z1, deg=rot*s.s, mat=mat, font='serif', mirror=s.s < 0); s.p.prims[-1]['proxy'] = True
    def text(s, t, c, cap, rot=0., mat='ink', font=None, h=.075, h0=0.):
        """rot = counter-clockwise degrees as the viewer sees it"""
        font = font or WEIGHT; ca, sa = math.cos(RAD(rot)), math.sin(RAD(rot))
        s.glyphs(t, font, cap, lambda u, v: (c[0]+u*ca-v*sa, c[1]+u*sa+v*ca), mat, h0, h)
        if t.isdigit() or t in ROMAN or t in MONTHS: s.proxy(t, c, cap, rot, mat)
    def curved(s, t, c, r, a, cap, mat='ink', font=None, h=.075, h0=0., flip=None, wide=1.):
        """word bent along the circle r about c, centred at angle a; reads upright (tops inward on the lower half)"""
        font = font or WEIGHT
        flip = math.cos(RAD(a)) < -.02 if flip is None else flip
        def place(u, v):
            if flip: return Q(c, r-v, a-math.degrees(u/r))
            return Q(c, r+v, a+math.degrees(u/r))
        s.glyphs(t, font, cap, place, mat, h0, h, wide)
        if t.isdigit() or t in ROMAN or t in MONTHS: s.proxy(t, Q(c, r, a), cap, -a+(180 if flip else 0), mat)

ROMAN = ['XII', 'I', 'II', 'III', 'IV', 'V', 'VI', 'VII', 'VIII', 'IX', 'X', 'XI']
MONTHS = ['JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', 'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC']

def track(F, c, r0, r1, n, w=.13, every=0):
    """a chapter ring: two circles and n divisions, each every-th one twice as heavy"""
    F.ring(c, r1, .17); F.ring(c, r0, .13)
    for i in range(n): F.tick(c, r0, r1, 360*i/n, 2*w if every and i % every == 0 else w)

# ============================================================ front dial
HOUR, LEFT, RIGHT, SIX = AX['hour'], AX['left'], AX['right'], AX['six']
SEC_UL, SEC_UR = (-27.65, 13.95), (27.65, 13.95)
dial = M.part('dial_front', '正面表盘', 'photo')
dial.prism(full(42.6), 17.0, 17.5, [circ(0, 0, 1.09, 40)]+[circ(*q, STUB, 40) for q in (HOUR, LEFT, RIGHT, SIX)], 'dial', .08)
F1 = Face(dial, 17.5, 1)
O = (0., 0.)
# outer railway minute track
F1.ring(O, 39.8, .18); F1.ring(O, 38.8, .16)                  # this, the scales inside it and the sectors: measured (calibration/), at the scale of the model's own axes
for i in range(60): F1.tick(O, 38.8, 39.8, 6*i, .28 if i % 5 == 0 else .15)
# the two retrograde 0-60 scales in fifths of a second, the left one clockwise, the right one its mirror image (angles: params.json)
ZERO, SWEEP, DIV, SCALE_R = (CHRONO_SCALE[k] for k in ('zero', 'sweep', 'divisions', 'radii'))
for a0, sg in ((360-ZERO, 1), (ZERO, -1)):
    for i in range(DIV+1):
        a = a0+sg*SWEEP*i/DIV
        r0, w = (SCALE_R['long'], .13) if i % 5 == 0 else (SCALE_R['short'], .095)      # seconds (the fifth ones with a figure), 1/5 s
        F1.tick(O, r0, SCALE_R['end'], a, w)
    for k in range(13):
        a = a0+sg*SWEEP*k/12; F1.curved(str(5*k), O, SCALE_R['figures'], a, 1.4)
# makers' line replaced by a plain divider
F1.arc(O, 37.85, 170, 190, .14)

# ---- 12 o'clock: applied gold Roman hours, moon-age ring of 29 1/2 days, four phase apertures
for i, t in enumerate(ROMAN):
    t = 'IIII' if i == 4 else t
    F1.curved(t, (HOUR[0]+.16, HOUR[1]-.2), 14.45, 30*i, 3.05, 'ink', 'B', .06, 0.)          # shadow edge: applied gold reads on white
    F1.curved(t, HOUR, 14.45, 30*i, 3.05, 'gold', 'B', .19, .08)      # flat enough for the hour hand to pass over
F1.ring(HOUR, 11.55, .18); F1.ring(HOUR, 10.6, .11); F1.ring(HOUR, 6.85, .16)
for i in range(59): F1.tick(HOUR, 10.6, 11.55, 360*i/59, .11)
for t, d in (('29½', 0), ('5', 5), ('10', 10), ('15', 15), ('20', 20), ('25', 25)):
    a = 360*d/29.5; F1.curved(t, HOUR, 8.9, a, 1.75, flip=90 < a < 250)
for a in (0, 90, 180, 270):
    q = Q(HOUR, 5.05, a)
    F1.disc(q, 1.75, 'navy' if a != 180 else 'steel', .05, n=40)
    if a in (90, 270):
        F1.poly([Q(q, 1.75, b) for b in range(0, 181, 9)] if a == 90 else [Q(q, 1.75, b) for b in range(180, 361, 9)], 'silver', .09, h0=.05)
    F1.ring(q, 1.85, .2, 'steel', .12)

# ---- 9 o'clock: minutes dial 5..60 with the 12|13 window and the outer C arc
track(F1, LEFT, 9.65, 10.55, 60)
for i in range(12):
    a = 30*(i+1); F1.curved(str(5*i+5), LEFT, 8.15, a, 1.85, flip=100 < a % 360 < 260)
F1.ring(LEFT, 6.85, .16)
box = [(LEFT[0]+x, LEFT[1]+y) for x, y in ((-2.3, -3.6), (2.3, -3.6), (2.75, -5.95), (-2.75, -5.95))]
F1.poly(box, 'dial', .05); F1.outline(box, .15, h=.1); F1.line((LEFT[0], LEFT[1]-3.6), (LEFT[0], LEFT[1]-5.95), .13, h=.1)
F1.text('12', (LEFT[0]-1.25, LEFT[1]-4.8), 1.3, h=.12); F1.text('13', (LEFT[0]+1.25, LEFT[1]-4.8), 1.3, h=.12)
F1.arc(LEFT, 12.55, 216, 304, .15); F1.arc(LEFT, 11.55, 216, 304, .13); F1.line(Q(LEFT, 12.55, 216), Q(LEFT, 11.55, 216), .14)
F1.outline(sec(LEFT, 11.55, 14.3, 304, 316, 4.), .14); F1.text('C', Q(LEFT, 12.95, 310), 1.35, 50, font='B')

# ---- 3 o'clock: 1..12 with the inner 1..19 ring and the outer M arc
track(F1, RIGHT, 9.65, 10.55, 60)
for i in range(12):
    a = 30*i; F1.curved(str(i or 12), RIGHT, 8.25, a, 1.8, flip=100 < a < 260)
F1.ring(RIGHT, 6.85, .1)
for i, t in enumerate(['19', '1', '3', '5', '7', '9', '11', '13', '15', '17']):
    a = 36*i; F1.curved(t, RIGHT, 5.75, a, 1.1, flip=100 < a < 260); F1.disc(Q(RIGHT, 5.75, a+18), .2, n=12)
F1.ring(RIGHT, 4.45, .14)
F1.arc(RIGHT, 12.55, 46, 130, .15); F1.arc(RIGHT, 11.55, 46, 130, .13); F1.line(Q(RIGHT, 12.55, 46), Q(RIGHT, 11.55, 46), .14)
F1.outline(sec(RIGHT, 11.55, 14.3, 130, 143, 4.), .14); F1.text('M', Q(RIGHT, 12.95, 136.5), 1.3, 43, font='B')

# ---- 6 o'clock: 2..30 ring, 60 seconds in halves, radial dates, Hebrew line, year window
F1.ring(SIX, 16.35, .19); F1.ring(SIX, 12.9, .15)      # six: radii at the scale of the front axes too (calibration/)
for i in range(15):
    a = 24*i; F1.curved(str(2*i or 30), SIX, 14.65, a, 2.3, flip=100 < a < 260); F1.disc(Q(SIX, 14.65, a+12), .42)
track(F1, SIX, 10.45, 11.15, 120, .09, every=5)                  # estimated from a press photograph, as the radii below are (checks/landmarks.json)
for t, a in (('60', 0), ('30', 90), ('60', 180), ('30', 270)):
    F1.curved(t, SIX, 12.0, a, 1.05, flip=a == 180)
DATES = ['04.10', '23.09', '12.10', '30.09', '19.09', '09.10', '28.09', '16.09', '05.10', '25.09', '12.10', '02.10', '21.09', '11.10', '30.09', '19.09', '07.10', '27.09', '15.09']
for i, t in enumerate(DATES):
    a = -117+13*i; F1.text(t, Q(SIX, 7.9, a), 1.05, 90-a if a >= 0 else 270-a)
F1.curved('רופיכ םוי', SIX, 4.15, 0, 1.05, font='H')
for q in ((0, 2.3), (-3.1, -1.9), (3.1, -1.9)):
    c = (SIX[0]+q[0], SIX[1]+q[1]); F1.disc(c, .46, 'steel', .09); F1.line((c[0]-.35, c[1]-.2), (c[0]+.35, c[1]+.2), .12, h=.12)
crescent = sec(SIX, 5.15, 10.45, 127, 233)                    # its foot is the seconds track: the year window reaches down to 10.3
F1.outline(crescent, .13)
WINF = FRONT_DIAL['windows']                                    # the page writes into these (params.json)
(yx, yy), (cw, ch) = WINF['year']['at'], WINF['year']['size']
for i in range(4):
    c = (yx+cw*(i-1.5), yy)
    F1.poly(rect(*c, cw, ch), 'dial', .1); F1.outline(rect(*c, cw, ch), .13, h=.14); F1.text('5775'[i], c, 2.25, h=.18)

# ---- Hebrew apertures at 4 and 8 o'clock: sunken rectangles
(wx, wy), (ww, wh) = WINF['hebrew']['at'], WINF['hebrew']['size']
for sx, word in ((1, 'תמוז'), (-1, "ג׳")):
    c = (wx*sx, wy)
    F1.poly(rect(*c, ww, wh), 'dial', .06); F1.outline(rect(*c, ww-.25, wh-.25), .25, 'silver', .34); F1.outline(rect(*c, ww, wh), .11)
    F1.text(word[::-1], c, 1.6, font='H', h=.12)

# ---- the two small fan sectors with their own pairs of gold hands
def curved_cell(F, c, r0, r1, a0, a1):
    F.outline(sec(c, r0, r1, a0, a1, 6.), .13)
F1.poly(sec(SEC_UL, 6.45, 11.15, 24, 50), 'dial', .04); curved_cell(F1, SEC_UL, 8.95, 11.15, 24, 50); curved_cell(F1, SEC_UL, 8.95, 11.15, 50, 75); curved_cell(F1, SEC_UL, 8.95, 11.15, 75, 99)
curved_cell(F1, SEC_UL, 6.45, 8.95, 50, 75); curved_cell(F1, SEC_UL, 6.45, 8.95, 75, 100)
for t, r, a in (('SIL', 10.05, 37), ('NIGHT', 10.05, 62.5), ('CHI', 10.05, 87), ('PS', 7.7, 62.5), ('GS', 7.7, 87.5)):
    F1.curved(t, SEC_UL, r, a, 1.05, flip=False)
curved_cell(F1, SEC_UR, 6.45, 8.85, -100.2, -75.8); curved_cell(F1, SEC_UR, 6.45, 8.85, -75.8, -50.6)
# one strip outside N and C, from nothing at the foot of N widening to the A at its top
strip = [(t, -100.2+74.8*t) for t in (i/24 for i in range(25))]
F1.outline([Q(SEC_UR, 8.85+2.33*t*(2-t), a) for t, a in strip]+[Q(SEC_UR, 8.85, a) for t, a in strip[::-1]], .13)
for t, r, a in (('A', 10.1, -31.6), ('C', 7.7, -62), ('N', 7.75, -88)): F1.text(t, Q(SEC_UR, r, a), 1.3, 0 if t == 'A' else -a)              # N and C tops outward, A upright

# ============================================================ hands
def lance(L, w, u0=.6):
    """slender lance with its belly near two thirds"""
    return [(u0, w*.3), (L*.34, w*.42), (L*.6, w), (L*.74, w*.9), (L*.92, w*.25), (L, .04)]
def leaf(L, w, u0=.6): return [(u0, w*.32), (L*.22, w*.55), (L*.5, w), (L*.72, w*.62), (L*.9, w*.2), (L, .04)]
def dauphine(L, w, u0=.6): return [(u0, w*.55), (L*.18, w), (L*.4, w*.85), (L, .04)]
class Hand:
    """a part turning on the axis q of face sg; a = clockwise from 12 as that face is seen"""
    def __init__(s, n, zh, q, z0, z1, a, mat, rate=0., ri=STUB, ro=1.05, sg=1, src='photo', hubmat=None):
        if n in HANDS: assert HANDS[n]['drawn'] == a, n; rate = -sg*HANDS[n]['speed'] if HANDS[n]['law'] == 'gear' else 0.
        s.p = M.part(n, zh, src, axis=(q[0], q[1]), rate=rate); s.q, s.z, s.mat, s.sg = q, (z0, z1), mat, sg
        a = RAD(90-a) if sg > 0 else RAD(90+a); s.c, s.s = math.cos(a), math.sin(a)
        if ro: s.p.ring(q, ri, ro, z0, z1, hubmat or mat, .06)
    def T(s, u, v): return (s.q[0]+u*s.c-v*s.s, s.q[1]+u*s.s+v*s.c)
    def poly(s, pts, holes=(), dz=0.):
        s.p.prism([s.T(*q) for q in pts], s.z[0]+dz, s.z[1]-dz, [[s.T(*q) for q in h] for h in holes], s.mat, .05); return s
    def sym(s, half): return s.poly(half+[(u, -v) for u, v in half[::-1]])
    def bar(s, u0, u1, w): return s.poly([(u0, w/2), (u0, -w/2), (u1, -w/2), (u1, w/2)])
def stub(n, zh, q, z0, z1, s=1, r=.75, mat='gold', cap=.22):
    p = M.part(n, zh, 'inferred'); p.disc(q, STUB, z0, z1, 0, 'steel', .03)
    cz = sorted((z1 if s > 0 else z0, (z1+cap) if s > 0 else (z0-cap))); p.disc(q, r, cz[0], cz[1], 0, mat, .08)
    return p
for n, zh, q in (('stub_hour', '时盘针轴', HOUR), ('stub_left', '左盘针轴', LEFT), ('stub_right', '右盘针轴', RIGHT), ('stub_six', '下盘针轴', SIX)):
    stub(n, zh, q, 17.0, 18.45)
Z1, Z2, Z3 = (17.72, 17.92), (17.99, 18.17), (18.23, 18.41)

# centre: minute hand on the movement arbor (top), the two chronograph hands below it on C's tubes
for n, zh, z, a, rate, ri, ro in (('hand_chrono', '计时秒针', (18.70, 18.95), 124.6, CHRONO_RATE, 1.05, 2.0), ('hand_split', '追针', (19.15, 19.40), 235.4, SPLIT_RATE, .81, 1.75)):
    h = Hand(n, zh, O, *z, a, 'blue', rate, ri, ro)
    tip = CHRONO_SCALE['radii']['hand']
    h.poly([(ri+.4, .24), (tip, .09), (tip, -.09), (ri+.4, -.24)])                        # hair-thin counter hand
    h.bar(-11.9, -ri-.4, .36)
    ringc = (-13.45, 0.)
    h.p.ring(h.T(*ringc), 1.25, 1.75, *z, 'blue', .05)
h = Hand('hand_minute', '中心分针', O, 19.60, 19.88, 41, 'blue', CENTRE_RATE, .56, 1.55)
h.sym([(1.2, .28), (18, .42), (27.5, .98), (30.5, .84), (35, .3), (38.6, .03)])
h.sym([(-12.4, .03), (-10, .62), (-7, .5), (-1.2, .28)])
cp = M.part('centre_cap', '分针帽', 'inferred', (0, 0), CENTRE_RATE); cp.disc(O, .95, 20.0, 20.28, 0, 'polish', .08)

# 12 o'clock: blue spade hour hand and two gold ones
h = Hand('hand_hour', '时针', HOUR, *Z1, 307, 'blue', -1/120, ro=.95)
h.sym([(.6, .3), (5.4, .26), (6.1, .6), (7.1, 1.38), (8.0, 1.5), (9.0, 1.18), (10.2, .5), (11.2, .28), (15.2, .04)])
h = Hand('hand_hour_zone', '第二时区针', HOUR, *Z2, 281, 'gold'); h.sym(leaf(7.2, .5))
h = Hand('hand_moon', '月龄指针', HOUR, *Z3, 185, 'gold', src='photo'); h.sym([(.6, .26), (3.0, .55), (6.5, .2), (9.0, .14)])
h.poly([(8.9, .12), (10.6, .85), (10.3, .95), (8.3, .0), (10.3, -.95), (10.6, -.85), (8.9, -.12)])
# 9 o'clock
h = Hand('hand_left_long', '左盘长针', LEFT, *Z1, 319, 'gold'); h.sym(leaf(11.3, .58))
h = Hand('hand_left_short', '左盘短针', LEFT, *Z2, 62, 'steel'); h.sym(leaf(7.4, .52))
h = Hand('hand_left_third', '左盘小针', LEFT, *Z3, 195, 'gold'); h.sym(dauphine(4.9, .6))
# 3 o'clock
h = Hand('hand_right_long', '右盘长针', RIGHT, *Z1, 137, 'gold'); h.sym(leaf(12.6, .58))
h = Hand('hand_right_short', '右盘短针', RIGHT, *Z2, 341, 'gold'); h.sym(dauphine(5.9, .62))
h = Hand('hand_right_third', '右盘小针', RIGHT, *Z3, 67, 'steel'); h.sym(leaf(10.0, .46))
# 6 o'clock: wavy gold date hand, thin blue seconds, short gold
h = Hand('hand_date', '日历指针', SIX, *Z1, 275, 'gold', ro=1.0)
wave = [(.9+.2*i, .34*math.sin(2*pi*i*.2/1.45) if 3.5 < .9+.2*i < 11.3 else 0.) for i in range(60) if .9+.2*i <= 12.4]
h.poly([(u, v+.16) for u, v in wave]+[(u, v-.16) for u, v in wave[::-1]])
h.p.ring(h.T(13.3, 0), .55, .95, *Z1, 'gold', .05)
h = Hand('hand_six_short', '下盘短针', SIX, *Z2, 251, 'gold', src='photo'); h.sym(dauphine(5.4, .55))
h = Hand('hand_seconds', '秒针', SIX, *Z3, 36, 'blue', -6.0, ro=.9)
h.poly([(.6, .2), (10.7, .08), (10.7, -.08), (.6, -.2)]).poly([(-.6, .16), (-3.6, .16), (-3.6, -.16), (-.6, -.16)])
h.p.disc(h.T(-3.6, 0), .48, *Z3, 0, 'blue', .05)
# the four-hand sector indicators: gold pivots on the dial
for tag, zh, c, angs in (('ul', '左上扇形', SEC_UL, (71, 90)), ('ur', '右上扇形', SEC_UR, (-31, -87))):
    stub(f'stub_sec_{tag}', zh+'针轴', c, 17.5, 18.45, r=.95)
    for i, (a, z) in enumerate(zip(angs, (Z1, Z2))):
        h = Hand(f'hand_sec_{tag}_{i+1}', f'{zh}指针{i+1}', c, *z, a % 360, 'gold'); h.sym(leaf(8.4, .5))

# ============================================================ back dial, plate z -17.2..-17.6, print on -17.6
STAR = AX['back_star']
BL, BR = AX['back_left'], AX['back_right']                       # named from the front: BL is seen on the RIGHT of the back view
GAUGE = tuple(BACK_DIAL['gauge']['pivot'])                       # concentric with the dial: the sun hand turns on it and reads the outer ring
V_STAR = tuple(BACK_DIAL['star']); V_L, V_R = (-BR[0], BR[1]), (-BL[0], BL[1])           # viewer coords of the back face
FANS = BACK_DIAL['fans']; OPEN_R = BACK_DIAL['opening']; FAN_L, FAN_R = (-FANS['pivot'][0], FANS['pivot'][1]), tuple(FANS['pivot'])
bd = M.part('dial_back', '背面表盘', 'photo')
bd.prism(full(42.6), -17.6, -17.2, [circ(*TB, OPEN_R-.06, 120)]+[circ(*q, STUB, 40) for q in (STAR, BL, BR, GAUGE)], 'dial', .08)
F2 = Face(bd, -17.6, -1)
# ---- outer calendar: day ticks, months with dates, zodiac, seasons (radii estimated from a press photograph: checks/landmarks.json)
RO, RD, RM, RZ, RS = 39.45, 38.7, 36.6, 34.5, 32.5             # rim; inner ends of the day ticks, the months, the zodiac; the season ring
SIDE_R = 10.45; BAND = (15.7, 18.4)                             # outer radius of the two subdials; the grey date band of the star chart
def covered(q, gap=.08):
    """under the date band or a subdial, where the calendar rings are not printed"""
    return math.dist(q, V_STAR) <= BAND[1]+gap or min(math.dist(q, V_L), math.dist(q, V_R)) <= SIDE_R+gap
F2.ring(O, RO, .17); F2.ring(O, RD, .13); F2.ring(O, RM, .15); F2.ring(O, RZ, .13)
free = [i/2 for i in range(720) if not covered(Q(O, RS, i/2))]     # the season ring is interrupted by the date band and the two subdials
spans = []
for a in free:
    if spans and a-spans[-1][1] <= .5: spans[-1][1] = a
    else: spans.append([a, a])
for a0, a1 in spans: F2.arc(O, RS, a0, a1, .13)
yang = lambda doy: (doy-79)/365.*360                             # clockwise from 12; March equinox on top
for d in range(365): F2.tick(O, RD if d % 5 == 0 else 38.95, RO, yang(d+1), .13 if d % 5 == 0 else .09)
def near_red(a, m=2.6): return min(abs((a-k+180) % 360-180) for k in (0, 90, 180, 270)) < m
start = [1, 32, 60, 91, 121, 152, 182, 213, 244, 274, 305, 335]
for mi, (name, d0) in enumerate(zip(MONTHS, start)):
    F2.tick(O, RM, RD, yang(d0), .2)
    a = yang(d0+4.4); F2.curved(name, O, 37.65, a, 1.4, font='B')
    for n in (10, 15, 20, 25, 30):
        a = yang(d0+min(n-1.0, 28.0))
        a = yang(d0+max(n-1.0, 10.0) if n == 10 else d0+min(n-1.0, 28.0))
        if n == 10: a = yang(d0+9.8)
        if (mi == 1 and n == 30) or near_red(a, 3.2): continue
        F2.curved(str(n), O, 37.65, a, 1.3)
SIGNS = ['ARIES', 'TAURUS', 'GEMINI', 'CANCER', 'LEO', 'VIRGO', 'LIBRA', 'SCORPIO', 'SAGITTARIUS', 'CAPRICORN', 'AQUARIUS', 'PISCES']
for i, t in enumerate(SIGNS):
    a = 30*i+15; F2.tick(O, RZ, RM, 30*i, .14); F2.curved(t, O, 35.55, a, 1.5, font='B')
for t, a in (('SPRING', 46), ('SUMMER', 137), ('AUTUMN', 229), ('WINTER', 317)): F2.curved(t, O, 33.5, a, 1.45, font='B')
for a, t, off in ((0, 'EQ', 3.6), (90, 'SOL', 4.6), (180, 'EQ', -3.6), (270, 'SOL', -4.6)):
    u = (math.sin(RAD(a)), math.cos(RAD(a))); n = (math.cos(RAD(a)), -math.sin(RAD(a)))
    for k in (-.55, 0, .55):
        at = lambda r: (u[0]*r+n[0]*k, u[1]*r+n[1]*k)
        r0 = next(RS+i/20 for i in range(100) if not covered(at(RS+i/20), 0.))
        F2.line(at(r0), at(RO), .2, 'red', .09)
    F2.curved(t, O, 35.55 if t == 'EQ' else 33.5, a+off, 1.15, 'red', 'B', .1, flip=True if t == 'SOL' else None)
# ---- retrograde date arc 1..31 on its grey band
F2.poly(sec(V_STAR, *BAND, -94, 94), 'silver', .05); F2.outline(sec(V_STAR, *BAND, -94, 94), .15, h=.09)
for i in range(16):
    a = -86.5+173*i/15; F2.curved(str(2*i+1), V_STAR, 17.05, a, 1.85, h=.11)
    if i < 15: F2.disc(Q(V_STAR, 17.05, a+173/30), .3, h=.1)
# ---- hour arcs 17..7 above and 20..4 below the sky disc
for i in range(11):
    a = -74+14.8*i; F2.curved(str(17-i), V_STAR, 13.75, a, 1.5, flip=False)
F2.arc(V_STAR, 11.75, -75, 75, .13)
for i in range(41):
    a = -74+3.7*i; F2.tick(V_STAR, 11.75, 12.75 if i % 4 == 0 else 12.35, a, .16 if i % 4 == 0 else .1)
for t, a in zip(['4', '3', '2', '1', '23', '22', '21', '20'], (122, 137, 151, 165, 195, 209, 223, 238)):
    F2.text(t, Q(V_STAR, 13.05, a), 1.2)
F2.arc(V_STAR, 11.7, 114, 174, .13); F2.arc(V_STAR, 11.7, 186, 246, .13)
for i in range(33):
    a = 120+3.75*i
    if not 174 < a < 186: F2.tick(V_STAR, 11.7, 12.3 if i % 4 == 0 else 12.05, a, .14 if i % 4 == 0 else .1)
# ---- white mask over the sky disc: horizon window, month window, E N W
def horizon(a):
    c = math.cos(RAD(a)); r = -3.2*c+math.sqrt((3.2*c)**2-3.2**2+8.0**2); return max(r, 10.85) if 112 < a < 248 else r
hole1 = [Q(V_STAR, horizon(a), a) for a in sorted([3*i for i in range(120)]+[111.9, 112.1, 247.9, 248.1])]
hole2 = sec(V_STAR, 8.35, 10.85, -73, 73)
F2.poly(circ(*V_STAR, 11.25, 144), 'dial', .26, [hole1, hole2], h0=.16)
F2.ring(V_STAR, 11.17, .12, 'dial', .26)
F2.outline(hole1, .13, 'silver', .3, .16); F2.outline(hole2, .13, 'silver', .3, .16)
for t, a, r in (('N', 0, 6.95), ('E', 270, 9.7), ('W', 90, 9.7)): F2.text(t, Q(V_STAR, r, a), 1.5, h=.33, h0=.26)
F2.text('S', Q(V_STAR, 13.8, 180), 1.3)                           # below the mask, between the hours 23 and 1, without a pointer
for a, r in ((0, 5.45), (270, 8.3), (90, 8.3)):
    F2.outline([Q(Q(V_STAR, r, a), .7, a+180), Q(Q(V_STAR, r, a), .65, a+60), Q(Q(V_STAR, r, a), .65, a-60)], .17, h=.31, h0=.26)
# ---- side dials
track(F2, V_L, 9.66, SIDE_R, 60)                                 # minutes of the second time zone
track(F2, V_R, 9.66, SIDE_R, 52, every=4)                        # ISO weeks, a heavier mark at every numeral
for i, t in enumerate(ROMAN):
    F2.curved('IIII' if i == 4 else t, V_L, 8.2, 30*i, 1.9, wide=.78)
F2.ring(V_L, 7.1, .12)
for i, t in enumerate(['SUN', 'MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT']):
    a = 360*i/7; F2.curved(t, V_L, 5.65, a, 1.3, font='B', flip=90 < a < 270)
F2.ring(V_L, 4.31, .14)
for i in range(13):
    a = 360*i/13; F2.curved(str(4*i or 52), V_R, 8.2, a, 1.9, flip=100 < a < 260)
F2.ring(V_R, 7.1, .12)
for i, t in enumerate(['JAN', 'MAR', 'MAY', 'JUL', 'SEP', 'NOV']*2):
    a = 30*i; F2.curved(t, V_R, 5.65, a, 1.05, flip=90 < a < 270, wide=.62); F2.disc(Q(V_R, 5.65, a+15), .18, n=10)
F2.ring(V_R, 4.31, .14)
# ---- equation of time under the sky disc: minutes -15..+16 (params.json, back_dial.gauge: the page reads the same), no arc under the ticks
V_G = (0., GAUGE[1]); EQ = BACK_DIAL['gauge']; G0, G1, G5 = EQ['marks']
for m in range(EQ['minutes'][0], EQ['minutes'][1]+1):
    F2.tick(V_G, G0, G5 if m % 5 == 0 else G1, 180+EQ['deg_per_minute']*m, .16 if m % 5 == 0 else .11)
F2.text('-0+', (0, V_G[1]-4.4), 1.2, font='B')
F2.text('15', Q(V_G, 8.3, 135), 1.4, 45); F2.text('15', Q(V_G, 8.3, 225), 1.4, -45)
# ---- the two fans beside the tourbillon (sunrise / day length, sunset / night length); scales: params.json, back_dial.fans, which the page reads too
def spread(t, c, r, a, cap, span):                              # a word filling the measured angle
    w = sum(.42 if ch == ' ' else GL['B'][ch]['a'] for ch in t)*cap
    F2.curved(t, c, r, a, cap, font='B', flip=True, wide=math.radians(span)*r/w)
NUDGE = {('l', 4): 3., ('r', 16): 4.5, ('r', 19): 4.5}          # end figures printed off their marks, clear of the border
for sx, k, c in ((-1, 'l', FAN_L), (1, 'r', FAN_R)):
    m = (lambda a: a) if sx > 0 else (lambda a: 360-a)          # a given for the right-hand fan (clockwise from 12)
    A0, A1 = FANS['from'], FANS['to']
    def side(r, a, sg): return a+sg*math.degrees(math.asin(.6/r))        # straight borders .6 outside the end marks, short of the pivot
    F2.outline([Q(c, r, m(side(r, A0, -1)+(side(r, A1, 1)-side(r, A0, -1))*i/n)) for r, n, I in ((17.0, 32, range(33)), (4.45, 16, range(16, -1, -1))) for i in I], .14)
    for ring, r0, major, r1, num, cap in (('outer', 13.48, 12.6, 14.57, 15.67, 1.55), ('inner', 7.42, 6.55, 8.38, 9.56, 1.6)):
        S = FANS[ring]; n = S['divisions']; at = lambda i: A0+(A1-A0)*i/n
        for i in range(n+1):
            big = (i-S['tick'][k]) % FANS['per_hour'] == 0; F2.tick(c, major if big else r0, r1, m(at(i)), .16 if big else .12)
        for i in range(S['tick'][k], n+1, FANS['per_hour']):
            h = S['hour'][k]+(i-S['tick'][k])//FANS['per_hour']; F2.curved(str(h), c, num, m(at(i)+NUDGE.get((k, h), 0.)), cap, flip=True)
    spread('DAY LENGTH' if sx < 0 else 'NIGHT LENGTH', c, 11.6, m(126), 1.05, 42 if sx < 0 else 49)
    spread('SUNRISE' if sx < 0 else 'SUNSET', c, 5.5, m(122 if sx < 0 else 128), 1.05, 50 if sx < 0 else 47)
# ---- small apertures (centres: params.json, back_dial; the page writes into them)
WIN = BACK_DIAL['windows']; DN, LY, GRE, DAY = (tuple(WIN[k]) for k in ('daynight', 'leap', 'gre', 'day'))
F2.disc(DN, 1.55, 'gold', .12, n=40); F2.ring(DN, 1.85, .45, 'silver', .24)
F2.disc(LY, 1.6, 'silver', .1, n=40); F2.ring(LY, 1.85, .3, 'silver', .24); F2.text('3', LY, 1.6, h=.14)
for c, w, hh in ((GRE, 3.9, 3.2), (DAY, 2.3, 2.5)):
    F2.poly(rect(*c, w, hh), 'silver', .08); F2.outline(rect(*c, w+.2, hh+.2), .2, 'silver', .26)
F2.text('GRE', (GRE[0], GRE[1]+.45), 1.15, mat='red', font='B', h=.14); F2.text('GMT -5', (GRE[0], GRE[1]-1.05), .6, mat='ink', font='B', h=.14)
F2.text('2', DAY, 1.6, font='B', h=.14)

# polished 45 degree chamfer of the tourbillon opening, flush with the dial
tr = M.part('tourbillon_bezel', '陀飞轮窗圈', 'photo')
tr.lathe([(11.95, -17.2), (OPEN_R-.06, -17.2), (OPEN_R, -17.62), (OPEN_R-.14, -17.66)], xy=TB, mat='polish', a=144)

# sky disc: navy, constellation lines and stars, the month scale round its rim
sky = M.part('sky_disc', '星空盘', 'photo', axis=STAR)
sky.disc(STAR, 11.05, -17.70, -17.6, STUB, 'navy', .02)
FS = Face(sky, -17.70, -1)
seed = [11]
def rnd():
    seed[0] = (seed[0]*1103515245+12345) % 2**31; return (seed[0] >> 8 & 0xffff)/65536
for k in range(17):                                              # constellations: short random walks with a star at every joint
    r, a = (1.8+5.6*((k*7) % 17)/16, k*137.5)
    q = Q(V_STAR, r, a); head = rnd()*360; pts = [q]
    for i in range(2+int(rnd()*4)):
        head += (rnd()-.5)*150; q = Q(q, .65+rnd()*.85, head)
        if 1.3 < math.dist(q, V_STAR) < 8.0: pts.append(q)
        else: break
    for p0, p1 in zip(pts, pts[1:]): FS.line(p0, p1, .1, 'sky', .04)
    for p0 in pts: FS.disc(p0, .15+.07*(rnd() > .7), 'sky', .05, n=8)
for i in range(150):
    q = Q(V_STAR, 1.3+6.9*math.sqrt(rnd()), rnd()*360); FS.disc(q, .05+.03*(i % 5 == 0), 'sky', .04, n=6)
for i, (t, a) in enumerate(zip(['MAR', 'APR', 'MAY', 'JUN', 'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC', 'JAN', 'FEB'], range(-75, 285, 30))):
    FS.curved(t, V_STAR, 9.45, a, 1.05, 'sky', 'B', .05, flip=True)
    FS.tick(V_STAR, 9.0, 10.85, a+15, .2, 'red', .05)
    for j in range(1, 6): FS.tick(V_STAR, 10.35, 10.85, a+15+5*j, .09, 'sky', .04)

# back stubs and hands: every hand warm gold
for n, zh, q, z in (('stub_back_star', '星盘针轴', STAR, -18.34), ('stub_back_left', '背左针轴', BL, -18.39), ('stub_back_right', '背右针轴', BR, -18.39), ('stub_back_gauge', '时差针轴', GAUGE, -18.75)):
    stub(n, zh, q, z, -17.2, s=-1, r=.6 if q == GAUGE else .75, cap=.22 if q == GAUGE else .12)      # the sun hand sweeps over the other three
h = Hand('hand_back_star', '星盘指针', STAR, -18.3, -18.08, 325, 'gold', sg=-1); h.sym(lance(15.55, .36))      # reaches the 1-31 scale
h.p.ring(h.T(16.0, 0), .4, .68, -18.3, -18.08, 'gold', .05)
def pair(n, zh, q, angs, lens):
    for i, (tag, zt) in enumerate((('long', (-18.15, -17.95)), ('short', (-18.39, -18.19)))):
        h = Hand(f'{n}_{tag}', zh+('长针', '短针')[i], q, *zt, angs[i], 'gold', sg=-1); h.sym(leaf(lens[i], (.55, .6)[i]))
pair('hand_back_right', '背左盘', BR, (41, 119), (10.2, 7.9))            # seen on the left; lengths as in the photograph
pair('hand_back_left', '背右盘', BL, (194, 271), (10.2, 5.6))            # seen on the right
h = Hand('hand_back_day', '背左盘星期针', BR, -17.92, -17.74, 271, 'gold', sg=-1); h.sym(leaf(5.9, .6))      # lowest of three
h = Hand('hand_back_gauge', '时差指针', GAUGE, -18.56, -18.38, 163, 'gold', sg=-1, ro=1.0); h.sym(leaf(6.3, .4))
h = Hand('hand_back_sun', '太阳针', GAUGE, -18.73, -18.59, 110, 'gold', sg=-1, ro=1.15, src='photo')
h.sym([(.8, .26), (14, .3), (30, .16), (37.4, .04)])
h.bar(-10.2, -.8, .34)
sun = (-11.7, 0.)
h.p.ring(h.T(*sun), 1.0, 1.55, -18.73, -18.59, 'gold', .04)
for k in range(12):
    t = RAD(30*k); h.poly([(sun[0]+r*math.cos(t+d), r*math.sin(t+d)) for r, d in ((1.45, -.2), (2.15, 0), (1.45, .2))])
for tag, zh, sx, c, angs in (('l', '日出扇形', -1, FAN_L, (206, 256)), ('r', '日落扇形', 1, FAN_R, (101, 155))):
    q = (-c[0], c[1])
    stub(f'stub_back_fan_{tag}', zh+'针轴', q, -18.39, -17.2, s=-1, r=.95, cap=.12); M.fits(f'stub_back_fan_{tag}', 'dial_back')      # the cap stays under the sun hand
    for i, (a, L, z) in enumerate(zip(angs, (14.2, 7.8), ((-18.12, -17.95), (-18.36, -18.18)))):
        h = Hand(f'hand_back_fan_{tag}{i+1}', f'{zh}指针{i+1}', q, *z, a, 'gold', sg=-1); h.sym(leaf(L, .5))

M.fits('tourbillon_bezel', 'dial_back')
# stubs turn with their hands, as the arbors that end under them do
for _h, _v in HANDS.items():
    for _n in _v['shaft']:
        if _n in M.parts: M.parts[_n].rate = M.parts[_h].rate; M.parts[_n].axis = M.parts[_n].axis or M.parts[_h].axis
