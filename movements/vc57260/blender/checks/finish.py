"""Surface finish rules. FAIL: stripe pitch 3.00 +/- .15 mm and no seam grooves (tiled bridges), main_plate not cut into vertical strips, no 'ink' fake slots/holes in the movement,
rack and gear 2*bevel <= .7 * tooth tip (bevel measured on the generated mesh), case_band splice step <= .005 mm. REVIEW: printed ink on a dial-like scale, sharp teeth, bevel/thickness."""
import math, statistics, sys
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from common import *
import kit
import numpy as np

def width(q): return max(v[0] for v in q['ext'])-min(v[0] for v in q['ext'])

def inside(pt, ring):
    x, y = pt; n = False
    for (a, b), (c, d) in zip(ring, ring[1:]+ring[:1]):
        if (b > y) != (d > y) and x < a+(y-b)*(c-a)/(d-b): n = not n
    return n

def stripes(mods):
    found = []
    A = mods['A'].parts if 'A' in mods else {}
    for pid in ('barrel_bridge', 'centre_bridge', 'lower_bridge', 'main_plate'):
        if pid not in A: continue
        body = [q for q in A[pid].prims if q['k'] == 'prism' and q['mat'] in ('plate', 'cock', 'perlage') and q['z1']-q['z0'] >= (1. if pid == 'main_plate' else .8)]
        if len(body) < 5:
            if pid != 'main_plate': found.append(R(f'finish A:{pid}: not tiled; the 3.00 mm stripe pitch lives in the material, check it by eye'))
            continue
        w, bev = statistics.median(map(width, body)), max(q['bev'] for q in body)
        if pid == 'main_plate':
            found.append(F(f'finish A:main_plate: cut into {len(body)} vertical strips ({w:.2f} mm wide, bevel {bev:.2f}); it must be one perlage plate')); continue
        if not 2.85 <= w <= 3.15: found.append(F(f'finish A:{pid}: stripe pitch {w:.2f} mm, need 3.00 +/- .15'))
        if bev > .01: found.append(F(f'finish A:{pid}: {len(body)} separate strips with bevel {bev:.3f} mm make {2*bev:.2f} mm grooves (limit .01)'))
    return found

def ink(mods):
    found = []
    for k, M in sorted(mods.items()):
        if k == 'E': continue
        for p in M.parts.values():
            marks = [q for q in p.prims if q['mat'] == 'ink' and q['k'] == 'prism']
            if not marks: continue
            scale = [q for q in p.prims if q['k'] == 'prism' and q['mat'] in ('silver', 'dial')]
            def printed(q):
                c = tuple(sum(v[i] for v in q['ext'])/len(q['ext']) for i in (0, 1))
                return any(inside(c, s['ext']) and not any(inside(c, h) for h in s['holes']) for s in scale)
            fake = [q for q in marks if not printed(q)]
            if fake: found.append(F(f'finish {k}:{p.id}: {len(fake)} matte "ink" prisms posing as slots or drilled holes in metal'))
            if len(marks) > len(fake): found.append(R(f'finish {k}:{p.id}: {len(marks)-len(fake)} "ink" marks on a silver/dial scale, taken as printed ticks'))
    return found

def measured_bevel(q):
    """how far the cap outline of the generated mesh sits inside the design outline (whatever preview.mesh_of does to q['bev'])"""
    import bpy, preview as V
    me = V.mesh_of(q); co = np.empty(3*len(me.vertices)); me.vertices.foreach_get('co', co); bpy.data.meshes.remove(me); co = co.reshape(-1, 3)
    cap = co[co[:, 2] > co[:, 2].max()-1e-5, :2]
    seg = [(a, b) for r in [q['ext'], *q['holes']] for a, b in zip(r, r[1:]+r[:1])]
    a = np.array([s[0] for s in seg], float); d = np.array([s[1] for s in seg], float)-a; L = np.maximum((d*d).sum(1), 1e-12)
    dist = [np.hypot(*(a+np.clip(((v-a)*d).sum(1)/L, 0, 1)[:, None]*d-v).T).min() for v in cap[::max(1, len(cap)//400)]]
    return float(np.median(dist))

def tip_width(q, t):
    """narrowest flat on the tooth tips of a gear prism; None for pointed teeth"""
    c = t['xy'] if 'xy' in t else (0, 0); rp = t['m']*t['teeth']/2
    ring = max(q['holes'], key=len) if t['internal'] else q['ext']
    r = [math.dist(v, c) for v in ring]; tip = min(r) if t['internal'] else max(r)
    w = [math.dist(ring[i], ring[i-1]) for i in range(len(ring)) if abs(r[i]-tip) < 1e-3 and abs(r[i-1]-tip) < 1e-3]
    return min(w) if w else None

def rack_tip(ext):
    if len(ext) < 100: return None
    short = sorted(l for l in (math.dist(a, b) for a, b in zip(ext, ext[1:]+ext[:1])) if .03 < l < .15)
    return short[len(short)//4] if len(short) >= 10 else None

def teeth_pinch(mods, bevel):
    found = []
    for k, M in sorted(mods.items()):
        for p in M.parts.values():
            zc = p.ball[1] if getattr(p, 'ball', None) else 0
            worst = None; sharp = 0
            for i, q in enumerate(p.prims):
                if q['k'] != 'prism': continue
                t = next((t for t in p.teeth for dz in (0, zc) if abs(q['z0']+dz-t['z0']) < .015 and abs(q['z1']+dz-t['z1']) < .015 and max(len(q['ext']), *map(len, q['holes']), 0) >= 3*t['teeth']), None)
                if t:
                    tip = tip_width(q, t)
                    if tip is None: sharp += 1; continue
                elif p.id.startswith('rack_') and not any(x in p.id for x in ('hook', 'gear', 'arbor', 'spring')) and q['z1']-q['z0'] >= .3:
                    tip = rack_tip(q['ext'])
                    if tip is None: continue
                else: continue
                b = bevel(q)
                if 2*b > .7*tip+1e-4 and (not worst or 2*b/tip > worst[0]): worst = (2*b/tip, i, b, tip)
            if worst: found.append(F(f'finish {k}:{p.id}[{worst[1]}]: teeth pinched, 2*bevel {2*worst[2]:.3f} mm > .7 x tip {worst[3]:.3f} mm'))
            if sharp: found.append(R(f'finish {k}:{p.id}: {sharp} pointed-tooth prisms (ratchet), tip rule not applicable'))
    return found

def band(mods):
    found = []
    if 'E' not in mods or 'case_band' not in mods['E'].parts: return found
    cb = mods['E'].parts['case_band']
    lathes = [q for q in cb.prims if q['k'] == 'lathe']
    for pr in (q for q in cb.prims if q['k'] == 'prism'):
        r = max(math.hypot(x, y) for x, y in pr['ext'])
        for z in (pr['z0'], pr['z1']):
            steps = [abs(u-r) for q in lathes for u, v in q['prof'] if u > 47 and abs(v-z) < .05]
            if steps and min(steps) > .005: found.append(F(f'finish E:case_band: splice at z={z:.2f} has a radial step {min(steps):.3f} mm (limit .005)'))
    return found

def proportions(mods):
    found = []
    for k, M in sorted(mods.items()):
        for p in M.parts.values():
            if k == 'E' or p.teeth or any(t in p.id for t in ('screw', 'post', 'pillar', 'arbor', 'stub', 'ratchet')): continue
            for q in p.prims:
                if q['k'] != 'prism' or q['mat'] in ('ruby', 'ink', 'dial', 'glass'): continue
                h = q['z1']-q['z0']; b = min(q['bev'], .4*h); xs, ys = zip(*q['ext'])
                need = .20 if h > 3 else .08 if h >= .8 else .05
                if h >= .4 and max(max(xs)-min(xs), max(ys)-min(ys)) >= 4 and (b < need or h <= 3 and b/h < .08):
                    found.append(R(f'finish {k}:{p.id}: thin anglage, bevel {b:.3f} on thickness {h:.2f} mm')); break
    return found

def audit():
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mods = modules()
    return stripes(mods)+ink(mods)+teeth_pinch(mods, measured_bevel)+band(mods)+proportions(mods)

def selftest():
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True)
    ok, bad = kit.Module('A'), kit.Module('A')
    ok.part('main_plate', '', 'photo').prism(kit.circ(0, 0, 36, 64), -2, 0, (), 'perlage', .12)
    ok.part('barrel_bridge', '', 'photo').prism(kit.rect(0, 12, 40, 16), -12, -11, (), 'cock', .15)
    for i in range(8): bad.part(f'p{i}', '', 'photo')
    for pid, z0, w in (('main_plate', -2, 3.4), ('barrel_bridge', -12, 2.7)):
        p = bad.part(pid, '', 'photo')
        for i in range(6): p.prism(kit.rect(i*w, 0, w, 14), z0, z0+1.2, (), 'plate', .09)
    bad.part('post', '', 'inferred').prism(kit.rect(0, 28, 1.9, .26, 35), 1.2, 1.4, (), 'ink', .02)
    assert not [x for x in stripes({'A': ok})+ink({'A': ok}) if x[0] == 'FAIL']
    assert len(stripes({'A': bad})+ink({'A': bad})) == 4
    g = kit.Module('C'); g.part('fine', '', 'photo', (0, 0)).gear(40, .1, 0, .6); g.part('coarse', '', 'photo', (0, 0)).gear(40, .4, 0, .6)
    got = teeth_pinch({'C': g}, measured_bevel)
    assert abs(measured_bevel(g.parts['coarse'].prims[0])-.025) < .006, measured_bevel(g.parts['coarse'].prims[0])
    assert [x for x in got if ':fine[' in x[1]] and not [x for x in got if ':coarse[' in x[1]], got
    e = kit.Module('E'); c = e.part('case_band', '', 'photo'); c.lathe([(46.8, -14), (49, .2), (46.8, .2)]); c.prism(kit.circ(0, 0, 48.98, 64), .2, 2.8, [kit.circ(0, 0, 46.8, 64)], 'polish', 0)
    assert len(band({'E': e})) == 1

if __name__ == '__main__': main(audit, selftest)
