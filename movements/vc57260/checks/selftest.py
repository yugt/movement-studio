"""Breaks copies on purpose; every fault must be reported, the untouched copy must pass."""
import json, re, shutil, subprocess, sys, tempfile
from pathlib import Path
here = Path(__file__).resolve().parent; root = here.parent; tmp = Path(tempfile.mkdtemp(prefix='audit_')); good = True
def site(name, a=None, b=None, drop=None):
    """a copy of web/ with one fault, or a packed model with one part missing"""
    d = tmp/name; shutil.copytree(root/'web', d/'web'); shutil.copy(root/'package.json', d); (d/'data').mkdir(); f = d/'web/motion.js'; t = f.read_text()
    if a: assert t.count(a) == 1, (name, t.count(a)); f.write_text(t.replace(a, b))
    j = json.loads((root/'public/data/watch.json').read_text())
    if drop: j['inst'] = [p for p in j['inst'] if p['id'] != drop]
    (d/'data/watch.json').write_text(json.dumps(j)); return ['--site', str(d), '--web', str(d/'web')]
def source(name, file, a, b):
    d = tmp/name
    shutil.copy(root/'params.json', tmp)
    shutil.copytree(root/'blender', d, ignore=shutil.ignore_patterns('__pycache__', 'out', '*.blend', '*.png')); f = d/file; t = f.read_text(); assert t.count(a) >= 1, (name, a); f.write_text(t.replace(a, b, 1)); return ['--src', str(d)]
def run(name, extra, code, needle=''):
    global good; r = subprocess.run([sys.executable, '-B', str(here/'audit.py'), *extra], capture_output=True, text=True); ok = r.returncode == code and needle in r.stdout; good &= ok
    print('ok  ' if ok else 'MISS', name, '| exit', r.returncode, '|', next((l for l in r.stdout.splitlines() if needle and needle in l), (r.stdout+r.stderr).strip().splitlines()[-1])[:150])
try:
    run('untouched copy', site('same'), 0)
    run('minute hand 5 % slow', site('minute', 'hand_minute: day / 10,', 'hand_minute: day / 10.5,'), 1, 'hand_minute')
    run('flyback hand with a shorter sweep', site('chrono', 'CHRONO.zero - CHRONO.sweep * s / 60', 'CHRONO.zero - 130 * s / 60'), 1, 'hand_chrono')
    run('flyback hand a degree off its scale', site('offset', 'hand_split: 360 - CHRONO.zero', 'hand_split: 361 - CHRONO.zero'), 1, 'scale: hand_split')
    run('second time zone minute hand on local time', site('zone', 'hand_back_right_long: zone / 10', 'hand_back_right_long: day / 10'), 1, 'hand_back_right_long in Asia/Kolkata')
    run('sunset hand an hour off its fan', site('fan', "fan('r', 'inner', o.set)", "fan('r', 'inner', o.set + 1)"), 1, 'scale: hand_back_fan_r2')
    run('annual drive ignores leap days', site('annual', '/ yearDays;', '/ 365;'), 1, 'hand_back_sun midnight step')
    run('sky disc loses its daily rotation', site('sky', 'sky_disc: -30 - day / 240 - annual', 'sky_disc: -30 - annual'), 1, 'sky_disc midnight step')
    run('date hand one day off', site('date', '173 * (d.getDate() - 1) / 30', '173 * d.getDate() / 30'), 1, 'date off scale')
    run('week number one too high', site('week', '/ 6048e5) + 1 }', '/ 6048e5) + 2 }'), 1, 'week 53')
    run('weekday hand missing', site('drop', drop='hand_back_day'), 1, 'hand_back_day')
    run('arbor no longer follows its hand', site('shaft', 'h = SHAFT[p.id] ?? p.id', 'h = p.id'), 1, 'drive_back_star')
    run('untouched model copy', source('model', 'A_movement/module.py', 'rim=.82', 'rim=.82'), 0)
    run('chronograph scale printed askew', source('askew', 'E_case/dials.py', "F1.tick(O, r0, SCALE_R['end'], a, w)", "F1.tick(O, r0, SCALE_R['end'], a+.5, w)"), 1, 'scale: hand_chrono')
    run('one wheel with one tooth too many', source('teeth', 'A_movement/module.py', 'p.gear(n, m, z0, z1, spokes, mat, xy=xy, rim=.82', "p.gear(n+(p.id == 'third_wheel'), m, z0, z1, spokes, mat, xy=xy, rim=.82"), 1, 'gears:')
finally: shutil.rmtree(tmp)
r = subprocess.run([sys.executable, '-B', str(here/'landmarks.py'), '--selftest'], capture_output=True, text=True); ok = r.returncode == 0; good &= ok; print('ok  ' if ok else 'MISS', 'dial landmarks: planted faults |', ' / '.join(r.stdout.strip().splitlines()))
r = subprocess.run([sys.executable, '-B', str(root/'blender/checks/linkage.py'), '--selftest'], capture_output=True, text=True); ok = r.returncode == 0; good &= ok; print('ok  ' if ok else 'MISS', 'control linkages: planted faults |', ' / '.join(l for l in r.stdout.splitlines() if l.startswith(('ok ', 'MISS'))))
subprocess.run([sys.executable, '-B', str(here/'audit.py')], stdout=subprocess.DEVNULL)      # leave the tables of the real state behind
print('ALL CAUGHT' if good else 'SOME MISSED'); sys.exit(not good)
