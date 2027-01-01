"""Shared vocabulary. A module file builds parts with these calls only; Blender (preview.py) and the checker (check.py) both read them.
    from kit import *;  M = Module('A');  p = M.part('barrel_small', '小发条盒', 'photo', axis=B(-10,12), rate=.02);  p.gear(teeth=60, m=.3, z0=-13.9, z1=-12.7)
evidence: photo | patent | inferred.  Every solid needs z0 < z1. Materials: steel polish spring gold plate cock perlage ruby blue dial ink glass silver"""
import math
from contract import *
pi = math.pi
def circ(x, y, r, n=72, a0=0., a1=360.):
    a0, a1 = math.radians(a0), math.radians(a1); full = abs(a1-a0) > 6.28; d = n if full else n-1
    return [(x+r*math.cos(a0+(a1-a0)*i/d), y+r*math.sin(a0+(a1-a0)*i/d)) for i in range(n)]
def rect(cx, cy, w, h, deg=0.): a = math.radians(deg); return [(cx+x*math.cos(a)-y*math.sin(a), cy+x*math.sin(a)+y*math.cos(a)) for x, y in ((-w/2,-h/2),(w/2,-h/2),(w/2,h/2),(-w/2,h/2))]
def smooth(pts, n=8, closed=True):
    """Catmull-Rom through pts; a third element 'c' keeps a corner sharp."""
    P = [p[:2] for p in pts]; c = [len(p) > 2 for p in pts]; N = len(P); out = []
    for i in range(N if closed else N-1):
        a, b = P[i], P[(i+1) % N]; p0 = P[i-1] if closed or i else a; p3 = P[(i+2) % N] if closed or i+2 < N else b
        m0 = [b[k]-a[k] if c[i] else (b[k]-p0[k])/2 for k in (0,1)]; m1 = [b[k]-a[k] if c[(i+1) % N] else (p3[k]-a[k])/2 for k in (0,1)]
        for j in range(n): t = j/n; out.append(tuple((2*t**3-3*t*t+1)*a[k]+(t**3-2*t*t+t)*m0[k]+(-2*t**3+3*t*t)*b[k]+(t**3-t*t)*m1[k] for k in (0,1)))
    return out if closed else out+[tuple(P[-1])]
class Part:
    def __init__(s, id, zh, src, axis=None, rate=0., group=None): s.id, s.zh, s.src, s.axis, s.rate, s.prims, s.teeth, s.group = id, zh, src, axis, rate, [], [], group; s.revs = []; assert src in ('photo','patent','inferred')
    def prism(s, pts, z0, z1, holes=(), mat='steel', bev=.05): assert z0 < z1, (s.id, z0, z1); s.prims.append(dict(k='prism', ext=[tuple(p[:2]) for p in pts], holes=[[tuple(p[:2]) for p in h] for h in holes], z0=z0, z1=z1, mat=mat, bev=bev)); return s
    def disc(s, xy, r, z0, z1, hole=0, mat='steel', bev=.05): return s.prism(circ(*xy, r, 96 if r > 6 else 40), z0, z1, [circ(*xy, hole, 96 if hole > 6 else 32)] if hole else [], mat, bev)
    def ring(s, xy, r0, r1, z0, z1, mat='steel', bev=.05): return s.disc(xy, r1, z0, z1, r0, mat, bev)
    def sector(s, xy, r0, r1, a0, a1, z0, z1, mat='steel', bev=.05): return s.prism(circ(*xy, r1, 48, a0, a1)+circ(*xy, r0, 48, a0, a1)[::-1], z0, z1, (), mat, bev)
    def gear(s, teeth, m, z0, z1, spokes=5, mat='gold', hub=.22, rim=.80, bore=0., internal=False, xy=None, phase=0., ratchet=False):
        """pitch radius = m*teeth/2, tip + .9 m, root - 1.1 m. phase in tooth pitches."""
        xy = xy or s.axis; rp = m*teeth/2; ra, rf = rp+.9*m, rp-1.1*m; pt = 2*pi/teeth; q = lambda r, a: (xy[0]+r*math.cos(a), xy[1]+r*math.sin(a)); ext = []
        prof = ((-.5,rf),(-.29,rf),(-.245,rp),(-.10,ra),(.10,ra),(.245,rp),(.29,rf)) if not ratchet else ((-.5,rf),(.42,ra),(.48,rf))
        for i in range(teeth): ext += [q(r, (i+f+phase)*pt) for f, r in prof]
        H = []
        if internal: s.prism(circ(*xy, rp+2.6*m, 96), z0, z1, [ext], mat, .02); s.teeth.append(dict(xy=xy, teeth=teeth, m=m, z0=z0, z1=z1, internal=True)); return s
        if spokes:
            w = .085*rp+.1
            for k in range(spokes): t0, t1 = 360*k/spokes, 360*(k+1)/spokes; ro, ri = rf*rim, max(rf*hub, .55); g = lambda r: math.degrees(math.asin(min(.9, w/2/r))); H.append(circ(*xy, ro, 16, t0+g(ro), t1-g(ro))+circ(*xy, ri, 8, t0+g(ri), t1-g(ri))[::-1])
        elif bore: H = [circ(*xy, bore, 32)]
        s.teeth.append(dict(xy=xy, teeth=teeth, m=m, z0=z0, z1=z1, internal=False)); return s.prism(ext, z0, z1, H, mat, .025)
    def arbor(s, z0, z1, r=.35, xy=None, mat='polish'): return s.disc(xy or s.axis, r, z0, z1, 0, mat, .03)
    def screw(s, xy, z, r=.9, up=1, deg=35, depth=.8):
        """slotted screw head seated at z; up=1 faces the front, -1 the back"""
        h = r*.42; a, b = sorted((z, z+up*h*.5)); s.disc(xy, r, a, b, 0, 'polish', .03); a, b = sorted((z+up*h*.5, z+up*h)); w = r*.13
        d = math.radians(deg); t = math.degrees(math.asin(w/r)); [s.prism(circ(*xy, r, 24, deg+t+o, deg+180-t+o), a, b, (), 'polish', .03) for o in (0, 180)]
        a, b = sorted((z, z-up*depth)); return s.disc(xy, r*.5, a, b, 0, 'steel', .02)
    def jewel(s, xy, z, r=.75, up=1): a, b = sorted((z-up*.06, z+up*.05)); s.ring(xy, r*.28, r, a, b, 'ruby', .03); return s.ring(xy, r, r*1.3, a, b, 'gold', .01)
    def tube(s, pts, r, mat='steel', closed=False): s.prims.append(dict(k='tube', pts=[tuple(p) for p in pts], r=r, mat=mat, closed=closed)); return s
    def lathe(s, prof, xy=(0,0), mat='steel', a=96, axis='z', flute=None):
        """closed profile [(r, z), ...] revolved about the vertical axis through xy; corners of the profile stay sharp, so add your own chamfers.
        axis='y': profile is [(r, y), ...] about the y axis through (x, z) = xy. check.py cannot read that, so such a body is mesh only (s.revs) and the
        caller gives the checker proxy solids (flagged proxy=True, not meshed) covering the same space."""
        q = dict(k='lathe', prof=[tuple(p) for p in prof], xy=tuple(xy) if axis == 'z' else (0, 0), mat=mat, n=a)
        if flute: q['flute'] = flute
        if axis == 'z': s.prims.append(q)
        else: q.update(axis=axis, at_xz=tuple(xy)); s.revs.append(q)
        return s
    def bore(s, deg, r, z=0., r0=44., r1=52.):
        """a round hole of radius r, radial at angle deg and height z, through every solid the part has so far"""
        for q in s.prims+s.revs: q['bore'] = q.get('bore', [])+[(deg, z, r, r0, r1)]
        return s
    def text(s, txt, xy, size, z0, z1, deg=0., mat='ink', font='sans', mirror=False): s.prims.append(dict(k='text', s=txt, xy=tuple(xy), size=size, z0=z0, z1=z1, deg=deg, mat=mat, font=font, mirror=mirror)); return s
def lift(frac, amax):
    """how far (deg) a click has risen when its ratchet has gone `frac` of a tooth the free way from rest: up the back of the tooth, then it drops"""
    frac %= 1.
    return amax*min(1., frac/.86) if frac < .93 else 0.

class Module:
    def __init__(s, key): s.key, s.parts, s.meshes, s.touch, s.ground = key, {}, [], set(), []
    def part(s, id, zh, src, axis=None, rate=0., group=None): assert id not in s.parts, id; p = s.parts[id] = Part(id, zh, src, axis, rate, group); return p
    def mesh(s, a, b, ia=-1, ib=-1): s.meshes.append((a, b, ia, ib))      # declares that gear ia of part a drives gear ib of part b
    def fits(s, a, b): s.touch.add(frozenset((a, b)))                      # declares an intended seat (pivot in bridge, screw in plate, ...)
