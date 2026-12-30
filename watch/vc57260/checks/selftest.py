"""Breaks copies on purpose; every fault must be reported, the untouched copy must pass."""
import json, re, shutil, subprocess, sys, tempfile
from pathlib import Path
here = Path(__file__).resolve().parent; root = here.parent; tmp = Path(tempfile.mkdtemp(prefix='audit_')); good = True
def site(name, a=None, b=None, drop=None):
    d = tmp/name; (d/'data').mkdir(parents=True); t = (root/'build/site/motion.js').read_text()
    if a: assert t.count(a) == 1, (name, t.count(a)); t = t.replace(a, b)
    (d/'motion.js').write_text(t); j = json.loads((root/'build/site/data/watch.json').read_text())
    if drop: j['inst'] = [p for p in j['inst'] if p['id'] != drop]
    (d/'data/watch.json').write_text(json.dumps(j)); return ['--site', str(d)]
def source(name, file, a, b):
    d = tmp/name
    shutil.copytree(root/'blender', d, ignore=shutil.ignore_patterns('__pycache__', 'out', '*.blend', '*.png')); f = d/file; t = f.read_text(); assert t.count(a) >= 1, (name, a); f.write_text(t.replace(a, b, 1)); return ['--src', str(d)]
def run(name, extra, code, needle=''):
    global good; r = subprocess.run([sys.executable, '-B', str(here/'audit.py'), *extra], capture_output=True, text=True); ok = r.returncode == code and needle in r.stdout; good &= ok
    print('ok  ' if ok else 'MISS', name, '| exit', r.returncode, '|', next((l for l in r.stdout.splitlines() if needle and needle in l), (r.stdout+r.stderr).strip().splitlines()[-1])[:150])
try:
    run('untouched copy', site('same'), 0)
    run('minute hand 5 % slow', site('minute', 'hand_minute: day / 10,', 'hand_minute: day / 10.5,'), 1, 'hand_minute')
    run('known exception changed again', site('chrono', '158 - 136 * s / 60', '158 - 130 * s / 60'), 1, 'hand_chrono')
    run('date hand one day off', site('date', '173 * (d.getDate() - 1) / 30', '173 * d.getDate() / 30'), 1, 'date off scale')
    run('week number one too high', site('week', '/ 6048e5) + 1 }', '/ 6048e5) + 2 }'), 1, 'week 53')
    run('weekday hand missing', site('drop', drop='hand_back_day'), 2, 'hand_back_day is gone')
    run('untouched model copy', source('model', 'A_movement/module.py', 'rim=.82', 'rim=.82'), 0)
    run('one wheel with one tooth too many', source('teeth', 'A_movement/module.py', 'p.gear(n, m, z0, z1, spokes, mat, xy=xy, rim=.82', "p.gear(n+(p.id == 'third_wheel'), m, z0, z1, spokes, mat, xy=xy, rim=.82"), 1, 'gears:')
finally: shutil.rmtree(tmp)
subprocess.run([sys.executable, '-B', str(here/'audit.py')], stdout=subprocess.DEVNULL)      # leave the tables of the real state behind
print('ALL CAUGHT' if good else 'SOME MISSED'); sys.exit(not good)
