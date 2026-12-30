"""what the overlapping pieces of cad/check.py are.  python -B cad/explain.py [n]"""
import json, sys
import solids as S
M, P = S.load(); J = json.loads((S.ROOT/'build/clearance.json').read_text()); L = {}
def pc(k):
    if k not in L: L[k] = [(n, q, s) for n, q in enumerate(P[k].prims+P[k].revs) if (s := S.solid(q))]
    return L[k]
def say(k, i): n, q, s = pc(k)[i]; g = {t['prim'] for t in P[k].teeth if 'prim' in t}; b = [round(v, 2) for v in s.box]; return f"{k}#{n} {q['k']}/{q['mat']}{' TEETH' if n in g or len(q.get('ext', ())) > 150 else ''} n{len(q.get('ext', q.get('prof', ())))} x{b[0]}..{b[3]} y{b[1]}..{b[4]} z{b[2]}..{b[5]}"
bad = sorted((r for r in J['pairs'] if r['volume'] > 1e-4 and r['cls'] != 'seat'), key=lambda r: -r['volume'])
for r in bad[:int(sys.argv[1]) if len(sys.argv) > 1 else 99]: i, j = r['at'][1][:2]; print(f"{r['volume']:.4f} {r['cls']}{' declared' if r['declared'] else ''}\n    {say(r['a'], i)}\n    {say(r['b'], j)}")
