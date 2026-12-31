"""Picture coordinates -> dial landmarks with uncertainties (views.json holds the coordinates, no photograph is needed).
python -B calibration/calibrate.py [--model FOLDER] [--write]     per view fit, combined table and the model's distance from it
python -B calibration/calibrate.py --selftest                     recovers a known watch through known cameras
Frame of a face: its dial centre, x right and y up as that face is looked at, mm; h = height above its printed dial, towards the viewer."""
import json, math, os, sys, runpy
for v in ('OPENBLAS_NUM_THREADS', 'OMP_NUM_THREADS'): os.environ.setdefault(v, '1')       # many small decompositions: threads only fight
from pathlib import Path
import numpy as np
from scipy.optimize import least_squares

HERE = Path(__file__).resolve().parent
TAU, CORR = .05, 8.       # mm: what one view cannot see about itself (registration, rendering, which edge of a printed line was picked), as a smooth
                         # field of displacements over the dial, sd TAU and correlation length CORR. TAU is set so that views differ about as much
                         # as their errors allow (the run prints that statistic)
DISAGREE = 4.            # reduced chi2 between views above which a quantity is listed: the views differ by more than twice their stated errors
OFF_RING = .3            # mm: a picked point this far from its own fitted circle is on another line; a ring with a fifth of them is listed
SIGMA_SYS_DEG = 1.     # the same for a case control's angle: where a lever's lobe ends, and its middle against the modelled part's
SIGMA_SCALE = .015       # relative 1 sigma of the reference radius (up to 3 %: the case against the calendar ring), not reduced by more pictures

def rodrigues(v):
    t = np.linalg.norm(v)
    if t < 1e-12: return np.eye(3)
    x, y, z = v/t; K = np.array([[0, -z, y], [z, 0, -x], [-y, x, 0]]); return np.eye(3)+math.sin(t)*K+(1-math.cos(t))*K@K
def rotvec(R):
    U, _, Vt = np.linalg.svd(R); R = U@Vt; t = math.acos(max(-1, min(1, (np.trace(R)-1)/2)))
    if t < 1e-9: return np.zeros(3)
    if t > math.pi-1e-6:
        w, v = np.linalg.eigh(R); return v[:, np.argmax(w)]*math.pi
    return t/(2*math.sin(t))*np.array([R[2, 1]-R[1, 2], R[0, 2]-R[2, 0], R[1, 0]-R[0, 1]])

# a view of points that all lie on the dial is a homography (8 numbers: dial mm / 40 -> pixels from the picture's middle / its size, then the size);
# with anything above the dial it is a camera (9 numbers: rotation vector, translation, log focal length, principal point)
def unflat(cam): return np.r_[cam[:8], 1.].reshape(3, 3), cam[8:10]
def project(cam, X):
    """X = (n, 3) -> (n, 2) pixels"""
    if len(cam) == 10:
        H, size = unflat(cam); Y = np.c_[X[:, :2]/40, np.ones(len(X))]@H.T; return Y[:, :2]/Y[:, 2:]*max(size)+size/2
    Y = X@rodrigues(cam[:3]).T+cam[3:6]; return math.exp(cam[6])*Y[:, :2]/Y[:, 2:]+cam[7:9]
def backproject(cam, px, h):
    """pixels -> points of the plane at height h (a homography knows only the dial, h = 0)"""
    if len(cam) == 10:
        H, size = unflat(cam); Y = np.c_[(px-size/2)/max(size), np.ones(len(px))]@np.linalg.inv(H).T; return np.c_[40*Y[:, :2]/Y[:, 2:], np.zeros(len(px))]
    R = rodrigues(cam[:3]); C = -R.T@cam[3:6]; d = np.c_[(px-cam[7:9])/math.exp(cam[6]), np.ones(len(px))]@R
    return C+d*((h-C[2])/d[:, 2])[:, None]
def px_along(cam, X, u):
    """pixels per mm at the points X along the in-plane unit vectors u"""
    return np.linalg.norm(project(cam, X+.05*np.c_[u, np.zeros(len(u))])-project(cam, X-.05*np.c_[u, np.zeros(len(u))]), axis=1)/.1

def homography(a, b):
    """plane points a -> pixels b, normalised DLT"""
    def norm(p):
        m = p.mean(0); s = math.sqrt(2)/np.linalg.norm(p-m, axis=1).mean(); return np.array([[s, 0, -s*m[0]], [0, s, -s*m[1]], [0, 0, 1]])
    Ta, Tb = norm(a), norm(b); A = []
    for (x, y), (u, v) in zip(np.c_[a, np.ones(len(a))]@Ta.T[:, :2], np.c_[b, np.ones(len(b))]@Tb.T[:, :2]):
        A += [[x, y, 1, 0, 0, 0, -u*x, -u*y, -u], [0, 0, 0, x, y, 1, -v*x, -v*y, -v]]
    H = np.linalg.svd(np.array(A))[2][-1].reshape(3, 3); return np.linalg.inv(Tb)@H@Ta

def start_cameras(init, size):
    """rough [x, y, u, v] correspondences on the dial -> a camera for several focal lengths"""
    q = np.array(init, float); H = homography(q[:, :2], q[:, 2:]); c = np.array(size, float)/2; out = []
    for k in (1.5, 4., 12.):
        f = k*max(size); K = np.array([[f, 0, c[0]], [0, f, c[1]], [0, 0, 1]]); M = np.linalg.solve(K, H); s = 2/(np.linalg.norm(M[:, 0])+np.linalg.norm(M[:, 1]))
        if M[2, 2]*s < 0: s = -s
        r1, r2, t = (M*s).T; U, _, Vt = np.linalg.svd(np.c_[r1, r2, np.cross(r1, r2)]); out.append(np.r_[rotvec(U@Vt), t, math.log(f), c])
    return out

def start_homography(init, size):
    q = np.array(init, float); size = np.array(size, float); H = homography(q[:, :2]/40, (q[:, 2:]-size/2)/max(size)); return np.r_[(H/H[2, 2]).ravel()[:8], size]

def solve(pic, table, datum={}):
    """one picture -> ({quantity: (value, sigma)}, info). table: rings {name: [centre, radius or None]}, points {name: {h, guess}}, centres {name: xy}, guess {ring: radius}.
    datum: radii of rings this picture takes as known (a close-up that cannot see the rim gets its scale from them, and says nothing about them)"""
    rings, points, size = table['rings'], table['points'], pic['size']; sig = pic.get('sigma_px', .5)
    keys, x0 = [], []
    flat_view = all(points[o['point']].get('h', 0.) == 0 if 'point' in o else o.get('h', 0.) == 0 for o in pic['obs']); nc = 8 if flat_view else 9
    def var(k, v):
        if k not in keys: keys.append(k); x0.append(v)
        return keys.index(k)+nc
    blocks, spokes = [], 0
    for o in pic['obs']:
        px = np.array(o['px'], float).reshape(-1, 2)
        if 'point' in o:
            p = points[o['point']]; n = o['point']; blocks.append(('point', px, p.get('h', 0.), (var(n+'.x', p['guess'][0]), var(n+'.y', p['guess'][1])))); continue
        c = rings[o['ring']][0] if 'ring' in o else o.get('ray') or o['spoke']
        ci = (-1, -1) if c == 'O' else (var(c+'.x', table['centres'][c][0]), var(c+'.y', table['centres'][c][1]))
        ri, known, sp = -1, 0., -1
        if 'ring' in o:
            r = datum.get(o['ring'], rings[o['ring']][1])
            if r is None: ri = var(o['ring']+'.r', table['guess'][o['ring']])
            else: known = r
        elif 'ray' in o: known = o['deg']
        else: sp, spokes = spokes, spokes+1
        blocks.append(('ring' if 'ring' in o else 'ray' if 'ray' in o else 'spoke', px, o.get('h', 0.), ci, ri, known, sp))
    flat = [b for b in blocks if b[0] != 'point']; marks = [b for b in blocks if b[0] == 'point']
    each = lambda i: np.concatenate([np.full(len(b[1]), b[i]) for b in flat])
    PX = np.concatenate([b[1] for b in flat]); H = np.concatenate([np.full(len(b[1]), b[2]) for b in flat]); CX, CY = (np.concatenate([np.full(len(b[1]), b[3][i]) for b in flat]) for i in (0, 1))
    RI, KNOWN, SP = each(4), each(5).astype(float), each(6); RING = np.concatenate([np.full(len(b[1]), b[0] == 'ring') for b in flat]); SPOKE = SP >= 0
    prior_c, prior_f = np.array(size, float)/2, math.log(4*max(size))
    def res(p):
        cam = np.r_[p[:8], size] if flat_view else p[:9]; out = [] if flat_view else [(cam[7:9]-prior_c)/(.3*max(size)), [(cam[6]-prior_f)/1.5]]
        X = backproject(cam, PX, H); P = np.r_[p, 0.]; d = X[:, :2]-np.c_[P[CX], P[CY]]                        # index -1 is the appended 0: the dial centre
        n = np.linalg.norm(d, axis=1); ang = np.radians(np.where(RING | SPOKE, 0., KNOWN))
        if spokes:                                                                                            # each spoke's own angle: the best line through the centre
            i = SP[SPOKE]; x, y = d[SPOKE].T; t = .5*np.arctan2(np.bincount(i, 2*x*y, spokes), np.bincount(i, x*x-y*y, spokes)); ang[SPOKE] = math.pi/2-t[i]
        across = np.c_[np.cos(ang), -np.sin(ang)]; u = np.where(RING[:, None], d/n[:, None], across)          # clockwise from 12
        e = np.where(RING, n-np.where(RI >= 0, P[RI], KNOWN), (d*across).sum(1))
        out.append(e*px_along(cam, X, u)/sig)
        for _, px, h, ci in marks: out.append((project(cam, np.r_[p[list(ci)], h][None])-px).ravel()/sig)
        return np.concatenate(out)
    def correlated(p, cam, pinv, n_prior, w, sig):
        """covariance of the unknowns from a smooth displacement field on the dial: A K A' with A = d(unknowns)/d(residual) and K the residuals'
        covariance under that field"""
        P = np.r_[p, 0.]; X = backproject(cam, PX, H); d = X[:, :2]-np.c_[P[CX], P[CY]]; n = np.linalg.norm(d, axis=1); ang = np.radians(np.where(RING | SPOKE, 0., KNOWN))
        if spokes:
            i = SP[SPOKE]; x, y = d[SPOKE].T; t = .5*np.arctan2(np.bincount(i, 2*x*y, spokes), np.bincount(i, x*x-y*y, spokes)); ang[SPOKE] = math.pi/2-t[i]
        u = np.where(RING[:, None], d/n[:, None], np.c_[np.cos(ang), -np.sin(ang)])                             # the direction each residual measures in
        at, dirs, gain = [X[:, :2]], [u], [px_along(cam, X, u)/sig]
        for _, px, h, ci in marks:                                                                             # a mark has two: along x and along y
            q = np.repeat(np.r_[p[list(ci)], h][None], 2*len(px), 0); v = np.tile(np.eye(2), (len(px), 1))
            g = project(cam, q+.05*np.c_[v, np.zeros(len(v))])-project(cam, q-.05*np.c_[v, np.zeros(len(v))])
            at.append(q[:, :2]); dirs.append(v); gain.append(g[np.arange(len(v)), np.tile([0, 1], len(px))]/.1/sig)     # the pixel axis that residual is in
        at, dirs, gain = np.concatenate(at), np.concatenate(dirs), np.concatenate(gain)
        sq = (at**2).sum(1); K = np.exp(-np.maximum(0, sq[:, None]+sq[None]-2*at@at.T)/(2*CORR**2))
        A = pinv[:, n_prior:]*(TAU*gain*w[n_prior:])
        return sum((A*dirs[:, k])@K@(A*dirs[:, k]).T for k in (0, 1))
    best = None
    for cam in ([start_homography(pic['init'], size)[:8]] if flat_view else start_cameras(pic['init'], size)):
        r = least_squares(res, np.r_[cam, x0], loss='soft_l1', f_scale=2., x_scale='jac', max_nfev=40)
        if best is None or r.cost < best.cost: best = r
    best = least_squares(res, best.x, loss='soft_l1', f_scale=2., x_scale='jac', max_nfev=100)
    e = res(best.x); w = 1/np.sqrt(1+(e/2)**2); J = best.jac                       # jac is already scaled by the robust loss
    n_prior = 0 if flat_view else 3; n_obs = len(e)-n_prior; chi = float(np.sum((e[n_prior:]*w[n_prior:])**2))/max(1, n_obs-(len(best.x)))
    s = np.linalg.norm(J, axis=0); s[s == 0] = 1; U, S, Vt = np.linalg.svd(J/s, full_matrices=False)
    inv = np.where(S > S[0]*1e-9, 1/np.maximum(S, 1e-300), 1e6); cov = (Vt.T*inv**2)@Vt/np.outer(s, s)*max(1., chi)
    cam = np.r_[best.x[:8], size] if flat_view else best.x[:9]
    cov += correlated(best.x, cam, (Vt.T*inv)@U.T/s[:, None], n_prior, w, sig)    # the homography's error carries to each quantity, so one beyond its picks gets more
    sd = np.sqrt(np.diag(cov))
    out = {k: (float(best.x[i+nc]), float(sd[i+nc])) for i, k in enumerate(keys)}
    X = backproject(cam, PX, H)[:, :2]; P = np.r_[best.x, 0.]; off, at = {}, 0
    for b, o in zip(flat, (o for o in pic['obs'] if 'point' not in o)):
        k = slice(at, at+len(b[1])); at = k.stop
        if b[0] == 'ring': off.setdefault(o['ring'], []).extend(np.abs(np.linalg.norm(X[k]-np.c_[P[CX[k]], P[CY[k]]], axis=1)-np.where(RI[k] >= 0, P[RI[k]], KNOWN[k])) > OFF_RING)
    inl = e[n_prior:][np.abs(e[n_prior:]) < 4]*sig
    info = dict(off={k: (int(sum(v)), len(v)) for k, v in off.items() if sum(v) > .2*len(v)}, rms_px=float(np.sqrt(np.mean(inl**2))), used=len(inl), of=n_obs, chi=chi, cam=np.r_[best.x[:8], size] if flat_view else best.x[:9], x=best.x, keys=keys)
    return out, info

def combine(per_view, groups):
    """per_view {picture: {quantity: (v, sd)}} -> {quantity: dict(mean, sd, n, fit, chi, views)}: pictures of one shot count once, weights 1/sd^2.
    fit = what the views' own errors give the mean; chi = reduced chi2 between them (None with one view), sd = their weighted scatter"""
    out = {}
    for k in sorted({k for v in per_view.values() for k in v}):
        shots = {}
        for p, v in per_view.items():
            if k in v and v[k][1] < 1.: shots.setdefault(groups[p], []).append(v[k])            # a view that cannot tell to 1 mm says nothing
        if not shots: continue
        g = {}
        for name, L in shots.items():
            w = np.array([1/(s*s+.02**2) for _, s in L]); g[name] = (float(np.dot(w, [v for v, _ in L])/w.sum()), max(min(s for _, s in L), .005))
        v = np.array([a for a, _ in g.values()]); f = np.array([b for _, b in g.values()]); w = 1/f**2; m = float(np.dot(w, v)/w.sum()); n = len(v)
        out[k] = dict(mean=m, sd=float(math.sqrt(np.dot(w, (v-m)**2)/w.sum()*n/(n-1))) if n > 1 else None, n=n, fit=float(1/math.sqrt(w.sum())),
                      chi=float(np.dot(w, (v-m)**2)/(n-1)) if n > 1 else None, views={a: round(b[0], 2) for a, b in g.items()}, errors={a: round(b[1], 3) for a, b in g.items()})
    return out

def sigma(q, scale_lever, rel=SIGMA_SCALE):
    """the 1 sigma of a combined value: what the views' errors give it, enlarged by sqrt(chi) when they disagree by more than those; then the scale"""
    return math.hypot(q['fit']*math.sqrt(max(1., q['chi'] or 0.)), rel*scale_lever)

def disagreements(result):
    """quantities whose views differ by several times their stated errors -> [(face, name, chi, views, errors)], worst first"""
    return sorted(((face, k, q['chi'], q['views'], q['errors']) for face, R in result.items() for k, q in R.items() if (q['chi'] or 0) > DISAGREE), key=lambda t: -t[2])

def control_angles(pic, cam):
    """case controls of a straight-on picture: each one's two ends on the case outline -> model azimuth (ccw from +x of the model), from the
    circle through the outline and the dial's own twelve o'clock"""
    cx, cy, _, _ = circle(pic['outline']); up = np.subtract(*project(cam, np.array([[0., 10, 0], [0, 0, 0]])))
    cw = lambda v: math.degrees(math.atan2(v[0], -v[1]))
    out = {}
    for name, ends in pic['controls'].items():
        a = [cw((p[0]-cx, p[1]-cy))-cw(up) for p in ends]; mid = a[0]+((a[1]-a[0]+180) % 360-180)/2
        out[name+'.az'] = ((90-mid if pic['face'] == 'front' else 90+mid) % 360, .5)
    return out

def case_scale(views, infos):
    """front lengths / front lengths in the ring the front is solved against, without asking the model for any front radius, by two routes:
    the case outline both straight-on renders show (17 mm behind either dial: cancels if both were taken from the same distance), and the
    edges of the two bezels (a few mm before either dial: hardly any perspective; takes the two bezels to be alike). Both say the case is the
    same on both sides -> (factor, relative 1 sigma from the spread of the routes, {route: factor})"""
    def per_radius(name):
        cam = infos[name]['cam']; p = project(cam, np.array([[0., 0, 0], [1, 0, 0], [0, 1, 0]]))
        return (np.linalg.norm(p[1]-p[0])+np.linalg.norm(p[2]-p[0]))/2/circle(views['pictures'][name]['outline'])[2]
    pair = views['faces']['front']['scale_from']
    routes = {'outline': float(per_radius(pair['front'])/per_radius(pair['back']))}
    for edge in pair.get('edges', ()):
        r = {}
        for face in ('front', 'back'):
            px = np.array(views['pictures'][pair[face]]['edges'][edge], float); r[face] = circle(backproject(infos[pair[face]]['cam'], px, np.zeros(len(px)))[:, :2])[2]
        routes[edge] = float(r['back']/r['front'])
    v = np.array(list(routes.values())); k = v[0] if len(v) == 1 else (v[0]+v[1:].mean())/2                 # the two kinds of route weigh the same
    return float(k), float(v.std(ddof=1)/k) if len(v) > 1 else SIGMA_SCALE, routes

def run(views, verbose=False):
    per, infos = {}, {}
    for name, pic in sorted(views['pictures'].items(), key=lambda kv: 'datum' in kv[1]):              # the whole-face pictures first: others borrow their radii
        datum = {r: per[pic['datum']['from']][r+'.r'][0] for r in pic.get('datum', {}).get('rings', ())}
        per[name], infos[name] = solve(pic, views['faces'][pic['face']], datum)
        if 'controls' in pic: per[name].update(control_angles(pic, infos[name]['cam']))
        if verbose:
            i = infos[name]
            for ring, (a, b) in i['off'].items(): print(f"  picks off their ring (another line?): {name} {ring} {a} of {b} more than {OFF_RING} mm from the fitted circle")
            print(f"{name:18s} {pic['face']:5s} shot {pic['group']:14s} rms {i['rms_px']:.2f} px, {i['used']}/{i['of']} residuals, chi2 {i['chi']:.1f}, "+('homography' if len(i['cam']) == 10 else f"camera f {math.exp(i['cam'][6]):.0f} px"))
    result = {}
    for face in views['faces']:
        names = [n for n, p in views['pictures'].items() if p['face'] == face]
        result[face] = combine({n: per[n] for n in names}, {n: views['pictures'][n]['group'] for n in names})
    controls = {n: {k: v for k, v in per[n].items() if k.endswith('.az')} for n in per}
    result['case'] = combine(controls, {n: views['pictures'][n]['group'] for n in per})
    for face in views['faces']: result[face] = {k: q for k, q in result[face].items() if not k.endswith('.az')}
    if 'scale_from' in views['faces'].get('front', {}):
        k, rel, routes = case_scale(views, infos); views['faces']['front']['sigma_scale'] = math.hypot(SIGMA_SCALE, rel)
        if verbose: print(f"front lengths x {k:.3f} +- {rel:.1%}, carried over from the back ({', '.join(f'{n} {v:.3f}' for n, v in routes.items())}); with the back's own scale +- {views['faces']['front']['sigma_scale']:.1%}")
        for key, q in result['front'].items():
            q['mean'] *= k; q['fit'] *= k; q['sd'] = None if q['sd'] is None else q['sd']*k; q['views'] = {a: round(b*k, 2) for a, b in q['views'].items()}
            q['errors'] = {a: round(b*k, 3) for a, b in q['errors'].items()}
    return result, per, infos

# ------------------------------------------------------------------ the model
def circle(pts):
    p = np.array(pts, float); A = np.c_[2*p, np.ones(len(p))]; s = np.linalg.lstsq(A, (p**2).sum(1), rcond=None)[0]; r = math.sqrt(max(s[2]+s[0]**2+s[1]**2, 0))
    return s[0], s[1], r, float(np.sqrt(np.mean((np.hypot(*(p-s[:2]).T)-r)**2)))

def model_values(root, views):
    """read from the model itself (contract.AX and the built parts of E_case) -> {face: {quantity: value}}; what the model lacks is left out"""
    B = Path(root)/'blender'
    if not B.exists(): B = Path(root)/'movements/vc57260/blender'
    saved = {k: sys.modules.pop(k) for k in ('contract', 'kit', 'phase', 'check') if k in sys.modules}; path = list(sys.path); sys.path[:0] = [str(B)]
    try:
        import check as CK
        C, M = CK.C, CK.load('E_case')
    finally:
        sys.path[:] = path
        for k in ('contract', 'kit', 'phase', 'check'): sys.modules.pop(k, None)
        sys.modules.update(saved)
    out = {}
    for face, table in views['faces'].items():
        v = out[face] = {}; sx = -1 if face == 'back' else 1; dial = M.parts['dial_'+face]
        for c, part in table['model_axes'].items():
            if part in M.parts:
                p = M.parts[part]; a = p.axis if p.axis is not None else np.mean(p.prims[0]['ext'], 0); v[c+'.x'], v[c+'.y'] = sx*float(a[0]), float(a[1])
        if 'tb' in table['centres']: v['tb.x'], v['tb.y'] = sx*C.AX.get('tourbillon', C.TB)[0], C.TB[1]; v['cage.x'], v['cage.y'] = v['tb.x'], v['tb.y']
        circles, lines = [], []
        for q in dial.prims:
            if q['k'] != 'prism' or len(q['ext']) < 4: continue
            e = [(sx*x, y) for x, y in q['ext']]
            if q.get('holes') and len(e) >= 24:
                for loop in [e]+[[(sx*x, y) for x, y in h] for h in q['holes']]:
                    c = circle(loop)
                    if c[3] < .03: circles.append((c[0], c[1], c[2], q['mat'], len(q['holes']), q['z0']))
            elif q['mat'] == 'ink' and len(e) == 4: lines.append(e)
        for ring, (c, r) in table['rings'].items():
            if r is not None: continue
            centre = (0., 0.) if c == 'O' else (v.get(c+'.x'), v.get(c+'.y'))
            if centre[0] is None: continue
            near = [g for g in circles if math.dist(g[:2], centre) < (2.5 if c == 'tb' else .3)]; want = table['guess'][ring]
            if ring == 'opening': near = [g for g in near if 11 < g[2] < 14 and g[4] >= 1 and g[3] in ('steel', 'polish', 'silver', 'dial')]; pick = min(near, key=lambda g: g[2], default=None)
            else:
                near = [g for g in near if g[3] in ('ink', 'silver') and abs(g[2]-want) < table['reach']]; pick = min(near, key=lambda g: abs(g[2]-want), default=None)
                if pick:                                                                      # a printed line is two circles: its middle
                    both = [g[2] for g in near if abs(g[2]-pick[2]) < .35]; pick = (pick[0], pick[1], (max(both)+min(both))/2)
            if pick: v[ring+'.r'] = pick[2]
        for name, (c, lo, hi) in table.get('model_ticks', {}).items():                             # radial marks about c: (inner end, outer end)
            centre = (0., 0.) if c == 'O' else (v.get(c+'.x'), v.get(c+'.y')); ends = []
            if centre[0] is None: continue
            for e in lines:                                                                              # a drawn mark is the quad p+n, p-n, q-n, q+n
                along, mid = np.subtract(e[2], e[1]), np.mean(e, 0)-centre; r = sorted(math.dist(q, centre) for q in e); a, b = (r[0]+r[1])/2, (r[2]+r[3])/2
                if lo < a and b < hi and b-a > .2 and abs(mid[0]*along[1]-mid[1]*along[0]) < .03*np.linalg.norm(mid)*np.linalg.norm(along): ends.append((a, b))
            if ends: v[name+'_in.r'] = float(np.median([a for a, _ in ends])); v[name+'_out.r'] = float(np.median([b for _, b in ends]))
        small = []                                                                                         # a window: the middle of the sills around it, or of the drums seen in it
        for q in dial.prims:
            if q['k'] == 'prism' and (q['mat'] == 'silver' or q['mat'] == 'dial' and not q.get('holes')):
                p = np.array([(sx*x, y) for x, y in q['ext']]); lo, hi = p.min(0), p.max(0)
                if max(hi-lo) < 10: small.append((q['mat'], (lo+hi)/2))
        for name in table.get('model_windows', {}):
            want = table['points'][name]['guess']
            for mat, reach in (('silver', (3., 3.)), ('dial', (4.5, 1.5))):
                near = [g for m, g in small if m == mat and abs(g[0]-want[0]) < reach[0] and abs(g[1]-want[1]) < reach[1]]
                if near: v[name+'.x'], v[name+'.y'] = (float(a) for a in (np.min(near, 0)+np.max(near, 0))/2); break
    out['case'] = {}
    for name, p in M.parts.items():                                                                       # the case controls: each part's azimuth
        if name.startswith(('slide_', 'pusher_', 'knob_', 'crown_')):
            pts = np.mean([a[:2] for q in p.prims for a in q.get('ext') or q.get('pts')], 0)
            out['case'][name+'.az'] = math.degrees(math.atan2(pts[1], pts[0])) % 360
    return out

def rows(result, model, views):
    """one row per landmark: centres and points as positions, radii, case controls as angles seen from the front"""
    out = []
    for face, R in result.items():
        table, M = views['faces'].get(face, {'layer': {}}), model.get(face, {}); done = set(); rel = table.get('sigma_scale', SIGMA_SCALE)
        for k, q in R.items():
            n, what = k.rsplit('.', 1)
            if n in done: continue
            layer = table['layer'].get(n, 'print')
            if layer == 'none': continue
            if what == 'r':
                m = M.get(k); s = sigma(q, q['mean'], rel); s0 = sigma(q, 0)
                out.append(dict(face=face, name=n+' radius', layer=layer, n=q['n'], mean=(q['mean'],), sd=(q['sd'],), fit=(q['fit'],), chi=(q['chi'],), scale=rel*q['mean'], model=None if m is None else (m,),
                                d=None if m is None else abs(m-q['mean']), z=None if m is None else abs(m-q['mean'])/s, z0=None if m is None else abs(m-q['mean'])/s0, views=q['views']))
            elif what == 'az':                                                     # a case control: an angle, degrees; no length scale in it
                m = M.get(k); s = max(math.hypot(q['fit']*math.sqrt(q['n']), SIGMA_SYS_DEG), q['sd'] or 0.); d = None if m is None else abs((m-q['mean']+180) % 360-180)
                out.append(dict(face=face, name=n+' angle', layer='case', n=q['n'], mean=(q['mean'],), sd=(q['sd'],), fit=(q['fit'],), chi=(q['chi'],), scale=0., model=None if m is None else (m,), d=d,
                                z=None if m is None else d/s, z0=None if m is None else d/s, views=q['views'], unit='deg'))
            else:
                if n+'.x' not in R or n+'.y' not in R: continue
                done.add(n); x, y = R[n+'.x'], R[n+'.y']; p = np.array([x['mean'], y['mean']]); m = (M.get(n+'.x'), M.get(n+'.y')); d = z = z0 = None
                if n in table.get('unjudged', ()): m = (None, None)
                if m[0] is not None:
                    u = np.subtract(m, p); d = float(np.linalg.norm(u)); u = u/d if d > 1e-9 else np.array([1., 0.])
                    for scale in (True, False):
                        s = math.sqrt((u[0]*sigma(x, 0))**2+(u[1]*sigma(y, 0))**2+(rel*float(u@p)*scale)**2)
                        if scale: z = d/s
                        else: z0 = d/s
                out.append(dict(face=face, name=n, layer=layer, n=min(x['n'], y['n']), mean=tuple(p), sd=(x['sd'], y['sd']), fit=(x['fit'], y['fit']), chi=(x['chi'], y['chi']), scale=rel*float(np.linalg.norm(p)), model=None if m[0] is None else m, d=d, z=z, z0=z0, views=x['views']))
    return out

def axis_tests(R):
    """each front axis against the scale fitted to the others (model = scale x measured): a test free of the carried-over scale
    -> {name: (scale of the others, predicted distance from the centre, model's, d/sigma)}"""
    ax = [r for r in R if r['face'] == 'front' and r['layer'] == 'axes' and r['model']]; out = {}
    def radial(r):                                                                         # distance from the centre and its sigma without the scale
        m = np.array(r['mean']); n = float(np.linalg.norm(m)); u = m/n
        e = [f*math.sqrt(max(1., c or 0.)) for f, c in zip(r['fit'], r['chi'])]
        return n, math.hypot(u[0]*e[0], u[1]*e[1]), float(np.linalg.norm(r['model']))
    if len(ax) < 3: return out
    for r in ax:
        rest = [radial(q) for q in ax if q is not r]; w = np.array([(a/e)**2 for a, e, _ in rest]); k = np.array([b/a for a, _, b in rest])
        s = float(w@k/w.sum()); chi = float(w@(k-s)**2/(len(k)-1)); ds = math.sqrt(max(1., chi)/w.sum())
        n, e, model = radial(r); out[r['name']] = (s, s*n, model, abs(model-s*n)/math.hypot(s*e, ds*n))
    return out

def show(R, others=()):
    f = lambda t: '-' if t is None else ' '.join('-' if v is None else f'{v:.2f}' for v in t)
    head = f"{'landmark':38s} {'layer':6s} n {'mean':>14s} {'sd':>11s} {'fit':>11s} {'scale':>5s} {'model':>14s} {'d':>5s} {'d/s':>5s} {'ratio':>5s}"
    print(head+''.join(f" | {name+' model':>16s} {'d/s':>5s}" for name, _ in others))
    num = lambda v: '    -' if v is None else f'{v:5.1f}'
    for i, r in enumerate(R):
        line = f"{r['face']+' '+r['name']:38s} {r['layer']:6s} {r['n']} {f(r['mean']):>14s} {f(r['sd']):>11s} {f(r['fit']):>11s} {r['scale']:5.2f} {f(r['model']):>14s} {'    -' if r['d'] is None else format(r['d'], '5.2f')} {num(r['z'])} {num(r['z0'])}"
        for _, o in others: line += f" | {f(o[i]['model']):>16s} {num(o[i]['z'])}"
        print(line)

def main():
    if '--selftest' in sys.argv: sys.exit(not runpy.run_path(str(HERE/'selftest.py'))['main']())
    views = json.loads((HERE/'views.json').read_text())
    result, per, infos = run(views, True)
    here = rows(result, model_values(HERE.parent, views), views); others = []
    for i, a in enumerate(sys.argv):
        if a == '--model': p = sys.argv[i+1]; others.append((Path(p).resolve().name, rows(result, model_values(p, views), views)))
    print('mean, sd, fit, scale, model, d in mm (angles of case controls in degrees); d/s with the scale term, ratio = without it (position relative to the reference ring)')
    show(here, others)
    ax = [(np.hypot(*r['mean']), np.hypot(*r['model'])) for r in here if r['face'] == 'front' and r['layer'] == 'axes' and r['model']]
    print(f"front print at the model's own axes (as drawn, so that it keeps its measured ratio to them): measured x {sum(a*b for a, b in ax)/sum(a*a for a, _ in ax):.3f}")
    chis = np.array([q['chi'] for R in result.values() for q in R.values() if q['chi'] is not None])
    print(f"between views: median reduced chi2 {np.median(chis):.2f} over {len(chis)} quantities seen by two shots or more (about 0.5-1 if the errors are right)")
    bad = disagreements(result); print(f'views that disagree by more than their errors allow (reduced chi2 over {DISAGREE:.0f}: {len(bad)}); their error is enlarged by sqrt(chi2):')
    for face, k, chi, v, e in bad: print(f"  {face} {k:22s} chi2 {chi:6.1f}  "+', '.join(f'{n} {v[n]:.2f}+-{e[n]:.2f}' for n in v))
    print('each front axis against the scale fitted to the other three (distance from the centre, mm): '+'; '.join(f'{n} scale {s:.3f} puts it at {p:.2f}, model {m:.2f}, {z:.1f} sigma' for n, (s, p, m, z) in axis_tests(here).items()))
    out = [f"{r['face']} {r['name']}" for r in here if r['z'] is not None and r['z'] > 2]
    print(f'outside 2 sigma ({len(out)}): '+'; '.join(out))
    if '--write' in sys.argv:
        clean = lambda v: round(float(v), 3) if isinstance(v, (float, np.floating)) else [clean(a) for a in v] if isinstance(v, (list, tuple)) else {k: clean(a) for k, a in v.items()} if isinstance(v, dict) else v
        doc = dict(about='Written by calibrate.py --write from views.json; estimates. sd = between independent shots (null with one), fit = error within a view, scale = 1 sigma of the reference radius.',
                   views={n: dict(face=views['pictures'][n]['face'], shot=views['pictures'][n]['group'], rms_px=i['rms_px'], residuals=[i['used'], i['of']]) for n, i in infos.items()}, landmarks=here)
        (HERE/'results.json').write_text('{\n'+',\n'.join(f' {json.dumps(k)}: '+(json.dumps(v, ensure_ascii=False) if k != 'landmarks' else '[\n  '+',\n  '.join(json.dumps(r, ensure_ascii=False) for r in v)+'\n ]') for k, v in clean(doc).items())+'\n}\n')

if __name__ == '__main__': main()
