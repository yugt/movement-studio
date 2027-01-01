"""Working strike linkage (minute repeater principle) -> strike.json. Run with the venv python.
Three racks share one arbor R. Released, each falls clockwise until its feeler rests on a snail (hour, quarter, minute). The strike train then turns the hour rack back;
its pin collects the quarter rack, then the minute rack. Every rack tooth that passes a trip pallet cocks a hammer once. Counts follow from the geometry (see strike_kin.py).
Layout and shapes: inferred (principle: standard repeater work); hammer places: photo."""
import json, math, os, sys
H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.dirname(H))
from kit import *
import check as CK
from shapely.affinity import rotate
from shapely.geometry import Polygon, Point, LineString
from shapely.ops import unary_union
R = (-3.4, -3.0); S1 = (-4.114, 4.903); RT, RR, RI = 22.55, 22.0, 20.7                     # rack arbor; minute+quarter snail arbor; tooth tip, root, inner rim radius
Z = dict(H=(1.55, 1.95), M=(2.15, 2.5), Q1=(2.7, 3.05), Q2=(3.25, 3.6)); ZB = (3.82, 4.28)
pol = lambda c, r, a: (c[0]+r*math.cos(math.radians(a)), c[1]+r*math.sin(math.radians(a))); ang = lambda c, q: math.degrees(math.atan2(q[1]-c[1], q[0]-c[0])) % 360
S2 = pol(R, 7.9, 160); HP = [q for q, z in HAMMER_FEET]
PM, PQ, PH, NOTE = 1.9, 5.0, 2.1, 1.0; SM, SQ, SH = 2.0, 30.0, 46.5                   # tooth pitch and dead angle of the minute, quarter, hour rack (deg)
DROP = dict(M=lambda n: SM+PM*n+.5, Q=lambda n: SQ+PQ*n+.8, H=lambda n: SH+PH*n+.42)  # rack angle when the feeler rests on step n
L = 6.9; TIP = dict(M=.08, Q=.28, H=.24)
def seg(c, r0, r1, a0, a1): return Polygon(circ(*c, r1, max(8, int(abs(a1-a0)*1.2)), a0, a1)+circ(*c, r0, max(8, int(abs(a1-a0)*1.2)), a0, a1)[::-1])
def bar(p, q, w0, w1=None):
    w1 = w1 or w0; d = math.dist(p, q); nx, ny = (p[1]-q[1])/d, (q[0]-p[0])/d; return unary_union([Polygon([(p[0]+nx*w0, p[1]+ny*w0), (q[0]+nx*w1, q[1]+ny*w1), (q[0]-nx*w1, q[1]-ny*w1), (p[0]-nx*w0, p[1]-ny*w0)]), Point(p).buffer(w0, 16), Point(q).buffer(w1, 16)])
def curve(pts, w0, w1):
    q = smooth(pts, 6, closed=False); n = len(q)-1; return unary_union([bar(q[i], q[i+1], w0+(w1-w0)*i/n, w0+(w1-w0)*(i+1)/n) for i in range(n)])
def tooth(a, w): return Polygon([pol(R, RR-.05, a), pol(R, RT, a-.03), pol(R, RT, a-.22), pol(R, RR-.05, a-w)])       # steep face leads (CCW)
def soft(g, r=.35): return g.buffer(-r*.5, 8).buffer(r, 8).buffer(-r*.5, 8)
# ---- hammers: ST = swing from the drawn pose to the gong (head within .02), REST = where the hammer sits, just short of it (both magnitudes; toward the gong is + for 0-2, - for 3, 4)
def _gongs():
    d = json.load(open(H+'/geo.json'))['parts']
    def solids(x):
        p = Module('B').part('x', 'x', 'inferred')
        for m, a, k in x['prims']: getattr(p, m)(*a, **k)
        return [t for q in p.prims for t in CK.slabs(q)]
    gs = [t for x in d if x['id'].startswith('gong_') for t in solids(x)]; out = []
    for i in range(5):
        pairs = []
        for h, a, b in solids(next(x for x in d if x['id'] == f'hammer_{i}')):
            o = [g for g, c, e in gs if min(b, e)-max(a, c) > .02]
            if o: pairs.append((h.simplify(.003), unary_union(o).simplify(.003)))
        gap = lambda q: min(rotate(h, q, origin=HP[i]).distance(o) for h, o in pairs); sgn = 1 if i < 3 else -1; q = 0.
        rmax = max(math.dist(c, HP[i]) for h, o in pairs for c in h.envelope.exterior.coords)
        while True:
            g = gap(sgn*q)
            if g <= .019: break
            q += max(.002, math.degrees((g-.015)/rmax))
            if q > 12: raise SystemExit(f'STRIKE FAIL: hammer {i} never reaches a gong')
        out.append(round(q, 4))
    return out
ST = _gongs(); REST = [round(a-.6, 4) for a in ST]
# ---- engagement angles of the five pallets, and tooth positions (body angles at home)
OFF = {0: 3., 1: 6., 2: 3., 3: 3., 4: 5.}; P = {i: ang(R, HP[i])+OFF[i] for i in OFF}   # the tip leads its pivot, so it leaves the tooth within one pitch
ORDER = {4: 0, 3: 1, 2: 2, 0: 3}; QL = {0: 'Q1', 3: 'Q1', 2: 'Q2', 4: 'Q2'}
TM = [P[1]+SM+PM*j for j in range(1, 15)]; TH = [P[4]+SH+PH*j for j in range(1, 13)]; TQ = {i: [P[i]+SQ+PQ*j-NOTE*ORDER[i] for j in range(1, 4)] for i in ORDER}
# ---- feelers and snails
def tipang(c, n, k): return FEEL[k]-DROP[k](n)
FEEL = dict(M=ang(R, S1)+16.5+DROP['M'](14), Q=ang(R, S1)+19+DROP['Q'](3), H=ang(R, S2)+16+DROP['H'](12)); SNC = dict(M=S1, Q=S1, H=S2)
def contact(k, n): t = pol(R, L, tipang(R, n, k)); c = SNC[k]; return math.dist(t, c)-TIP[k], ang(c, t)                    # snail radius under the tip, direction from the snail centre
TIME = tuple(map(float, os.environ['STRIKE_TIME'].split(':'))) if 'STRIKE_TIME' in os.environ else (3, 58.5); TIME = (int(TIME[0]), TIME[1])                                                                                                         # shown time: 3 h, 3 quarters, 13 minutes
BEAK = dict(M=29, Q=17, H=27)
J = .9                                                                                        # surprise piece: lost motion of the two loose snails (minutes of arbor turn = 5.4 deg)
LEAD = .2                                                                                      # minute edges are cut early by the lag of the feeler's width (reading changes about .1 min past an edge)
lead = lambda v: {1: 0., 14: .09}.get(v % 15, LEAD)                                            # first edge after a quarter stays (minute 0 must read at quarter + J); the last one lags less
def eff(m): q = 15*math.floor(m/15); return q+J if m-q < J else m                             # where the snails really stand: flicked J ahead at each quarter, waiting for the arbor
def feeler(k):
    """beak along the circle on which the tip travels, so its flank never touches a higher step"""
    b, w = BEAK[k], TIP[k]; pts = [(pol(R, L, FEEL[k]+b*f/16), w+(.42-w)*min(1, f/16*1.3)) for f in range(17)]
    return unary_union([bar(p, q, u, v) for (p, u), (q, v) in zip(pts, pts[1:])]+[bar(pol(R, 1.2, FEEL[k]+b+6), pts[-1][0], .8, .42)])
def snail(k):
    """outline as it stands at TIME: step n lies under the feeler during its own minute / quarter / hour. The snails of S1 turn CCW 6 deg a minute, the hour snail CCW 30 deg an hour."""
    now = eff(TIME[1]) if k in 'MQ' else TIME[0]+.5;               # the hour snail sits on a star wheel and jumps: always centred on its step
    per, N = dict(M=(1, 60), Q=(15, 4), H=(1, 12))[k]; w = dict(M=6., Q=90., H=30.)[k]/per; out = []
    start = lambda v: v*per+(J/2 if k == 'Q' or (k == 'M' and v % 15 == 0) else -lead(v) if k == 'M' else 0)     # quarter changes sit in the middle of the jumped-over window, never under the probe
    for v in range(N):
        n = v % 15 if k == 'M' else v if k == 'Q' else (v or 12); rr, d = contact(k, n); wv = (start(v+1)-start(v))*w; out.append((d+(now-start(v))*w, wv, rr-.02))      # sector v covers u0-wv .. u0
    f = lambda a: min([rr for u0, wv, rr in out if (u0-a) % 360 <= wv] or [min(out, key=lambda o: min((o[0]-a) % 360, (a-o[0]) % 360))[2]])
    m = 1440 if k == 'M' else 720; pts = [(f(360*i/m)*math.cos(2*pi*i/m), f(360*i/m)*math.sin(2*pi*i/m)) for i in range(m)]
    # cut away whatever the falling beak would meet on its way to the right step (as if the feeler itself were the milling cutter)
    from shapely.affinity import translate
    g = Polygon(pts).buffer(0); c = SNC[k]; path = {}; cut = []
    for v in range(N):
        n = v % 15 if k == 'M' else v if k == 'Q' else (v or 12)
        if n not in path: d = DROP[k](n)-.12; b = feeler(k); path[n] = translate(unary_union([rotate(b, -d*i/60, origin=R) for i in range(61)]), -c[0], -c[1])
        # times at which step v is really read (effective time: nothing inside [quarter, quarter+J))
        if k == 'M': ts = [v+x for x in (J, .95, .99)] if v % 15 == 0 else [v-lead(v)+x for x in ((.02, .12, .5, .88, .98, 1.+LEAD-.02) if v % 15 == 14 else (.12, .5, .88))]
        elif k == 'Q': ts = [15*v+x for x in (J, 1., 1.3, 2., 4., 7.5, 11., 14., 14.5, 14.75, 14.9, 14.98)]
        else: ts = [v+x for x in (.35, .5, .65)]
        for t in ts: cut.append(rotate(path[n], (now-t)*w, origin=(0, 0)))
    g = g.difference(unary_union(cut)); g = max(g.geoms, key=lambda q: q.area) if hasattr(g, 'geoms') else g
    return list(g.exterior.coords)[:-1]
hub = lambda r: Point(R).buffer(r, 32)
PIN_A, PIN_R, PIN = 318.2, 10.5, .38; edge = PIN_A+math.degrees(math.asin(PIN/PIN_R))                                     # pick-up pin on the hour rack, pushes the lugs of the others
def lug(): return seg(R, PIN_R-.9, PIN_R+.9, edge+.15, edge+6)
GEO = {}
rim = lambda a0, a1: seg(R, RI, RR, a0, a1)
arm = lambda a, w0=1.0, w1=.6, r1=RI+.4: bar(pol(R, 1.2, a), pol(R, r1, a), w0, w1)
GEO['M'] = unary_union([soft(unary_union([hub(1.9), arm(TM[0]+5), arm(TM[-1]-4, .9), rim(TM[0]-2.2, TM[-1]+1.2), bar(R, pol(R, PIN_R, edge+5), .8, .7), feeler('M')])), feeler('M'), lug()]+[tooth(a, PM*.5) for a in TM]).buffer(0)
GEO['H'] = unary_union([soft(unary_union([hub(2.1), arm(TH[0]+6, 1.1), arm(TH[-1]-4, 1.0), rim(TH[0]-2.5, TH[-1]+1.2), bar(R, pol(R, PIN_R, PIN_A), .9, .6), feeler('H')])), feeler('H')]+[tooth(a, PH*.5) for a in TH]).buffer(0)
for lv in ('Q1', 'Q2'):
    ids = [i for i in ORDER if QL[i] == lv]; ids.sort(key=lambda i: P[i]); g = [hub(1.8)]
    for i in ids: a0, a1 = TQ[i][0]-2.4, TQ[i][-1]+1.2; g += [rim(a0, a1), arm((a0+a1)/2, 1.0, .75)]
    if lv == 'Q1': g += [feeler('Q'), rim(TQ[ids[0]][0], TQ[ids[1]][-1])]
    g += [bar(R, pol(R, PIN_R, edge+5), .8, .7)]
    GEO[lv] = unary_union([soft(unary_union(g)), lug()]+([feeler('Q')] if lv == 'Q1' else [])+[tooth(a, 1.05) for i in ids for a in TQ[i]]).buffer(0)
for k in GEO: GEO[k] = GEO[k].difference(Point(R).buffer(.5, 24)); GEO[k] = max(GEO[k].geoms, key=lambda g: g.area) if hasattr(GEO[k], 'geoms') else GEO[k]
# ---- pallets (hammers 0-2, ride on the hammer arbor) and trip levers (3, 4: they reverse the motion)
ENG = {0: .22, 1: .22, 2: .22, 3: .26, 4: .30}                                                                          # depth of the pallet tip inside the tooth circle
def pv(i): return pol(R, RT+1.25, P[i]+3.9)                                                                                # hinge of the pawl on its carrier
def pawl(i):
    """hinged nose: a falling rack lifts it with the backs of the teeth; the returning rack presses it against its stop and so turns the carrier"""
    v = pv(i); o = pol(R, RT+2.3, P[i]+3.9); nose = Polygon([pol(R, RT-ENG[i], P[i]), pol(R, RT-ENG[i]+.05, P[i]+.32), pol(R, RT+.75, P[i]+3.3), v, pol(R, RT+1.55, P[i]+3.0), pol(R, RT+.6, P[i]+.2)])
    return unary_union([Point(v).buffer(.44, 24), nose, bar(v, o, .26, .2)]).difference(Point(v).buffer(.2, 20))
def stop_pin(i): return pol(R, RT+2.1, P[i]+3.9-math.degrees(.38/(RT+2.1)))
def body(i, c, w): v = pv(i); return unary_union([bar(c, v, w, .42), bar(v, stop_pin(i), .4, .26)])
def pallet(i): c = HP[i]; return unary_union([Point(c).buffer(1.15, 24), body(i, c, .8)]).difference(Point(c).buffer(.64, 24))
LV = {3: pol(R, 25.6, P[3]-OFF[3]), 4: pol(R, 28.75, P[4]-OFF[4])}; LO = {3: 27.3, 4: 30.7}                                # lever pivots, radius of the outer end; post 4 stands outside the tourbillon's base ring
def lever(i): c = LV[i]; return unary_union([Point(c).buffer(1.05, 24), body(i, c, .75), bar(c, pol(R, LO[i], P[i]-OFF[i]), .7, .4)]).difference(Point(c).buffer(.46, 24))
def trip_rigid(i):
    """what the hammer's front piece can touch: pallet / lever plate with its two pins, as really drawn"""
    return unary_union([(pallet(i) if i < 3 else lever(i)).simplify(.012), Point(pv(i)).buffer(.19, 32), Point(stop_pin(i)).buffer(.15, 32)])
def pin_at(i):
    """drive pin of hammers 0-2, drawn pose: clockwise of the pallet, .025 free of the resting trip when the hammer is at the gong (turned +ST)"""
    c = HP[i]; obs = trip_rigid(i); b = ang(c, pv(i)); gap = lambda u: obs.distance(Point(pol(c, 2.3, u+ST[i])))-.26
    u = b-ST[i]-10
    while gap(u) < .025:
        u -= .05
        if u < b-ST[i]-80: raise SystemExit(f'STRIKE FAIL: no place for the drive pin of hammer {i}')
    while gap(u+.002) >= .025: u += .002
    return pol(c, 2.3, u)
def hammer_arm(i):
    """front arm of hammers 3, 4: clockwise of the lever's outer end, .025 free of the resting lever when the hammer is at the gong (turned -ST)"""
    w = .4+(.56 if i == 3 else .46); obs = trip_rigid(i)
    arm = lambda e: bar(HP[i], pol(R, LO[i]+.05, P[i]-OFF[i]-math.degrees((w+e)/LO[i])), .8, .35); gap = lambda e: rotate(arm(e), -ST[i], origin=HP[i]).distance(obs)
    lo, hi = -.3, 3.
    if gap(hi) < .025: raise SystemExit(f'STRIKE FAIL: no place for the front arm of hammer {i}')
    while hi-lo > 1e-3: m = (lo+hi)/2; lo, hi = (lo, m) if gap(m) >= .025 else (m, hi)
    return arm(hi)
HOOK = pol(R, 26.8, 321.); ZG = (1.33, 1.52)                                                                             # rack hook pivot; its own layer: over the tourbillon base ring (top 1.3), under the teeth (1.55)
A0 = TH[0]-2.5; RE, RN, FALL = RR-.45, RR-.75, 72.5                                                                      # locking end of the rail, its end radius, nose bottom, longest fall
RHO = math.dist(HOOK, pol(R, RE, A0))                                                                                     # end face = arc about the hook pivot: the rack's push has no torque there, lifting is free
def rail():
    """smooth guide on the hour rack: the hook nose rides on it, eases down over the last 4 deg, then drops behind its end face"""
    a1 = A0+FALL+5; out = [pol(R, RE+(RR-RE)*min(1, max(0, (a-A0)/4)), a) for a in [A0-3+(a1-A0+3)*i/600 for i in range(601)]]
    return Polygon(out+[pol(R, RI, a1-(a1-A0+3)*i/300) for i in range(301)]).difference(Point(HOOK).buffer(RHO, 512))
def hook():
    nose = seg(R, RN, RT+1.0, A0-2.4, A0+4).intersection(Point(HOOK).buffer(RHO-.03, 512))
    return unary_union([Point(HOOK).buffer(1.2, 24), curve([HOOK, pol(R, 26.0, 327), pol(R, RT+.9, A0-1.55)], .8, .5), nose, bar(HOOK, pol(R, 31.0, 316), .75, .42)]).difference(Point(HOOK).buffer(.46, 24))
REL = (12.6, -29.6)
def release():
    """its tip lies on the outer side of the hook's tail: turning it CCW pushes the tail inwards and lifts the nose out of the rack"""
    t = pol(R, 31.0, 316); e = (t[0]+.88*math.cos(math.radians(-12)), t[1]+.88*math.sin(math.radians(-12))); return unary_union([Point(REL).buffer(1.2, 24), curve([REL, (16.2, -28.0), (e[0]-.25, e[1]-1.35), e], .8, .4), curve([REL, (12.2, -31.4), (13.6, -32.8)], .8, .5)]).difference(Point(REL).buffer(.46, 24))
if __name__ == '__main__':
    M_ = Module('B'); src = 'inferred'
    def geom(p, g, z0, z1, mat='steel', bev=.05):
        for q in (g.geoms if hasattr(g, 'geoms') else [g]):
            q = q.simplify(.012); p.prism(list(q.exterior.coords)[:-1], z0, z1, [list(h.coords)[:-1] for h in q.interiors if Polygon(h).area > .05], mat, bev)
        return p
    def part(i, zh, axis=None, rate=0.): return M_.part(i, zh, src, axis, rate)
    a = part('rack_hour', '时齿条', R); geom(a, GEO['H'], *Z['H'], 'steel', .02); a.disc(pol(R, PIN_R, PIN_A), PIN, Z['H'][1], Z['Q2'][1]+.05, 0, 'polish', .03)
    geom(a, rail(), *ZG, 'polish', .03)
    q = seg(R, RI, RI+.4, A0+.5, TH[-1]+1); a.prism(list(q.exterior.coords)[:-1], ZG[1], Z['H'][0], (), 'steel', .01)   # spacer to the rim; the rest of the rail overhangs (a spoke would sweep into the centre arbor or a bridge foot)
    a = part('rack_minute', '分齿条', R); geom(a, GEO['M'], *Z['M'], 'polish', .02)
    a = part('rack_quarter', '刻齿条', R); geom(a, GEO['Q1'], *Z['Q1'], 'steel', .02); geom(a, GEO['Q2'], *Z['Q2'], 'steel', .02); a.ring(R, .52, 1.3, Z['Q1'][1], Z['Q2'][0], 'steel', .02)
    a = part('rack_arbor', '齿条轴', R); a.disc(R, .44, 0., 4.24, 0, 'polish', .03); a.ring(R, .44, 1.0, 1.27, Z['H'][0]-.03, 'steel', .01)
    a = part('rack_spring', '齿条回落发条（示意）', R); M_.fits('rack_spring', 'rack_arbor'); a.tube([(R[0]+(.5+2.6*t/150)*math.cos(t*.25), R[1]+(.5+2.6*t/150)*math.sin(t*.25), 3.71) for t in range(151)], .075, 'blue')
    for k, s in (('M', 'snail_minute'), ('Q', 'snail_quarter'), ('H', 'snail_hour')):
        c = SNC[k]; a = part(s, dict(M='分蜗形轮', Q='刻蜗形轮', H='时蜗形轮')[k], c, 0. if k == 'H' else .1); lv = Z['Q1' if k == 'Q' else k]; g = Polygon([(c[0]+x, c[1]+y) for x, y in snail(k)]).buffer(0).simplify(.01); a.prism(list(g.exterior.coords)[:-1], *lv, [circ(*c, .47, 24)], 'gold' if k != 'M' else 'steel', .03); a.ring(c, .47, .85, lv[1], Z['Q1'][0] if k == 'M' else lv[1]+.12, 'polish', .02)      # minute + quarter snails: one loose body, the minute hub reaches the quarter snail
    a = part('snail_arbor', '蜗形轮轴', S1, .1); a.disc(S1, .42, 0., 4.24, 0, 'polish', .03); a.gear(32, .2, 1.14, 1.4, 0, 'gold', xy=S1, bore=.3);
    # surprise piece: 4-tooth star on the two snails, arbor arm with a pin in its arc slot (J of lost motion), jumper spring hung from the bridge
    now = eff(TIME[1]); BETA, RV, RP, RS = 100., 1.6, 3.0, 1.15; u = BETA+(now-J/2)*6; psi = 200.+now*6      # a tooth apex passes the jumper at quarter + J/2
    star = Polygon([pol(S1, r, u+90*n+d) for n in range(4) for r, d in ((RP, 0), (RV, 45))]); slot = LineString([pol(S1, RS, psi-J*6*t/12) for t in range(13)]).buffer(.156, 16)
    a = part('surprise_star', '突跳星轮', S1, .1); a.prism(list(star.exterior.coords)[:-1], 3.17, 3.5, [circ(*S1, .47, 32), list(slot.exterior.coords)[:-1]], 'steel', .02)
    pp = pol(S1, RS, psi-(now-TIME[1])*6)                                                      # the pin turns with the arbor (real time)
    a = part('surprise_arm', '突跳驱动臂', S1, .1); geom(a, unary_union([Point(S1).buffer(.8, 32), bar(S1, pp, .42, .26)]).difference(Point(S1).buffer(.42, 32)), 3.55, 3.75, 'polish', .03); a.disc(pp, .15, 3.2, 3.55, 0, 'polish', .01)
    for i in ('snail_arbor', 'surprise_star'): M_.fits('surprise_arm', i)
    for i in ('snail_arbor', 'snail_quarter'): M_.fits('surprise_star', i)
    M_.fits('snail_minute', 'snail_quarter')
    jp = pol(S1, 4.7, 138.); jum = unary_union([Point(jp).buffer(.55, 24), curve([jp, pol(S1, 4.3, 120), pol(S1, 2.75, BETA+2)], .32, .22), Polygon([pol(S1, RV+.01, BETA), pol(S1, 2.75, BETA-10), pol(S1, 3.0, BETA), pol(S1, 2.75, BETA+10)])])
    lift = 0.                                                                                   # the spring is drawn as deflected by the star at TIME
    while rotate(jum, lift, origin=jp).intersection(star).area > 1e-5:
        lift += .1
        if lift > 30: raise SystemExit('STRIKE FAIL: jumper cannot clear the star')
    a = part('surprise_spring', '突跳定位簧', jp); geom(a, rotate(jum, lift, origin=jp), 3.17, 3.5, 'spring', .03); a.disc(jp, .55, 3.5, ZB[0], 0, 'steel', .02)
    for i in ('surprise_star', 'strike_bridge'): M_.fits('surprise_spring', i)
    a = part('strike_cannon', '中心传动轮', (0, 0), CENTRE_RATE); a.gear(32, .2, 1.14, 1.4, 0, 'gold', bore=.53); a.ring((0, 0), .53, .72, .02, 1.14, 'steel', .03)
    a = part('snail_hour_arbor', '时星轮（每小时跳一格）', S2); a.arbor(0., 2.05, .42); th = ang(S2, S1)+15; a.prism([pol(S2, q, th+15*n) for n in range(24) for q in [(3.2, 2.2)[n % 2]]], .75, 1.1, [circ(*S2, .3, 20)], 'gold', .04)
    a = part('hour_finger', '跳时拨指', S1, .1); fa = ang(S1, S2)-(60-TIME[1])*6-14; geom(a, unary_union([Point(S1).buffer(1.0, 24), bar(S1, pol(S1, 5.45, fa), .7, .3).difference(Point(0, 0).buffer(.9))]).difference(Point(S1).buffer(.42, 20)), .75, 1.1, 'steel', .03); M_.fits('hour_finger', 'snail_arbor'); M_.fits('hour_finger', 'snail_hour_arbor')
    ja = 172.5-(172.5-th) % 30+15; jn = pol(S2, 2.42, ja); jp = pol(S2, 8.4, ja-38)
    a = part('jumper_star', '星轮定位簧', jp); geom(a, unary_union([Point(jp).buffer(1.0, 24), curve([jp, pol(S2, 6.6, ja-20), pol(S2, 4.2, ja-3)], .6, .38), Polygon([jn, pol(S2, 3.9, ja+5.5), pol(S2, 4.5, ja), pol(S2, 3.9, ja-5.5)])]), .75, 1.1, 'polish', .04); a.disc(jp, .8, 0., .75, 0, 'steel', .02); a.screw(jp, 1.1, .85, 1, 20, .1)
    M_.mesh('strike_cannon', 'snail_arbor', 0, 0)
    for i in ('snail_minute', 'snail_quarter'): M_.fits(i, 'snail_arbor')
    M_.fits('snail_hour', 'snail_hour_arbor')
    # strike train from the rack arbor to the fly
    V = [R]; V += [pol(R, .1*48, 215)]; V += [pol(V[1], .1*40, 205)]; V += [pol(V[2], .1*38, 190)]; V += [pol(V[3], .1*32, 185)]
    LA, LB, LC = (.1, .4), (.45, .72), (.77, 1.07)                                     # train in three layers, so that no wheel runs through a neighbour's pinion
    a = part('rack_gear', '齿条传动轮', R); a.gear(34, .2, *LA, 0, 'gold', bore=.46)
    a = part('train_1', '报时轮系一', V[1]); a.gear(14, .2, *LA, 0, 'steel', bore=.3); a.gear(30, .2, *LC, 5, 'gold'); a.arbor(0., 1.42, .34)
    a = part('train_2', '报时轮系二', V[2]); a.gear(10, .2, *LC, 0, 'steel', bore=.3); a.gear(28, .2, *LB, 5, 'gold'); a.arbor(0., 1.42, .34)
    a = part('train_3', '报时轮系三', V[3]); a.gear(10, .2, *LB, 0, 'steel', bore=.3); a.gear(24, .2, *LC, 4, 'gold'); a.arbor(0., 1.42, .34)
    a = part('fly', '调速飞轮', V[4]); a.gear(8, .2, *LC, 0, 'steel', bore=.3); a.arbor(0., 1.42, .34); a.prism([pol(V[4], 1.95, t) for t in (-20, 20)]+[pol(V[4], .6, t) for t in (45, 135)]+[pol(V[4], 1.95, t) for t in (160, 200)]+[pol(V[4], .6, t) for t in (225, 315)], .2, .55, (), 'gold', .04)
    for e in (('rack_gear', 'train_1', 0, 0), ('train_1', 'train_2', 1, 0), ('train_2', 'train_3', 1, 0), ('train_3', 'fly', 1, 0)): M_.mesh(*e)
    # pallets, dogs and levers; the hammers' own front pieces go into 'hammer_add'
    add = {i: [] for i in range(5)}; top = {0: Z['Q1'], 1: Z['M'], 2: Z['Q2']}
    tmp = Module('B')
    for i in range(5):
        hp = tmp.part(f'h{i}', 'x', src, HP[i]); hp.disc(HP[i], .6, -8.75 if i == 4 else -2.05, 4.15 if i != 2 else 4.2, 0, 'polish', .05)
        lv = top[i] if i < 3 else Z['Q1'] if i == 3 else (Z['H'][0], Z['Q2'][1]); up = (lv[1]+.04, lv[1]+.34); pin = [(pv(i), .19, lv[0]+.02, up[1]+.06), (stop_pin(i), .15, lv[0]+.05, up[1]+.02)]
        if i < 3:
            a = part(f'trip_{i}', '音锤拨杆', HP[i]); geom(a, pallet(i), *up, 'polish', .04); z = (lv[0]-.5, lv[0]-.06); d = math.dist(HP[i], pv(i))
            q1 = pin_at(i); geom(hp, bar(HP[i], q1, .95, .42), *z, 'steel', .04); hp.disc(q1, .26, z[1]-.01, up[1], 0, 'polish', .02); M_.fits(f'trip_{i}', f'hammer_{i}')
        else:
            a = part(f'trip_{i}', '换向拨杆', LV[i]); geom(a, lever(i), *up, 'polish', .04); post = part(f'trip_post_{i}', '拨杆轴', None); post.disc(LV[i], .43, 0., up[1]+.03, 0, 'steel', .02)
            post.ring(LV[i], .43, .95 if i == 3 else .52, 0. if i == 3 else 1.36, up[0]-.03, 'steel', .02); post.screw(LV[i], up[1]+.03, .84, 1, 30*i, .24); geom(hp, hammer_arm(i), *up, 'steel', .04)
        for c, q, z0, z1 in pin: a.disc(c, q, z0, z1, 0, 'steel', .02)
        a = part(f'pawl_{i}', '棘爪', pv(i)); geom(a, pawl(i), *lv, 'gold', .03); M_.fits(f'pawl_{i}', f'trip_{i}')
        for q in hp.prims: add[i].append(q)
    for i, g, z, c, zh in (('rack_hook', hook(), ZG, HOOK, '齿条钩'), ('release_lever', release(), ZG, REL, '启动杆')):
        a = part(i, zh, c); geom(a, g, *z, 'polish', .03); b = part(i+'_post', zh+'轴'); b.disc(c, .43, 0., z[1]+.05, 0, 'steel', .02); b.ring(c, .43, 1.0, 0., z[0]-.05, 'steel', .03); b.screw(c, z[1]+.05, .84, 1, 50, .3)
    # one skeleton bridge for the rack arbor and the snails, one for the train
    F1, F2, F3 = (10.6, 3.2), pol(R, 14.6, 122), (3.4, 13.0); g = soft(unary_union([curve([F1, (4.6, -2.6), R], 1.5, 1.7), curve([R, (-5.4, 1.0), S1], 1.6, 1.4), curve([S1, (-8.2, 8.8), F2], 1.35, 1.5), curve([S1, (0, 9.6), F3], 1.3, 1.4), Point(R).buffer(2.2, 32), Point(S1).buffer(1.7, 32)]+[Point(f).buffer(1.9, 32) for f in (F1, F2, F3)]), .5).difference(Point(0, 0).buffer(1.25, 32))
    b = part('strike_bridge', '报时夹板'); geom(b, g.difference(unary_union([Point(R).buffer(.72, 24), Point(S1).buffer(.7, 24)])), *ZB, 'cock', .12)
    for c, r in ((R, .72), (S1, .7)): b.ring(c, .46, r, ZB[0]+.1, ZB[1]+.02, 'ruby', .04)
    for f in (F1, F2, F3): b.disc(f, 1.45, 0., ZB[0], 0, 'steel', .06); b.screw(f, ZB[1]-.35, 1.0, 1, 25, .1)
    g = soft(unary_union([bar(V[1], V[2], 1.2, 1.1), bar(V[2], V[3], 1.1, 1.0), bar(V[3], V[4], 1.0, 1.0), curve([V[4], pol(V[4], 2.0, 150), pol(V[4], 3.9, 142)], .9, 1.1)]), .4); f = pol(V[4], 3.9, 142)
    b = part('train_bridge', '轮系夹板'); geom(b, g.difference(unary_union([Point(c).buffer(.36, 20) for c in V[1:]])), 1.16, 1.44, 'cock', .06); b.disc(f, .95, 0., 1.16, 0, 'steel', .04)
    for i in ('train_1', 'train_2', 'train_3', 'fly'): M_.fits(i, 'train_bridge')
    b = part('train_foot', '轮系下轴眼')                                          # lower pivot holes of the train arbors (r .34), seated on the main plate under the lowest wheel (z .1)
    for c in V[1:]: b.ring(c, .36, .75, 0., .08, 'ruby', .01).ring(c, .75, .95, 0., .07, 'gold', .01)
    for i in ('train_1', 'train_2', 'train_3', 'fly'): M_.fits(i, 'train_foot')
    old = json.load(open(H+'/geo.json')); keep = [d for d in old['parts'] if d['id'].startswith(('hammer_', 'gong_', 'alarm_', 'rim_plate'))]
    cut = unary_union([Point(h).buffer(.68, 20) for h, z in HAMMER_FEET[:5]]+[Point(c).buffer(1.08, 20) for c in (HOOK, REL, LV[3], LV[4])])
    for d in keep:                                       # old rim plates: clear the new arbors and posts
        if not d['id'].startswith('rim_plate'): continue
        p = part(d['id'], d['zh'])
        tm = Module('B').part('x', 'x', src)
        for m, a, k in d['prims']: getattr(tm, m)(*a, **k)
        for q in tm.prims:
            if q['k'] == 'prism' and q['z1']-q['z0'] > .3: geom(p, Polygon(q['ext'], q['holes']).buffer(0).difference(cut), q['z0'], q['z1'], q['mat'], q['bev'])
            elif q['k'] != 'prism' or Polygon(q['ext']).distance(cut) > .05: p.prims.append(q)
    keep = [d for d in keep if not d['id'].startswith('rim_plate')]
    json.dump(dict(parts=[dict(id=p.id, zh=p.zh, src=p.src, axis=p.axis, rate=p.rate, prims=p.prims, teeth=p.teeth) for p in M_.parts.values()], keep=[d['id'] for d in keep], clear=[(*c, 1.06) for c in (HOOK, REL, LV[3], LV[4])], add=add, mesh=M_.meshes, fits=[sorted(f) for f in M_.touch if len(f) == 2]), open(H+'/strike.json', 'w'))
    print('parts', len(M_.parts), 'pallet angles', {k: round(v, 1) for k, v in P.items()}, 'snail radii', {k: [round(contact(k, n)[0], 2) for n in ((0, 14) if k == 'M' else (0, 3) if k == 'Q' else (1, 12))] for k in 'MQH'}, 'S2', S2, 'fly', V[4])
