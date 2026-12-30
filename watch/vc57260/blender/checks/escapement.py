"""The escapement over whole swings, in the frame of the inner cage. FAIL: stones in the teeth, impulse pin in the lever outside its slot, lever through a banking pin, a tooth that is
never stopped, or anything inside the space the hairspring sweeps. The motion is T_tourbillon/running.py, the one the films and the page use."""
import ast, math
import numpy as np
from shapely.affinity import rotate, translate
from shapely.geometry import Point, Polygon, box
from common import *
import check as CK
import importlib.util
def side(n): s = importlib.util.spec_from_file_location('t_'+n, MOD/f'T_tourbillon/{n}.py'); m = importlib.util.module_from_spec(s); s.loader.exec_module(m); return m
DEPTH, AREA = .02, 1e-4                          # mm of common height; mm2 of common area (a hundredth of a square tenth)

def flat(p):
    o = p.chain[-1][0] if p.id != 'cage_inner' else (0, 0, 0)
    return [(translate(Polygon(q['ext'], q['holes']).buffer(0), *o[:2]), q['z0']+o[2], q['z1']+o[2], q['mat']) for q in p.prims if q['k'] == 'prism' and not q.get('rot') and not q.get('at') and not q.get('proxy')]
def turn(p, S, a): return [(rotate(g, a, origin=p.chain[-1][0][:2]), z0, z1, m) for g, z0, z1, m in S]
def common(A, B): return max((g.intersection(h).area for g, a, b, _ in A for h, c, d, _ in B if min(b, d)-max(a, c) > DEPTH), default=0.)

def audit(n=2000):
    R_, S_ = side('running'), side('spring'); m = CK.load(C.FOLDER['T']); found = []; P = {k: m.parts[k] for k in ('escape_wheel', 'pallet_fork', 'balance', 'cage_inner')}; F_ = {k: flat(p) for k, p in P.items()}
    a0 = {k: P[k].chain[-1][2] for k in ('escape_wheel', 'pallet_fork', 'balance')}; worst = {}; gap = []; near = {k: [q for q in F_[k] if q[0].distance(Point(P['pallet_fork'].chain[-1][0][:2])) < 3.4] for k in F_}
    staff = [q for q in F_['balance'] if q[1] < .72 and q[2] > .5 and q[0].distance(Point(0, 0)) < .5]
    for j in range(n):
        t = j/n*.4; pose = {k: a0[k]+R_.beat(k, t)-(60*t if k == 'escape_wheel' else 0) for k in a0}
        L = turn(P['pallet_fork'], F_['pallet_fork'], pose['pallet_fork']); W = turn(P['escape_wheel'], F_['escape_wheel'], pose['escape_wheel'])
        for name, A, B in (('stones and escape wheel', L, W), ('lever and impulse pin or staff', L, turn(P['balance'], staff, pose['balance'])), ('lever and cock or banking pins', L, near['cage_inner']), ('escape wheel and cock', W, near['cage_inner'])):
            v = common(A, B)
            if v > worst.get(name, (0,))[0]: worst[name] = (v, t)
        if abs(R_.balance(t)) > 60:              # the lever at rest: a tooth must lie on a stone
            gap.append(min(g.distance(h) for g, *_, x in L if x == 'ruby' for h, a, b, _ in W if b-a > .1 and a > .25))
    for k, (v, t) in worst.items():
        if v > AREA: found.append(F(f'escapement {k}: {v:.5f} mm2 in common at t={t:.4f} s'))
    if max(gap) > .02: found.append(F(f'escapement: locked tooth stands {max(gap):.3f} mm off the stone'))
    zs = m.parts['hairspring'].chain[-1][0][2]; Q = np.concatenate([np.array(S_.points(a, k)) for a in np.linspace(-R_.AMP, R_.AMP, 61) for k in range(S_.NS)]); Q[:, 2] += zs
    import shapely
    for k in ('escape_wheel', 'pallet_fork', 'cage_inner'):
        lo = 9.
        for g, a, b, _ in F_[k]:
            sel = Q[(Q[:, 2] > a-.4) & (Q[:, 2] < b+.4)]
            if not len(sel): continue
            d = shapely.distance(g, shapely.points(sel[:, :2])); h = np.maximum(0, np.maximum(a-sel[:, 2], sel[:, 2]-b)); lo = min(lo, float(np.hypot(d, h).min())-S_.TUBE)
        if lo < .05 and not (k == 'cage_inner' and False): found.append(F(f'escapement T:hairspring comes within {lo:.3f} mm of T:{k} (limit .05)'))
        print(f'hairspring to {k}: {lo:.3f} mm')
    print('steps per second', 2*R_.HZ, 'largest gap of a locked tooth', round(max(gap), 4), 'worst', {k: round(v[0], 6) for k, v in worst.items()})
    for f in ('film.py', 'film_strike.py', 'film_story.py'):
        if 'running' not in [a.name for x in ast.walk(ast.parse((MOD/f).read_text())) if isinstance(x, ast.Import) for a in x.names]: found.append(F(f'escapement {f} does not use T_tourbillon/running.py'))
    return found

def selftest():
    g = [(box(0, 0, 1, 1), 0, 1, 'x')]; assert common(g, [(box(1, 0, 2, 1), 0, 1, 'x')]) == 0 and common(g, [(box(.9, 0, 2, 1), 0, 1, 'x')]) > .09 and common(g, [(box(0, 0, 1, 1), .99, 2, 'x')]) == 0
    R_ = side('running'); assert abs(R_.wheel(4.)-R_.wheel(0.)-240) < 1e-6 and R_.lever(.1) < 0 < R_.lever(.3)
    assert all(R_.wheel((i+1)/5000)-R_.wheel(i/5000) > -.35 for i in range(5000))

if __name__ == '__main__': main(audit, selftest)
