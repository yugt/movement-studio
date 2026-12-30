"""params.json and the solved escapement -> web/params.js, so that the page and the model cannot disagree.  python -B tools/params.py [--check]"""
import json, sys
from pathlib import Path
R = Path(__file__).resolve().parent.parent; H = json.loads((R/'params.json').read_text())['hands']; E = json.loads((R/'blender/T_tourbillon/escapement.json').read_text())
short = lambda o: json.dumps(o, separators=(',', ':'))
out = f"""// made by tools/params.py from params.json and blender/T_tourbillon/escapement.json; do not edit
export const DRAWN = {short({**{k: v['drawn'] for k, v in H.items()}, 'sky_disc': 0})};
export const BACK = new Set({short([k for k, v in H.items() if v['back']]+['sky_disc'])});
export const SHAFT = {short({s: k for k, v in H.items() for s in v['shaft']})};
export const ESC = {short({k: E[k] for k in ('PS', 'pin_r', 'lift', 'there', 'back')})};
"""
f = R/'web/params.js'
if '--check' in sys.argv: ok = f.exists() and f.read_text() == out; print('params.js', 'is up to date' if ok else 'IS OLD: run tools/params.py'); sys.exit(not ok)
f.write_text(out); print('wrote', f.name, len(out))
