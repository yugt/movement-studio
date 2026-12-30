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
# ---- gongs: six wires, stacked at the striking radius on the lower half, fanning out above
RN = [37.56, 38.35, 39.1, 39.85, 40.55, 41.15]
SPAN = [(-1, 302), (-1, 290), (-1, 276), (-1, 262), (-1, 246), (1, 322)]       # (direction from the block, degrees)
GB = 308.0
def gr(i, a):
    """smooth radius: 37.56 for 165..335 deg, nominal between 45 and 120 deg"""
    a %= 360
    if 45 <= a <= 120: t = 1.
    elif 120 < a < 165: t = (165-a)/45
    elif 15 < a < 45: t = (a-15)/30
    else: t = 0.
    t = t*t*(3-2*t); return 37.56+(RN[i]-37.56)*t
for i, (d, span) in enumerate(SPAN):
    id = part(f'gong_{i}', '音簧', 'inferred')
    pts = [(*pol(gr(i, GB+d*span*k/130), GB+d*span*k/130), GZ[i]) for k in range(131)]
    emit(id, 'tube', [[round(v, 3) for v in p] for p in pts], .24, 'steel')
    emit(id, 'disc', pol(gr(i, GB+d*span), GB+d*span), .27, GZ[i]-.22, GZ[i]+.22, 0, 'polish', .08)
    FITS.append((id, 'gong_block'))
id = part('gong_block', '音簧固定座', 'inferred')
emit(id, 'prism', rings(sect(36.62, 44.98, 303.5, 312.5))['ext'], -9.55, -4.95, [], 'steel', .25)
emit(id, 'prism', rings(sect(41.9, 44.98, 300.6, 315.4))['ext'], -7.6, -4.95, [], 'steel', .2)
for k, (r, a) in enumerate(((43.4, 303.0), (43.4, 313.0), (40.2, 308.0))):
    z = -4.95; sid = f'gong_screw_{k+1}'; part(sid, '音簧座螺钉'); emit(sid, 'screw', pol(r, a), z, .56 if k < 2 else .5, 1, 20+60*k, .9); FITS.append((sid, 'gong_block'))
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
