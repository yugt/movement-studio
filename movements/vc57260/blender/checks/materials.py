"""Physical ranges of preview.materials(). FAIL only; needs no model build."""
import sys
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from common import *
import bpy
import preview as V

METALS = ('steel', 'polish', 'spring', 'gold', 'plate', 'cock', 'perlage', 'silver', 'blue')
GRAINED = ('plate', 'cock', 'perlage', 'steel', 'gold', 'silver')
RHODIUM = ('plate', 'cock', 'perlage')
TEXTURES = {'TEX_NOISE', 'TEX_WAVE', 'TEX_VORONOI', 'TEX_IMAGE', 'TEX_MUSGRAVE', 'TEX_GRADIENT', 'TEX_BRICK', 'TEX_CHECKER', 'TEX_GABOR', 'BUMP', 'NORMAL_MAP'}

def textured(tree):
    used = {l.from_node for l in tree.links}
    return any(n.type in TEXTURES or n.type == 'GROUP' and n.node_tree and textured(n.node_tree) for n in used)

def judge(mats):
    bad = []
    for name, mat in sorted(mats.items()):
        b = next((n for n in mat.node_tree.nodes if n.type == 'BSDF_PRINCIPLED'), None) if mat.use_nodes else None
        say = lambda s: bad.append(F(f'materials {name}: {s}'))
        if not b: say('no Principled BSDF'); continue
        get = lambda k: float(b.inputs[k].default_value) if k in b.inputs else 0.
        r, g, bl = (float(v) for v in b.inputs['Base Color'].default_value[:3])
        met, rough, ior, trans, coat = (get(k) for k in ('Metallic', 'Roughness', 'IOR', 'Transmission Weight', 'Coat Weight'))
        lum = .2126*r+.7152*g+.0722*bl; tex = textured(mat.node_tree); e = 1e-6
        if name in METALS:
            if met < .95-e: say(f'Metallic {met:.2f} < .95 (a metal is a conductor)')
            if name == 'polish' and rough > .08+e: say(f'Roughness {rough:.2f} > .08 (black polish)')
            if name in RHODIUM:
                if lum < .62: say(f'linear luminance {lum:.3f} < .62 (rhodium plating)')
                if rough > .35+e: say(f'Roughness {rough:.2f} > .35')
            if name == 'gold' and (r < .85-e or not .68 <= g/max(r, e) <= .86): say(f'colour ({r:.2f},{g:.2f},{bl:.2f}), need R >= .85 and G/R in .68..86 (got {g/max(r, e):.3f})')
            if name in GRAINED and get('Anisotropic') < .35-e and not tex: say(f'no grain: Anisotropic {get("Anisotropic"):.2f} < .35 and no linked texture/bump')
        elif name in ('glass', 'ruby'):
            lo, t, rmax = (1.50, .90, .03) if name == 'glass' else (1.70, .60, .06)
            if not lo-e <= ior <= 1.80+e: say(f'IOR {ior:.2f} outside {lo:.2f}..1.80')
            if trans < t-e: say(f'Transmission {trans:.2f} < {t:.2f}')
            if rough > rmax+e: say(f'Roughness {rough:.2f} > {rmax}')
        elif name == 'dial' and met < .15-e and coat < .20-e and not (rough <= .45+e and tex):
            say(f'flat matte: Metallic {met:.2f}, Coat {coat:.2f}, Roughness {rough:.2f}, textured {tex}')
    return bad

def audit():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    return judge(V.materials())

def selftest():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    def make(name, colour=(.9, .72, .4), **kw):
        m = bpy.data.materials.new(name); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value = (*colour, 1)
        for k, v in kw.items(): b.inputs[k.replace('_', ' ')].default_value = v
        return {name: m}
    good = {**make('glass', Metallic=0, Roughness=.01, IOR=1.77, Transmission_Weight=1), **make('ruby', Metallic=0, Roughness=.03, IOR=1.77, Transmission_Weight=.85),
            **make('gold', Metallic=1, Roughness=.2, Anisotropic=.5), **make('polish', Metallic=1, Roughness=.04)}
    assert not judge(good), judge(good)
    bad = {**make('glass', Metallic=0, Roughness=.02, IOR=1.05, Transmission_Weight=1), **make('polish', Metallic=.75, Roughness=.25)}
    assert len(judge(bad)) == 3, judge(bad)

if __name__ == '__main__': main(audit, selftest)
