"""Escape wheel against pallet fork in the inner cage frame over each film's whole running time, and the hairspring's inner end against the balance.
The beat() motion law is read from the film sources themselves."""
import ast, math
from shapely.affinity import rotate, translate
from shapely.geometry import box
from common import *
import check as CK
from fits import solids

# strike_clash's narrow-body rule as well as its area rule; only constant sections (inside both bevels)
ERODE, AREA, DEPTH, HZ = .015, .03, .02, 240

def contact(g, h, d):
    if d <= DEPTH: return 0.
    o = g.intersection(h)
    return o.area if o.area > AREA or not o.buffer(-ERODE).is_empty else 0.

def helpers(path):
    """-> (beat(p, t), running seconds) of one film"""
    tree = ast.parse(path.read_text()); env = dict(math=math); run = {}
    for n in ast.walk(tree):
        if isinstance(n, ast.FunctionDef) and n.name == 'beat' or isinstance(n, ast.Assign) and ast.unparse(n.targets[0]) == 'ss':
            exec(compile(ast.Module([n], []), str(path), 'exec'), env)
    for n in tree.body:
        if isinstance(n, ast.Assign) and ast.unparse(n.targets[0]) in ('(FPS, DUR)', 'RUN'):
            exec(compile(ast.Module([n], []), str(path), 'exec'), run)
    if 'DUR' in run: return env['beat'], run['DUR']-run.get('RUN', 0)
    import json
    kin = json.loads((MOD/'B_strike/strike_kin.json').read_text())
    return env['beat'], kin['frames']/kin['fps']

def local(p):
    (x, y, z), ax, _, _ = p.chain[-1]; assert ax == 'z'
    return [(translate(g, x, y), a+z, b+z) for _, g, a, b, exact in solids(p) if exact]

def pose(p, g, t, beat):
    pivot, ax, a0, w = p.chain[-1]
    return rotate(g, a0+w*t+beat(p, t), origin=pivot[:2])

def audit():
    m = CK.load(C.FOLDER['T']); found = []
    wheel, fork, balance, spring = (m.parts[k] for k in ('escape_wheel', 'pallet_fork', 'balance', 'hairspring'))
    assert wheel.chain[:-1] == fork.chain[:-1]
    pairs = [(g, h, min(b, d)-max(a, c)) for g, a, b in local(wheel) for h, c, d in local(fork) if min(b, d)-max(a, c) > DEPTH]
    if not pairs: found.append(F('escapement T:escape_wheel / T:pallet_fork: no solids in a common plane, nothing can act on anything'))
    for movie in ('film.py', 'film_strike.py'):
        beat, seconds = helpers(MOD/movie)
        n = math.ceil(seconds*HZ); hits = []
        for j in range(n):
            t = j/HZ
            worst = max(((contact(pose(wheel, g, t, beat), pose(fork, h, t, beat), z), z) for g, h, z in pairs), default=(0., 0.))
            if worst[0]: hits.append((worst[0], t, worst[1]))
        if hits:
            A, t, d = max(hits)
            found.append(F(f'escapement {movie} T:pallet_fork jewels inside T:escape_wheel teeth: {len(hits)}/{n} samples over {seconds:.1f} s, '
                           f'peak {A:.5f} mm2 x {d:.3f} mm at running t={t:.4f} s'))
        angle = lambda p, t: p.chain[-1][-1]*t+beat(p, t)
        slip = max(abs(math.remainder(angle(balance, j/HZ)-angle(spring, j/HZ), 360)) for j in range(n))
        if slip > 1:
            if (MOD/'T_tourbillon/spring.py').exists() and 'spring' in [a.name for x in ast.walk(ast.parse((MOD/movie).read_text())) if isinstance(x, ast.Import) for a in x.names]:
                found.append(R(f'escapement {movie}: rigid T:hairspring would slip {slip:.1f} deg, but the film imports T_tourbillon/spring.py; verify the deformed inner end follows the balance'))
            else:
                found.append(F(f'escapement {movie} T:hairspring inner end does not follow T:balance: slip {slip:.2f} deg (limit 1), no deformation used by the film'))
    return found

def selftest():
    g = box(0, 0, 1, 1)
    assert contact(g, box(1, 0, 2, 1), 1) == 0
    assert contact(g, g, 0) == 0
    assert contact(g, box(.94, 0, 2, .1), 1) > 0
    for movie in ('film.py', 'film_strike.py'):
        beat, s = helpers(MOD/movie); assert s > 10

if __name__ == '__main__': main(audit, selftest)
