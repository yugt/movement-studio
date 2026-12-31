"""A watch whose numbers are known, seen through known cameras with noisy picking: are they recovered within the stated errors?
Run by `calibrate.py --selftest`; no photograph, no model."""
import math, runpy
from pathlib import Path
import numpy as np

K = runpy.run_path(str(Path(__file__).resolve().parent/'calibrate.py'), run_name='calibrate_lib')
SIZE, F, NOISE = [1200, 1200], 3000., .5
TRUE = {'tb.x': .12, 'tb.y': -19.8, 'tb.r': 12.43, 's.x': 22.5, 's.y': 1.75, 'side.r': 10.4, 'days.r': 38.65, 'eq.x': -.02, 'eq.y': .11, 'cage.x': 0., 'cage.y': -19.3}
CAGE_H = 5.
CENTRE = {'O': (0., 0.), 'tb': (TRUE['tb.x'], TRUE['tb.y']), 's': (TRUE['s.x'], TRUE['s.y'])}
TABLE = dict(rings={'rim': ['O', 39.45], 'hub': ['O', 8.], 'days': ['O', None], 'tb': ['tb', None], 'side': ['s', None]},
             points={'eq': {'h': 0, 'guess': [0, .6]}, 'cage': {'h': CAGE_H, 'guess': [0, -18.6]}},
             centres={'tb': [0, -18.6], 's': [22, 1]}, guess={'tb': 12., 'side': 10., 'days': 38.})
RADIUS = {'rim': 39.45, 'hub': 8., 'days': TRUE['days.r'], 'tb': TRUE['tb.r'], 'side': TRUE['side.r']}
HEIGHT = {'hub': 4.}                                                         # one printed circle above the dial, so that height is seen
POSES = [(2., -3., 1.), (28., 6., -12.), (-8., -30., 40.), (-24., 18., 100.)]   # tilt about x, about y, roll; degrees

def camera(pose):
    def rot(axis, deg): v = np.zeros(3); v[axis] = math.radians(deg); return K['rodrigues'](v)
    R = rot(0, pose[0])@rot(1, pose[1])@rot(2, pose[2])@np.diag([1., -1., -1.])
    return np.r_[K['rotvec'](R), 0., 0., F*40/480, math.log(F), SIZE[0]/2, SIZE[1]/2]

def picture(pose, rng):
    cam = camera(pose)
    def see(X): return (K['project'](cam, np.array(X, float))+rng.normal(0, NOISE, (len(X), 2))).round(2).tolist()
    obs = []
    for name, (c, _) in TABLE['rings'].items():
        cx, cy = CENTRE[c]; h = HEIGHT.get(name, 0.)
        obs.append({'ring': name, 'h': h, 'px': see([[cx+RADIUS[name]*math.sin(a), cy+RADIUS[name]*math.cos(a), h] for a in np.linspace(0, 2*math.pi, 48, endpoint=False)])})
    for deg in range(15, 360, 45):                                            # marks at known angles: the rotation
        a = math.radians(deg); obs.append({'ray': 'O', 'deg': deg, 'px': see([[r*math.sin(a), r*math.cos(a), 0] for r in (20, 27, 34)])})
    obs.append({'point': 'eq', 'px': see([[TRUE['eq.x'], TRUE['eq.y'], 0]])})
    obs.append({'point': 'cage', 'px': see([[TRUE['cage.x'], TRUE['cage.y'], CAGE_H]])})
    at = [(0, 25), (25, 0), (0, -25), (-25, 0)]
    init = [[x, y, u, v] for (x, y), (u, v) in zip(at, K['project'](cam, np.array([[x, y, 0] for x, y in at], float)).tolist())]
    return dict(size=SIZE, init=init, obs=obs)

def main(trials=8):
    ok = True
    def check(name, good, text):
        nonlocal ok; ok &= bool(good); print(f"{'ok  ' if good else 'FAIL'} {name}: {text}")
    rng = np.random.default_rng(57260); within, total, z, comb_in, comb_total, worst = 0, 0, [], 0, 0, 0.
    for _ in range(trials):
        per = {}
        for i, pose in enumerate(POSES[:3]):
            per[f'v{i}'], info = K['solve'](picture(pose, rng), TABLE)
            for k, t in TRUE.items():
                v, s = per[f'v{i}'][k]; total += 1; within += abs(v-t) <= 2*s; z.append((v-t)/s); worst = max(worst, abs(v-t))
        C = K['combine'](per, {n: n for n in per})
        for k, t in TRUE.items():
            comb_total += 1; comb_in += abs(C[k]['mean']-t) <= 2*K['sigma'](C[k], 0)
    check('one view, within 2 of its own fit errors', within/total > .9, f'{within}/{total} ({within/total:.0%}), rms error/sigma {np.sqrt(np.mean(np.square(z))):.2f}, worst {worst:.2f} mm')
    check('three views combined, within 2 sigma', comb_in/comb_total > .95, f'{comb_in}/{comb_total}')
    one = K['combine'](per, {n: 'same shot' for n in per})['tb.y']; many = K['combine'](per, {n: n for n in per})['tb.y']
    check('crops of one shot count once', one['n'] == 1 and one['sd'] is None and many['n'] == 3 and many['sd'] is not None, f"n {one['n']} against {many['n']}")
    pic = picture(POSES[1], rng)
    flat = dict(TABLE, points=dict(TABLE['points'], cage={'h': 0, 'guess': [0, -18.6]}))      # the same picture read as if everything lay on the dial
    flat_pic = dict(pic, obs=[o for o in pic['obs'] if o.get('h', 0) == 0])
    miss = lambda out: math.hypot(out['cage.x'][0]-TRUE['cage.x'], out['cage.y'][0]-TRUE['cage.y'])
    a, b = miss(K['solve'](flat_pic, flat)[0]), miss(K['solve'](pic, TABLE)[0])
    check(f'a point {CAGE_H:.0f} mm above the dial, seen at 29 degrees', a > 1.5 and b < .25, f'2D fit off by {a:.2f} mm, camera fit by {b:.2f} mm')
    uncertainty(rng, check)
    transfer(rng, check)
    # four axes, the model at 1.03 x the measured ones but one of them 1.1 mm nearer the centre: found with no scale given
    rows = [dict(face='front', layer='axes', name=n, mean=m, fit=(.03, .03), chi=(0., 0.), model=(1.03*m[0], 1.03*m[1]-(1.1 if n == 'n' else 0.))) for n, m in (('n', (0., 21.)), ('w', (-18.7, 0.)), ('e', (18.7, 0.)), ('s', (0., -19.8)))]
    z = {n: t[3] for n, t in K['axis_tests'](rows).items()}
    check('one axis out of proportion to the others', z['n'] > 5 and all(v < 2.5 for n, v in z.items() if n != 'n'), ', '.join(f'{n} {v:.1f}' for n, v in z.items()))
    return ok

def uncertainty(rng, check):
    """errors that grow for a feature beyond its picks; a view that disagrees is listed; a ring picked on the wrong line is listed"""
    full = picture(POSES[1], rng)
    def only(o):                                                                     # keep the picks above y = -5 and on the far ring only its near quarter
        cam = camera(POSES[1]); X = K['backproject'](cam, np.array(o['px'], float).reshape(-1, 2), np.full(len(o['px']), o.get('h', 0.)))
        keep = X[:, 1] < -5 if o.get('ring') != 'side' else X[:, 1] < TRUE['s.y']-6
        return dict(o, px=np.array(o['px'])[keep].tolist())
    part = dict(full, obs=[o for o in map(only, (o for o in full['obs'] if o.get('ring') != 'hub' and o.get('point') != 'cage')) if len(o['px'])])
    a, b = K['solve'](full, TABLE)[0], K['solve'](part, TABLE)[0]
    grow = {k: b[k][1]/a[k][1] for k in ('tb.y', 's.y')}                              # tb lies among the remaining picks, s beyond them
    err = abs(b['s.y'][0]-TRUE['s.y'])/b['s.y'][1]
    check('a feature beyond the picks gets a larger error than one among them', grow['s.y'] > 2*grow['tb.y'] and err < 3, f"sigma of s.y x {grow['s.y']:.1f} (now {b['s.y'][1]:.2f} mm, off {err:.1f} sigma), of tb.y x {grow['tb.y']:.1f}")
    per = {f'v{i}': K['solve'](picture(p, rng), TABLE)[0] for i, p in enumerate(POSES[:3])}
    moved = dict(per['v2']); moved['s.y'] = (moved['s.y'][0]-1., moved['s.y'][1])          # one view reads the side dial 1 mm low
    groups = {n: n for n in per}
    good = K['disagreements'](dict(front=K['combine'](per, groups)))
    R = K['combine'](dict(per, v2=moved), groups); bad = K['disagreements'](dict(front=R))
    check('views that agree are not listed, one that reads 1 mm off is', not good and [k for _, k, *_ in bad] == ['s.y'] and K['sigma'](R['s.y'], 0) > 2*K['sigma'](K['combine'](per, groups)['s.y'], 0),
          f"listed {[k for _, k, *_ in bad]}, chi2 {R['s.y']['chi']:.0f}, sigma {K['sigma'](K['combine'](per, groups)['s.y'], 0):.2f} -> {K['sigma'](R['s.y'], 0):.2f} mm")
    pic = picture(POSES[0], rng)
    line = dict(pic); cam = camera(POSES[0]); X = [[13.3*math.sin(a)+TRUE['s.x'], 13.3*math.cos(a)+TRUE['s.y'], 0] for a in np.linspace(0, 2*math.pi, 20, endpoint=False)]     # 20 of 68 picks on a line 2.9 mm out
    line['obs'] = [dict(o, px=o['px']+K['project'](cam, np.array(X)).tolist()) if o.get('ring') == 'side' else o for o in pic['obs']]
    clean, mixed = K['solve'](pic, TABLE)[1]['off'], K['solve'](line, TABLE)[1]['off']
    check('picks on another line are listed', not clean and 'side' in mixed, f'clean {clean}, with a second line {mixed}')

def transfer(rng, check, k=.97):
    """the front is solved in a unit that is k mm: two faces with the same case outline (17.5 mm behind the dial) and bezel edge (3 mm before it)"""
    def face(pose, unit, far=1., bezel=42.):
        cam = camera(pose); cam[3:6] *= far; cam[6] += math.log(far); cam[3:6] /= unit                    # the same picture, lengths counted in the unit
        def see(r, h): return (K['project'](cam, np.array([[r*math.sin(a)/unit, r*math.cos(a)/unit, h/unit] for a in np.linspace(0, 2*math.pi, 90, endpoint=False)]))+rng.normal(0, NOISE, (90, 2))).tolist()
        return cam, dict(outline=see(49., -17.5), edges=dict(a=see(bezel, 3.), b=see(bezel+1.5, 3.)))
    def run(**kw):
        f, b = face((3., -2., 0.), k, **kw), face((-2., 1., 0.), 1.)
        views = dict(pictures=dict(f=f[1], b=b[1]), faces=dict(front=dict(scale_from=dict(front='f', back='b', edges=['a', 'b']))))
        return K['case_scale'](views, dict(f=dict(cam=f[0]), b=dict(cam=b[0])))
    v, rel, _ = run(); check('front scale carried over by the case', abs(v-k) < .005 and rel < .005, f'{v:.4f} +- {rel:.2%} against {k}')
    v, rel, routes = run(far=2.)                                                            # the front taken from twice as far: the outline is biased, the edges are not
    check('the two renders taken from different distances', abs(routes['outline']-k) > .01 and abs(routes['a']-k) < .008 and rel > .005, f"outline {routes['outline']:.4f}, edge {routes['a']:.4f}, spread {rel:.2%}")
    v, rel, _ = run(bezel=43.3); check('bezels that differ', rel > .01, f'{v:.4f}, spread {rel:.2%}')

if __name__ == '__main__':
    raise SystemExit(not main())
