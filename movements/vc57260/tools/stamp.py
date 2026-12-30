"""Fingerprint of the model: every part, solid, axis, speed and cage chain, plus the script that turns them into meshes. Comments and film code do not change it.
python -B tools/stamp.py [--check FOLDER]   --check: the page's data must come from exactly these sources"""
import hashlib, json, runpy, sys
from pathlib import Path
R = Path(__file__).resolve().parent.parent; B = R/'blender'
def tidy(o):
    if isinstance(o, dict): return {str(k): tidy(v) for k, v in o.items()}
    if isinstance(o, (list, tuple, set)): return [tidy(v) for v in o]
    if isinstance(o, (str, bool)) or o is None: return o
    return round(float(o), 4)+0.
def files(*f): return hashlib.sha256(b''.join((R/x).read_bytes() for x in f)).hexdigest()[:16]
def modules(): 
    for p in (str(B/'T_tourbillon'), str(B)): sys.path.insert(0, p) if p not in sys.path else None
    import phase
    return [phase.apply(runpy.run_path(str(f))['M']) for f in sorted(B.glob('*/module.py'))]
def model():
    D = [[m.key, [[p.id, p.src, tidy(p.axis), tidy(p.rate), tidy(getattr(p, 'chain', None)), tidy(p.prims), tidy(p.revs)] for p in m.parts.values()]] for m in modules()]
    return hashlib.sha256(json.dumps(D, sort_keys=True, ensure_ascii=False).encode()).hexdigest()[:16]
def stamp(): return dict(model=model(), mesher=files('tools/export.py', 'blender/split.py', 'blender/film_story.py', 'blender/look.py', 'blender/kit.py'))
if __name__ == '__main__':
    now = stamp(); print(json.dumps(now))
    if '--check' in sys.argv:
        S = R/sys.argv[sys.argv.index('--check')+1]; J = json.loads((S/'data/watch.json').read_text()); was = J.get('made_from', {}); bad = [k for k in now if was.get(k) != now[k]]
        if was.get('packer') != files('tools/pack.mjs', 'web/params.js'): bad.append('packer')
        if was.get('bin') != hashlib.sha256((S/'data/watch.bin').read_bytes()).hexdigest()[:16]: bad.append('watch.bin')
        print('RESULT', 'FAIL: made from other '+', '.join(bad) if bad else 'PASS: the page data come from these sources'); sys.exit(bool(bad))
