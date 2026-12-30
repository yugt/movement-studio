"""Does every rack read the right step at every time?  read_all.py [PART OF]   (the whole run takes several minutes; 12 parts stay under a minute each)
Exact reading: middle of every minute 3:00-4:00, every hour 1-12, and .02 ... 1 min either side of all 48 quarter boundaries (12:00 -> 1:00 too).
At an ordinary minute change (the exact whole minute, and .05 / .2 min either side) the minute rack may read either of the two adjacent minutes; anything further off fails.
read_all.py verify [N] compares N outlines and rest angles with and without the caching below.
Rest angle must lie within the free play of the right tooth."""
import sys, os, shapely; H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, H); sys.path.insert(0, os.path.dirname(H)); import gen_strike as G
from shapely.geometry import Polygon, Point
from shapely.affinity import rotate
VERIFY = sys.argv[1:2] == ['verify']; part, of = (int(sys.argv[1]), int(sys.argv[2])) if len(sys.argv) > 2 and not VERIFY else (0, 1)
# ---- speed only. snail() rebuilds the same feeler and cutter paths at every time: remember them (keyed by the exact input geometry). And only the part of a
# cutter that can reach the snail matters: a cutter path (a union of turned copies of the feeler just asked for) is clipped to a disc larger than that snail.
PLAIN = (G.feeler, G.unary_union); _feel, _union, last = {}, {}, []
RC = .3+max(G.contact(k, n)[0] for k, N in (('M', 15), ('Q', 4), ('H', 13)) for n in range(k == 'H', N))
def feeler(k):
    if k not in _feel:
        now = G.unary_union; G.unary_union = PLAIN[1]; _feel[k] = PLAIN[0](k); G.unary_union = now
    last[:] = [k]; return _feel[k]
def union(geoms):
    geoms = list(geoms); key = tuple(g.wkb for g in geoms)
    if key not in _union:
        u = PLAIN[1](geoms)
        if last and all(shapely.get_num_coordinates(g) == shapely.get_num_coordinates(_feel[last[0]]) for g in geoms): u = u.intersection(Point(G.SNC[last[0]]).buffer(RC, 64))
        _union[key] = u
    return _union[key]
FAST = (feeler, union); use = lambda f: (setattr(G, 'feeler', f[0]), setattr(G, 'unary_union', f[1])); use(FAST)
FE = {k: G.GEO[l].intersection(Point(G.R).buffer(G.L+1)) for k, l in (('M', 'M'), ('Q', 'Q1'), ('H', 'H'))}
LIM = dict(M=(-.25, .7), Q=(-.25, .45), H=(-.25, .45)); STEP = dict(M=lambda h, m: int(m) % 15, Q=lambda h, m: int(m//15), H=lambda h, m: h)
def at(h, m, d=0.):
    """d minutes after h:m, on a 12 h dial"""
    t = round((h % 12)*60+m+d, 4) % 720; return (int(t//60) or 12, round(t % 60, 4))
def snail(k, t): G.TIME = t; return G.snail(k)
def rest(k, t):
    c = G.SNC[k]; sn = Polygon([(c[0]+x, c[1]+y) for x, y in snail(k, t)]).buffer(0); g = FE[k]; a = 0.; hit = lambda a: rotate(g, a, origin=G.R).intersection(sn).area > 1e-4
    while a > -80 and not hit(a): a -= .5
    a += .5
    while not hit(a): a -= .02
    return -(a+.02)
# ---- what to check: (rack, time, allowed steps)
CASES = []
def case(t, ks='MQH', also=()):
    m = int(t[1])
    if t[1] == m and m % 15: also = ((m-1) % 15, m % 15)                          # exactly on an ordinary minute change
    for k in ks: CASES.append((k, t, [STEP[k](*t)]+([x for x in also if x != STEP[k](*t)] if k == 'M' else [])))
for m in range(60): case((3, m+.5))
for h in range(1, 13):
    for m in (3, 30, 57): case((h, m), 'H')
    for q in (0, 15, 30, 45):
        for d in (.02, .05, .1, .2, .3, .5, 1.):
            for s in (-d, d): case(at(h, q, s))
for m in range(1, 60):
    if m % 15:
        for s in (-.2, -.05, 0, .05, .2): case(at(3, m, s), also=((m-1) % 15, m % 15))
if VERIFY:
    import time
    N = int(sys.argv[2]) if len(sys.argv) > 2 else 42; pick = sorted({(k, t) for k, t, _ in CASES}); pick = pick[::max(1, len(pick)//N)][:N]; diff = 0; worst = 0.; spent = [0., 0.]
    for k, t in pick:
        r = []
        for j, f in enumerate((PLAIN, FAST)): use(f); t0 = time.time(); o = rest(k, t); spent[j] += time.time()-t0; r.append((snail(k, t), o))
        a, b = (Polygon(q[0]).buffer(0) for q in r); d = a.symmetric_difference(b).area; worst = max(worst, d); diff += r[0][1] != r[1][1] or d > 1e-6
    print('verify', len(pick), 'times (', ' '.join(f'{k}:{sum(q[0] == k for q in pick)}' for k in 'MQH'), ') differing', diff, '| largest outline difference', f'{worst:.1e}', 'mm2', '| plain', round(spent[0], 1), 's, cached', round(spent[1], 1), 's'); print('VERIFY', 'PASS' if not diff else 'FAIL'); sys.exit(bool(diff))
# ---- a snail that does not depend on the hour (M, Q) or on the minute (H) is solved once; checked on samples, not assumed
def independent(k):
    if k == 'H': return all(snail(k, (h, .02)) == snail(k, (h, m)) for h in (1, 4, 12) for m in (.9, 30.5, 59.98))
    return all(snail(k, (1, m)) == snail(k, (h, m)) for h in (4, 12) for m in (.02, .9, 14.98, 45.5))
IND = {k: independent(k) for k in 'MQH'}
key = lambda k, t: (k, t) if not IND[k] else (k, t[0] if k == 'H' else t[1])
KEYS = {}
for k, t, _ in CASES: KEYS.setdefault(key(k, t), (k, t))
mine = {x for i, x in enumerate(sorted(KEYS)) if i % of == part}; R = {x: rest(*KEYS[x]) for x in mine}
bad = 0; fmt = lambda t: f'{t[0]}:{t[1]:05.2f}'
for k in 'MQH':
    e = []; wrong = {}
    for kk, t, steps in CASES:
        if kk != k or key(k, t) not in mine: continue
        v = [R[key(k, t)]-G.DROP[k](n) for n in steps]; x = min(v, key=lambda x: max(LIM[k][0]-x, x-LIM[k][1])); e.append(x)
        if not LIM[k][0] < x < LIM[k][1]:
            T = t[0]*60+t[1]; q = round(T/15)*15; near = at(0, q) if abs(T-q) <= 1.001 else None
            wrong.setdefault(fmt(near) if near else 'other', []).append(f'{T-q:+g}({x:+.2f})' if near else f'{fmt(t)}({x:+.2f})')
    n = sum(map(len, wrong.values())); bad += n
    if e: print(k, len(e), 'readings, error', round(min(e), 2), '..', round(max(e), 2), 'deg, allowed', LIM[k], 'wrong', n)
    same = {}
    for q, v in wrong.items(): same.setdefault(' '.join(v), []).append(q)
    for v, q in same.items(): print(f'  {k} wrong around', ','.join(x[:-3] if x != 'other' else x for x in q) + ':', v)
print('part', part, 'of', of, 'solved', len(mine), 'of', len(KEYS), 'snail outlines; independent of the other unit', IND, '| cases', len(CASES)); print('READ', 'PASS' if not bad else f'FAIL {bad}')
sys.exit(bool(bad))
