"""Exterior controls that are linked through to the movement. FAIL:
winding: no unbroken chain stem -> right angle -> wheels -> arbor -> winding wheel -> ratchet wheels, a turning ratio that does not follow from the teeth, the right-angle teeth
cutting each other or not engaging, the arbor without two bearings (the bores through main plate and barrel bridge);
repeater: at rest the finger of the slide touches the release lever's tail or anything else; over the slide's stroke the finger does not turn the lever far enough to lift
the rack hook as the strike film needs, or it meets another part.
Not covered: tooth strength, friction, the real tooth form of the crown teeth (straight flanks, constant section), what stops the winding (no click is simulated)."""
import json, math
import numpy as np
from scipy.optimize import linprog
from scipy.spatial import ConvexHull
from scipy.spatial.transform import Rotation
from shapely.geometry import Point, Polygon
from shapely.affinity import rotate
from shapely.ops import unary_union
from common import *
import check as CK
import bearings as B

DEG = .001            # mm: deeper than this two teeth cut each other
# ---------------------------------------------------------------- right-angle pair: every tooth as a convex solid (half spaces)
def solid(pts, z0, z1, rots=(), at=(0, 0, 0)):
    V = np.array([(x, y, z) for z in (z0, z1) for x, y in pts], float)
    for ax, a in rots: V = Rotation.from_euler(ax, a, degrees=True).apply(V)
    return V+at
def planes(V):
    H = ConvexHull(V).equations; return np.unique(H.round(9), axis=0)
def depth(P, Q):
    """radius of the largest ball inside both, negative if they are apart"""
    H = np.vstack([P, Q]); n = np.linalg.norm(H[:, :3], axis=1)
    r = linprog([0, 0, 0, -1], A_ub=np.c_[H[:, :3], n], b_ub=-H[:, 3], bounds=[(None, None)]*3+[(-1, 1)], method='highs')
    return float(r.x[3]) if r.success else -1.
def pinion_teeth(p):
    q = p.revs[0]; e = q['ext']; n = len(e)//8; assert len(e) == 8*n
    core = [(e[0][0], e[0][1])]+[e[k*n] for k in range(1, 8)]                    # the root circle, one corner per tooth
    return [solid(e[k*n:(k+1)*n], q['z0'], q['z1'], q['rot'], q['at']) for k in range(8)]+[solid(core, q['z0'], q['z1'], q['rot'], q['at'])]
def crown_teeth(p): return [solid(q['ext'], q['z0'], q['z1'], q['rot'], q['at']) for q in p.revs]
def about(V, centre, axis, deg): return Rotation.from_euler(axis, deg, degrees=True).apply(V-centre)+centre
class Pair:
    """pinion p (axis y) over crown wheel c (axis z)"""
    def __init__(s, p, c):
        s.zs = p.hand[2][1]; s.pc = np.array((0., 0., s.zs)); s.cc = np.array((*c.axis, 0.)); s.k = c.hand[0]/p.hand[0]
        s.P, s.C = pinion_teeth(p), crown_teeth(c); s.at = np.array((0., p.revs[0]['at'][1]+(p.revs[0]['z0']+p.revs[0]['z1'])/2, s.zs))
    def worst(s, phi, extra=0.):
        """deepest overlap with the stem at phi degrees; extra = pinion turned on its own, the crown wheel held"""
        P = [about(V, s.pc, 'y', phi+extra) for V in s.P]; C = [about(V, s.cc, 'z', s.k*phi) for V in s.C]
        P = [V for V in P if V[:, 2].min() < s.cc_top(C)]; C = [V for V in C if math.dist(V.mean(0)[:2], s.at[:2]) < 1.1]
        HP, HC = [planes(V) for V in P], [planes(V) for V in C]; worst = -1.
        for V, h in zip(P, HP):
            for W, g in zip(C, HC):
                if (V.min(0) < W.max(0)).all() and (W.min(0) < V.max(0)).all(): worst = max(worst, depth(h, g))
        return worst
    @staticmethod
    def cc_top(C): return max(V[:, 2].max() for V in C)
    def play(s, phi):
        """how far the pinion can turn either way before a tooth stops it (deg), 45 = nothing stops it"""
        o = []
        for d in (1, -1):
            lo, hi = 0., None
            for x in np.arange(1.5, 46, 1.5):
                if s.worst(phi, d*x) > DEG: hi = x; break
                lo = x
            if hi is None: o.append(45.); continue
            for _ in range(5): m = (lo+hi)/2; lo, hi = (lo, m) if s.worst(phi, d*m) > DEG else (m, hi)
            o.append(float(lo))
        return o
def right_angle(P, pinion='A:winding_pinion', crown='A:keyless_wheel_2', phases=16):
    p, c = P[pinion], P[crown]; found = []; pair = Pair(p, c); tooth = 360/8
    cut = max(pair.worst(i*tooth/phases) for i in range(phases))                  # one pinion tooth = one crown tooth
    if cut > DEG: found.append(F(f'winding right angle: the teeth of {pinion} and {crown} cut each other, {cut:.3f} mm'))
    play = [sum(pair.play(i*tooth/4)) for i in range(4)]
    if max(play) > tooth/3: found.append(F(f'winding right angle: the pinion turns {max(play):.1f} deg with the crown wheel held; its teeth do not drive it'))
    k = c.teeth and c.crown['teeth']
    if not math.isclose(abs(pair.k), 8/k): found.append(F(f'winding right angle: ratio {pair.k:g} does not follow from 8 and {k} teeth'))
    print(f'right angle: worst depth {cut:.4f} mm, backlash at the pinion {min(play):.1f}..{max(play):.1f} deg')
    return found

# ---------------------------------------------------------------- the winding chain
CHAIN = [('E:winding_stem', 'A:winding_pinion', 'butt'), ('A:winding_pinion', 'A:keyless_wheel_2', 'crown'), ('A:keyless_wheel_2', 'A:keyless_wheel_1', 'mesh'),
         ('A:keyless_wheel_1', 'A:winding_arbor', 'arbor'), ('A:winding_arbor', 'A:winding_lower_wheel', 'mesh'), ('A:winding_lower_wheel', 'A:winding_core_screw', 'arbor'),
         ('A:winding_core_screw', 'A:winding_wheel', 'arbor'), ('A:winding_wheel', 'A:ratchet_ring_great', 'mesh'), ('A:winding_wheel', 'A:ratchet_ring_small', 'mesh')]
def slabs(p): return [s for q in p.prims for s in CK.slabs(q)]
def touching(p, q): return any(min(b, d)-max(a, c) > -.08 and g.distance(h) < .08 for g, a, b in slabs(p) for h, c, d in slabs(q))
def chain(P, mods):
    found = []; meshes = {frozenset((f'{k}:{a}', f'{k}:{b}')): (i, j, f'{k}:{a}') for k, M in mods.items() for a, b, i, j in M.meshes}
    for a, b, how in CHAIN:
        if a not in P or b not in P: found.append(F(f'winding chain: {a if a not in P else b} is missing')); continue
        p, q = P[a], P[b]; hp = p.hand[0] if how != 'butt' else 1.; hq = q.hand[0] if getattr(q, 'hand', None) else None; want = hp
        if how == 'mesh':
            if frozenset((a, b)) not in meshes: found.append(F(f'winding chain: {a} and {b} are not declared to mesh')); continue
            i, j, first = meshes[frozenset((a, b))]; i, j = (i, j) if first == a else (j, i); s, t = p.teeth[i], q.teeth[j]
            d = math.dist(s['xy'], t['xy']); need = (s['m']*s['teeth']+t['m']*t['teeth'])/2
            if s['m'] != t['m'] or abs(d-need) > .04 or min(s['z1'], t['z1'])-max(s['z0'], t['z0']) < .15: found.append(F(f'winding chain: {a} and {b} do not mesh (modules {s["m"]}/{t["m"]}, centres {d:.3f}, need {need:.3f})'))
            if math.dist(s['xy'], p.hand[2]) > .01 or math.dist(t['xy'], q.hand[2]) > .01: found.append(F(f'winding chain: a gear of {a} / {b} is off the axis it turns about'))
            want = -hp*s['teeth']/t['teeth']
        elif how == 'arbor':
            if math.dist(p.hand[2], q.hand[2]) > .01 or not touching(p, q): found.append(F(f'winding chain: {a} and {b} are not one arbor'))
        elif how == 'butt':
            end = lambda x, pick: pick(v[1] for r in x.prims if r['k'] == 'tube' for v in r['pts'])
            gap = end(p, min)-end(q, max)
            if abs(gap) > .08: found.append(F(f'winding chain: a gap of {gap:.2f} mm between {a} and {b}'))
        else: want = hq                                                          # the right angle's ratio is judged by right_angle()
        if hq is None or not math.isclose(hq, want, rel_tol=1e-6): found.append(F(f'winding chain: {b} turns {hq} per turn of the stem, {a} drives it at {want:g}'))
    moving = [n for n, p in P.items() if getattr(p, 'hand', None) and p.rate]
    if moving: found.append(F(f'winding chain: hand-wound parts with a running rate: {moving}'))
    return found

def bearings(P):
    a = P['A:winding_arbor']; near = [r for n in ('A:winding_arbor', 'A:main_plate', 'A:barrel_bridge') for r in B.rows(n, P[n])]
    status, spans = B.inspect('A:winding_arbor', a.axis, near, {'A:main_plate', 'A:barrel_bridge'})
    found = B.interference('A:winding_arbor', a.axis, near, {'A:main_plate', 'A:barrel_bridge'})
    through = [n for n in ('A:main_plate', 'A:barrel_bridge') for g, u, v in slabs(P[n]) if g.distance(Point(a.axis)) < .449]
    if through: found.append(F(f'winding arbor: no bore in {sorted(set(through))}'))
    if status != 'two seats': found.append(F(f'winding arbor: {status}, needs two bearings'))
    return found

# ---------------------------------------------------------------- repeater
def outline(p): return unary_union([g for g, a, b in slabs(p)])
def turn_to_clear(mover, pivot, obstacle, way, limit=20.):
    """smallest turn (deg, sign way) of mover about pivot at which it no longer overlaps obstacle"""
    a = 0.
    while rotate(mover, way*a, origin=pivot).intersection(obstacle).area > 1e-6:
        a += .05
        if a > limit: return None
    return a
def repeater(P, kin):
    found = []; lever, hook, pin = P['B:release_lever'], P['B:rack_hook'], P['E:repeater_finger']
    need = max(kin['angles']['release_lever']); lift = -min(kin['angles']['rack_hook'])
    L, H = outline(lever), outline(hook); z = slabs(lever)[0][1:]
    tip = [g for g, a, b in slabs(pin) if min(b, z[1])-max(a, z[0]) > .1]
    if not tip: return [F('repeater: the finger does not reach down to the height of the release lever')]
    tip = unary_union(tip); gap = tip.distance(L)
    if not 0 < gap < .1: found.append(F(f'repeater: at rest the finger is {gap:.3f} mm from the tail of the release lever (0 .. 0.1)'))
    got = turn_to_clear(L, lever.axis, rotate(tip, pin.travel, origin=(0, 0)), 1) or 0.
    if got < need-.05: found.append(F(f'repeater: over the stroke of the slide ({pin.travel:.2f} deg) the finger turns the release lever {got:.2f} deg of the {need:g} the strike needs'))
    push = turn_to_clear(H, hook.axis, rotate(L, got, origin=lever.axis), -1)
    if push is None or push < lift-.3: found.append(F(f'repeater: the turned lever pushes the rack hook {push} deg of the {lift:g} that frees the rack'))
    slide = P['E:slide_repeater']
    if not touching(pin, slide): found.append(F('repeater: the finger is not fixed to the slide'))
    swept = [(unary_union([rotate(g, pin.travel*i/8, origin=(0, 0)) for i in range(9)]), a, b) for g, a, b in slabs(pin)]
    least = 9.
    for n, p in P.items():
        if n in ('E:repeater_finger', 'E:slide_repeater', 'B:release_lever'): continue
        for h, c, d in slabs(p):
            for g, a, b in swept:
                if h.distance(g) < .5:
                    dz = max(a-d, c-b, 0.); gp = math.hypot(g.distance(h), dz)
                    if min(b, d)-max(a, c) > .01 and g.intersection(h).area > 1e-4: found.append(F(f'repeater: the finger meets {n} on its stroke')); break
                    least = min(least, gp)
            else: continue
            break
    print(f'repeater: slide stroke {pin.travel:.3f} deg, rest gap {gap:.3f} mm, lever {got:.2f} deg (needs {need:g}), hook {push} deg (frees at {lift:g}), least room along the stroke {least:.3f} mm')
    return found

def audit(mods=None, P=None):
    mods = mods or modules(); P = P or parts(mods)
    kin = json.loads((MOD/'B_strike/strike_kin.json').read_text())
    return chain(P, mods)+right_angle(P)+bearings(P)+repeater(P, kin)

def selftest():
    import copy
    mods = modules(); P = parts(mods); assert not audit(mods, P)
    def fault(name, change, word):
        M = copy.deepcopy(mods); Q = parts(M); change(M, Q); got = audit(M, Q)
        ok = any(word in t for _, t in got); print('ok  ' if ok else 'MISS', name, '|', next((t for _, t in got if word in t), got[:1])); assert ok, name
    def move(part, dx=0., dy=0., dz=0.):
        def f(M, Q):
            for q in Q[part].prims+Q[part].revs:
                if 'ext' in q and not q.get('rot'): q['ext'] = [(x+dx, y+dy) for x, y in q['ext']]; q['holes'] = [[(x+dx, y+dy) for x, y in h] for h in q['holes']]; q['z0'] += dz; q['z1'] += dz
                elif q.get('at'): q['at'] = (q['at'][0]+dx, q['at'][1]+dy, q['at'][2]+dz)
        return f
    fault('arbor taken out', lambda M, Q: [Q.pop('A:winding_lower_wheel')] and None, 'is missing')
    def nomesh(M, Q): M['A'].meshes = [m for m in M['A'].meshes if m[0] != 'winding_arbor']
    fault('arbor pinion not meshed', nomesh, 'not declared to mesh')
    fault('arbor moved .3 mm', lambda M, Q: setattr(Q['A:winding_arbor'], 'hand', (Q['A:winding_arbor'].hand[0], 'z', (Q['A:winding_arbor'].hand[2][0]+.3, Q['A:winding_arbor'].hand[2][1]))), 'not one arbor')
    fault('wrong ratio for the film', lambda M, Q: setattr(Q['A:winding_wheel'], 'hand', (.5, *Q['A:winding_wheel'].hand[1:])), 'per turn of the stem')
    def turned(M, Q):
        for q in Q['A:keyless_wheel_2'].revs: q['rot'] = [q['rot'][0], ('z', q['rot'][1][1]+360/16/2)]
    fault('crown teeth half a tooth out', turned, 'cut each other')
    fault('pinion lifted .5 mm', move('A:winding_pinion', dz=.5), 'do not drive')
    def nobore(M, Q):
        for q in Q['A:main_plate'].prims:
            q['holes'] = [h for h in q['holes'] if math.dist((sum(v[0] for v in h)/len(h), sum(v[1] for v in h)/len(h)), Q['A:winding_arbor'].axis) > .1]
    fault('main plate not bored', nobore, 'no bore')
    fault('finger stops short of the lever', lambda M, Q: setattr(Q['E:repeater_finger'], 'travel', .2), 'the finger turns the release lever')
    fault('finger pin lifted over the lever', move('E:repeater_finger', dz=.5), 'does not reach down')
    fault('finger into the tail at rest', move('E:repeater_finger', dx=.12, dy=.06), 'at rest the finger')
    fault('bracket under the finger raised', lambda M, Q: [q.update(z1=2.0) for q in Q['E:bracket_5'].prims[:1]] and None, 'meets E:bracket_5')

if __name__ == '__main__': main(audit, selftest)
