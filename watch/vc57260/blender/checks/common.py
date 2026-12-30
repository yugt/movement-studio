"""Shared loading and reporting for modules/checks. A finding is (level, text): only FAIL sets the exit code, REVIEW is for a human.
Every script: `script.py [--selftest]`, last line RESULT PASS | RESULT FAIL (n). Blender ones: blender -b --factory-startup --python-exit-code 3 -P script.py -- [--selftest]"""
import sys, ctypes
from pathlib import Path
CHECKS = Path(__file__).resolve().parent; MOD = CHECKS.parent; ROOT = MOD.parent
sys.dont_write_bytecode = True
for _p in (str(MOD), str(CHECKS)):
    if _p not in sys.path: sys.path.insert(0, _p)
import contract as C

F = lambda s: ('FAIL', s)
R = lambda s: ('REVIEW', s)
args = lambda: sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else [] if 'bpy' in sys.modules else sys.argv[1:]

def load(folder):
    """the same module + phase correction as preview.build; no shapely, so it also works inside Blender"""
    import importlib.util, phase
    s = importlib.util.spec_from_file_location(folder, MOD/folder/'module.py'); m = importlib.util.module_from_spec(s); s.loader.exec_module(m)
    return phase.apply(m.M)

def modules(): return {k: load(f) for k, f in C.FOLDER.items()}
def parts(mods=None): return {k+':'+i: p for k, M in (mods or modules()).items() for i, p in M.parts.items()}

FACES = {}          # id(primitive dict) -> faces it got in the last build()

def build():
    """the whole watch in memory, exactly as the film builds it (never a stale .blend) -> {(key, id): (object, part)}"""
    import bpy, preview as V
    bpy.ops.wm.read_factory_settings(use_empty=True)
    real = V.mesh_of
    def counted(q):
        me = real(q); FACES[id(q)] = len(me.polygons); return me
    V.mesh_of = counted
    try: return V.build(list(C.FOLDER.values()), V.materials())
    finally: V.mesh_of = real

def finish(found):
    if 'bpy' in sys.modules: ctypes.CDLL(None).fflush(None)          # Blender's C output first
    for level, text in found: print(level, text)
    n = sum(level == 'FAIL' for level, _ in found)
    print(f'RESULT FAIL ({n})' if n else 'RESULT PASS', flush=True)
    sys.exit(int(bool(n)))

def main(audit, selftest):
    if '--selftest' in args():
        selftest(); print('SELFTEST PASS'); print('RESULT PASS', flush=True); sys.exit(0)
    finish(audit())
