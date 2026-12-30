"""Printed scales on both dials. FAIL: a ring of increasing labels that runs counter-clockwise as seen from its own face. REVIEW: tiny text / ticks at 480p, 3D ink budget."""
import math, sys
from collections import defaultdict
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from common import *
import kit

PX = 420/98                                 # px per mm, whole watch in a 480p frame
ROMAN = 'I II III IV V VI VII VIII IX X XI XII'.split()
MONTHS = 'JAN FEB MAR APR MAY JUN JUL AUG SEP OCT NOV DEC'.split()
CENTRES = dict(dial_front=('centre', 'hour', 'left', 'right', 'six'), dial_back=('centre', 'back_star', 'back_left', 'back_right'))

def value(s):
    if s.isdigit(): return 'number', int(s)
    if s in ROMAN: return 'roman', ROMAN.index(s)
    if s in MONTHS: return 'month', MONTHS.index(s)
    return None, None

def rings(texts, centres, back):
    """labels of one kind on one circle round a dial axis -> (centre, radius, kind, ccw steps, steps)"""
    for name in centres:
        c = C.AX[name]; on = defaultdict(list)
        for q in texts:
            kind, v = value(q['s'])
            if kind: on[kind, round(math.dist(q['xy'], c), 1)].append((v, q['xy']))
        for (kind, r), items in on.items():
            if len(items) < 5 or len({v for v, _ in items}) != len(items): continue
            items.sort()
            x = -1 if back else 1                    # seen from behind, x is mirrored
            a = [math.degrees(math.atan2(y-c[1], x*(u-c[0]))) for _, (u, y) in items]
            steps = [(b-s+180) % 360-180 for s, b in zip(a, a[1:])]
            diffs = [w-v for (v, _), (w, _) in zip(items, items[1:])]
            linear = max(map(diffs.count, diffs)) >= .8*len(diffs)          # a speed scale (500, 400, ... 60) rightly falls clockwise
            yield name, r, kind, sum(s > 0 for s in steps), len(steps), linear

REVERSED = {('dial_back', 'back_star', 13.1)}      # hours of the star chart: the sky turns under them, so they run backwards on the real dial too
def check(M):
    found = []
    for pid, centres in CENTRES.items():
        if pid not in M.parts: found.append(F(f'dial E:{pid}: missing')); continue
        prims = M.parts[pid].prims; texts = [q for q in prims if q['k'] == 'text']
        n = 0
        for name, r, kind, ccw, steps, linear in rings(texts, centres, pid == 'dial_back'):
            n += 1
            if not linear: found.append(R(f'dial E:{pid}: non-linear scale r={r} round {name} (speed scale?), direction not judged'))
            elif ccw > steps/2 and (pid, name, round(r, 1)) not in REVERSED: found.append(F(f'dial E:{pid}: {kind} ring r={r} round {name} runs counter-clockwise seen from its face ({ccw}/{steps} steps)'))
        print(pid, 'rings judged', n)
        ink = [q for q in prims if q['k'] == 'prism' and q['mat'] == 'ink']
        small = sum(q['size'] < 6/PX for q in texts)
        ticks = [min(math.dist(q['ext'][0], q['ext'][1]), math.dist(q['ext'][1], q['ext'][2])) for q in ink if len(q['ext']) == 4]
        thin = sum(w < .5/PX for w in ticks)
        if small > .1*len(texts): found.append(R(f'dial E:{pid}: {small}/{len(texts)} labels under {6/PX:.2f} mm (6 px at 480p)'))
        if thin > .15*len(ticks): found.append(R(f'dial E:{pid}: {thin}/{len(ticks)} ticks under {.5/PX:.3f} mm (.5 px at 480p)'))
        if len(ink) > 500: found.append(R(f'dial E:{pid}: {len(ink)} extruded ink prisms'))
    return found

def audit(): return check(load('E_case'))

def selftest():
    for wrong in (False, True):
        M = kit.Module('E')
        for pid, back in (('dial_front', False), ('dial_back', True)):
            p = M.part(pid, '', 'photo')
            for i in range(12):
                a = math.radians(90+30*i*(1 if back != wrong else -1)); p.text(str(i+1), (34*math.cos(a), 34*math.sin(a)), 2, 0, .1)
        assert sum(x[0] == 'FAIL' for x in check(M)) == (2 if wrong else 0), check(M)
    for i, v in enumerate((500, 400, 300, 240, 200, 160, 120, 100, 80, 60)):     # reciprocal scale: never a FAIL
        a = math.radians(200-22*i); M.parts['dial_front'].text(str(v), (30*math.cos(a), 30*math.sin(a)), 2, 0, .1)
    assert any('non-linear' in x[1] for x in check(M))

if __name__ == '__main__': main(audit, selftest)
