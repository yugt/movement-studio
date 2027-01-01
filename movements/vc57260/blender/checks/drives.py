"""Gear graph. FAIL: the back time input (A:centre_arbor -> D:back_input) is disconnected.
REVIEW: other broken declarations (mesh rate / off-axis gear, shaft interfaces that do not touch) and end-to-end power paths that no declaration covers (what the film implies but the model does not say)."""
from collections import defaultdict, deque
import math
from common import *
import check as CK

# Use existing check.py rate and proximity limits, toothcheck.drive centring.
# Generously allow an inferred sleeve to bridge a sub-.08 mm visual seam.
# This is an upper bound on connectivity, not proof of a keyed joint.
GAP, CENTER = .08,.01


def edge(graph,a,b,k):
    graph[a].append((b,k))
    graph[b].append((a,1/k))


def propagate(graph,start,w):
    rates = {start:w}
    queue = deque([start])
    errors = []
    while queue:
        a = queue.popleft()
        for b,k in graph[a]:
            pred = rates[a]*k
            if b not in rates:
                rates[b] = pred
                queue.append(b)
            elif not math.isclose(pred,rates[b],rel_tol=1e-3,abs_tol=1e-7):
                errors.append(f'{a}/{b} loop gives {pred:g} vs {rates[b]:g} tolerance=.1% or 1e-7 deg/s')
    return rates,errors


def bounds(p):
    z = [(a,b) for q in p.prims for _,a,b in CK.slabs(q)]
    return min(a for a,b in z),max(b for a,b in z)


def interface(p,q):
    a,b = bounds(p)
    c,d = bounds(q)
    return math.dist(p.axis,q.axis),max(0,a-d,c-b)


def audit():
    mods = modules(); P = parts(mods); graph = defaultdict(list); found = []
    def mesh(a, b, x, y):
        k = (1 if x['internal'] or y['internal'] else -1)*x['teeth']/y['teeth']
        edge(graph, a, b, k)
        for name, g in ((a, x), (b, y)):
            d = math.dist(P[name].axis, g['xy'])
            if d > CENTER: found.append(R(f'drives {name}: gear axis error {d:g} mm (limit {CENTER})'))
        want = P[a].rate*k
        if abs(want-P[b].rate) > 1e-3*max(abs(want), 1e-3)+1e-7:
            found.append(R(f'drives {a} -> {b}: rate {P[b].rate:g}, mesh requires {want:g} deg/s'))
    for k, M in mods.items():
        for a, b, i, j in M.meshes: mesh(k+':'+a, k+':'+b, M.parts[a].teeth[i], M.parts[b].teeth[j])
    a, b = 'A:drive_wheel', 'T:cage_outer'
    for x in P[a].teeth:
        for y in P[b].teeth:
            if x['teeth'] == C.DRIVE_TEETH and y['teeth'] == C.CAGE_TEETH: mesh(a, b, x, y)
    # interfaces whose role contract.py states (never join two parts merely because both are coaxial and equally fast)
    joins = [('A:centre_arbor', s) for s in ('C:cannon_wheel', 'B:strike_cannon', 'D:back_input', 'E:hand_minute', 'E:centre_cap')]
    joins += [('C:drive_hour', 'D:day_input'), ('C:chrono_tube', 'E:hand_chrono'), ('C:clamp_chrono', 'C:chrono_drive_wheel')]
    for k in ('hour', 'six', 'left', 'right', 'back_star', 'back_left', 'back_right'):
        shaft = ('C:' if k in ('hour', 'six') else 'D:')+'drive_'+k
        stub = 'E:stub_'+k
        hand = 'E:hand_'+dict(hour='hour', six='seconds', back_star='back_star').get(k, k+'_long')
        joins += [(shaft, stub), (stub, hand)]
    for a, b in joins:
        if a not in P or b not in P: found.append(R(f'drives {a} -> {b}: part missing')); continue
        d, g = interface(P[a], P[b])
        if d > CENTER or g > GAP: found.append((F if b == 'D:back_input' else R)(f'drives {a} -> {b}: disconnected, axis error {d:.5f} mm (limit {CENTER}), axial gap {g:.5f} mm (limit {GAP})'))
        else: edge(graph, a, b, 1.)
    for M in mods.values():                                     # hand winding: one arbor, and the right angle (its geometry is judged by linkage.py)
        for a, b in getattr(M, 'rigid', ()): edge(graph, 'A:'+a, 'A:'+b, 1.)
        for a, b in getattr(M, 'crown', ()): edge(graph, 'A:'+a, 'A:'+b, P['A:'+b].hand[0]/P['A:'+a].hand[0])
    if 'A:winding_pinion' in P: edge(graph, 'E:winding_stem', 'A:winding_pinion', 1.)
    goals = {'A:barrel_great': ['T:cage_outer', 'T:cage_middle', 'T:cage_inner', 'T:escape_wheel', 'B:snail_arbor', 'C:clamp_chrono']+
                               [n for n, p in P.items() if n.startswith('E:hand_') and p.rate],
             'A:barrel_small': ['A:strike_governor', 'B:rack_gear', 'B:fly'],
             'E:winding_stem': ['A:winding_wheel', 'A:ratchet_ring_great', 'A:ratchet_ring_small']}
    for start, sinks in goals.items():
        rates, bad = propagate(graph, start, P[start].rate or 1.)
        found += [R('drives '+s) for s in bad]
        if P[start].rate:
            for n, w in rates.items():
                if not math.isclose(w, P[n].rate, rel_tol=1e-3, abs_tol=1e-7):
                    found.append(R(f'drives {start} -> {n}: rate {P[n].rate:.8g}, chain gives {w:.8g} deg/s'))
        missing = [s for s in sinks if s not in rates]
        if missing: found.append(R(f'drives {start} reaches {len(rates)} parts, but no declared gear/shaft/coupling path to: {", ".join(missing)}'))
    return found

def selftest():
    graph = defaultdict(list)
    edge(graph, 'a', 'b', -2.); rates, bad = propagate(graph, 'a', .5); assert not bad and 'c' not in rates
    edge(graph, 'b', 'c', -3.); rates, bad = propagate(graph, 'a', .5); assert not bad and rates['c'] == 3.
    edge(graph, 'a', 'c', -6.); assert propagate(graph, 'a', .5)[1]
    import kit
    a = kit.Part('a', '', 'inferred', (0, 0)).arbor(0, 1); b = kit.Part('b', '', 'inferred', (0, 0)).arbor(1.5, 2)
    assert interface(a, b)[1] > GAP

if __name__ == '__main__': main(audit, selftest)
