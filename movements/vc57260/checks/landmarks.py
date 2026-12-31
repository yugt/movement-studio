"""The dials, the case band and the rim of the movement against measurements from photographs (landmarks.json), seen straight on: ring centres and radii, window centres,
the pivots of both faces, the controls on the case band, the case posts and the feet of the gongs.
python -B checks/landmarks.py [--selftest]      prints every residual, fails above the stated tolerance"""
import json, math, sys
from pathlib import Path
here = Path(__file__).resolve().parent; sys.path.insert(0, str(here.parent/'blender'))
import numpy as np
import check as CK

def circle(pts):
    """least squares circle -> (x, y, r, rms) or None"""
    p = np.array(pts, float); A = np.c_[2*p, np.ones(len(p))]
    s = np.linalg.lstsq(A, (p**2).sum(1), rcond=None)[0]; r = math.sqrt(max(s[2]+s[0]**2+s[1]**2, 0))
    return s[0], s[1], r, float(np.sqrt(np.mean((np.hypot(*(p-s[:2]).T)-r)**2)))

def circles(part, sg=-1):
    """every circle drawn on a dial, as seen from its face (sg=-1: the back, the default) -> lines [(x, y, mean radius)], edges [(x, y, radius)] of the grey band"""
    lines, edges = [], []
    for q in part.prims:
        if q['k'] != 'prism' or q['mat'] not in ('ink', 'silver') or len(q['ext']) < 12: continue
        e = [(sg*x, y) for x, y in q['ext']]; n = len(e)//2
        if q['holes']: pair = [circle(e), circle([(sg*x, y) for x, y in q['holes'][0]])]                 # a full ring
        else: pair = [circle(e[:n]), circle(e[n:])]                                                    # an arc: outer edge, then inner edge back
        if any(c[3] > .02 for c in pair) or math.dist(pair[0][:2], pair[1][:2]) > .05: continue
        x, y = [(pair[0][i]+pair[1][i])/2 for i in (0, 1)]
        if q['mat'] == 'ink': lines.append((x, y, (pair[0][2]+pair[1][2])/2))
        else: edges += [(x, y, c[2]) for c in pair]
    return lines, edges

def windows(part):
    """centres of the silver frames of the small windows, as seen from the back"""
    out = []
    for q in part.prims:
        if q['k'] == 'prism' and q['mat'] == 'silver':
            p = [(-x, y) for x, y in q['ext']]; lo = np.min(p, 0); hi = np.max(p, 0)
            if max(hi-lo) < 6: out.append(tuple((lo+hi)/2))
    return out

def to_stroke(part, p):
    """distance from p to the nearest printed stroke (convex pieces)"""
    best = 9e9
    for q in part.prims:
        if q['k'] != 'prism' or q['mat'] != 'ink' or q['holes']: continue
        e = q['ext']
        for a, b in zip(e, e[1:]+e[:1]):
            d = (b[0]-a[0], b[1]-a[1]); L = d[0]**2+d[1]**2
            t = max(0, min(1, ((p[0]-a[0])*d[0]+(p[1]-a[1])*d[1])/L)) if L else 0
            best = min(best, math.dist(p, (a[0]+t*d[0], a[1]+t*d[1])))
    return best

def panel(part, c, size):
    """bounding box of the four-cornered window panels of the front dial within the measured window -> (centre, size)"""
    p = [v for q in part.prims if q['k'] == 'prism' and q['mat'] == 'dial' and len(q['ext']) == 4
         and all(abs(np.mean(q['ext'], 0)[i]-c[i]) < size[i]/2+.5 for i in (0, 1)) for v in q['ext']]
    lo, hi = (np.min(p, 0), np.max(p, 0)) if p else (np.zeros(2), np.zeros(2))
    return tuple((lo+hi)/2), tuple(hi-lo)

def residuals(M, want):
    """-> [(face, landmark, measured, modelled, residual mm, tolerance)]"""
    out = []; back = want['back']; tol = back['tolerance_mm']; dial = M.parts['dial_back']
    for name, q in back['pivots'].items():
        a = M.parts[name].axis; got = (-a[0], a[1]); out.append(('back', 'pivot '+name, q, got, math.dist(q, got), tol))
    lines, edges = circles(dial)
    for kind, have in (('lines', lines), ('bands', edges)):
        for name, c, r in back[kind]:
            x, y, R = min(have, key=lambda g: math.dist(g[:2], c)+abs(g[2]-r))
            out.append(('back', name+' centre', c, (x, y), math.dist(c, (x, y)), tol)); out.append(('back', name+' radius', r, R, abs(R-r), tol))
    for name, c, r0, r1, a0, a1, n, *long in back['marks']:                 # the ends of each printed scale, and its count
        at = lambda r, a: (c[0]+r*math.sin(math.radians(a)), c[1]+r*math.cos(math.radians(a)))
        ticks = []
        for q in dial.prims:
            if q['k'] != 'prism' or q['mat'] != 'ink' or len(q['ext']) != 4: continue
            e = [(-x, y) for x, y in q['ext']]; u, v = [((e[i][0]+e[i+1][0])/2, (e[i][1]+e[i+1][1])/2) for i in (0, 2)]
            a = math.degrees(math.atan2(v[0]-c[0], v[1]-c[1])) % 360
            if min(a0, a1)-2 < a < max(a0, a1)+2 and min(abs(math.dist(v, c)-r) for r in (r1, *long)) < .6 and math.dist(u, c) < math.dist(v, c) and math.dist(u, c) > r0-1.2: ticks.append((a, u, v))
        ticks.sort()
        if not ticks: ticks = [(0, (9e9, 9e9), (9e9, 9e9))]
        out.append(('back', name+' marks', n, len(ticks), abs(n-len(ticks)), 0))
        for label, a, t in (('first', min(a0, a1), ticks[0]), ('last', max(a0, a1), ticks[-1])): q = at(r1, t[0]); out.append(('back', f'{name}, {label} mark', at(r1, a), q, math.dist(at(r1, a), q), tol))
        for label, i, r in (('inner', 1, r0), ('outer', 2, r1)):                            # the short marks are the common ones
            got = float(np.median([math.dist(t[i], c) for t in ticks])); out.append(('back', f'{name}, {label} radius', r, got, abs(got-r), tol))
        for r in long: got = max(math.dist(t[2], c) for t in ticks); out.append(('back', name+', long marks radius', r, got, abs(got-r), tol))
    ring = M.parts['tourbillon_bezel'].prims[0]; c, r = want['back']['opening']['centre'], want['back']['opening']['radius']
    at, R = (-ring['xy'][0], ring['xy'][1]), max(v for v, _ in ring['prof'])
    out.append(('back', 'opening centre', c, at, math.dist(c, at), tol)); out.append(('back', 'opening radius', r, R, abs(R-r), tol))
    have = windows(dial)
    for name, c in back['windows'].items():
        got = min(have, key=lambda g: math.dist(g, c)); out.append(('back', 'window '+name, c, got, math.dist(c, got), tol))
    front = want['front']; names = list(front['pixels']); P = np.array([front['pixels'][n] for n in names], float)*(1, -1)
    Q = np.array([M.parts[n].axis[:2] for n in names], float)
    a, b = P-P.mean(0), Q-Q.mean(0)                                       # best turn, scale and shift of the photograph onto the model
    z = (np.conj(a[:, 0]+1j*a[:, 1])*(b[:, 0]+1j*b[:, 1])).sum()/(np.abs(a)**2).sum()
    fit = (a[:, 0]+1j*a[:, 1])*z+complex(*Q.mean(0))
    for n, f, q in zip(names, fit, Q): out.append(('front', 'pivot '+n, (f.real, f.imag), tuple(q), abs(f-complex(*q)), front['tolerance_mm']))
    for name, q in front['axes']['pivots'].items():
        a = M.parts[name].axis; out.append(('front', 'axis '+name, q, (a[0], a[1]), math.dist(q, a[:2]), front['axes']['tolerance_mm']))
    dial, tol = M.parts['dial_front'], front['tolerance_mm']
    for name, (c, size) in front['windows'].items():
        at, got = panel(dial, c, size)
        out.append(('front', 'window '+name, c, at, math.dist(c, at), tol)); out.append(('front', 'window '+name+' size', size, got, math.dist(size, got), tol))
    have = circles(dial, 1)[0]
    for name, c, r in front['lines']:
        x, y, R = min(have, key=lambda g: math.dist(g[:2], c)+abs(g[2]-r))
        out.append(('front', name+' centre', c, (x, y), math.dist(c, (x, y)), tol)); out.append(('front', name+' radius', r, R, abs(R-r), tol))
    for side in ('sector', 'sector_left'):
        cx, cy = front[side]['axis']
        for a, r in front[side]['strokes']:
            d = to_stroke(dial, (cx+r*math.sin(math.radians(a)), cy+r*math.cos(math.radians(a))))
            out.append(('front', f"{side.replace('_', ' ')} stroke at {a:.0f} deg, r {r}", 0., d, d, tol))
    w = front['outer_scales']; t = w['tolerance_mm']; ends = []                     # the radial strokes of the two retrograde scales, between their figures and the track
    for q in dial.prims:
        if q['k'] != 'prism' or q['mat'] != 'ink' or len(q['ext']) != 4: continue
        u, v = [np.add(q['ext'][i], q['ext'][i+1])/2 for i in (0, 2)]; a, b = math.hypot(*u), math.hypot(*v)
        if a > 34 and .5 < b-a and b < 39.5 and abs(u[0]*v[1]-u[1]*v[0]) < .05: ends.append((a, b))
    ends = np.array(ends or [(9e9, 9e9)])
    for name, got in (('short', np.median(ends[:, 0])), ('long', np.percentile(ends[:, 0], 5)), ('end', np.median(ends[:, 1]))):
        out.append(('front', f'chronograph marks, {name}', w[name], float(got), abs(float(got)-w[name]), t))
    fig = [math.hypot(*q['xy']) for q in dial.prims if q['k'] == 'text' and q['s'].isdigit() and math.hypot(*q['xy']) > 33]
    got = float(np.median(fig or [9e9])); out.append(('front', 'chronograph figures', w['figures'], got, abs(got-w['figures']), t))
    rings_ = [r for x, y, r in circles(dial, 1)[0] if math.hypot(x, y) < .05 and r > 30]
    for r in w['track']:
        got = min(rings_, key=lambda g: abs(g-r), default=9e9); out.append(('front', f'minute track line {r}', r, got, abs(got-r), t))
    return out

def band(M, want):
    """the controls on the case band: their angles, and the flush crown in its bore -> [(landmark, measured, modelled, ok)]"""
    out = []; w = want['band']
    for name, (a, tol) in w['angles'].items():
        p = M.parts.get(name)
        if not p: out.append((name, a, None, False)); continue
        pts = [v[:2] for q in p.prims for v in q.get('ext') or q.get('pts')]
        got = math.degrees(math.atan2(*np.mean(pts, 0)[::-1])) % 360; out.append((name, a, got, abs((got-a+180) % 360-180) <= tol))
    crown, case = M.parts['knob_setting'], M.parts['case_band']
    far = max(v for q in crown.revs for _, v in q['prof']); out.append(('crown flush, outer radius', w['crown_radius_max'], far, far <= w['crown_radius_max']))
    holes = {(d, r) for q in case.prims for d, z, r, *_ in q.get('bore', ())}                  # every solid of the band must be cut, or the crown is buried in it
    head = max(r for q in crown.revs for r, v in q['prof'] if v > 46.83)
    gap = min(r for _, r in holes)-head if holes and all(q.get('bore') for q in case.prims) else -head
    out.append(('crown gap in the band', w['crown_gap_min'], gap, gap >= w['crown_gap_min']-1e-9))
    return out

def bearing(pts):
    """direction of the middle of the points from the watch centre, degrees CCW from 3 o'clock seen from the front"""
    x, y = np.mean([p[:2] for p in pts], 0); return math.degrees(math.atan2(y, x)) % 360

def rim(M, want):
    """the radial posts and the gong feet: as many as measured, each at its angle (residual as mm of arc)"""
    out = []; W = want['movement']
    for kind, stem, first, r in (('posts_back', 'post_back_', 1, 42.), ('posts_front', 'post_front_', 1, 42.), ('gong_feet', 'gong_foot_', 0, 38.)):
        q = W[kind]; have = [k for k in M if k.startswith(stem) and 'screw' not in k]
        out.append(('rim', kind+' count', len(q['degrees']), len(have), abs(len(have)-len(q['degrees'])), 0))
        for i, a in enumerate(q['degrees']):
            if f'{stem}{i+first}' not in M: continue
            p = M[f'{stem}{i+first}'].prims[0]; got = bearing(p['pts'] if p['k'] == 'tube' else p['ext'])
            out.append(('rim', f'{stem}{i+first}', a, got, abs((got-a+180) % 360-180)*math.pi/180*r, q['tolerance_mm']))
    return out

def load():
    M = CK.load('E_case'); M.parts.update(CK.load('B_strike').parts)
    return M, json.loads((here/'landmarks.json').read_text())

def show(v):
    return f'({v[0]:.2f}, {v[1]:.2f})' if isinstance(v, (list, tuple)) else f'{v:.2f}'

def selftest():
    M, want = load(); ok = True
    def over(): return [r[1] for r in residuals(M, want)+rim(M.parts, want) if r[4] > r[5]]
    ok &= not over(); print('untouched model:', over() or 'within tolerance')
    a = M.parts['stub_back_left'].axis; M.parts['stub_back_left'].axis = (a[0]+.5, a[1])
    ok &= over() == ['pivot stub_back_left']; print('one rear pivot 0.5 mm off:', over())
    M, want = load(); q = next(q for q in M.parts['dial_back'].prims if q['k'] == 'prism' and q['mat'] == 'ink' and q['holes'] and abs(max(x for x, y in q['ext'])-min(x for x, y in q['ext'])-2*34.5) < .5)
    for loop in (q['ext'], q['holes'][0]): loop[:] = [(x*1.015, y*1.015) for x, y in loop]
    ok &= any('zodiac' in n for n in over()); print('one calendar ring 1.5 % large:', over())
    M, want = load(); a = M.parts['hand_back_gauge'].axis; M.parts['hand_back_gauge'].axis = (a[0], a[1]+.6)
    ok &= over() == ['pivot hand_back_gauge']; print('equation pivot 0.6 mm high:', over())
    M, want = load(); q = M.parts['tourbillon_bezel'].prims[0]; q['xy'] = (q['xy'][0], -18.6)
    ok &= over() == ['opening centre']; print('the opening 1.2 mm high, as it was:', over())
    M, want = load(); d = M.parts['dial_back'].prims
    for q in d:
        if q['k'] == 'prism' and q['mat'] == 'ink' and len(q['ext']) == 4 and all(8 < -x < 30 and -27 < y < -9 for x, y in q['ext']): q['ext'] = [(x, y+.4) for x, y in q['ext']]
    ok &= any('sunset' in n for n in over()); print('right fan printed 0.4 mm high:', len(over()), 'residuals over')
    M, want = load(); a = M.parts['stub_hour'].axis; M.parts['stub_hour'].axis = (a[0]+1., a[1])
    ok &= 'pivot stub_hour' in over(); print('one front pivot 1 mm sideways:', over())
    M, want = load()
    for q in M.parts['dial_front'].prims:                                         # the hour chapter 1 mm low, as it was (#21)
        if q['k'] == 'prism' and q['mat'] == 'ink' and q['holes'] and math.dist(np.mean(q['ext'], 0), (0, 21.4)) < .5:
            for loop in [q['ext']]+q['holes']: loop[:] = [(x, y-1.) for x, y in loop]
    got = over(); ok &= len(got) == 1 and got[0].startswith('hour chapter') and got[0].endswith('centre'); print('the hour chapter 1 mm low:', got)
    for name, was in (('stub_six', (0, -20.6)), ('stub_left', (-19, -.3)), ('stub_right', (19, -.3))):        # each axis where it was (#24)
        M, want = load(); M.parts[name].axis = was; got = over(); ok &= 'axis '+name in got; print(name, 'where it was:', got)
    M, want = load(); c = np.array((-19., 0))
    for q in M.parts['dial_front'].prims:                                         # the inner ring of the 9 o'clock dial as it was drawn (#24)
        if q['k'] == 'prism' and q['mat'] == 'ink' and q['holes'] and math.dist(np.mean(q['ext'], 0), c) < .1 and abs(math.dist(q['ext'][0], c)-6.9) < .2:
            for loop in [q['ext']]+q['holes']: loop[:] = [tuple(c+(np.subtract(v, c))*6.35/6.85) for v in loop]
    got = over(); ok &= got == ['left dial, inner ring radius']; print("the 9 o'clock inner ring as it was:", got)
    M, want = load(); prims = M.parts['dial_front'].prims; cx, cy = want['front']['sector']['axis']
    prims[:] = [q for q in prims if not (q['k'] == 'prism' and q['mat'] == 'ink' and len(q['ext']) == 4 and 9.2 < math.dist(np.mean(q['ext'], 0), (cx, cy)) < 11. and np.mean(q['ext'], 0)[0] < cx-6)]
    ok &= any('sector stroke' in n for n in over()); print('the strip outside N and C missing:', over())
    M, want = load()
    for q in M.parts['dial_front'].prims:                                         # the outer scales as they were drawn, 1.3 mm further out
        if q['k'] == 'prism' and q['mat'] == 'ink' and len(q['ext']) == 4 and math.hypot(*np.mean(q['ext'], 0)) > 36: q['ext'] = [(x*1.034, y*1.034) for x, y in q['ext']]
    ok &= any('chronograph marks, end' in n for n in over()); print('chronograph scale 3 % too far out:', len(over()), 'residuals over')
    M, want = load()
    for q in M.parts['dial_front'].prims:
        if q['k'] == 'prism' and q['mat'] == 'dial' and len(q['ext']) == 4 and np.mean(q['ext'], 0)[0] > 20: q['ext'] = [(x+1., y) for x, y in q['ext']]
    ok &= over() == ['window month']; print('one window 1 mm sideways:', over())
    def off(M, want): return [r[0] for r in band(M, want) if not r[3]]
    M, want = load(); ok &= not off(M, want)
    for q in M.parts['slide_repeater'].prims: q['ext'] = [(x*math.cos(.1)-y*math.sin(.1), x*math.sin(.1)+y*math.cos(.1)) for x, y in q['ext']]
    ok &= off(M, want) == ['slide_repeater']; print('one slide 5.7 deg round:', off(M, want))
    M, want = load()
    for q in M.parts['case_band'].prims: q.pop('bore')
    ok &= off(M, want) == ['crown gap in the band']; print('band without the bore:', off(M, want))
    M, want = load(); q = M.parts['knob_setting'].revs[-1]; q['prof'] = [(r, v+1.5 if v > 49 else v) for r, v in q['prof']]
    ok &= off(M, want) == ['crown flush, outer radius']; print('crown 1.5 mm proud:', off(M, want))
    M, want = load(); q = M.parts['post_back_3'].prims
    for p in q: p['pts'] = [(x*math.cos(.05)-y*math.sin(.05), x*math.sin(.05)+y*math.cos(.05), z) for x, y, z in p['pts']]
    ok &= over() == ['post_back_3']; print('one rear post 3 degrees round:', over())
    M, want = load(); p = M.parts['gong_foot_2'].prims[0]; p['ext'] = [(x*math.cos(.05)-y*math.sin(.05), x*math.sin(.05)+y*math.cos(.05)) for x, y in p['ext']]
    ok &= over() == ['gong_foot_2']; print('one gong foot 3 degrees round:', over())
    M, want = load(); del M.parts['gong_foot_5']
    ok &= over() == ['gong_feet count']; print('one gong foot missing:', over())
    print('SELFTEST', 'PASS' if ok else 'FAIL'); return ok

if __name__ == '__main__':
    if '--selftest' in sys.argv: sys.exit(not selftest())
    M, want = load(); R = residuals(M, want)+rim(M.parts, want)
    for face, name, m, got, d, tol in R: print(f'{face:5s} {name:34s} measured {show(m):16s} model {show(got):16s} residual {d:.2f} mm{"  OVER "+str(tol) if d > tol else ""}')
    other = want['back']['second_estimate']['pivots']
    print('not judged, second estimate of the rear pivots:', ', '.join(f"{n} {math.dist(q, (-M.parts[n].axis[0], M.parts[n].axis[1])):.2f} mm" for n, q in other.items()))
    B = band(M, want)
    for name, m, got, ok in B: print(f'band  {name:34s} measured {m:<16g} model {"missing" if got is None else f"{got:<16.2f}"}{"" if ok else "  OVER"}')
    bad = [r for r in R if r[4] > r[5]]+[r for r in B if not r[3]]
    worst = {f: max(r[4] for r in R if r[0] == f) for f in ('back', 'front', 'rim')}
    print('RESULT', f'FAIL ({len(bad)})' if bad else f"PASS: {len(R)} residuals and {len(B)} band checks, largest {worst['back']:.2f} mm on the back, {worst['front']:.2f} mm on the front, {worst['rim']:.2f} mm at the rim"); sys.exit(bool(bad))
