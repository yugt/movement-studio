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

SIDE_R = 10.45                                                   # outer circle of the two rear subdials (landmarks.py compares it with the photograph)
MEASURED = dict(right=(158.4, 20.0), left=(200.3, 338.8))        # 0 s and 60 s marks, degrees, estimated from a press photograph

def marks(prims, c, r1, mirror=False):
    """radial ink strokes ending r1 from c -> [(clockwise angle seen from that face, inner radius, width)]"""
    out = []
    for q in prims:
        if q['k'] != 'prism' or q['mat'] != 'ink' or len(q['ext']) != 4: continue
        e = [((-x if mirror else x)-c[0], y-c[1]) for x, y in q['ext']]
        a, b = [((e[i][0]+e[i+1][0])/2, (e[i][1]+e[i+1][1])/2) for i in (0, 2)]
        if abs(math.hypot(*b)-r1) < .01 and abs(a[0]*b[1]-a[1]*b[0]) < .01: out.append((math.degrees(math.atan2(*b)) % 360, math.hypot(*a), math.dist(e[0], e[1])))
    return sorted(out)

def scales(M):
    """the chronograph scales (300 fifths, 13 figures, ends as measured) and the week ring (52) against the minute ring beside it"""
    found = []; front = M.parts['dial_front'].prims; at = C.CHRONO_SCALE['radii']; ticks = marks(front, (0, 0), at['end'])
    figures = [(math.degrees(math.atan2(*q['xy'])) % 360, int(q['s'])) for q in front if q['k'] == 'text' and q['s'].isdigit() and abs(math.hypot(*q['xy'])-at['figures']) < .01]
    for side, (zero, full) in MEASURED.items():
        t = [x for x in ticks if (x[0] < 180) == (side == 'right')]
        if zero > full: t = t[::-1]                  # in the order of the seconds
        if len(t) != 301: found.append(F(f'dial E:dial_front: {side} chronograph scale has {len(t)-1} divisions, not 300')); continue
        step = (t[-1][0]-t[0][0])/300
        if abs(t[0][0]-zero) > 1 or abs(t[-1][0]-full) > 1: found.append(F(f'dial E:dial_front: {side} chronograph scale runs {t[0][0]:.1f}..{t[-1][0]:.1f}, measured {zero}..{full}'))
        if any(abs(x[0]-t[0][0]-i*step) > .01 for i, x in enumerate(t)): found.append(F(f'dial E:dial_front: {side} chronograph scale is unevenly divided'))
        long, short = [x[1] for x in t[::5]], [x[1] for i, x in enumerate(t) if i % 5]                   # in the pictures the seconds marks are alike, with a figure at every fifth
        if not max(long) < min(short)-.3: found.append(F(f'dial E:dial_front: {side} chronograph scale: seconds and 1/5 s marks not told apart'))
        got = sorted((v, a) for a, v in figures if (a < 180) == (side == 'right'))
        if [v for v, _ in got] != list(range(0, 61, 5)) or any(abs(a-t[5*v][0]) > .01 for v, a in got): found.append(F(f'dial E:dial_front: {side} chronograph scale: the 13 figures 0..60 are not at their marks'))
    for hand in ('hand_chrono', 'hand_split'):                                   # the tip inside the short marks of the scales
        r = max(math.dist(v, (0, 0)) for q in M.parts[hand].prims if q['k'] == 'prism' for v in q['ext'])
        if not at['short'] < r < at['end']: found.append(F(f'dial E: {hand} reaches {r:.2f}, its marks are {at["short"]}..{at["end"]}'))
    back = M.parts['dial_back'].prims
    for name, (x, y), n, every in (('week', C.AX['back_left'], 52, 4), ('minute', C.AX['back_right'], 60, 0)):    # named from the front, so mirrored here
        t = marks(back, (-x, y), SIDE_R, mirror=True)
        if len(t) != n or any(abs(a-360*i/n) > .01 for i, (a, _, _) in enumerate(t)): found.append(F(f'dial E:dial_back: {name} ring has {len(t)} divisions, not {n} even ones'))
        elif every and not min(w for _, _, w in t[::every]) > 1.5*max(w for i, (_, _, w) in enumerate(t) if i % every): found.append(F(f'dial E:dial_back: {name} ring: every {every}th mark is not heavier'))
    return found

# what each hand at 6 o'clock reads: between these radii on its own track (dials.py)
REACH = dict(hand_seconds=(10.45, 11.15), hand_date=(12.9, 16.35), hand_six_short=(4.8, 6.3))

def six(M):
    """the 6 o'clock dial: 120 divisions of the seconds, the three hands on their tracks, the modelled words inside what the packer wipes for the page"""
    found = []; prims = M.parts['dial_front'].prims; c = C.AX['six']; t = marks(prims, c, 11.15)
    if len(t) != 120 or any(abs(a-3*i) > .01 for i, (a, _, _) in enumerate(t)): found.append(F(f'dial E:dial_front: seconds track has {len(t)} divisions, not 120 even ones'))
    elif not min(w for _, _, w in t[::5]) > 1.5*max(w for i, (_, _, w) in enumerate(t) if i % 5): found.append(F('dial E:dial_front: seconds track: every 5th mark is not heavier'))
    for name, (lo, hi) in REACH.items():
        r = max(math.dist(v, c) for q in M.parts[name].prims if q['k'] == 'prism' for v in q['ext'])
        if not lo <= r <= hi: found.append(F(f'dial E:{name}: reaches {r:.2f} mm, its track is {lo}..{hi}'))
    H, Y = (C.FRONT_DIAL['windows'][k] for k in ('hebrew', 'year'))
    cells = [((s*H['at'][0], H['at'][1]), H) for s in (1, -1)]+[((Y['at'][0]+Y['size'][0]*(i-1.5), Y['at'][1]), Y) for i in range(4)]
    for at, w in cells:
        half = [w['size'][i]/2-w['inset'] for i in (0, 1)]; inside_ = cut = 0
        for q in M.parts['dial_front'].revs:                  # letters are kept apart from the strokes
            if q['k'] != 'prism' or q['mat'] != 'ink': continue
            n = sum(all(abs(v[i]-at[i]) < half[i] for i in (0, 1)) for v in q['ext']); inside_ += n == len(q['ext']); cut += 0 < n < len(q['ext'])
        if cut or not inside_: found.append(F(f'dial E:dial_front: window at {at}: {inside_} strokes of its word inside the wiped rectangle, {cut} across its edge'))
    return found

def rear_scales(M):
    """equation of time and the two fans (params.json, back_dial): every mark of each scale drawn once at its angle, the figures at their marks"""
    found = []; back = M.parts['dial_back'].prims; G, FN = C.BACK_DIAL['gauge'], C.BACK_DIAL['fans']; texts = [q for q in back if q['k'] == 'text' and q['s'].isdigit()]
    def judge(name, c, r1s, want):
        got = sorted(a for r1 in r1s for a, _, _ in marks(back, c, r1, mirror=True))
        if len(got) != len(want) or any(abs(a-b) > .01 for a, b in zip(got, sorted(want))): found.append(F(f'dial E:dial_back: {name} has {len(got)} marks, not the {len(want)} of params.json at their angles'))
    a, b = G['minutes']; judge('equation scale', (0, G['pivot'][1]), G['marks'][1:], [180+G['deg_per_minute']*m for m in range(a, b+1)])
    for k, sx in (('l', -1), ('r', 1)):
        c = (sx*FN['pivot'][0], FN['pivot'][1]); m = (lambda a: a) if sx > 0 else (lambda a: 360-a)
        for ring, r1, fig in (('outer', 14.57, 15.67), ('inner', 8.38, 9.56)):
            S = FN[ring]; at = lambda i: FN['from']+(FN['to']-FN['from'])*i/S['divisions']
            judge(f'{k} fan, {ring} scale', c, (r1,), [m(at(i)) for i in range(S['divisions']+1)])
            have = sorted((int(q['s']), math.degrees(math.atan2(-q['xy'][0]-c[0], q['xy'][1]-c[1])) % 360) for q in texts if abs(math.dist((-q['xy'][0], q['xy'][1]), c)-fig) < .01)
            want = [(S['hour'][k]+j, m(at(i))) for j, i in enumerate(range(S['tick'][k], S['divisions']+1, FN['per_hour']))]
            if [v for v, _ in have] != [h for h, _ in want] or any(abs(x-y) > 5 for (_, x), (_, y) in zip(have, want)): found.append(F(f'dial E:dial_back: {k} fan, {ring} figures {[v for v, _ in have]} are not at their marks'))
    return found

def opening(M, gap=.05):
    """nothing is printed on the back dial inside the tourbillon opening (params.json, back_dial) or within gap of its polished edge"""
    c, r = C.TB, C.BACK_DIAL['opening']; q = M.parts['dial_back']
    near = min((math.dist(v, c) for p in q.prims+q.revs if p['k'] == 'prism' and p['mat'] != 'dial' for v in p['ext']), default=1e9)
    return [F(f'dial E:dial_back: print comes {near-r:.3f} mm to the tourbillon opening')] if near < r+gap else []

def back_hands(M, gap=.05):
    """no back hand may come within gap of a stub, of another hand or of the glass, anywhere it can travel; hands on one axis are stacked and only have to miss each other in height"""
    import check as CK
    from shapely.affinity import rotate
    from shapely.ops import unary_union
    G, FN = C.BACK_DIAL['gauge'], C.BACK_DIAL['fans']; fan = [FN['from'], FN['to']]
    travel = {f'hand_back_fan_r{i}': fan for i in (1, 2)} | {f'hand_back_fan_l{i}': [360-fan[1], 360-fan[0]] for i in (1, 2)}          # clockwise from 12 as the back is seen; the others go all round
    travel |= {'hand_back_gauge': [180+G['deg_per_minute']*(m+d) for m, d in zip(G['minutes'], (-.5, .5))], 'hand_back_star': [-86.5, 86.5]}
    def reach(n):
        p = M.parts[n]; out = []
        for g, a, b in (s for q in p.prims for s in CK.slabs(q)):
            if n not in travel: g = CK.sweep(g, p.axis)
            else:
                lo, hi = [x-C.HANDS[n]['drawn'] for x in travel[n]]; k = int((hi-lo)/1.)+2; g = unary_union([rotate(g, lo+(hi-lo)*i/(k-1), origin=p.axis) for i in range(k)])
            out.append((g, a, b))
        return out
    hands = {n: reach(n) for n in M.parts if n.startswith('hand_back_')}; stubs = {n: [s for q in M.parts[n].prims for s in CK.slabs(q)] for n in M.parts if n.startswith('stub_back_')}; found = []
    for (n, A), (o, B) in [((n, A), (o, B)) for i, (n, A) in enumerate(hands.items()) for o, B in list(hands.items())[i+1:]+list(stubs.items())]:
        one = math.dist(M.parts[n].axis[:2], B[0][0].centroid.coords[0] if o in stubs else M.parts[o].axis[:2]) < .01
        if one and o in stubs: continue                                          # a hand rides on its own stub
        need = 0 if one else gap
        if any(max(c-b, a-d) < need-1e-6 and g.distance(h) < gap for g, a, b in A for h, c, d in B): found.append(F(f'dial E: {n} can touch {o}'))
    low = min(a for A in hands.values() for _, a, _ in A)
    if low < -20.11+gap: found.append(F(f'dial E: a back hand reaches z {low:.2f}, into the glass at -20.11'))
    return found

def audit():
    M = load('E_case'); return check(M)+scales(M)+six(M)+rear_scales(M)+opening(M)+back_hands(M)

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
    assert not scales(load('E_case')), scales(load('E_case'))
    E = load('E_case')
    for q in E.parts['hand_split'].prims:                                                          # the hand as it was, a little long
        if q['k'] == 'prism': q['ext'] = [(1.03*x, 1.03*y) for x, y in q['ext']]
    assert any('hand_split reaches' in x[1] for x in scales(E)), scales(E)
    for part, centre, r1, mirror, needle in (('dial_front', (0, 0), C.CHRONO_SCALE['radii']['end'], False, 'chronograph'), ('dial_back', (-C.AX['back_left'][0], C.AX['back_left'][1]), SIDE_R, True, 'week')):     # one mark missing
        E = load('E_case'); prims = E.parts[part].prims; k = next(k for k, q in enumerate(prims) if marks([q], centre, r1, mirror)); del prims[k]
        assert any(needle in x[1] for x in scales(E)), needle
    assert not six(load('E_case')), six(load('E_case'))
    E = load('E_case'); prims = E.parts['dial_front'].prims; del prims[next(k for k, q in enumerate(prims) if marks([q], C.AX['six'], 11.15))]
    assert any('119 divisions' in x[1] for x in six(E)), six(E)
    E = load('E_case'); c = C.AX['six']
    for q in E.parts['hand_seconds'].prims:
        if q['k'] == 'prism': q['ext'] = [(c[0]+1.1*(x-c[0]), c[1]+1.1*(y-c[1])) for x, y in q['ext']]
    assert any('hand_seconds' in x[1] for x in six(E)), six(E)
    E = load('E_case'); at = C.FRONT_DIAL['windows']['hebrew']['at']
    for q in E.parts['dial_front'].revs:
        if q['k'] == 'prism' and q['mat'] == 'ink' and abs(q['ext'][0][0]-at[0]) < 3 and abs(q['ext'][0][1]-at[1]) < 1.2: q['ext'] = [(x, y+1.) for x, y in q['ext']]
    assert any('window at' in x[1] for x in six(E)), six(E)
    assert not rear_scales(load('E_case'))+back_hands(load('E_case')), rear_scales(load('E_case'))+back_hands(load('E_case'))
    for centre, r1, needle in (((0, C.BACK_DIAL['gauge']['pivot'][1]), C.BACK_DIAL['gauge']['marks'][1], 'equation'), ((C.BACK_DIAL['fans']['pivot'][0], C.BACK_DIAL['fans']['pivot'][1]), 8.38, 'r fan, inner')):      # one mark missing
        E = load('E_case'); prims = E.parts['dial_back'].prims; del prims[next(k for k, q in enumerate(prims) if marks([q], centre, r1, True))]
        assert any(needle in x[1] for x in rear_scales(E)), needle
    assert not opening(load('E_case')), opening(load('E_case'))
    E = load('E_case'); q = next(q for q in E.parts['dial_back'].prims if q['k'] == 'prism' and q['mat'] == 'ink'); q['ext'] = [(C.TB[0]+x*.01, C.TB[1]+C.BACK_DIAL['opening']+y*.01) for x, y in q['ext']]
    assert any('tourbillon opening' in x[1] for x in opening(E)), opening(E)
    E = load('E_case'); cap = E.parts['stub_back_fan_r'].prims[-1]; cap['z0'] -= .1          # the cap as it was, into the sun hand
    assert any('hand_back_sun can touch stub_back_fan_r' in x[1] for x in back_hands(E)), back_hands(E)

if __name__ == '__main__': main(audit, selftest)
