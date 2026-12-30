"""Module D: front calendar plate with two layers, back astronomical plate. Positions: layout.py; unions: gen_shapes.py -> shapes.json.
Real layout of these layers is not published: shapes follow ref/ab_18, ab_19 (photo), placement is inferred."""
import os, sys, json, math
from kit import *
_H = os.path.dirname(os.path.abspath(__file__))
import importlib.util
_s = importlib.util.spec_from_file_location('d_layout', _H+'/layout.py'); L = importlib.util.module_from_spec(_s); _s.loader.exec_module(L)
S = json.load(open(_H+'/shapes.json'))
M = Module('D'); pol = L.pol
T = lambda q: (round(q[0], 3), round(q[1], 3))
# ---------------------------------------------------------------- helpers
def poly(p, sh, z0, z1, mat, bev=.12, more=()): p.prism(sh['ext'], z0, z1, list(sh['holes'])+list(more), mat, bev)
def strip(line, hw, n=9):
    """tapered curved bar through the points, round ends -> outline"""
    P = smooth([tuple(q) for q in line], n, closed=False); N = len(P); left, right = [], []
    for i, q in enumerate(P):
        a, b = P[max(i-1, 0)], P[min(i+1, N-1)]; d = math.dist(a, b); nx, ny = -(b[1]-a[1])/d, (b[0]-a[0])/d
        u = i/(N-1)*(len(hw)-1); k = min(int(u), len(hw)-2); w = hw[k]+(hw[k+1]-hw[k])*(u-k)
        left.append((q[0]+nx*w, q[1]+ny*w)); right.append((q[0]-nx*w, q[1]-ny*w))
    def cap(c, a, b):                                                       # half turn from a to b, clockwise, about c
        t = math.atan2(a[1]-c[1], a[0]-c[0]); r = math.dist(a, c); return [(c[0]+r*math.cos(t-math.pi*i/8), c[1]+r*math.sin(t-math.pi*i/8)) for i in range(1, 8)]
    return left+cap(P[-1], left[-1], right[-1])+right[::-1]+cap(P[0], right[0], left[0])
def capsule(a, b, w): return strip([a, ((a[0]+b[0])/2, (a[1]+b[1])/2), b], (w, w), 6)
def stud(id, zh, q, z0, z1, r=.8, host=(), mat_r=.42, up=1):
    """shoulder screw: slotted head at z1 (towards up), stem down to z0"""
    s = M.part(id, zh, 'photo'); s.screw(q, z1, r, up, deg=(q[0]*37+q[1]*53) % 180, depth=abs(z1-z0))
    for h in host: M.fits(id, h)
    return s
def jewelring(p, q, z, ri, ro=.95, up=1):
    a, b = sorted((z-up*.05, z+up*.09)); p.ring(q, ri, ri+(ro-ri)*.62, a, b, 'ruby', .03); p.ring(q, ri+(ro-ri)*.62, ro, a, b, 'gold', .02)
def drill(p, pts, r):
    """through holes: cut every prism of the part whose outline covers the point"""
    inside = lambda g, x, y: sum((a[1] > y) != (b[1] > y) and x < a[0]+(y-a[1])*(b[0]-a[0])/(b[1]-a[1]) for a, b in zip(g, g[1:]+g[:1])) % 2
    for q in p.prims:
        for x, y in pts:
            if q['k'] == 'prism' and inside(list(q['ext']), x, y): q['holes'] = list(q['holes'])+[circ(x, y, r, 24)]
def star(c, r, n, a0, inner=.68): return [pol(c, r*(1 if i % 2 == 0 else inner), a0+180*i/n) for i in range(2*n)]
def phase_for(a, na, pha, b, nb):
    """tooth phase of the wheel at b (nb teeth) so it meshes with the wheel at a (na teeth, phase pha)"""
    th = math.atan2(b[1]-a[1], b[0]-a[0]); pa, pb = 2*math.pi/na, 2*math.pi/nb; u = (th/pa-pha) % 1
    return ((th+math.pi)/pb-(.5-u)) % 1
TEETH = {}                                                                  # key -> (part, index, xy, teeth, m, phase)
def wheel(p, key, xy, n, m, z0, z1, drv=None, mat='gold', spokes=5, hub=.24, rim=.80, bore=0.):
    ph = 0.
    if drv:
        d = TEETH[drv]; ph = phase_for(d[2], d[3], d[5], xy, n)
    elif key.endswith('!'): ph = TEETH[key[:-1]][5]
    TEETH[key.rstrip('!')] = (p, len(p.teeth), xy, n, m, ph)
    p.gear(n, m, z0, z1, spokes, mat, hub, rim, bore, xy=xy, phase=ph)
    if drv:
        d = TEETH[drv]; p.rate = -d[0].rate*d[3]/n; M.mesh(d[0].id, p.id, d[1], TEETH[key][1])
    return p
def pinion(p, key, xy, n, m, z0, z1, drv=None): return wheel(p, key, xy, n, m, z0, z1, drv, 'polish', 0, bore=0.)
# ================================================================ front plate
Z1 = 10.8
pl = M.part('plate_front', '正面历法夹板', 'photo'); poly(pl, S['plate'], 10.0, Z1, 'plate', .14)
for i, q in enumerate(D_FEET):
    a = math.degrees(math.atan2(q[1], q[0]))
    f = M.part(f'pillar_front_{i+1}', '历法夹板立柱', 'photo'); f.lathe([(0, 0), (1.0, 0), (1.15, .25), (1.15, .9), (.82, 1.1), (.82, 8.9), (1.15, 9.1), (1.15, 9.8), (.95, 10.0), (0, 10.0)], q, 'polish', 40)
    stud(f'pillar_screw_{i+1}', '立柱螺钉', q, 9.3, Z1, .95, ('plate_front', f.id))
# collar on the plate that carries the day wheel
pl.lathe([(.55, Z1-.05), (1.35, Z1-.05), (1.35, 11.1), (.95, 11.3), (.95, 13.27), (.55, 13.27)], L.HOUR, 'polish', 48)
for i, q in enumerate(S['tap']): pl.ring(q, .36, .62, Z1-.05, Z1+.04, 'polish', .02)
# ---------------------------------------------------------------- front train
P1, P2, TOP = (13.3, 13.9), (14.0, 14.6), (16.05, 16.55)
def mobile(id, zh, q, top, r=.35, rate=0., bottom=10.2, src='inferred', host='plate_front'):
    p = M.part(id, zh, src, q, rate); p.arbor(bottom, top, r); M.fits(id, host); return p
def hubcap(p, q, z, r=1.0): p.lathe([(0, z-.02), (r, z-.02), (r, z+.1), (r*.7, z+.24), (0, z+.24)], q, 'polish', 32)
m = L.MF
day = M.part('day_input', '日输入轮', 'inferred', L.HOUR, HOUR_RATE)
wheel(day, 'day', L.HOUR, 36, m, *P1, spokes=4, hub=.34); day.prims[-1]['holes'].append(circ(*L.HOUR, .52, 32)); day.ring(L.HOUR, .52, 1.3, 13.3, 14.4, 'polish', .08)
h24 = mobile('wheel_24h', '24小时轮', L.H24, 16.82)
wheel(h24, 'h24', L.H24, 72, m, *P1, drv='day', spokes=6)
pinion(h24, 'h24p', L.H24, 10, m, *P2); h24.arbor(*P2, .9)
idl = mobile('date_idler', '日历过轮', L.IDL, 16.82)
wheel(idl, 'idl', L.IDL, 36, m, *P1, drv='day', mat='steel', spokes=4)
pinion(idl, 'idlp', L.IDL, 10, m, *P2)
w62 = mobile('date_reduction_wheel', '日历减速轮', L.W62, 15.9)
wheel(w62, 'w62', L.W62, 62, m, *P2, drv='idlp', spokes=5)
pinion(w62, 'w62p', L.W62, 8, m, *P1)
def loose(id, zh, on, q, src='inferred'):
    """a wheel that rides on the arbor of a hand; on = that arbor"""
    p = M.part(id, zh, src, q); M.fits(id, on); return p
def bored(p, r=.53):
    for g in p.prims: g['holes'] = list(g['holes'])+[circ(*p.axis, r, 32)] if not any(math.dist(h[0], p.axis) < .9 for h in g['holes']) else g['holes']
dl = mobile('drive_left', '左小盘驱动轴', L.LEFT, 16.97, .5); lw = loose('left_dial_wheel', '左小盘程序轮（松套）', 'drive_left', L.LEFT)
wheel(lw, 'left', L.LEFT, 70, m, *P2, drv='h24p', spokes=6)
dr = mobile('drive_right', '右小盘驱动轴', L.RIGHT, 16.97, .5); rw = loose('right_dial_wheel', '右小盘程序轮（松套）', 'drive_right', L.RIGHT)
wheel(rw, 'right', L.RIGHT, 80, m, *P1, drv='w62p', spokes=6)
# top plane: the large spoked wheel and the small ones
pinion(lw, 'ltop', L.LEFT, 14, m, *TOP); hubcap(dl, L.LEFT, 16.59, .9); lw.ring(L.LEFT, .53, .72, P2[1], TOP[0], 'polish', .02); bored(lw)      # wheel and pinion on one sleeve
pinion(rw, 'rtop', L.RIGHT, 14, m, *TOP); rw.ring(L.RIGHT, .53, .72, P1[1], TOP[0], 'polish', .02); bored(rw)
big = mobile('great_spoked_wheel', '大辐条金轮', L.BIG, 16.6, .45, src='photo')
wheel(big, 'big', L.BIG, 90, m, *TOP, drv='rtop', spokes=6, hub=.14, rim=.87); big.ring(L.BIG, .4, 2.0, 16.5, 16.66, 'gold', .04); hubcap(big, L.BIG, 16.6, 1.15)
sl = mobile('small_wheel_left', '左钢轮', L.SL, 16.6, src='photo', bottom=14.8, host='bridge_left')
wheel(sl, 'sl', L.SL, 48, m, *TOP, drv='ltop', mat='steel', spokes=4, rim=.82); hubcap(sl, L.SL, 16.57)
wheel(h24, 'htop', L.H24, 56, m, *TOP, spokes=5, rim=.84); hubcap(h24, L.H24, 16.57, 1.2)
sh = mobile('small_wheel_upper', '左上钢轮', L.SH, 16.6, src='photo')
wheel(sh, 'sh', L.SH, 30, m, *TOP, drv='htop', mat='steel', spokes=4); hubcap(sh, L.SH, 16.57)
wheel(idl, 'itop', L.IDL, 40, m, *TOP, spokes=4); hubcap(idl, L.IDL, 16.57)
si = mobile('small_wheel_top', '右上钢轮', L.SI, 16.6, src='photo')
wheel(si, 'si', L.SI, 24, m, *TOP, drv='itop', mat='steel', spokes=4); hubcap(si, L.SI, 16.57, .8)
# ---------------------------------------------------------------- front bridges
BZ = (14.85, 15.7)
NODES = dict(bridge_24h=[(L.H24, .42, 'wheel_24h'), (L.SH, .42, 'small_wheel_upper')], bridge_date=[(L.IDL, .42, 'date_idler'), (L.W62, .42, 'date_reduction_wheel'), (L.SI, .42, 'small_wheel_top')],
             bridge_big=[(L.BIG, .47, 'great_spoked_wheel'), (L.RIGHT, .72, 'right_dial_wheel')], bridge_left=[(L.LEFT, .72, 'left_dial_wheel'), (L.SL, .42, 'small_wheel_left')])
NAMES = dict(bridge_24h='24小时轮夹板', bridge_date='日历轮系夹板', bridge_big='大轮夹板', bridge_left='左轮系夹板')
for k, sh_ in S['bridges'].items():
    b = M.part(k, NAMES[k], 'photo'); feet = S['feet'][k]; poly(b, sh_, *BZ, 'cock', .2)
    for i, q in enumerate(feet):
        b.lathe([(0, Z1), (1.0, Z1), (1.0, 11.0), (.68, 11.2), (.68, 14.65), (1.0, 14.86), (0, 14.86)], q, 'polish', 32)
        stud(f'{k}_screw_{i+1}', '夹板螺钉', tuple(q), 14.7, 15.7, .75, (k,))
    for q, r, w in NODES[k]:
        if r > .6:                                                          # the sleeve of a loose wheel passes here, not a bare arbor
            for g in b.prims:
                if g['k'] == 'prism': g['holes'] = [circ(*q, r+.03, 32) if math.dist([sum(v[0] for v in h)/len(h), sum(v[1] for v in h)/len(h)], q) < .1 and max(math.dist(v, q) for v in h) < r+.03 else h for h in g['holes']]
        jewelring(b, q, 15.7, r+.03, 1.1 if r > .6 else 1.0 if r > .45 else .9); M.fits(k, w)
# ---------------------------------------------------------------- layer 1: star wheels, jumpers, springs
SZ = dict(star_month=('十二点星轮', 'gold'), star_week=('七点星轮', 'gold'), star_leap=('十点星轮', 'steel'), star_moon=('八点星轮', 'gold'), star_year=('年份星轮', 'steel'))
for k, (c, r, n, a0) in L.STARS.items():
    zh, mat = SZ[k]; s = M.part(k, zh, 'photo', c, 0.)
    s.gear(int(r*13), 2*r*.90/int(r*13), 11.0, 11.62, 0, 'steel' if mat == 'gold' else 'gold', bore=.45, xy=c)
    s.disc(c, r*.55, 11.6, 11.68, .45, mat); s.prism(star(c, r, n, a0), 11.66, 12.42, [circ(*c, .45, 32)], mat, .14)
    s.ring(c, .45, r*.42, 12.4, 12.52, 'polish', .03)
    drill(s, [pol(c, r*.29, a0+90+180*j) for j in range(2)], .24)
    stud(k+'_screw', '星轮轴螺钉', c, Z1-.3, 12.5, min(1.15, r*.27), (k, 'plate_front'))
    d, side, Ln = L.JUMPERS[k]; phi, Pv, F, w = L.jumper(c, r, n, a0, d, side, Ln)
    out = [w(.68*r+.25, -.1), w(.68*r+.25, .1), w(r+.5, .65), w(r+.55, 1.5), w(r+.5, Ln*.6), w(r+.7, Ln-.6), w(r+.45, Ln+.5), w(r+1.3, Ln+1.05), w(r+2.05, Ln+.3), w(r+1.75, Ln-.9), w(r+1.6, Ln*.55), w(r+1.7, 1.4), w(r+1.55, .1), w(r+.7, -.75)]
    j = M.part(k+'_jumper', '定位杆', 'photo', Pv); j.prism(smooth([(x, y, 'c') if i in (0, 1) else (x, y) for i, (x, y) in enumerate(out)], 5), 11.7, 12.35, [circ(*Pv, .45, 32)], 'steel', .14)
    sense = (-(w(.68*r, 0)[1]-Pv[1])*math.cos(math.radians(phi))+(w(.68*r, 0)[0]-Pv[0])*math.sin(math.radians(phi)))
    j.swing = (0, 1.5) if sense > 0 else (-1.5, 0)
    stud(k+'_jumper_screw', '定位杆螺钉', Pv, Z1-.3, 12.37, .82, (j.id, 'plate_front'))
    sp = M.part(k+'_spring', '定位簧', 'photo')
    line = smooth([w(r+1.78, 1.2), w(r+2.5, Ln*.35), w(r+3.05, Ln*.65), F], 8, closed=False); sp.tube([(x, y, 12.0) for x, y in line], .17, 'spring')
    sp.disc(F, .95, Z1, 12.2, 0, 'steel', .1); M.fits(sp.id, j.id)
    stud(k+'_spring_screw', '簧片螺钉', F, 11.4, 12.2, .72, (sp.id,))
# programme wheel with triangular teeth
c, r = L.PROG; s = M.part('programme_wheel', '三角齿程序轮', 'photo', c, 0.)
s.gear(32, 2*r/(32+1.8), 11.7, 12.4, 5, 'gold', .28, .74, xy=c, ratchet=True); s.ring(c, .45, 1.5, 12.35, 12.55, 'polish', .08); s.disc(c, 1.7, Z1, 11.75, .45, 'steel', .1)
stud('programme_wheel_screw', '程序轮轴螺钉', c, Z1-.3, 12.55, 1.0, ('programme_wheel', 'plate_front'))
# ---------------------------------------------------------------- levers
ZH = dict(month_lever='月历杆', date_lever='日历杆', cam_lever='凸轮随动杆', top_lever_low='长弯杆', top_lever_foot='下长弯杆')
for k, (line, hw, (z0, z1), sw) in L.LEVERS.items():
    q = line[0]; v = M.part(k, ZH[k], 'photo', q); v.swing = sw
    v.prism(strip(line, hw), z0, z1, [circ(*q, .48, 32)], 'steel', .18)
    v.ring(q, .48, max(hw[0], 1.2)+.15, z0, z1+.05, 'steel', .12)
    e = smooth([tuple(x) for x in line], 6, closed=False); v.disc(e[len(e)//2], .38, z1-.03, z1+.08, 0, 'ruby', .03)
    if z0 < 13:
        stud(k+'_screw', '杠杆轴螺钉', q, Z1-.3, z1+.08, .95, (k, 'plate_front'))
    else:
        post = M.part(k+'_post', '杠杆立柱', 'photo'); post.lathe([(0, Z1), (1.1, Z1), (1.1, 11.1), (.72, 11.3), (.72, z0-.25), (1.05, z0-.02), (0, z0-.02)], q, 'polish', 32)
        stud(k+'_screw', '杠杆轴螺钉', q, z0-.6, z1+.08, .95, (k, post.id))
# rim bars, eccentrics, jewels, studs
def arcpts(r, a0, a1, n=7): return [pol((0, 0), r, a0+(a1-a0)*i/(n-1)) for i in range(n)]
for k, (a0, a1, r) in enumerate(((268, 289, 33.55), (101, 141, 33.6), (20, 37, 33.6))):
    v = M.part(f'rim_bar_{k+1}', '边缘弯条', 'photo'); v.prism(strip(arcpts(r, a0, a1), (.95, .55, .7, .55, .95)), 11.1, 11.75, [circ(*pol((0, 0), r, a), .3, 24) for a in (a0, a1)], 'steel', .18)
    for i, a in enumerate((a0, a1)):
        q = pol((0, 0), r, a); v.disc(q, .95, Z1, 11.15, .3, 'steel', .05); stud(f'rim_bar_{k+1}_screw_{i+1}', '弯条螺钉', q, Z1-.3, 11.75, .72, (v.id, 'plate_front'))
for i, q in enumerate(((-30.8, 6.6), (-3.5, -30.6), (-9.0, 13.5))):
    e = M.part(f'eccentric_{i+1}', '偏心螺钉', 'photo'); e.disc(q, 1.15, Z1, 11.7, 0, 'steel', .2); e.screw(pol(q, .28, 40+110*i), 11.7, .85, deg=60*i+20, depth=.3)
for i, q in enumerate(((2.5, -2.8), (-8.2, 1.6), (-22.5, -8.5), (13.5, 4.0), (1.5, 26.0), (-13.5, 31.0), (22.5, 26.0), (33.0, -3.0))): pl.jewel(q, Z1+.04, .85)
exec(open(_H+'/back.py').read())
# ---------------------------------------------------------------- back: equation cam, follower and long levers (rock or stand)
def blever(id, zh, line, hw, sw):
    q = line[0]; v = M.part(id, zh, 'inferred', q); v.swing = sw
    v.prism(strip(line, hw), -16.5, -16.14, [circ(*q, .38, 32)], 'steel', .12); v.ring(q, .38, hw[0]+.2, -16.52, -16.12, 'steel', .1)
    v.disc(q, .9, -16.14, -15.2, .38, 'polish', .03)
    stud(id+'_screw', '杠杆轴螺钉', q, -14.8, -16.54, .7, (id, 'plate_back'), up=-1)
blever('back_lever_left', '背面左长杆', ((-10.6, -9.6), (-13.8, -11.8), (-15.6, -15.6), (-14.2, -20.2)), (1.0, 1.1, .7, .25), (-.6, .6))
blever('back_lever_low', '背面下弯杆', ((-18.0, -26.5), (-13.0, -28.5), (-9.0, -31.6), (-2.5, -33.2), (3.0, -32.6)), (1.0, .9, .7, .55, .25), (-.5, .5))
blever('back_lever_low_right', '背面右下弯杆', ((18.0, -26.5), (13.8, -26.0), (12.4, -29.6), (7.5, -32.0)), (1.0, .85, .65, .25), (-.5, .5))
blever('back_cam_follower', '时差随动杆', ((8.6, -5.8), (10.2, -9.0), (10.8, -11.6), (12.6, -12.6)), (.95, .9, .55, .2), (-.6, .6))
EQ = (16.8, -13.0)
cam = M.part('equation_cam', '时差肾形凸轮', 'inferred', EQ, 0.)
cam.prism(smooth([pol(EQ, r, a) for r, a in ((3.9, 0), (3.6, 55), (2.6, 100), (3.3, 140), (3.8, 190), (3.4, 250), (3.7, 310))], 8), -16.5, -16.12, [circ(*EQ, .42, 32)], 'gold', .14)
cam.disc(EQ, 1.3, -16.14, -15.18, .42, 'polish', .05)
drill(cam, [pol(EQ, 2.0, a) for a in (30, 215)], .42)
stud('equation_cam_screw', '凸轮轴螺钉', EQ, -14.8, -16.54, .95, ('equation_cam', 'plate_back'), up=-1)
# ---------------------------------------------------------------- face budget: drop outline points that change nothing visible
def thin(r, tol):
    r = list(r); i = 0
    while i < len(r) and len(r) > 12:
        a, b, c = r[i-1], r[i], r[(i+1) % len(r)]; d = math.dist(a, c)
        if d < 1.6 and abs((c[0]-a[0])*(b[1]-a[1])-(c[1]-a[1])*(b[0]-a[0])) < tol*d: del r[i]
        i += 1
    return r
for p in M.parts.values():
    for q in p.prims:
        if q['k'] == 'prism':
            q['ext'] = thin(q['ext'], .022); q['holes'] = [thin(h, .022) if max(x for x, y in h)-min(x for x, y in h) > 2.5 else h for h in q['holes']]   # arbor bores stay round
            if q['mat'] in ('ruby', 'ink') or q['z1']-q['z0'] < .2: q['bev'] = 0.
