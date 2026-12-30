"""Do meshed gears really turn without cutting each other? toothcheck.py [folder ...]: rotates each declared pair through one tooth, prints the worst outline overlap (mm^2) and, if bad, the phase that would clear it.
Also the one pair that meshes across modules: A:drive_wheel (40 teeth) -> T:cage_outer (68 teeth)."""
import sys, math, types; import check as CK, contract as C
from shapely.geometry import Polygon
from shapely.affinity import rotate
def face(p, i):
    t = p.teeth[i]; c = [Polygon(q['ext'], q['holes']).buffer(0) for q in p.prims if q['k'] == 'prism' and abs(q['z0']-t['z0']) < .011 and abs(q['z1']-t['z1']) < .011]; ra = t['m']*t['teeth']/2
    c = [g for g in c if g.contains(Polygon([(t['xy'][0]+.93*ra*math.cos(a), t['xy'][1]+.93*ra*math.sin(a)) for a in [k*.1 for k in range(63)]]).exterior.interpolate(.1)) or len(g.exterior.coords) > 5*t['teeth']]
    return max(c, key=lambda g: len(g.exterior.coords)) if c else None
def test(p, q, ia, ib, ph=0., n=12):
    g, h = face(p, ia), face(q, ib)
    if g is None or h is None: return None
    a, b = p.teeth[ia], q.teeth[ib]; pitch = 360/a['teeth']; k = -a['teeth']/b['teeth']*(-1 if a['internal'] or b['internal'] else 1); h = rotate(h, ph*360/b['teeth'], origin=b['xy'])
    return max(rotate(g, pitch*i/n, origin=a['xy']).intersection(rotate(h, k*pitch*i/n, origin=b['xy'])).area for i in range(n))
def placed(p):
    """a chain part's plain prisms in watch coordinates (its prims are local to the pivot of its one joint, preview.pose)"""
    (x, y, z), _, a0, _ = p.chain[0]; c, s = math.cos(math.radians(a0)), math.sin(math.radians(a0)); mv = lambda v: (x+v[0]*c-v[1]*s, y+v[0]*s+v[1]*c)
    o = [dict(q, ext=[mv(v) for v in q['ext']], holes=[[mv(v) for v in h] for h in q['holes']], z0=q['z0']+z, z1=q['z1']+z) for q in p.prims if q['k'] == 'prism' and not q.get('rot') and not q.get('at')]
    return types.SimpleNamespace(prims=o, teeth=p.teeth, axis=p.axis, rate=p.rate)
def drive():
    A, T = CK.load(C.FOLDER['A']), CK.load(C.FOLDER['T']); p, q = A.parts['drive_wheel'], placed(T.parts['cage_outer']); bad = []
    ia = next((i for i, t in enumerate(p.teeth) if t['teeth'] == C.DRIVE_TEETH), None); ib = next((i for i, t in enumerate(q.teeth) if t['teeth'] == C.CAGE_TEETH), None)
    if ia is None or ib is None: return ['drive or cage gear missing']
    a, b = p.teeth[ia], q.teeth[ib]; d = math.dist(a['xy'], b['xy']); want = (a['m']*a['teeth']+b['m']*b['teeth'])/2
    if abs(a['m']-b['m']) > 1e-6: bad.append(f"modules differ {a['m']} {b['m']}")
    if abs(d-want) > .04: bad.append(f'centre distance {d:.3f} should be {want:.3f}')
    if math.dist(a['xy'], p.axis) > .01 or math.dist(b['xy'], q.axis) > .01: bad.append('a gear is off its axis')
    if min(a['z1'], b['z1'])-max(a['z0'], b['z0']) < .15: bad.append('teeth are not in the same plane')
    r = -p.rate*a['teeth']/b['teeth']
    if abs(r-q.rate) > 1e-3*max(abs(r), 1e-3)+1e-7: bad.append(f'rate of cage_outer is {q.rate}, the driver turns it at {r:.6f}')
    for name, w, i in (('drive_wheel', p, ia), ('cage_outer', q, ib)):                        # outline: tip = rp + .9 m, root = rp - 1.1 m about its own axis
        g, t = face(w, i), w.teeth[i]
        if g is None: return bad+[name+' tooth outline not found']
        rr = [math.dist(v, w.axis) for v in g.exterior.coords]; rp = t['m']*t['teeth']/2
        if abs(max(rr)-rp-.9*t['m']) > .02 or abs(min(rr)-rp+1.1*t['m']) > .02: bad.append(f'{name} outline radius {min(rr):.3f}..{max(rr):.3f}, expected {rp-1.1*t["m"]:.3f}..{rp+.9*t["m"]:.3f}')
    v = test(p, q, ia, ib, n=48)
    if v > .02:
        best = min((test(p, q, ia, ib, k/16, 5), k/16) for k in range(16)); bad.append(f'teeth cut, overlap {v:.3f} | turning cage_outer by {best[1]} tooth leaves {best[0]:.3f}')
    print(f'drive mesh: m {a["m"]}/{b["m"]} centres {d:.3f} (want {want:.3f}) rates {p.rate}/{q.rate} worst tooth overlap {v:.4f} mm2')
    return bad
if __name__ == '__main__':
    bad = 0
    for n in sys.argv[1:] or list(C.FOLDER.values()):
        M = CK.load(n)
        for a, b, ia, ib in M.meshes:
            p, q = M.parts[a], M.parts[b]; v = test(p, q, ia, ib)
            if v is None: print('?', n, a, b, 'tooth outline not found'); bad += 1; continue
            if v > .02:
                best = min((test(p, q, ia, ib, k/16, 5), k/16) for k in range(16)); bad += 1; print('CUT', n, a, b, 'overlap', round(v, 3), '| turning', b, 'by', best[1], 'tooth leaves', round(best[0], 3))
        print(n, 'meshes', len(M.meshes))
    if not sys.argv[1:] or {C.FOLDER['A'], C.FOLDER['T']} & set(sys.argv[1:]):
        for e in drive(): print('DRIVE', e); bad += 1
    print('TEETH', 'PASS' if not bad else f'FAIL {bad}'); sys.exit(bool(bad))
