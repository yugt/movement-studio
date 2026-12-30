"""Parts declared as a fit are skipped by check.py as a whole pair. Here every such pair that moves relative to each other (rate-driven, or a cage's own gear ring against a
static part) is turned through a full revolution: no overlap of solid stock is allowed anywhere. Static pairs (press fits, screws) have no defined seat zone and are not judged."""
import math
import numpy as np
from common import *
import check as CK
import kit
from shapely.geometry import Polygon, Point
from shapely.affinity import rotate, translate
import shapely

DEPTH, AREA = .02, .03            # mm, mm^2: check.py's own limits

def solids(p):
    """-> (prim index, outline, z0, z1, exact). Prisms lose their bevel width from the outline (definitely solid stock); tube/lathe envelopes are approximate."""
    for i, q in enumerate(p.prims):
        if q.get('rot') or q.get('at'): continue
        if q['k'] == 'prism':
            b = min(q['bev'], .4*(q['z1']-q['z0']))
            g = Polygon(q['ext'], q['holes']).buffer(0).buffer(-b, join_style='mitre')
            if not g.is_empty: yield i, g, q['z0'], q['z1'], True
        elif q['k'] in ('tube', 'lathe'):
            for g, a, b in CK.slabs(q):
                if not g.is_empty: yield i, g, a, b, False

def ringed(p):
    """own gear prims of a caged part (they turn about the cage axis z only), in watch coordinates"""
    (x, y), z, _ = p.ball
    for i, g, a, b, exact in solids(p):
        if p.prims[i].get('own'): yield i, translate(g, x, y), a+z, b+z, exact

def worst(A, B, motion, exempt=()):
    """A, B: solids lists. motion = (axis_a, rate_a, axis_b, rate_b). -> {exact: (volume, i, j, area, depth, xy, angle, samples hit, samples)}"""
    ax, ra, bx, rb = motion
    fast = max(abs(ra), abs(rb))
    if not rb or not ra or math.dist(ax, bx) < 1e-6:          # one relative rotation
        flip = not ra
        if flip: A, B, ax, ra, rb = B, A, bx, rb, ra
        turns = [(t, 0.) for t in range(360)]
    else:                                                    # two arbors: synchronised, one turn of the slower (capped)
        flip = False; n = min(3600, int(math.ceil(360*fast/min(abs(ra), abs(rb)))))
        turns = [(t*ra/fast, t*rb/fast) for t in range(n)]
    cand = []
    for i, g, a, b, e in A:
        sg = CK.sweep(g, ax)
        for j, h, c, d, f in B:
            z = min(b, d)-max(a, c)
            if z <= DEPTH: continue
            sh = CK.sweep(h, bx) if rb and any(t for _, t in turns) else h
            if sg.intersection(sh).area > AREA: cand.append((i, j, g, h, z, max(a, c), e and f))
    out = {}
    for i, j, g, h, z, zz, exact in cand:
        hits, best = 0, None
        for ta, tb in turns:
            x = rotate(g, ta, origin=ax); y = rotate(h, tb, origin=bx) if tb else h
            if not x.intersects(y): continue
            o = x.intersection(y)
            for s, t in exempt:
                if flip: s, t = t, s
                o = CK.mesh_exempt(o, [(s, t)], s['z0'], s['z1'], t['z0'], t['z1'])
            if o.area > AREA:
                hits += 1
                if not best or o.area > best[0]: best = (o.area, o.representative_point().coords[0], ta)
        if best:
            v = (best[0]*z, j if flip else i, i if flip else j, best[0], z, best[1], best[2], hits, len(turns))
            if exact not in out or v > out[exact]: out[exact] = v
    return out

def audit():
    mods = modules(); P = parts(mods)
    fit = sorted({tuple(sorted(s if ':' in s else k+':'+s for s in pair)) for k, M in mods.items() for pair in M.touch})
    meshed = {}
    for k, M in mods.items():
        for a, b, i, j in M.meshes:
            s, t = P[k+':'+a].teeth[i], P[k+':'+b].teeth[j]
            meshed.setdefault((k+':'+a, k+':'+b), []).append((s, t)); meshed.setdefault((k+':'+b, k+':'+a), []).append((t, s))
    found, tested, caged = [], 0, 0
    def report(a, b, res, note=''):
        for exact, (vol, i, j, A, z, xy, ang, hits, n) in sorted(res.items(), reverse=True):
            text = (f'fits {a}[{i}] / {b}[{j}] solid overlap {A:.4f} mm2 x {z:.4f} mm at ({xy[0]:.2f},{xy[1]:.2f}) turned {ang:.0f} deg, '
                    f'{hits}/{n} poses (limit {AREA} mm2 x {DEPTH} mm){note}')
            found.append(F(text) if exact else R(text+' [tube/lathe envelope, approximate]'))
            if exact: return
    for a, b in fit:
        p, q = P[a], P[b]
        cp, cq = getattr(p, 'chain', None), getattr(q, 'chain', None)
        if cp or cq:
            if cp and cq: caged += 1; continue                 # inside the cages: escapement.py, bearings.py, T selfcheck
            if not cp: a, b, p, q = b, a, q, p
            if not getattr(p, 'ball', None) or q.rate: continue
            tested += 1; xy = p.ball[0]
            report(a, b, worst(list(ringed(p)), list(solids(q)), (xy, 1., xy, 0.)), ' (cage gear ring, swept)')
            continue
        if p.rate == q.rate and (not p.rate or math.dist(p.axis, q.axis) < 1e-6): continue
        if (p.rate and not p.axis) or (q.rate and not q.axis): found.append(F(f'fits {a} / {b}: rotating part has no axis')); continue
        tested += 1
        report(a, b, worst(list(solids(p)), list(solids(q)), (p.axis or q.axis, p.rate, q.axis or p.axis, q.rate), meshed.get((a, b), ())))
    for (a, b), (limit, why) in CK.KNOWN.items():              # accepted by check.py, listed here with its real relative motion
        n, k = ':'.join(a), ':'.join(b); p, q = P[n], P[k]
        res = worst(list(solids(p)), list(solids(q)), (p.axis, p.rate, q.axis or p.axis, q.rate))
        for exact, v in res.items():
            found.append(R(f'fits KNOWN {n} / {k} (check.py accepts, {why}): turned with the lever held still, overlap {v[3]:.4f} mm2 x {v[4]:.4f} mm, {v[7]}/{v[8]} poses'))
    print(f'fit pairs {len(fit)}, turned {tested}, cage-internal left to other checks {caged}')
    return found

def selftest():
    c = (0, 0)
    pin = kit.Part('pin', '', 'inferred', c, 1.).arbor(0, 1, .5)
    seat = kit.Part('seat', '', 'inferred').ring(c, .6, 1.5, 0, 1)
    spin = lambda a, b: worst(list(solids(a)), list(solids(b)), (c, a.rate, c, b.rate))
    assert not spin(pin, seat)
    seat.disc((0, 0), .3, 0, 1)
    assert spin(pin, seat)[True][3] > .1
    arm = kit.Part('arm', '', 'inferred', c, 1.).prism(kit.rect(3, 0, 2, .4), 0, 1)
    post = kit.Part('post', '', 'inferred').disc((-3, 0), .4, 0, 1)      # only hit half a turn later
    v = spin(arm, post)[True]
    assert 170 < v[6] < 190 and v[7] < 40
    assert not spin(arm, kit.Part('far', '', 'inferred').disc((-6, 0), .4, 0, 1))

if __name__ == '__main__': main(audit, selftest)
