"""Clash check along the solved motion: every moving strike part, every STEP-th film frame, against each other and the whole watch; the strike train as full-turn sweeps.
strike_clash.py [PART OF [STEP]]. Part 0 also checks train vs watch, hammer-to-gong gap at each stroke and frame-to-frame jumps."""
import json, math, os, re, sys; H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.dirname(H)); sys.path.insert(0, H)
import check as K, contract as C, gen_strike as G
from shapely.geometry import Point
from shapely.affinity import rotate
from shapely.strtree import STRtree
part, of = (int(sys.argv[1]), int(sys.argv[2])) if len(sys.argv) > 2 else (0, 1); step = int(sys.argv[3]) if len(sys.argv) > 3 else 1
AREA, ERODE, GAP, JUMP = .03, .015, .06, 5.
A = json.load(open(H+'/strike_kin.json')); ang, n, FPS = A['angles'], A['frames'], A['fps']; mods = [K.load(C.FOLDER[k]) for k in 'ATBCDE']; B = mods[2].parts; errors = []
# ---- seats: (part, part) -> the overlap is allowed only inside this circle (centre = axis of the first part); everything outside it is still checked
SEAT = {(f'hammer_{i}', f'hammer_arm_{i}'): (.601, 'the arm is pressed onto the hammer arbor (r .6)') for i in range(5)}
# ---- who moves: angle keys, follower arms (film_strike.py), pawls on their carriers, gears driven from rack_gear
for k in ang:
    if k not in B: errors.append(f'angle key {k} has no part in module B')
move = {k: (k, 1.) for k in ang if k in B and k != 'rack_gear'}                    # part -> (angle key, factor)
for i in B:
    m = re.fullmatch(r'(.+)_arm_(\d+)', i)
    if i not in ang and m and f'{m[1]}_{m[2]}' in ang: move[i] = (f'{m[1]}_{m[2]}', 1.)
gear = {'rack_gear': 1.} if 'rack_gear' in ang else {}; todo = list(mods[2].meshes)
while (e := next((e for e in todo if (e[0] in gear) != (e[1] in gear)), None)):
    todo.remove(e); a, b, ia, ib = e
    if b in gear: a, b, ia, ib = b, a, ib, ia
    gear[b] = -gear[a]*B[a].teeth[ia]['teeth']/B[b].teeth[ib]['teeth']
carrier = {i: 'trip_'+i[5:] for i in move if i.startswith('pawl_') and 'trip_'+i[5:] in ang}
def solids(p): return [s for s in (K.ball(p) or [s for q in p.prims for s in K.slabs(q)]) if not s[0].is_empty]
static, mov, train = [], {}, []
for M in mods:
    for p in M.parts.values():
        if M.key == 'B' and p.id in move: mov[p.id] = (solids(p), p.axis)
        elif M.key == 'B' and p.id in gear: train += [(p.id, K.sweep(g, p.axis), a, b) for g, a, b in solids(p)]
        else: static += [((M.key, p.id), K.sweep(g, p.axis) if p.rate and p.axis and M.key != 'B' else g, a, b) for g, a, b in solids(p)]
static += [(('B', i), g, a, b) for i, g, a, b in train]; T = STRtree([s[1] for s in static]); bad = {}
def width(o):
    """twice the radius of the largest circle inside the overlap, ~ how deep one part sits in the other"""
    lo, hi = 0., .5
    for _ in range(9): m = (lo+hi)/2; lo, hi = (lo, m) if o.buffer(-m).is_empty else (m, hi)
    return 2*lo
def meshed(i, k2):
    """declared gear pairs between two parts of module B, as (gear of i, gear of k2)"""
    return [(B[x].teeth[ix], B[y].teeth[iy]) if x == i else (B[y].teeth[iy], B[x].teeth[ix]) for x, y, ix, iy in mods[2].meshes if {x, y} == {i, k2}]
def hit(i, k2, a, b, c, d, g, h, f):
    if min(b, d)-max(a, c) <= .02 or not g.intersects(h): return
    o = g.intersection(h)
    if k2[0] == 'B': o = K.mesh_exempt(o, meshed(i, k2[1]), a, b, c, d)
    for x, y in ((i, k2[1]), (k2[1], i)):
        if k2[0] == 'B' and (x, y) in SEAT: o = o.difference(Point(B[x].axis).buffer(SEAT[x, y][0], 64))
    if o.is_empty or (o.area <= AREA and o.buffer(-ERODE).is_empty): return
    v = bad.setdefault((i, ':'.join(k2)), [0, 0., 0., 0, 0.]); v[0] += 1; w = None
    if o.area > v[1]: v[1], v[3], v[4] = o.area, f, max(a, c)
    if v[0] < 4 or o.area >= v[1]: v[2] = max(v[2], width(o))
def place(i, f):
    S, ax = mov[i]; k, s = move[i]; out = []
    for g, a, b in S:
        g = rotate(g, s*ang[k][f], origin=ax)
        if i in carrier: g = rotate(g, ang[carrier[i]][f], origin=B[carrier[i]].axis)
        out.append((g, a, b))
    return out
if part == 0:                                                   # the train turns continuously: its full-turn sweeps against the watch and each other
    for x, (i, g, a, b) in enumerate(train):
        for j in T.query(g):
            k2, h, c, d = static[j]
            if k2 != ('B', i) and not (k2[0] == 'B' and k2[1] in gear and k2[1] < i): hit(i, k2, a, b, c, d, g, h, 0)
cache = {}; frames = range(part*step, n, of*step)
for f in frames:
    now = {}
    for i in mov:
        key = (i, ang[move[i][0]][f], ang[carrier[i]][f] if i in carrier else 0)
        if key not in cache:                                        # each pose against the fixed solids once
            cache[key] = place(i, f)
            for g, a, b in cache[key]:
                for j in T.query(g): k2, h, c, d = static[j]; hit(i, k2, a, b, c, d, g, h, f)
        now[i] = cache[key]
    L = sorted(now)
    for x, i in enumerate(L):
        for j in L[x+1:]:
            for g, a, b in now[i]:
                for h, c, d in now[j]: hit(i, ('B', j), a, b, c, d, g, h, f)
for (i, k2), v in sorted(bad.items()): print('CLASH', i, '/', k2, 'solid-pairs', v[0], 'worst area', round(v[1], 3), 'width', round(v[2], 3), 'at frame', v[3], 'z', round(v[4], 2))
if part == 0:
    gongs = [s for i, p in B.items() if re.fullmatch(r'gong_\d+', i) for s in solids(p)]; worst = 0.; miss = {}
    for h, times in A['strikes'].items():
        i = f'hammer_{h}'
        for t in times:
            f0 = round(t*FPS); gap = min(g.distance(q) for f in range(max(0, f0-1), min(n, f0+2)) for g, a, b in place(i, f) for q, c, d in gongs if min(b, d)-max(a, c) > .02); worst = max(worst, gap)
            if gap > GAP: miss.setdefault(i, []).append((t, round(gap, 3)))
    for i, v in sorted(miss.items()): errors.append(f'{i} stays away from the gong at {len(v)} strokes (time s, gap mm): {v[:4]}')
    print('strokes', sum(map(len, A['strikes'].values())), 'largest hammer-gong gap', round(worst, 3), 'allowed', GAP)
    for k in ('rack_hook', 'release_lever'):
        d = [(abs(ang[k][f]-ang[k][f-1]), f) for f in range(1, n)]; big = [f for v, f in d if v > JUMP]; print(k, 'largest step', round(max(d)[0], 2), 'deg/frame')
        if big: errors.append(f'{k} jumps more than {JUMP} deg/frame at {len(big)} frames, e.g. {big[:5]}, largest {round(max(d)[0], 2)}')
for e in errors: print('MOTION', e)
print('part', part, 'of', of, 'frames', len(frames), 'moving', len(mov), 'train', len(gear), 'static+train solids', len(static), 'RESULT', 'PASS' if not bad and not errors else f'FAIL {len(bad)+len(errors)}')
sys.exit(bool(bad or errors))
