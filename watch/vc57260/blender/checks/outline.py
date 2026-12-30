"""Every outline must be simple, and every hole inside it and clear of the other holes; otherwise the mesh is torn and the solid invalid."""
import sys, runpy, glob, os
from shapely.geometry import Polygon
H = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); sys.path[:0] = [H, H+'/T_tourbillon']
def faults(q):
    e = Polygon(q['ext']); L = [Polygon(h) for h in q['holes']]
    if not e.is_valid: yield 'outline crosses itself'
    for i, h in enumerate(L):
        c = tuple(round(v, 2) for v in h.centroid.coords[0])
        if not h.is_valid: yield f'hole at {c} crosses itself'
        elif not e.is_valid or not e.contains(h): yield f'hole at {c} is not inside'
        yield from (f'hole at {c} meets another' for g in L[:i] if g.is_valid and h.is_valid and h.intersects(g))
if __name__ == '__main__':
    sq = lambda x, y, r: [(x-r, y-r), (x+r, y-r), (x+r, y+r), (x-r, y+r)]; assert [len(list(faults(dict(ext=sq(0, 0, 5), holes=h)))) for h in ([sq(0, 0, 1)], [sq(5, 0, 1)], [sq(0, 0, 1), sq(.5, 0, 1)])] == [0, 1, 1]
    bad = [f'{f[len(H)+1]}:{p.id} {n}: {w}' for f in sorted(glob.glob(H+'/*/module.py')) for p in runpy.run_path(f)['M'].parts.values() for n, q in enumerate(p.prims+p.revs) if q['k'] == 'prism' and not q.get('proxy') for w in faults(q)]
    print('\n'.join(bad[:20])); print('RESULT', f'FAIL ({len(bad)})' if bad else 'PASS'); sys.exit(bool(bad))
