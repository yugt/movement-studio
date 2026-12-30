"""Split-seconds lever 62 follows the heart cam of the chronograph wheel; blade spring 64 gives way under it. -> clamp_kin.json
phi  = (rotation of clamp_chrono) - (rotation of the split group), deg CCW. In the film (split held): phi = CHRONO_RATE*t_run, mod 360.
pose(phi) -> (lever, spring): deg CCW to turn part clamp_lever62 about LEVER_AXIS and clamp_spring64 about SPRING_ROOT, from their drawn poses.
Reading needs only json (Blender); `$PY C_chrono/clamp_kin.py` solves the table from the real outlines (needs shapely)."""
import json, math, os, sys
H = os.path.dirname(os.path.abspath(__file__)); P = os.path.join(H, 'clamp_kin.json')
_T = None
def table():
    global _T
    _T = _T or json.load(open(P)); return _T
def pose(phi):
    T = table(); n = len(T['lever']); u = (phi % 360)*n/360; i = int(u) % n; f = u-int(u)
    return tuple(T[k][i]+(T[k][(i+1) % n]-T[k][i])*f for k in ('lever', 'spring'))
if __name__ == '__main__':
    sys.path[:0] = [os.path.dirname(H), H]; import check as K
    from shapely.geometry import Polygon, Point
    from shapely.affinity import rotate
    from shapely.ops import unary_union
    M = K.load('C_chrono'); cam_p, lev_p, spr_p = (M.parts['clamp_'+k] for k in ('chrono', 'lever62', 'spring64'))
    W, A = cam_p.axis, lev_p.axis; poly = lambda q: Polygon(q['ext'], q['holes']).buffer(0)
    cam = poly(cam_p.prims[2]); lever = unary_union([poly(q) for q in lev_p.prims]); spring = poly(spr_p.prims[0])
    import clamp_place
    root = clamp_place.put((12.425, -.807))                                                     # root of the blade, inside its boss on the split wheel
    def lever_at(phi):
        """outermost first contact: come in from fully lifted (the spring presses the roller onto the cam)"""
        g = rotate(cam, phi, origin=W); free = lambda t: rotate(lever, t, origin=A).intersection(g).area < 1e-3
        t = 35.; assert free(t)
        while free(t-.25): t -= .25; assert t > -15
        lo, hi = t-.25, t
        for _ in range(9): m = (lo+hi)/2; lo, hi = (lo, m) if free(m) else (m, hi)
        return hi
    def spring_at(th):
        g = rotate(lever, th, origin=A); free = lambda d: rotate(spring, d, origin=root).intersection(g).area < 1e-4
        if free(0.): return 0.
        d = 0.
        while not free(d): d -= .1; assert d > -12
        lo, hi = d, d+.1
        for _ in range(8): m = (lo+hi)/2; lo, hi = (m, hi) if free(m) else (lo, m)
        return lo
    lv = [round(lever_at(i), 3) for i in range(360)]; sp = [round(spring_at(t), 3) for t in lv]
    json.dump(dict(phi_step_deg=1, cam_axis=W, lever_axis=A, spring_root=root, lever=lv, spring=sp), open(P, 'w'), separators=(',', ':'))
    # whole turn at quarter degrees (interpolated, as the film reads it) against every other solid of the module
    others = [(n, i, poly(q), q['z0'], q['z1'], p) for n, p in M.parts.items() if n not in ('clamp_lever62', 'clamp_spring64') for i, q in enumerate(p.prims) if q['k'] == 'prism' and min(q['z1'], 6.98)-max(q['z0'], 6.69) > .02]
    peak = {}
    for j in range(1440):
        phi = j/4; th, d = pose(phi); l = rotate(lever, th, origin=A); s = rotate(spring, d, origin=root)
        def note(k, a): peak[k] = max(peak.get(k, 0.), a)
        note('lever62/cam', l.intersection(rotate(cam, phi, origin=W)).area); note('lever62/spring64', l.intersection(s).area)
        for n, i, g, z0, z1, p in others:
            if n == 'clamp_chrono': g = rotate(g, phi, origin=W)
            for name, x in (('lever62', l), ('spring64', s.difference(Point(root).buffer(.6*clamp_place.S, 32)) if n == 'clamp_split' else s)):     # the blade's root sits in its boss there (seat r .6)
                if not (name == 'lever62' and n == 'clamp_split' and i == 8) and x.intersects(g): note(f'{name}/{n}[{i}]', x.intersection(g).area)   # split[8] = the lever's own pivot stud
    print('lever deg', min(lv), max(lv), 'spring deg', min(sp), max(sp))
    for k, a in sorted(peak.items()): print(' peak', k, round(a, 5), 'mm2')
    bad = {k: a for k, a in peak.items() if a > .03}; print('RESULT', 'FAIL' if bad else 'PASS'); sys.exit(bool(bad))
