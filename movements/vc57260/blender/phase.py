"""Tooth phasing. `phase.py folder ...` solves how far each gear part must be turned so meshed teeth interleave -> phases.json; apply(M) turns the parts when a module is loaded."""
import json, math, os, sys
P = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'phases.json')
def turn(p, deg):
    c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg)); x, y = p.axis; r = lambda q: (x+(q[0]-x)*c-(q[1]-y)*s, y+(q[0]-x)*s+(q[1]-y)*c, *q[2:])
    for q in p.prims:
        for k in ('ext','pts'):
            if k in q: q[k] = [r(v) for v in q[k]]
        if 'holes' in q: q['holes'] = [[r(v) for v in h] for h in q['holes']]
        if 'xy' in q: q['xy'] = r(q['xy'])
        if q['k'] == 'text': q['deg'] += deg
def apply(M):
    if os.path.exists(P):
        for i, d in json.load(open(P)).get(M.key, {}).items():
            if i in M.parts: turn(M.parts[i], d)
    return M
if __name__ == '__main__':
    import check as CK, toothcheck as T, contract as C
    D = json.load(open(P)) if os.path.exists(P) else {}
    for n in sys.argv[1:]:
        k0 = next(k for k, v in C.FOLDER.items() if v == n); D.pop(k0, None); json.dump(D, open(P, 'w'), indent=1); M = CK.load(n); out = {}; todo = list(M.meshes); done = set()
        while todo:
            e = next((m for m in todo if m[0] in done or m[1] in done), None)
            if e is None: done.add('drive_wheel' if any('drive_wheel' in m[:2] for m in todo) else todo[0][0]); continue
            todo.remove(e); a, b, ia, ib = e
            if a in done and b in done: print('loop', a, b, 'overlap', round(T.test(M.parts[a], M.parts[b], ia, ib) or 0, 3)); continue
            if b in done: a, b, ia, ib = b, a, ib, ia
            p, q = M.parts[a], M.parts[b]; done.add(b)
            if T.face(p, ia) is None or T.face(q, ib) is None: print('?', a, b); continue
            v = [(T.test(p, q, ia, ib, k/48, 6), k) for k in range(48)]; ok = [k for x, k in v if x < .003]
            if ok: k = max(ok, key=lambda k: min([min((k-j) % 48, (j-k) % 48) for x, j in v if x >= .003] or [48]))      # middle of the free window
            else: x, k = min(v); print('tight', a, b, round(x, 3))
            d = 360/q.teeth[ib]['teeth']*k/48; turn(q, d); out[b] = round(d, 4)
        D[k0] = out; json.dump(D, open(P, 'w'), indent=1); print(n, 'phased', len(out))
