"""The dials and the rim of the movement against measurements from photographs (landmarks.json), seen straight on: ring centres and radii, window centres,
the pivots of both faces, the case posts and the feet of the gongs.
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

def circles(part):
    """every circle drawn on the back dial, as seen from the back -> lines [(x, y, mean radius)], edges [(x, y, radius)] of the grey band"""
    lines, edges = [], []
    for q in part.prims:
        if q['k'] != 'prism' or q['mat'] not in ('ink', 'silver') or len(q['ext']) < 12: continue
        e = [(-x, y) for x, y in q['ext']]; n = len(e)//2
        if q['holes']: pair = [circle(e), circle([(-x, y) for x, y in q['holes'][0]])]                 # a full ring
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
    have = windows(dial)
    for name, c in back['windows'].items():
        got = min(have, key=lambda g: math.dist(g, c)); out.append(('back', 'window '+name, c, got, math.dist(c, got), tol))
    front = want['front']; names = list(front['pixels']); P = np.array([front['pixels'][n] for n in names], float)*(1, -1)
    Q = np.array([M.parts[n].axis[:2] for n in names], float)
    a, b = P-P.mean(0), Q-Q.mean(0)                                       # best turn, scale and shift of the photograph onto the model
    z = (np.conj(a[:, 0]+1j*a[:, 1])*(b[:, 0]+1j*b[:, 1])).sum()/(np.abs(a)**2).sum()
    fit = (a[:, 0]+1j*a[:, 1])*z+complex(*Q.mean(0))
    for n, f, q in zip(names, fit, Q): out.append(('front', 'pivot '+n, (f.real, f.imag), tuple(q), abs(f-complex(*q)), front['tolerance_mm']))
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
    M, want = load(); a = M.parts['stub_hour'].axis; M.parts['stub_hour'].axis = (a[0]+1., a[1])
    ok &= 'pivot stub_hour' in over(); print('one front pivot 1 mm sideways:', over())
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
    bad = [r for r in R if r[4] > r[5]]
    worst = {f: max(r[4] for r in R if r[0] == f) for f in ('back', 'front', 'rim')}
    print('RESULT', f'FAIL ({len(bad)})' if bad else f"PASS: {len(R)} residuals, largest {worst['back']:.2f} mm on the back, {worst['front']:.2f} mm on the front, {worst['rim']:.2f} mm at the rim"); sys.exit(bool(bad))
