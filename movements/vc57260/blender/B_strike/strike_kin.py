"""Motion of the strike, solved from contact between the real outlines -> strike_kin.json (angles in deg per film frame). Prints how often each hammer is really tripped.
Usage: strike_kin.py            time shown: gen_strike.TIME"""
import json, math, os, sys
H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, H); sys.path.insert(0, os.path.dirname(H))
import gen_strike as G
from kit import *
from shapely.geometry import Polygon, Point
from shapely.affinity import rotate
from shapely.prepared import prep
FPS, SUB = 30, 8; REL_A = 7.; T_REL, V = 2.0, 4.8*float(os.environ.get('STRIKE_FAST', 1))                                       # release time (s), run speed of the hour rack (deg/s)
h, m = G.TIME; n = dict(H=h, Q=int(m//15), M=int(m % 15))
# 1. falling racks stop where the feeler really touches the snail
SN = {k: Polygon([(G.SNC[k][0]+x, G.SNC[k][1]+y) for x, y in G.snail(k)]).buffer(0) for k in 'MQH'}
rack = {'H': G.GEO['H'], 'M': G.GEO['M'], 'Q1': G.GEO['Q1'], 'Q2': G.GEO['Q2']}; rot = lambda g, a, c=G.R: rotate(g, a, origin=c)
def stop(k):
    g = rack['Q1' if k == 'Q' else k]; a = 0.
    while a > -80 and rot(g, a).intersection(SN[k]).area < 1e-4: a -= .02
    return a+.02
D = {k: stop(k) for k in 'MQH'}
for k in 'MQH': print('rack', k, 'rests at', round(D[k], 2), 'deg; designed', round(-G.DROP[k](n[k]), 2), 'for step', n[k])
# 2. time line of the racks
fall = lambda t: 0. if t < 0 else -.5*420*t*t                                  # spring driven fall
T_RUN = T_REL+.95; T_END = T_RUN-D['H']/V+.05
def racks(t):
    if t < T_RUN: f = fall(t-T_REL); return {k: max(D[k], f) for k in 'HQM'}
    x = t-T_RUN; th = min(0., D['H']+V*max(0, x-.12*(1-math.exp(-x/.12)))); return dict(H=th, Q=max(D['Q'], th), M=max(D['M'], th))
# 3. trip levers and pawls: solved by contact in small steps (racks move at most .1 deg a step), nothing may jump across a tooth
TOOTH = dict(M=[('M', a, G.tooth(a, G.PM*.5)) for a in G.TM], H=[('H', a, G.tooth(a, G.PH*.5)) for a in G.TH])
for i in G.TQ: TOOTH.setdefault(G.QL[i], []).extend(('Q', a, G.tooth(a, 1.05)) for a in G.TQ[i])
LVL = {0: ('Q1',), 1: ('M',), 2: ('Q2',), 3: ('Q1',), 4: ('H', 'Q2')}; ALL = {i: [t for l in LVL[i] for t in TOOTH[l]] for i in LVL}
CEN = {i: G.HP[i] if i < 3 else G.LV[i] for i in range(5)}; PAWL = {i: G.pawl(i) for i in range(5)}; LEV = {i: G.lever(i) for i in (3, 4)}; ARM = {i: G.hammer_arm(i) for i in (3, 4)}
HK, RL, RAIL = G.hook(), G.release(), G.rail(); EPS = 2e-4
ST, REST = G.ST, G.REST; FAILS = []
class Trip:
    """q: carrier angle (0 at rest, negative while driven), f: pawl angle on the carrier (0 on its stop, positive while lifted)"""
    def __init__(s, i): s.i, s.q, s.f, s.err, s.deep = i, 0., 0., 0, 99.
    def pose(s, q, f): return rot(rot(PAWL[s.i], f, G.pv(s.i)), q, CEN[s.i])
    def hit(s, q, f): g = s.pose(q, f); return any(g.intersection(t).area > EPS for t in s.obs)
    def step(s, a, fwd, dt):
        s.obs = [rot(t, a[k]) for k, x, t in ALL[s.i] if abs((x+a[k]-G.P[s.i]-1+180) % 360-180) < 6]
        if s.hit(s.q, s.f):
            if fwd:
                while s.f > 0 and s.hit(s.q, s.f): s.f = max(0., s.f-.1)
                n = 0
                while s.hit(s.q, s.f) and n < 80: s.q -= .05; n += 1
            else:
                n = 0
                while s.hit(s.q, s.f) and n < 300: s.f += .1; n += 1
            if s.hit(s.q, s.f): s.err += 1
        room = 500*dt                                                            # springs: at most 500 deg/s, stopped by the first contact
        while room > 0 and s.f > 0 and not s.hit(s.q, max(0., s.f-.1)): s.f = max(0., s.f-.1); room -= .1
        room = 500*dt
        while room > 0 and s.q < 0 and not s.hit(min(0., s.q+.1), s.f): s.q = min(0., s.q+.1); room -= .1
def over(a, b): return a.intersects(b) and a.intersection(b).area > 1e-6
def clear(body, c, others, sgn, a0, lim):
    """first angle from a0 (turning sgn) at which body is free of others; None if there is none within lim"""
    for i in range(int(lim/.05)+1):
        g = rotate(body, a0+sgn*.05*i, origin=c)
        if not any(over(g, o) for o in others): return a0+sgn*.05*i
    return None
FRONT = {i: Point(G.pin_at(i)).buffer(.26, 40) if i < 3 else G.hammer_arm(i) for i in range(5)}; OBS = {i: G.trip_rigid(i) for i in range(5)}      # hammer's drive pin / front arm, trip plate with pins
def lift(i, q, memo={}):
    """least raised angle of the hammer (deg, 0 = drawn pose, -ST = at the gong) that its trip lever at q allows, from the real outlines"""
    k = (i, round(q, 2))
    if k not in memo:
        obs = rot(OBS[i], k[1], CEN[i]); sgn = -1 if i < 3 else 1; hit = lambda h: over(rotate(FRONT[i], sgn*h, origin=G.HP[i]), obs); lo = hi = -ST[i]
        if hit(lo):
            while hit(hi):
                lo, hi = hi, hi+.25
                if hi > 25: FAILS.append(f'lift: no solution, hammer {i} at trip angle {k[1]}'); hi = lo = -ST[i]; break
            while hi-lo > .002: m = (lo+hi)/2; lo, hi = (m, hi) if hit(m) else (lo, m)
        memo[k] = hi
    return memo[k]
if __name__ == '__main__':
    out = {}; put = lambda k, v: out.setdefault(k, []).append(round(v, 3)); tr = [Trip(i) for i in range(5)]
    strikes = {i: [] for i in range(5)}; ham = [-r for r in REST]; free = [None]*5; hitd = [False]*5; mx = [0.]*5; early = 0; rl = gear = hk = 0.; held = False; last = racks(0); dt = 1/FPS/SUB
    N = int((T_END+2.2)*FPS*SUB); TFALL, TGONG = .045, .255; clearance = 99.                  # hammer angles here: raised angle, + = away from the gong
    for s in range(N):
        t = s*dt; a = racks(t); gear += max(0, a['H']-last['H']) if t >= T_RUN else 0; m_ = max(abs(a[k]-last[k]) for k in a); k_ = max(1, math.ceil(m_/.1)); fwd = t >= T_RUN
        for j in range(1, k_+1):
            x = {k: last[k]+(a[k]-last[k])*j/k_ for k in a}
            for w in tr: w.step(x, fwd, dt/k_)
        for i, w in enumerate(tr):
            low = lift(i, w.q); up = max(-REST[i], low)                                       # sprung against its rest; the lever can push it off
            if free[i] is None:
                if ham[i]+REST[i] > 1.0 and up < ham[i]-.35: free[i] = (t, ham[i], math.ceil((t+TFALL)*FPS)/FPS-t); hitd[i] = False; early += not fwd
                else: ham[i] = up
            if free[i]:
                x = t-free[i][0]; h0 = free[i][1]; tf = free[i][2]             # the blow ends on a film frame, so the picture shows the contact
                if x > tf+.015 and up > -REST[i]+.5: free[i] = None; ham[i] = up
                elif x < tf-1e-6: ham[i] = max(low, h0-(ST[i]+h0)*(x/tf)**2)
                elif x < tf+TGONG:
                    if not hitd[i]:
                        hitd[i] = True
                        if low > -ST[i]+.01: FAILS.append(f'hammer {i} held off its gong by the trip at {t:.2f} s')
                        else: strikes[i].append(round(free[i][0]+tf, 3))                  # the moment the head meets the gong
                    ham[i] = max(low, -(REST[i]+(ST[i]-REST[i])*math.exp(-max(0., x-tf)/.045)*math.cos(max(0., x-tf)*30)**2))
                else: free[i] = None; ham[i] = up
            mx[i] = max(mx[i], ham[i]+REST[i])
        want = REL_A if T_REL-.25 < t < T_REL+.62 else 0.; rl += max(-40*dt, min(40*dt, want-rl))
        obs = [rot(RAIL, a['H']), rot(RL, rl, G.REL)]; hit = lambda q: any(over(rotate(HK, q, origin=G.HOOK), o) for o in obs)
        if hit(hk):
            q = clear(HK, G.HOOK, obs, -1, hk, 30)
            if q is None: FAILS.append(f'hook: no solution at {t:.2f} s')
            else: hk = q
        else:                                                                                 # its spring turns it home at 120 deg/s at most, up to the first contact
            goal = min(0., hk+120*dt)
            while hk < goal and not hit(min(goal, hk+.05)): hk = min(goal, hk+.05)
        if t > T_REL and fall(t-T_REL) > D['H'] and t < T_RUN:                                # while the rack falls only the release lever may hold the hook off
            both = clear(HK, G.HOOK, obs, -1, 0., 30); alone = clear(HK, G.HOOK, obs[1:], -1, 0., 30)
            if both is None or alone is None: FAILS.append(f'hook: no solution while falling at {t:.2f} s')
            else: held = held or both < alone-.05
            clearance = min(clearance, rotate(HK, hk, origin=G.HOOK).distance(obs[0]))
        if s % SUB == 0:
            for k, v in dict(rack_hour=a['H'], rack_quarter=a['Q'], rack_minute=a['M'], rack_hook=hk, release_lever=rl, rack_gear=gear).items(): put(k, v)
            for i, w in enumerate(tr): put(f'trip_{i}', w.q); put(f'pawl_{i}', w.f); put(f'hammer_{i}', ham[i]*(-1 if i < 3 else 1))
        last = a
    exp = {0: n['Q'], 1: n['M'], 2: n['Q'], 3: n['Q'], 4: n['Q']+n['H']}; err = sum(w.err for w in tr)
    step = max(abs(b-a) for a, b in zip(out['rack_hook'], out['rack_hook'][1:])); home = out['rack_hook'][-1]
    if step > 5: FAILS.append(f'hook jumps {step:.1f} deg in one frame')
    if abs(home) > .01: FAILS.append(f'hook not home at the end: {home}')
    print('ST', ST, 'REST', REST); print('hook lift', -min(out['rack_hook']), 'largest frame step', round(step, 2), '| rail clearance while falling', round(clearance, 3)); [print('FAIL:', x) for x in FAILS]
    for i in range(5): print('hammer', i, 'struck', len(strikes[i]), 'expected', exp[i], 'raised', round(mx[i], 1), 'deg | carrier', min(out[f'trip_{i}']), 'pawl', max(out[f'pawl_{i}']), 'unresolved', tr[i].err, strikes[i])
    ok = all(len(strikes[i]) == exp[i] for i in exp) and not err and not early and not held and not FAILS
    if 'STRIKE_TIME' not in os.environ: json.dump(dict(fps=FPS, frames=len(out['rack_hour']), angles=out, strikes=strikes, t_rel=T_REL, t_run=T_RUN, t_end=T_END, time=G.TIME), open(H+'/strike_kin.json', 'w'))
    print('strokes while falling', early, '| rack pushed the hook', held, '| end', round(T_END, 2), 'frames', len(out['rack_hour'])); print('STRIKE', 'PASS' if ok else 'FAIL'); sys.exit(not ok)
