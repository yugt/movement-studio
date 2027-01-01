"""params.json and the solved escapement -> web/params.js, so that the page and the model cannot disagree.  python -B tools/params.py [--check]"""
import json, sys
from pathlib import Path
R = Path(__file__).resolve().parent.parent; P = json.loads((R/'params.json').read_text()); H = P['hands']; E = json.loads((R/'blender/T_tourbillon/escapement.json').read_text())
K = json.loads((R/'blender/C_chrono/clamp_kin.json').read_text())
short = lambda o: json.dumps(o, separators=(',', ':'))
out = f"""// made by tools/params.py from params.json, T_tourbillon/escapement.json and C_chrono/clamp_kin.json; do not edit
export const DRAWN = {short({**{k: v['drawn'] for k, v in H.items()}, 'sky_disc': 0})};
export const BACK = new Set({short([k for k, v in H.items() if v['back']]+['sky_disc'])});
export const SHAFT = {short({s: k for k, v in H.items() for s in v['shaft']})};
export const BACK_WINDOWS = {short(P['back_dial']['windows'])};
export const FRONT_WINDOWS = {short(P['front_dial']['windows'])};
export const TOURBILLON = {short(P['back_dial']['tourbillon'])};
export const GAUGE = {short({k: P['back_dial']['gauge'][k] for k in ('minutes', 'deg_per_minute')})};
export const FANS = {short({k: v for k, v in P['back_dial']['fans'].items() if k != 'pivot'})};
export const CHRONO = {short({k: P['chrono_scale'][k] for k in ('zero', 'sweep')})};
export const ESC = {short({k: E[k] for k in ('PS', 'pin_r', 'lift', 'there', 'back')})};
// split-seconds lever and its spring on the heart cam, for every degree the cam has turned (blender/C_chrono/clamp_kin.py)
export const CAM = {short(dict(axis=[round(v, 6) for v in K['spring_root']], clamp_lever62=K['lever'], clamp_spring64=K['spring']))};
"""
f = R/'web/params.js'
if '--check' in sys.argv: ok = f.exists() and f.read_text() == out; print('params.js', 'is up to date' if ok else 'IS OLD: run tools/params.py'); sys.exit(not ok)
f.write_text(out); print('wrote', f.name, len(out))
