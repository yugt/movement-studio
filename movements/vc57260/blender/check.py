"""Acceptance test. .venv/bin/python check.py A_movement [E_case ...]   Exit 0 = every rule passes. The finished modules A, T, E are always loaded as context, so clashes with them show up at once.
Solids are compared as outline x height; rotating parts are swept over a full turn."""
import sys, os, math, importlib.util, itertools
H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, H); import contract as C
from shapely.geometry import Polygon, LineString, Point, box
from shapely.ops import unary_union
from shapely.affinity import rotate
from shapely.strtree import STRtree
def load(n): s = importlib.util.spec_from_file_location(n, f'{H}/{n}/module.py'); m = importlib.util.module_from_spec(s); s.loader.exec_module(m); import phase; return phase.apply(m.M)
def slabs(p):
    k = p['k']
    if k == 'prism': return [(Polygon(p['ext'], p['holes']).buffer(0), p['z0'], p['z1'])]
    if k == 'tube':
        q = list(p['pts'])+([p['pts'][0]] if p['closed'] else []); st = 1 if len(q) < 24 else 2; o = []
        for i in range(0, len(q)-1, st):
            s = q[i:i+st+1]; a, b = s[0], s[-1]; flat = math.dist(a[:2], b[:2]); zz = [x[2] for x in s]; tilt = min(1., flat/(math.dist(a, b)+1e-9)); e = p['r']*tilt
            o.append(((LineString([x[:2] for x in s]) if flat > 1e-3 else Point(a[:2])).buffer(p['r'], 6, cap_style=2 if flat > 1e-3 and not p['closed'] and len(q) < 24 else 1), min(zz)-e, max(zz)+e))
        return o
    if k == 'lathe':
        P = Polygon(p['prof']).buffer(0); z = sorted({round(q[1], 4) for q in p['prof']}); cuts = []
        for a, b in zip(z, z[1:]): n = max(1, math.ceil((b-a)/.4)); cuts += [(a+(b-a)*i/n, a+(b-a)*(i+1)/n) for i in range(n)]
        o = []
        for a, b in cuts:
            s = P.intersection(box(-1, a, 999, b))
            for g in (s.geoms if hasattr(s, 'geoms') else [s]):
                if g.area < 1e-6: continue
                r0, _, r1, _ = g.bounds; c = Point(p['xy']); o.append((c.buffer(r1, 32).difference(c.buffer(r0, 32)) if r0 > 1e-3 else c.buffer(r1, 32), a, b))
        return o
    w = p['size']*.62*len(p['s']); a = math.radians(p['deg']); x, y = p['xy']; h = p['size']*.75
    return [(Polygon([(x+u*math.cos(a)-v*math.sin(a), y+u*math.sin(a)+v*math.cos(a)) for u, v in ((-w/2,-h/2),(w/2,-h/2),(w/2,h/2),(-w/2,h/2))]), p['z0'], p['z1'])]
def toothed(p, a, b): return any(abs(t['z0']-a) < .011 and abs(t['z1']-b) < .011 for t in p.teeth)      # only the toothed discs of a meshed pair may overlap
def tooth_zone(t):
    """the annulus the teeth of one gear live in, root circle to tip circle (the same for internal gears)"""
    c = Point(t['xy']); rp = t['m']*t['teeth']/2; return c.buffer(rp+.9*t['m']+.002, 64).difference(c.buffer(rp-1.1*t['m']-.002, 64))
def mesh_exempt(o, pairs, a, b, c, d):
    """o = overlap of a solid at z a..b with one at z c..d; pairs = [(gear of the first, gear of the second)] declared meshed. Only teeth on teeth is allowed."""
    on = lambda t, u, v: abs(t['z0']-u) < .011 and abs(t['z1']-v) < .011
    for s, t in pairs:
        if on(s, a, b) and on(t, c, d): o = o.difference(tooth_zone(s).intersection(tooth_zone(t)))
    return o
# real defects that are accepted for now: (part, part) -> (largest summed overlap area mm^2 that is still this defect, why)
KNOWN = {}
# cam followers: a static full-turn sweep cannot judge them, so the solved motion is judged instead: (cam, follower) -> kinematics file
FOLLOW = {(('C', 'clamp_chrono'), ('C', 'clamp_lever62')): 'C_chrono/clamp_kin.py'}
def follow_ok(P, Q, path):
    """cam turns by phi, the follower by pose(phi)[0]: no overlap beyond the usual limits anywhere in the turn"""
    s = importlib.util.spec_from_file_location('follow_kin', f'{H}/{path}'); m = importlib.util.module_from_spec(s); s.loader.exec_module(m)
    A = [x for q in P.prims for x in slabs(q)]; B = [x for q in Q.prims for x in slabs(q)]
    for j in range(1440):
        th = m.pose(j/4)[0]; L = [(rotate(h, th, origin=Q.axis), c, d) for h, c, d in B]
        if any(min(b, d)-max(a, c) > .02 and rotate(g, j/4, origin=P.axis).intersection(h).area > .03 for g, a, b in A for h, c, d in L): return False
    return True
def ball(p):
    """parts carried by a tumbling cage (p.ball = (xy, z, r)): the whole sphere they can reach, plus any prim marked own=True (turns about z only)"""
    if not getattr(p, 'ball', None): return None
    (x, y), z, r = p.ball; n = 24; o = []
    for i in range(n): a, b = -r+2*r*i/n, -r+2*r*(i+1)/n; m = 0 if a <= 0 <= b else min(abs(a), abs(b)); o.append((Point(x, y).buffer(math.sqrt(r*r-m*m), 32), z+a, z+b))
    from shapely.affinity import translate
    return o+[(translate(g, x, y), a+z, b+z) for q in p.prims if q.get('own') for g, a, b in slabs(q)]
def sweep(g, xy):
    c = Point(xy); r0, r1 = g.distance(c), g.hausdorff_distance(c) if g.contains(c) else max(math.dist(q, xy) for h in (g.geoms if hasattr(g, 'geoms') else [g]) for q in h.exterior.coords); return c.buffer(r1, 32).difference(c.buffer(r0, 32)) if r0 > 1e-3 else c.buffer(r1, 32)
def zone(k, z):
    """-> [(shape, z0, z1)]"""
    if k[0] == 'cyl': return [(Point(k[1]).buffer(k[2], 48), k[3], k[4])]
    if k[0] == 'rect': x, y, w, h, a = k[1]; c, s = math.cos(a), math.sin(a); return [(Polygon([(x+u*c-v*s, y+u*s+v*c) for u, v in ((-w/2,-h/2),(w/2,-h/2),(w/2,h/2),(-w/2,h/2))]), k[2], k[3])]
    if k[0] == 'ring': return [(Point(0,0).buffer(k[2], 64).difference(Point(0,0).buffer(k[1], 64)), k[3], k[4])]
    if k[0] == 'pads': return [(Polygon([(r*math.cos(t)-w*math.sin(t), r*math.sin(t)+w*math.cos(t)) for r, w in ((k[1],-2.5),(k[2],-2.5),(k[2],2.5),(k[1],2.5))]), k[3], k[4]) for t in map(math.radians, C.PAD_ANGLES)]
    if k[0] == 'sector': a0, a1 = k[5]; q = lambda r, a: (r*math.cos(math.radians(a)), r*math.sin(math.radians(a))); return [(Polygon([q(k[2], a0+(a1-a0)*i/20) for i in range(21)]+[q(k[1], a1-(a1-a0)*i/20) for i in range(21)]), k[3], k[4])]
    if k[0] == 'box': return [(box(k[1], k[3], k[2], k[4]), k[5], k[6])]
    c = Point(k[4] if len(k) > 4 else (0,0)); g = c.buffer(k[1+0], 96); return [(g.difference(c.buffer(k[0], 96)) if k[0] else g, k[2], k[3])]
def allowed(k): return zone(k if isinstance(k[0], str) else (k[0], k[1]+.02, *k[2:]), None)
def run(names, quiet=False):
    bad = []; say = lambda *a: bad.append(' '.join(map(str, a))); G = {}; names = list(names); mine = {n[0] for n in names}; mods = [load(n) for n in names]+[load(C.FOLDER[k]) for k in 'ATE' if k not in mine]
    for M in mods:
        AL = [x for k in C.ALLOW[M.key] for x in allowed(k)]; KP = [(x, k[-1]) for k in C.KEEP[M.key] for x in zone(k, None)]
        if not M.parts: say(M.key, 'has no parts')
        own = M.key in mine
        for p in M.parts.values():
            if not p.prims: say(M.key, p.id, 'is empty'); continue
            S = ball(p) or [s for q in p.prims for s in slabs(q)]; W = [(sweep(g, p.axis), a, b) for g, a, b in S] if p.rate and p.axis else [(unary_union([rotate(g, p.swing[0]+(p.swing[1]-p.swing[0])*i/6, origin=p.axis) for i in range(7)]), a, b) for g, a, b in S] if getattr(p, 'swing', None) else S; G[M.key, p.id] = (S, W, p)
            if not own: continue
            if p.rate and not p.axis: say(M.key, p.id, 'rotates without an axis')
            for g, a, b in W:
                gate = (p.id in ('drive_wheel', 'cage_outer') and a >= C.DRIVE_Z[0]-.011 and b <= C.DRIVE_Z[1]+.011)   # these two mesh across the boundary, only inside DRIVE_Z
                if g.is_empty: say(M.key, p.id, 'has an empty outline'); continue
                zs = sorted({a, b, *[min(b, max(a, z)) for _, u, v in AL for z in (u, v)]}); out = None
                for u, v in zip(zs, zs[1:]):
                    if v-u < .015: continue
                    m = (u+v)/2; r = g.difference(unary_union([s for s, c, d in AL if c-1e-6 <= m <= d+1e-6]).buffer(.02))
                    if r.area > .02: out = (round(r.area, 2), [round(q, 1) for q in r.representative_point().coords[0]], round(m, 2))
                if out: say('BOUNDARY', M.key, p.id, 'leaves its volume: area', out[0], 'at', out[1], 'z', out[2])
                for (s, c, d), who in KP:
                    if gate: continue
                    if min(b, d)-max(a, c) > .015 and g.intersection(s).area > .02: say('KEEP-OUT', M.key, p.id, 'enters the', who, 'space at', [round(q, 1) for q in g.intersection(s).representative_point().coords[0]], 'z', round(max(a, c), 2))
        for a, b, ia, ib in (M.meshes if own else ()):
            if a not in M.parts or b not in M.parts: say(M.key, 'mesh names an unknown part', a, b); continue
            P, Q = M.parts[a], M.parts[b]; g, h = P.teeth[ia], Q.teeth[ib]; d = math.dist(g['xy'], h['xy']); inn = g['internal'] or h['internal']; want = abs(g['m']*g['teeth']-h['m']*h['teeth'])/2 if inn else (g['m']*g['teeth']+h['m']*h['teeth'])/2
            if abs(g['m']-h['m']) > 1e-6: say('MESH', a, b, 'modules differ', g['m'], h['m'])
            if abs(d-want) > .04: say('MESH', a, b, 'centre distance', round(d, 3), 'should be', round(want, 3))
            if min(g['z1'], h['z1'])-max(g['z0'], h['z0']) < .15: say('MESH', a, b, 'teeth are not in the same plane')
            r = -P.rate*g['teeth']/h['teeth']*(-1 if inn else 1)
            if abs(r-Q.rate) > 1e-3*max(abs(r), 1e-3)+1e-7: say('MESH', a, b, 'rate of', b, 'is', Q.rate, 'should be', round(r, 6))
    meshed = {}
    for M in mods:
        for a, b, ia, ib in M.meshes:
            if a in M.parts and b in M.parts: s, t = M.parts[a].teeth[ia], M.parts[b].teeth[ib]; meshed.setdefault(((M.key, a), (M.key, b)), []).append((s, t)); meshed.setdefault(((M.key, b), (M.key, a)), []).append((t, s))
    d_, c_ = ('A', 'drive_wheel'), ('T', 'cage_outer')                                # the one mesh across modules
    if d_ in G and c_ in G:
        for s in (t for t in G[d_][2].teeth if t['teeth'] == C.DRIVE_TEETH):
            for t in G[c_][2].teeth: meshed.setdefault((d_, c_), []).append((s, t)); meshed.setdefault((c_, d_), []).append((t, s))
    fit = {frozenset(tuple(x.split(':')) if ':' in x else (M.key, x) for x in f) for M in mods for f in M.touch}
    fit |= {frozenset((M.key, x) for x in f) for M in mods for f in getattr(M, 'crown', ())}      # right-angle teeth: this outline x height test cannot judge them, checks/linkage.py does on the real flanks
    items = [(k, g, a, b, p.group) for k, (S, W, p) in G.items() for g, a, b in W if not g.is_empty]; T = STRtree([x[1] for x in items]); near = {k: set() for k in G}; clash = {}
    for i, (k, g, a, b, gr) in enumerate(items):
        for j in T.query(g.buffer(.08)):
            k2, h, c, d, gr2 = items[j]
            if j <= i or k == k2: continue
            if min(b, d)-max(a, c) > -.08 and g.distance(h) < .08: near[k].add(k2); near[k2].add(k)
            e = frozenset((k, k2))
            if min(b, d)-max(a, c) > .02 and not (getattr(G[k][2], 'ball', None) and getattr(G[k2][2], 'ball', None)):
                o = mesh_exempt(g.intersection(h), meshed.get((k, k2), ()), a, b, c, d); A = o.area
                if A > .03: v = clash.setdefault(e, [0, 0, None]); v[0] += A; v[1] = max(v[1], min(b, d)-max(a, c)); v[2] = [round(q, 1) for q in o.representative_point().coords[0]]+[round(max(a, c), 2)]
    known = []
    for e, v in clash.items():
        k, k2 = sorted(e)
        if e in fit or not {k[0], k2[0]} & mine: continue
        if (k, k2) in KNOWN and v[0] <= KNOWN[k, k2][0]: known.append(f'KNOWN {k[0]} {k[1]} / {k2[0]} {k2[1]} area {v[0]:.2f} (allowed {KNOWN[k, k2][0]}) depth {v[1]:.2f}: {KNOWN[k, k2][1]}'); continue
        if (k, k2) in FOLLOW and follow_ok(G[k][2], G[k2][2], FOLLOW[k, k2]): continue
        say('COLLISION', *k, '/', *k2, 'area', round(v[0], 2), 'depth', round(v[1], 2), 'at', v[2])
    seen, todo = {('A', 'main_plate')}, [('A', 'main_plate')]
    while todo:
        for n in near.get(todo.pop(), ()):
            if n not in seen: seen.add(n); todo.append(n)
    for k in G:
        if k not in seen and k[0] in mine: say('FLOATING', *k, 'touches nothing that leads to the main plate')
    if not quiet:
        for x in known+bad: print(x)
        print('modules', *names, '| parts', sum(k[0] in mine for k in G), '| solids', sum(len(v[2].prims) for k, v in G.items() if k[0] in mine), '| meshes', sum(len(M.meshes) for M in mods if M.key in mine), '| declared fits', len(fit)); print('RESULT', (f'PASS ({len(known)} known open)' if known else 'PASS') if not bad else f'FAIL ({len(bad)})')
    return bad
if __name__ == '__main__': sys.exit(bool(run(sys.argv[1:])))
