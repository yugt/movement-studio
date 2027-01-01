"""Clearance of the whole watch on exact solids.  python -B cad/check.py [-j N] [--only A,T] [--accept]
Every pair of parts that comes nearer than NEAR in any sampled pose: smallest distance, largest common volume. Poses: gear pairs 8 phases of a tooth, the winding train 48 places of a turn of the stem, parts on their own axis 12 angles,
the tourbillon 24 times of its three axes, the escapement 60 times of a swing, the split-seconds lever 36 places of its cam. Not covered: the strike in motion (blender/B_strike/strike_clash.py), levers in mid-swing.
Classes: gear, running (they move against each other), seat (declared, at rest: screws and feet are modelled without their holes, so common volume is expected), apart (nothing declared, at rest)."""
import argparse, itertools, json, math, os, sys, time
from collections import Counter
from multiprocessing import Pool, TimeoutError
from pathlib import Path
import numpy as np
import solids as S
from shapely.geometry import Polygon
from shapely.affinity import affine_transform
from scipy.spatial import cKDTree
NEAR, VOL = .10, 1e-4
a = argparse.ArgumentParser(); a.add_argument('-j', type=int, default=int(os.environ.get('SLURM_CPUS_PER_TASK', 2))); a.add_argument('--only'); a.add_argument('--pair'); A = a.parse_args()
MODS, P = S.load(); FIT = {frozenset(x if ':' in x else f'{m.key}:{x}' for x in f) for m in MODS for f in m.touch}
MESH = {frozenset((f'{m.key}:{x}', f'{m.key}:{y}')) for m in MODS for x, y, *_ in m.meshes}|{frozenset(('A:drive_wheel', 'T:cage_outer'))}
import running; from C_chrono import clamp_kin
chain = lambda p: getattr(p, 'chain', None); HANDS = S.json.loads((S.ROOT/'params.json').read_text())['hands']; TURNS = set(f'E:{h}' for h in HANDS)|{k for k in P if k.split(':')[1] in {s for h in HANDS.values() for s in h['shaft']}}|{'E:sky_disc'}
TURNS -= {f'E:{h}' for h, v in HANDS.items() if v['law'] == 'set'}|{k for k in P if k.split(':')[1] in {s for v in HANDS.values() if v['law'] == 'set' for s in v['shaft']}}      # moved by hand only
moves = lambda k: bool(P[k].rate or k in TURNS) and P[k].axis is not None
HAND = {k: v.hand for k, v in P.items() if getattr(v, 'hand', None)}; WOUND = {k for k in HAND if not k.split(':')[1].startswith(('ratchet_', 'click_'))}      # turned by the crown: (turns per turn of the stem, axis, centre); the winding wheels and the click work they carry are held, the clicks' rise is checks/linkage.py's
CROWN = {frozenset((f'{m.key}:{x}', f'{m.key}:{y}')) for m in MODS for x, y in getattr(m, 'crown', ())}
def wound(k, phi):
    """place of a part with the stem turned by phi degrees about +y"""
    if k not in HAND: return None
    r, ax, c = HAND[k]; o = (*c, 0) if ax == 'z' else (c[0], 0, c[1])
    return S.b.Location(o)*S.b.Location((0, 0, 0), (0, 0, 1) if ax == 'z' else (0, 1, 0), r*phi)*S.b.Location(tuple(-v for v in o))
LOG = Path(os.environ['CADLOG']) if os.environ.get('CADLOG') else None          # one small file per worker with the pair it is at
C = {}
def pieces(k):
    if k not in C: C[k] = [s for q in P[k].prims+P[k].revs if (s := S.solid(q))]
    return C[k]
H = .3
def points(s):
    """points on the surface no further than H apart (on the centre line for a tube), and the largest distance from any surface point to the nearest of them"""
    if s.pts is None:
        if s.r: L = s.shape.length; n = max(2, int(L/H)+1); s.pts = np.array([tuple(s.shape.position_at(i/n)) for i in range(n+1)]), L/n/2+1e-3
        else:
            V, F = s.shape.tessellate(.02, .3); V = np.array([tuple(v) for v in V]); T = V[np.array(F)]
            for _ in range(12):
                e = np.stack([np.linalg.norm(T[:, i]-T[:, (i+1) % 3], axis=1) for i in range(3)], 1); k = e.argmax(1); long = e.max(1) > H
                if not long.any(): break
                U, k = T[long], k[long]; n = np.arange(len(U)); a, b, c = U[n, k], U[n, (k+1) % 3], U[n, (k+2) % 3]; m = (a+b)/2; T = np.concatenate([T[~long], np.stack([a, m, c], 1), np.stack([m, b, c], 1)])
            s.pts = np.unique(np.round(T.reshape(-1, 3), 6), axis=0), max(H, float(e.max()))/3**.5+.021
        s.tree = cKDTree(s.pts[0])
    return s.pts
def far(a, b, la, lb):
    """true only when the two are certainly further apart than NEAR"""
    p, e = points(a); q, f = points(b)
    if len(p) > len(q): a, b, la, lb, p, q = b, a, lb, la, q, p
    M = lambda L: np.eye(4) if L is None else np.array([[L.wrapped.Transformation().Value(i, j) for j in (1, 2, 3, 4)] for i in (1, 2, 3)]+[[0, 0, 0, 1.]]); R = np.linalg.inv(M(lb))@M(la); lim = NEAR+e+f+a.r+b.r
    return not np.isfinite(b.tree.query(p@R[:3, :3].T+R[:3, 3], distance_upper_bound=lim)[0]).any()
def corners(s): x0, y0, z0, x1, y1, z1 = s.box; return np.array(list(itertools.product((x0, x1), (y0, y1), (z0, z1))))
def moved(c, L):
    if L is None: return c
    t = L.wrapped.Transformation(); M = np.array([[t.Value(i, j) for j in (1, 2, 3, 4)] for i in (1, 2, 3)]); return c@M[:, :3].T+M[:, 3]
def flat(L):
    """the plane part of a placement that keeps z upright, and its height, else None"""
    if L is None: return (1, 0, 0, 1, 0, 0), 0.
    t = L.wrapped.Transformation(); v = lambda i, j: t.Value(i, j); return ((v(1, 1), v(1, 2), v(2, 1), v(2, 2), v(1, 4), v(2, 4)), v(3, 4)) if abs(v(3, 3)-1) < 1e-12 else None
def reach(k):
    """box of everything the part can occupy"""
    c = np.concatenate([corners(s) for s in pieces(k)])
    if k in WOUND:
        _, ax, o = HAND[k]; lo, hi = c.min(0), c.max(0); i, j = (0, 1) if ax == 'z' else (0, 2); r = np.hypot(c[:, i]-o[0], c[:, j]-o[1]).max()
        lo[i], lo[j], hi[i], hi[j] = o[0]-r, o[1]-r, o[0]+r, o[1]+r; return np.concatenate([lo, hi])
    if chain(P[k]): o = np.array(P[k].chain[0][0]); r = 11.5; return np.array([*(o-r), *(o+r)])
    lo, hi = c.min(0), c.max(0)
    if k in ('C:clamp_lever62', 'C:clamp_spring64'): return np.array([-5, -5, lo[2], 5, 5, hi[2]])
    if moves(k): x, y = P[k].axis[:2]; r = np.hypot(c[:, 0]-x, c[:, 1]-y).max(); lo[:2] = (x-r, y-r); hi[:2] = (x+r, y+r)
    return np.concatenate([lo, hi])
def poses(x, y):
    p, q = P[x], P[y]; f = frozenset((x, y))
    if chain(p) or chain(q):
        cp, cq = chain(p) or [], chain(q) or []; n = 0
        while n < min(len(cp), len(cq)) and cp[n] == cq[n]: n += 1
        if len(cp) == len(cq) == n: return [(None, None)]                                          # two pieces of one cage
        ESC = {'T:escape_wheel', 'T:pallet_fork', 'T:balance'}; T = [i*.4/60 for i in range(60)] if {x, y} & ESC and n >= 3 else [i*60/24*1.0123 for i in range(24)]
        def at(k, t):
            r = P[k]
            if not chain(r): return S.pose(r, r.rate*t if moves(k) else 0)
            L = S.b.Location()
            for i, (c, ax, a0, w) in enumerate(r.chain):
                if i < n: continue
                L = L*S.b.Location(tuple(c))*S.b.Location((0, 0, 0), dict(x=(1, 0, 0), y=(0, 1, 0), z=(0, 0, 1))[ax], a0+w*t+(running.beat(r.id, t) if i == len(r.chain)-1 else 0))
            return L
        return [(at(x, t), at(y, t)) for t in T]
    LEV = {'C:clamp_lever62': 0, 'C:clamp_spring64': 1}
    if x in LEV or y in LEV:
        def cam(k, a):
            if k == 'C:clamp_chrono': return S.pose(P[k], a)
            if k not in LEV: return None
            c = P[k].axis if LEV[k] == 0 else clamp_kin.table()['spring_root']; return S.b.Location((*c[:2], 0))*S.b.Location((0, 0, 0), (0, 0, 1), clamp_kin.pose(a)[LEV[k]])*S.b.Location((-c[0], -c[1], 0))
        return [(cam(x, a), cam(y, a)) for a in range(0, 360, 10)]
    if x in HAND and HAND.get(y) == HAND[x]: return [(None, None)]                                      # fixed to one another: they turn as one
    if x in WOUND or y in WOUND: return [(wound(x, 7.5*i), wound(y, 7.5*i)) for i in range(48)]      # a turn of the stem; wheels geared together stay in step
    mx, my = moves(x), moves(y)
    if f in MESH and p.rate:
        z = next(g['teeth'] for g in p.teeth); m = [mm for M in MODS for mm in M.meshes if {f'{M.key}:{mm[0]}', f'{M.key}:{mm[1]}'} == f]
        if m: z = p.teeth[m[0][2] if m[0][0] == p.id else m[0][3]]['teeth']
        return [(S.pose(p, i/8*360/z), S.pose(q, i/8*360/z*q.rate/p.rate)) for i in range(8)]
    if not mx and not my: return [(None, None)]
    if mx and my and p.rate == q.rate and p.axis[:2] == q.axis[:2]: return [(None, None)]
    return [(S.pose(p, 30*i+1.7) if mx else None, S.pose(q, (222.49*i+3.1) % 360) if my else None) for i in range(12)]
def judge(pair):
    t0 = time.time(); key = {}; cuts = Counter(); x, y = pair; (LOG/str(os.getpid())).write_text(f'{x},{y}') if LOG else None; X, Y = pieces(x), pieces(y); cx, cy = [corners(s) for s in X], [corners(s) for s in Y]; best = (9., 0, 0); vol = (0., 0, 0, 0.); J = poses(x, y)
    for n, (la, lb) in enumerate(J):
        bx = np.array([(*(m := moved(c, la)).min(0), *m.max(0)) for c in cx]); by = np.array([(*(m := moved(c, lb)).min(0), *m.max(0)) for c in cy]); v = 0.
        fa, fb = flat(la), flat(lb); near = np.all((bx[:, None, :3] <= by[None, :, 3:]+NEAR) & (by[None, :, :3] <= bx[:, None, 3:]+NEAR), 2)
        for i, j in zip(*np.nonzero(near)):
            if X[i].flat and Y[j].flat and fa and fb:                                        # two upright prisms: the plane gives the distance, the kernel confirms the worst pose of the pair
                P_, Q_ = affine_transform(X[i].flat, fa[0]), affine_transform(Y[j].flat, fb[0]); h = fa[1]-fb[1]; dz = max(X[i].box[2]+h-Y[j].box[5], Y[j].box[2]-h-X[i].box[5]); d = math.hypot(P_.distance(Q_), max(dz, 0.)); w = 0.
                if d > NEAR: continue
                if d == 0 and dz < 0: w = P_.intersection(Q_).area*-dz
                if (d, -w) < key.get((i, j), (9, 0))[:2]: key[i, j] = (d, -w, n)
                continue
            if far(X[i], Y[j], la, lb): continue
            d, w = S.gap(X[i], Y[j], la, lb, cut=cuts[i, j] < 4); cuts[i, j] += d < 1e-7              # the common volume at the first four touching poses, the distance at all
            if X[i].r or Y[j].r: w = w or (0. if d > -.01 else (-d)**2*.1)                   # a tube entered: rough size, only to flag it
            if d < best[0]: best = (d, int(i), int(j))
            v += w
            if w > vol[3]: vol = (vol[0], int(i), int(j), w)
        if v > vol[0]: vol = (v, *vol[1:])
    if key:
        tot = Counter()
        for (i, j), (d, w, n) in sorted(key.items(), key=lambda q: q[1])[:40]:
            d, w = S.gap(X[i], Y[j], *J[n]); tot[n] += w
            if d < best[0]: best = (d, int(i), int(j))
            if w > vol[3]: vol = (vol[0], int(i), int(j), w)
        if max(tot.values()) > vol[0]: vol = (max(tot.values()), *vol[1:])
    if best[0] > NEAR: return None
    f = frozenset((x, y)); still = len(J) == 1; c = 'gear' if f in MESH|CROWN else ('seat' if f in FIT else 'apart') if still else 'running'
    return dict(a=x, b=y, cls=c, declared=f in FIT or f in MESH, gap=round(best[0], 4), volume=round(vol[0], 5), at=[best[1:], vol[1:3]], poses=len(J), s=round(time.time()-t0, 1))
def info(k): L = pieces(k); return k, dict(solids=len(L), volume=round(sum(s.vol for s in L), 5), mass_mg=round(sum(s.vol*S.DENSITY[s.mat] for s in L), 4), valid=all(s.shape.is_valid for s in L)), list(map(float, reach(k))) if L else None
if __name__ == '__main__':
    t0 = time.time(); hard = []
    if A.pair: x, y = A.pair.split(','); print(judge((x, y))); sys.exit()
    keys = [k for k in P if not A.only or k[0] in A.only.split(',')]
    with Pool(A.j) as pool:
        R = pool.map(info, keys, chunksize=4); part = {k: d for k, d, _ in R}; box = {k: np.array(r) for k, _, r in R if r is not None}; K = list(box)
        todo = [(x, y) for x, y in itertools.combinations(K, 2) if (box[x][:3] <= box[y][3:]+NEAR).all() and (box[y][:3] <= box[x][3:]+NEAR).all()]
        todo.sort(key=lambda q: -len(P[q[0]].prims)*len(P[q[1]].prims)); print('parts', len(K), 'pairs to look at', len(todo), round(time.time()-t0), 's', flush=True)
        out = []; done = 0
        wait = {q: pool.apply_async(judge, (q,)) for q in todo}
        for q, h in wait.items():
            try: r = h.get(max(1, 420-(time.time()-t0)))
            except TimeoutError: hard.append(q); continue
            done += 1; out += [r] if r else []
            if done % 500 == 0: print(done, round(time.time()-t0), 's', flush=True)
    print('UNFINISHED', hard); print('slowest', [(r['a'], r['b'], r['s']) for r in sorted(out, key=lambda r: -r['s'])[:6]])
    for r in out: del r['s']
    out.sort(key=lambda r: (r['a'], r['b'])); (S.ROOT/'build').mkdir(exist_ok=True); json.dump(dict(parts=part, pairs=out, unfinished=hard), open(S.ROOT/'build/clearance.json', 'w'), indent=0)
    # a bore and its pin are drawn with 24 to 96 corners each: what turns in a declared bearing may touch by that much
    bad = [r for r in out if r['volume'] > (.03 if r['cls'] == 'running' and r['declared'] else VOL) and r['cls'] != 'seat']; print('near pairs', Counter(r['cls'] for r in out), 'invalid solids', [k for k, d in part.items() if not d['valid']])
    print('mass g', round(sum(d['mass_mg'] for d in part.values())/1000, 2), '| overlapping', Counter((r['cls'], r['declared']) for r in bad))
    for r in sorted(bad, key=lambda r: -r['volume'])[:70]: print(f"  {r['volume']:9.4f} mm3 {r['cls']:8s}{'declared ' if r['declared'] else ''}{r['a']} x {r['b']} {r['at'][1]}")
    F = S.ROOT/'cad/known.json'; known = json.loads(F.read_text()) if F.exists() else {}; new = [r for r in bad if r['volume'] > known.get(f"{r['a']} x {r['b']}", dict(volume=0))['volume']*1.05+1e-4]
    broken = [k for k, d in part.items() if not d['valid']]+[f'{x} x {y} not finished' for x, y in hard]
    print('RESULT', f'FAIL new: {[(r["a"], r["b"]) for r in new]} {broken}' if new or broken else f'PASS, {len(bad)} known', round(time.time()-t0), 's'); sys.exit(bool(new or broken))
