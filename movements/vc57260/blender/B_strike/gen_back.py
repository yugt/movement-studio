# ---------------- back: hammers, gongs, gong block, alarm work
CTX = [(g, a, b) for n in ('A_movement', 'E_case', 'T_tourbillon') for p in K.load(n).parts.values() if not getattr(p, 'ball', None) for q in p.prims for g, a, b in K.slabs(q)]
for g, a, b in CTX:
    if a < -9.7 and b > -13.7 and g.distance(Point(0, 0)) < 40: occupy(g, a, b, '-')
# photo outlines, back photo pixels
HPIX = [[(1095,651),(1140,628),(1157,620),(1203,635),(1201,639),(1173,647),(1175,670),(1171,693),(1167,713),(1105,688),(1102,670)],
        [(1126,715),(1166,722),(1206,742),(1221,757),(1199,762),(1196,784),(1184,810),(1161,844),(1119,815),(1119,790),(1111,759)],
        [(1103,830),(1137,837),(1167,857),(1192,888),(1165,888),(1150,917),(1130,950),(1103,978),(1073,940),(1082,890),(1081,870)],
        [(908,1106),(940,1087),(966,1061),(973,1046),(993,1064),(1015,1064),(1030,1057),(1043,1101),(1023,1092),(983,1119),(943,1132),(913,1139)],
        [(483,1112),(503,1101),(538,1124),(578,1137),(610,1144),(608,1181),(561,1179),(525,1172),(495,1162),(478,1177),(476,1150)],
        [(196,765),(225,751),(258,743),(296,743),(303,807),(296,855),(288,880),(248,881),(235,844),(225,790),(223,767)]]
TIPS = [(-35.5,4.6), (-36.8,-4.0), (-34.7,-13.3), (-20.6,-30.2), (15.7,-33.7), (35.6,-4.6)]
RSTRIKE = 36.66
GZ = [-9.15+.75*i for i in range(6)]
def rect_poly(h, d):
    x, y, w, hh, a = h; c, s = math.cos(a), math.sin(a); w += 2*d; hh += 2*d
    return Polygon([(x+u*c-v*s, y+u*s+v*c) for u, v in ((-w/2,-hh/2),(w/2,-hh/2),(w/2,hh/2),(-w/2,hh/2))])
def sect(r0, r1, a0, a1): return Polygon([pol(r1, a0+(a1-a0)*i/24) for i in range(25)]+[pol(r0, a1-(a1-a0)*i/24) for i in range(25)])
HINFO = []
for i, (h, (q, zf)) in enumerate(zip(C.HAMMERS, C.HAMMER_FEET)):
    cand = []
    for k in range(3600):
        a = k/10; ps = pol(RSTRIKE, a); d = (ps[0]-q[0], ps[1]-q[1]); lever = (-d[1]*ps[0]+d[0]*ps[1])/RSTRIKE     # dr/dtheta (mm per rad), + = CCW goes outward
        if abs(lever) < 2.8: continue
        s = 1 if lever > 0 else -1; SWING = min(3., math.degrees(.22/abs(lever))); rest = rotate(Point(ps), -s*SWING, origin=q)
        if math.dist(ps, TIPS[i]) > 4.5: continue
        cand.append((math.dist(ps, TIPS[i]), s, (rest.x, rest.y), lever, SWING))
    assert cand, ('no pin place', i)
    _, s, pin, lever, SWING = min(cand); SWING = round(SWING, 2); sw = (0, SWING) if s > 0 else (-SWING, 0)
    HINFO.append((s, pin, lever)); print('hammer', i, 'swing', SWING, 'pin', [round(v, 2) for v in pin], 'strikes', 'CCW' if s > 0 else 'CW', 'lever', round(lever, 2))
    id = part(f'hammer_{i}', '音锤', 'photo', q, 0., sw)
    emit(id, 'disc', q, .62, -13.0, zf, 0, 'polish', .06); occupy(disc(q, .62), -13.0, zf, id); emit(id, 'disc', q, 1.0, -11.0, -10.6, 0, 'steel', .1)
    body = Polygon([(-P(*p)[0], P(*p)[1]) for p in HPIX[i]]).buffer(0)
    body = body.intersection(rect_poly(h, .45))
    core = body.intersection(disc((0, 0), 35.4, 180)).buffer(-.7)
    near2 = min([c for g in (core.geoms if hasattr(core, 'geoms') else [core]) for c in g.exterior.coords], key=lambda c: math.dist(c, pin))
    cen = body.centroid
    reach = U(rect_poly(h, 1.12).intersection(disc((0, 0), 36.3, 180)), sect(35.93, 37.33, 0, 359.9) if False else disc((0, 0), 37.33, 180).difference(disc((0, 0), 35.93, 180)))
    lens = rect_poly(h, 1.1).intersection(disc((0, 0), 36.5, 180).difference(disc((0, 0), 36.0, 180)))
    w = min([c for g in (lens.geoms if hasattr(lens, 'geoms') else [lens]) for c in g.exterior.coords], key=lambda c: math.dist(c, pin))
    w = (w[0]*.997, w[1]*.997)
    path = [near2, w]+[pol(36.4, math.degrees(math.atan2(w[1], w[0])*(1-t)+math.atan2(pin[1], pin[0])*t)) if abs(math.atan2(w[1], w[0])-math.atan2(pin[1], pin[0])) < 3 else pin for t in (.5,)]+[pin]
    arm = U(*[taper([a_, b_], [.9, .8]) for a_, b_ in zip(path, path[1:])]).intersection(reach)
    arm = max(arm.geoms, key=lambda g: g.area) if hasattr(arm, 'geoms') else arm
    print('   near2', [round(v,2) for v in near2], 'rect dist pin', round(rect_poly(h,1.12).distance(Point(pin)),2), 'arm', round(arm.distance(Point(pin)),2), round(arm.distance(Point(near2)),2))
    assert arm.distance(Point(pin)) < .05 and arm.distance(Point(near2)) < .05, ('arm broken', i)
    body = U(body, disc(q, 1.3), taper([q, (cen.x, cen.y)], [2.0, 2.4]))
    body = body.intersection(U(rect_poly(h, .5).intersection(disc((0, 0), 35.88, 180)), disc(q, 1.0)))
    zz = dict(field=disc((0, 0), 37.3, 180), gap=.1, open_=0, anchor=q)
    add(id, body, -13.55, -11.0, 'polish', .38, **zz)
    emit(id, 'disc', near2, .62, -11.05, -9.74, 0, 'polish', .06)
    emit(id, 'prism', rings(arm)['ext'], -9.89, -9.72, [], 'polish', .05); occupy(swept(arm, q, sw), -9.89, -9.72, id)
    zk = GZ[i]; emit(id, 'disc', pin, .32, -9.82, zk+.3, 0, 'polish', .06); emit(id, 'disc', pin, .55, zk-.18, zk+.18, 0, 'polish', .08)
    occupy(swept(disc(pin, .55), q, sw), -9.82, zk+.3, id)
# ---- gongs: six wires stacked in height (hammer i reaches gong i only), each on its own two-screw foot.
# Foot angles and the run of the wires: back photograph of the movement (S2), estimates. Heights, wire lengths, the ring behind the feet and its arm are inferred.
# Angles here: degrees clockwise from 12 seen from the back (front math angle = that + 90).
GFEET = (98.2, 110.8, 125.3, 154.4, 219.4, 247.6)
# (angle, radius) from the foot to the free end; 37.56 around the hammer is what strike.json is solved with
GPATH = [[(98.2, 37.56), (77, 37.56), (60, 37.6), (-75, 37.6)],
         [(110.8, 37.56), (91, 37.56), (78, 38.6), (62, 38.55), (40, 38.1), (-95, 38.1)],
         [(125.3, 37.56), (101, 37.56), (90, 39.2), (80, 39.35), (62, 38.75), (40, 38.6), (-60, 38.45), (-149, 38.0)],
         [(154.4, 37.56), (141, 37.56), (132, 39.0), (120, 40.0), (100, 40.35), (85, 40.1), (60, 39.7), (30, 39.4), (-60, 39.9), (-153, 40.7)],
         [(219.4, 37.56), (200, 37.56), (190, 39.3), (180, 40.3), (150, 40.6), (120, 40.9), (90, 41.15), (70, 41.15), (40, 40.6), (0, 39.95), (-30, 39.9), (-63, 40.6)],
         [(247.6, 37.56), (268, 37.56), (292, 37.1), (437, 37.1)]]
def gr(path, a):
    """smoothstep from one point of the path to the next"""
    for (a0, r0), (a1, r1) in zip(path, path[1:]):
        if min(a0, a1) <= a <= max(a0, a1): t = (a-a0)/(a1-a0); return r0+(r1-r0)*t*t*(3-2*t)
    return path[-1][1]
gpt = lambda r, a: pol(r, a+90)
def gscrew(sid, on, q, z, r, up, deg, depth): part(sid, '音簧座螺钉'); emit(sid, 'screw', q, z, r, up, deg, depth); FITS.append((sid, on))
for i, (path, foot) in enumerate(zip(GPATH, GFEET)):
    id = part(f'gong_{i}', '音簧', 'photo'); a0, a1 = path[0][0], path[-1][0]; n = int(abs(a1-a0)/2)+1
    pts = [(*gpt(gr(path, a0+(a1-a0)*k/n), a0+(a1-a0)*k/n), GZ[i]) for k in range(n+1)]
    emit(id, 'tube', [[round(v, 3) for v in p] for p in pts], .24, 'steel')
    emit(id, 'disc', gpt(path[-1][1], a1), .27, GZ[i]-.22, GZ[i]+.22, 0, 'polish', .08)
    s = 1 if a1 < a0 else -1                                                   # +1: the foot lies clockwise of its wire
    fid = part(f'gong_foot_{i}', '音簧固定座', 'photo'); FITS += [(id, fid), (fid, 'gong_block')]
    emit(fid, 'prism', rings(sect(37.32, 38.65, foot+90-4.4, foot+90+4.4))['ext'], GZ[i]-.25, GZ[i]+.35, [], 'brushed', .1)
    emit(fid, 'prism', rings(sect(37.95, 38.6, *sorted((foot+90+s*1.6, foot+90+s*4.4))))['ext'], GZ[i]+.3, -4.95, [], 'steel', .08)     # its leg, clear of the other wires
    for k, d in enumerate((-2.6, 2.6)): gscrew(f'gong_foot_screw_{2*i+k+1}', fid, gpt(38.24, foot+d), GZ[i]-.2, .36, -1, 35+50*(2*i+k), .45)     # head sunk: inside the gongs' volume
id = part('gong_block', '音簧固定座环', 'inferred')                             # ring behind the feet (seen; section inferred), carried by the case middle
emit(id, 'prism', rings(sect(36.7, 38.6, 96+90, 251+90))['ext'], -5.0, -4.7, [], 'steel', .08)
emit(id, 'prism', rings(sect(38.3, 44.98, 303.5, 312.5))['ext'], -5.0, -4.7, [], 'steel', .08)
emit(id, 'prism', rings(sect(41.9, 44.98, 300.6, 315.4))['ext'], -7.6, -4.95, [], 'steel', .2)
for k, (r, a) in enumerate(((43.4, 303.0), (43.4, 313.0), (40.2, 308.0))):
    gscrew(f'gong_screw_{k+1}', 'gong_block', pol(r, a), -4.95 if k < 2 else -5.0, .56 if k < 2 else .5, 1 if k < 2 else -1, 20+60*k, .9 if k < 2 else .25)
# ---- alarm work on a little bridge fixed to the case middle (sector 55..83 deg)
id = part('alarm_bridge', '闹铃小夹板', 'photo')
base = U(sect(43.0, 44.99, 56.5, 81.5), taper([pol(43.8, 79), pol(41.0, 75), pol(40.6, 69), pol(41.0, 60), pol(43.8, 58)], [2.4, 2.2, 1.6, 2.6, 2.4]))
AW1 = pol(41.0, 74.6); AW2 = pol((34+22)*.2/2*2, 0, (0, 0))
def third(c, dist, r):
    a = math.atan2(c[1], c[0]); rc = math.hypot(*c); return pol(r, math.degrees(a)-math.degrees(math.acos((rc*rc+r*r-dist*dist)/(2*rc*r))))
AW2 = third(AW1, (32+20)*.2/2, 40.7); AB = pol(40.7, 59.6)
base = U(base, disc(AW1, 1.3), disc(AW2, 1.2), disc(AB, 1.4))
emit(id, 'prism', rings(base)['ext'], 2.5, 3.2, rings(base)['holes'], 'steel', .2)
for a in (58.5, 79.5): emit(id, 'disc', pol(44.0, a), .7, 3.2, 6.6, 0, 'polish', .08)
def scr(on, q, z, r=.55, up=1):
    sid = f'alarm_screw_{len([k for k in PARTS if k.startswith("alarm_screw")])+1}'; part(sid, '闹铃夹板螺钉'); emit(sid, 'screw', q, z, r, up, 41*len(PARTS) % 180, .5); FITS.append((sid, on))
for a in (63.0, 78.0): scr('alarm_bridge', pol(44.0, a), 3.2, .5)
def awheel(id, zh, c, teeth, mat, phase, spokes):
    part(id, zh, 'photo', c)
    emit(id, 'disc', c, .35, 3.2, 6.65, 0, 'polish', .03); emit(id, 'gear', teeth, .2, 3.75, 4.35, spokes, mat, xy=c, phase=phase, hub=.3); FITS.append((id, 'alarm_bridge')); FITS.append((id, 'alarm_cock'))
awheel('alarm_wheel_1', '闹铃轮', AW1, 32, 'gold', 0, 5)
def tp(teeth, c, phase):
    m = .2; rp = m*teeth/2; ra, rf = rp+.9*m, rp-1.1*m; pt = 360/teeth
    return Polygon([pol(r, (i+f+phase)*pt, c) for i in range(teeth) for f, r in ((-.5, rf), (-.29, rf), (-.245, rp), (-.10, ra), (.10, ra), (.245, rp), (.29, rf))])
ok = [k/40 for k in range(40) if tp(32, AW1, 0).intersection(tp(20, AW2, k/40)).area < 1e-9]; ph = ok[len(ok)//2] if ok else .5
awheel('alarm_wheel_2', '闹铃齿轮', AW2, 20, 'steel', ph, 4); MESH.append(('alarm_wheel_1', 'alarm_wheel_2', 0, 0)); print('alarm mesh phase', ph, len(ok))
id = part('alarm_regulator', '闹铃摆轮', 'photo', AB, 0., (-25, 25))
emit(id, 'disc', AB, .32, 3.2, 6.65, 0, 'polish', .03); emit(id, 'ring', AB, 2.35, 2.75, 4.7, 5.25, 'gold', .1)
emit(id, 'disc', AB, .75, 4.7, 5.25, 0, 'gold', .08)
for a in (20, 140, 260): emit(id, 'prism', [pol(.5, a+25, AB), pol(.5, a-25, AB), pol(2.45, a-3.5, AB), pol(2.45, a+3.5, AB)], 4.75, 5.15, [], 'gold', .06)
FITS += [(id, 'alarm_bridge'), (id, 'alarm_cock')]
id = part('alarm_spiral', '闹铃游丝', 'photo')
emit(id, 'tube', [[*pol(.45+1.6*t/200, t*8.4, AB), 5.75] for t in range(0, 201, 2)], .09, 'blue')
emit(id, 'ring', AB, .33, .55, 5.6, 5.9, 'steel', .02); FITS.append((id, 'alarm_regulator'))
id = part('alarm_cock', '闹铃上夹板', 'photo')
top = U(taper([pol(44.0, 79.5), AW1, AW2, AB, pol(44.0, 58.5)], [2.0, 2.2, 1.6, 2.0, 2.0]), disc(AW1, 1.2), disc(AB, 1.2), disc(pol(44.0, 79.5), 1.1), disc(pol(44.0, 58.5), 1.1))
top = top.intersection(sect(37.0, 44.9, 55.6, 82.6))
emit(id, 'prism', rings(top)['ext'], 6.6, 7.35, rings(top)['holes'], 'steel', .24)
for c in (AW1, AW2, AB): emit(id, 'jewel', c, 7.35, .5)
for a in (79.5, 58.5): scr('alarm_cock', pol(44.0, a), 7.35, .6)
