# ---------------- front strike-control layer (z 0..4.35).  SPEC order = priority: what comes first keeps its shape, later parts are cut around it
SPEC = []
def spec(id, zh, src='photo', axis=None, rate=0., swing=None, posts=(), layers=(), screws=(), jewels=(), extra=()):
    SPEC.append(dict(id=id, zh=zh, src=src, axis=axis, rate=rate, swing=swing, posts=list(posts), layers=list(layers), screws=list(screws), jewels=list(jewels), extra=list(extra)))
def lay(g, L, mat='steel', bev=.14, **k): return (g, L[0], L[1], mat, bev, k)
def toothed_band(c, ri, rr, rt, a0, a1, pitch=.95):
    n = int(math.radians(a1-a0)*rr/pitch); d = (a1-a0)/n; o = []
    for i in range(n):
        a = a0+i*d; o += [pol(rr, a, c), pol(rt, a+.22*d, c), pol(rt, a+.48*d, c), pol(rr, a+.80*d, c)]
    o += [pol(rr, a1, c), pol(ri+.5, a1+1.0, c)]
    return Polygon(o+[pol(ri, a1-(a1-a0)*i/30, c) for i in range(31)]).buffer(0)
def arc_band(c, r0, r1, a0, a1, n=40): return Polygon([pol(r1, a0+(a1-a0)*i/n, c) for i in range(n+1)]+[pol(r0, a1-(a1-a0)*i/n, c) for i in range(n+1)]).buffer(0)
def rack(id, zh, c, ri, rr, rt, a0, a1, L, sw, tail, src='photo', bow=9):
    am, da = (a0+a1)/2, a1-a0
    band = toothed_band(c, ri, rr, rt, a0, a1)
    s1 = taper([c, pol(ri*.45, a0+da*.12+bow, c), pol(ri*.75, a0+da*.10+bow*.4, c), pol(ri+.6, a0+da*.08, c)], [2.6, 1.7, 1.5, 2.4])
    s2 = taper([c, pol(ri*.5, a1-da*.10+bow, c), pol(ri*.8, a1-da*.15+bow*.5, c), pol(ri+.6, a1-da*.12, c)], [2.2, 1.3, 1.2, 2.0])
    web = taper([pol(ri*.62, a0+da*.11+bow*.6, c), pol(ri*.72, am+bow*.3, c), pol(ri*.62, a1-da*.12+bow*.7, c)], [1.0, .8, 1.0])
    hub = disc(c, 2.1); t = taper([c]+tail, [2.4, 1.5, 1.1, .7][:len(tail)+1] if len(tail) > 2 else [2.4, 1.3, .7])
    spec(id, zh, src, c, 0., sw, posts=[(c, .75, L[1])], layers=[lay(U(band, s1, s2, web, hub, t), L, 'polish' if id in ('rack_quarter', 'rack_hour') else 'steel', bev=.16, open_=.05)], screws=[(c, L[1], .7)])
def lever(id, zh, pivot, spine, widths, L, sw=(-1.2, 1.2), beak=None, src='inferred', hub=1.35, mat='steel', tail=None):
    g = [disc(pivot, hub), taper(spine, widths)]
    if beak: g.append(Polygon(beak).buffer(.08))
    if tail: g.append(taper(tail[0], tail[1]))
    spec(id, zh, src, pivot, 0., sw, posts=[(pivot, .55, L[1])], layers=[lay(U(*g), L, mat)], screws=[(pivot, L[1], .6)])
def bridge(id, zh, pts, widths, feet, jewels=(), L=L4, extra_screws=(), mat='steel'):
    g = U(taper(pts, widths), *[disc(q, 1.35) for q in feet], *[disc(q, 1.05) for q in jewels])
    spec(id, zh, 'inferred', None, 0., None, posts=[(q, .7, L[0]) for q in feet], layers=[lay(g, L, mat, .2, anchor=feet[0])], screws=[(q, L[1], .72) for q in feet]+[(q, L[1], .45) for q in extra_screws], jewels=[(q, L[1], .5) for q in jewels])
def plate(id, zh, g, feet, L=L1, mat='steel', screws=True, src='inferred'):
    spec(id, zh, src, None, 0., None, posts=[(q, .65, L[1]) for q in feet], layers=[lay(U(g, *[disc(q, 1.15) for q in feet]), L, mat, .14, anchor=feet[0])], screws=[(q, L[1], .6) for q in feet] if screws else [])

# ---- centre: bush on the plate, minute and quarter snails riding on it
spec('centre_bush', '中心衬套', 'inferred', extra=[('ring', ((0, 0), .77, .95, 0, 2.3, 'polish', .03))], posts=[])
def snail(c, r0, r1, turns, steps, bore):
    o = []
    for k in range(turns):
        for i in range(steps):
            r = r0+(r1-r0)*i/(steps-1); a = 360/turns*(k+i/steps); o += [pol(r, a, c), pol(r, a+360/turns/steps*.5, c), pol(r, a+360/turns/steps, c)]
    return Polygon(o, [list(disc(c, bore, 32).exterior.coords)]).buffer(0)
spec('snail_minute', '分蜗形轮', 'inferred', (0, 0), C.CENTRE_RATE, extra=[('prism_g', snail((0, 0), 2.2, 4.4, 4, 14, .97), L1, 'polish')])
spec('snail_quarter', '刻蜗形轮', 'inferred', (0, 0), C.CENTRE_RATE, extra=[('prism_g', snail((0, 0), 2.0, 4.0, 1, 4, .97), L2, 'steel')])
# ---- hour star wheel + snail (its own stud), jumper below
S1 = (-15.2, -1.2)
def star(c, r0, r1, n, a0=0.):
    return Polygon([pol(r, a0+360*(i+f)/n, c) for i in range(n) for f, r in ((0, r0), (.5, r1))])
spec('snail_hour', '时蜗形轮与星轮', 'inferred', S1, C.HOUR_RATE, posts=[(S1, .55, L2[1])], screws=[(S1, L2[1], .7)],
     extra=[('prism_g', star(S1, 3.7, 4.7, 12, 7).difference(unary_union([disc(pol(2.3, 60*k, S1), .75) for k in range(6)])), L1, 'gold'), ('prism_g', snail(S1, 1.7, 4.1, 1, 12, .01), L2, 'polish')])
# ---- strike train, left (drive wheels): three meshed wheels, and two on the right
def wheel(id, zh, c, teeth, m, L, mat, phase=0., src='inferred', spokes=5, ratchet=False):
    spec(id, zh, src, c, 0., None, posts=[(c, .5, L[1]+.12)], screws=[], extra=[('gear', teeth, m, L, mat, spokes, phase, ratchet)])
W1 = (-27.4, 1.6); W2 = pol((40+16)*.25/2, 68, W1); W3 = pol((16+30)*.25/2, 18, W2)
wheel('drive_wheel_1', '报时传动轮', W1, 40, .25, L2, 'gold'); wheel('drive_pinion', '报时传动齿轴', W2, 16, .25, L2, 'steel', spokes=0); wheel('drive_wheel_2', '报时传动轮', W3, 30, .25, L2, 'gold')
W4 = (25.2, 2.2); W5 = pol((34+18)*.24/2, -62, W4)
wheel('strike_control_wheel', '报时控制轮', W4, 34, .24, L2, 'steel'); wheel('strike_control_pinion', '报时控制齿轴', W5, 18, .24, L2, 'gold', spokes=4)
# ---- column wheel and a second cam wheel
CW = (15.8, -9.6)
spec('column_wheel', '导柱轮', 'inferred', CW, 0., None, posts=[(CW, .6, L3[1]+.3)], screws=[(CW, L3[1]+.3, .75)],
     extra=[('prism_g', star(CW, 2.9, 3.9, 16), L2, 'steel')]+[('prism_g', arc_band(CW, 1.5, 2.9, 360*k/7, 360*k/7+26, 6), L3, 'polish') for k in range(7)]+[('prism_g', disc(CW, 1.25), L3, 'steel')])
CM = (19.6, 4.4)
def lobes(c, rs, n=72):
    k = len(rs); return Polygon([pol(rs[int(i*k/n)], 360*i/n, c) for i in range(n)]).buffer(-.12).buffer(.12)
spec('stepped_cam', '阶梯凸轮', 'inferred', CM, 0., None, posts=[(CM, .55, L3[1])], screws=[(CM, L3[1], .65)],
     extra=[('prism_g', lobes(CM, [4.2, 3.6, 3.0, 4.2, 3.4, 2.6]), L1, 'steel'), ('prism_g', lobes(CM, [3.4, 3.0, 2.5, 2.1]), L2, 'polish'), ('prism_g', star(CM, 1.7, 2.5, 8), L3, 'steel')])
# ---- the racks
Q1, Q2, Q3, Q4 = (-7.0, -8.0), (-3.4, -4.8), (-10.6, -8.2), (3.4, -6.6)
rack('rack_quarter', '刻齿条', Q2, 18.6, 21.0, 22.2, 228, 279, L3, (-1.6, 0), [(-6.5, -1.6), (-5.0, 1.9)])
rack('rack_hour', '时齿条', Q1, 13.9, 16.2, 17.4, 184, 229, L2, (-2.0, 0), [(-10.8, -5.4), (-12.6, -3.0)])
rack('rack_minute', '分齿条', Q3, 16.2, 18.2, 19.2, 205, 250, L1, (-1.8, 0), [(-8.2, -4.6), (-4.4, -2.8)], bow=7)
rack('rack_right', '报时数取齿条', Q4, 15.8, 18.0, 19.1, 278, 324, L2, (0, 1.8), [(4.6, -3.6), (3.4, -2.6)], bow=-9)
# ---- rack hooks: beaks reach into the teeth, each with its own stud
def hook(id, zh, pivot, tip, mid, L, sw=(-1.5, 1.5)):
    d = math.atan2(tip[1]-mid[1], tip[0]-mid[0]); n = (-math.sin(d), math.cos(d))
    beak = [(tip[0]+math.cos(d)*.9, tip[1]+math.sin(d)*.9), (tip[0]+n[0]*.75, tip[1]+n[1]*.75), (tip[0]-math.cos(d)*.9-n[0]*.55, tip[1]-math.sin(d)*.9-n[1]*.55)]
    lever(id, zh, pivot, [pivot, mid, tip], [2.0, 1.15, 1.25], L, sw, beak, tail=([pivot, (2*pivot[0]-mid[0]+n[0], 2*pivot[1]-mid[1]+n[1])], [1.6, .8]))
hook('rack_hook_hour', '时齿条钩', (-27.6, -15.2), pol(17.8, 197, Q1), (-27.0, -13.0), L2)
hook('rack_hook_quarter', '刻齿条钩', (-20.6, -22.6), pol(22.7, 232, Q2), (-18.4, -23.4), L3)
hook('rack_hook_minute', '分齿条钩', (-27.8, -19.6), pol(19.7, 213, Q3), (-27.6, -18.4), L1, (-1.0, 1.0))
hook('rack_hook_count', '数取齿条钩', (22.2, -21.4), pol(19.6, 312, Q4), (19.6, -23.4), L2)
# ---- levers (curved, tapered), lower half first
lever('lever_strike_release', '报时解锁杆', (10.6, -27.4), [(10.6, -27.4), (4.0, -30.6), (-3.6, -31.4), (-9.4, -29.6), (-12.6, -28.6)], [2.4, 1.6, 2.2, 1.2, .8], L2, (-.8, .8))
lever('lever_allornothing', '全有全无杆', (-21.5, -26.0), [(-21.5, -26.0), (-15.5, -28.4), (-8.0, -27.4), (-2.0, -28.4)], [2.3, 1.5, 1.8, .9], L3, (-.8, .8))
lever('lever_crescent', '月牙杠杆', (29.4, -12.6), [(29.4, -12.6), (28.0, -19.2), (22.4, -25.0), (15.0, -28.6), (8.6, -29.2)], [2.4, 1.7, 2.6, 1.6, .9], L3, (-.8, .8))
lever('lever_right_hook', '右侧钩杆', (24.6, -9.4), [(24.6, -9.4), (20.0, -14.6), (13.2, -16.2), (10.6, -13.6), (12.0, -11.8)], [2.3, 1.4, 1.7, 1.2, .8], L2, (-1.0, 1.0))
lever('lever_count', '计数杆', (13.6, -1.6), [(13.6, -1.6), (10.2, -7.2), (6.4, -10.4), (3.0, -11.6)], [2.2, 1.3, 1.5, .8], L1, (-1.2, 1.2))
lever('lever_snail_follower', '蜗轮探杆', (-19.8, -9.4), [(-19.8, -9.4), (-16.6, -8.6), (-13.8, -7.0), (-13.4, -5.6)], [2.2, 1.5, 1.1, .7], L3, (-1.5, 1.5))
lever('lever_silence', '静音切换杆', (-31.6, 7.4), [(-31.6, 7.4), (-30.2, -.6), (-29.0, -7.0), (-24.0, -10.6), (-20.6, -13.8)], [2.3, 1.3, 1.9, 1.3, .8], L3, (-.8, .8))
lever('lever_left_upper', '左上杠杆', (-21.6, 21.2), [(-21.6, 21.2), (-20.4, 15.6), (-14.6, 12.4), (-13.0, 7.4), (-9.6, 5.8)], [2.3, 1.5, 2.3, 1.3, .8], L3)
lever('lever_left_long', '长联动杆', (-27.6, 12.0), [(-27.6, 12.0), (-22.0, 10.4), (-16.6, 3.8), (-9.6, 1.8), (-6.4, -2.0)], [2.0, 1.2, 1.6, 1.0, .7], L4, (-.6, .6))
lever('lever_upper_bar', '上部横杆', (-14.0, 27.2), [(-14.0, 27.2), (-8.0, 23.6), (-5.6, 17.6), (-7.4, 12.4)], [2.4, 1.6, 1.8, .9], L2)
lever('lever_upper_right', '右上钩杆', (13.6, 27.4), [(13.6, 27.4), (8.4, 23.8), (9.0, 17.4), (13.0, 13.8), (12.0, 10.6)], [2.4, 1.5, 2.0, 1.4, .8], L3)
lever('lever_alarm_link', '闹铃联动杆', (24.4, 22.8), [(24.4, 22.8), (25.6, 16.0), (21.8, 11.0), (16.0, 9.8)], [2.2, 1.3, 1.8, .9], L2)
lever('lever_right_long', '右侧长杆', (31.8, 7.6), [(31.8, 7.6), (28.0, 11.6), (22.0, 16.4), (16.6, 18.4), (13.6, 21.6)], [2.2, 1.4, 1.6, 1.1, .7], L1)
lever('lever_right_inner', '右内杠杆', (15.4, 14.6), [(15.4, 14.6), (10.6, 8.0), (9.4, 2.4), (6.6, -1.6), (7.4, -4.6)], [2.3, 1.4, 1.9, 1.1, .7], L2)
lever('lever_upper_centre', '中上杠杆', (3.6, 21.0), [(3.6, 21.0), (-1.0, 16.4), (.6, 9.6), (-2.6, 6.6)], [2.2, 1.4, 1.5, .8], L1)
# ---- jumper springs with rollers / springs
def jumper(id, zh, foot, spine, L, sw=(-1.0, 1.0)):
    tip = spine[-1]; a = math.atan2(tip[1]-spine[-2][1], tip[0]-spine[-2][0])
    nose = [(tip[0]+.9*math.cos(a), tip[1]+.9*math.sin(a)), (tip[0]-.6*math.sin(a), tip[1]+.6*math.cos(a)), (tip[0]+.6*math.sin(a), tip[1]-.6*math.cos(a))]
    spec(id, zh, 'inferred', foot, 0., sw, posts=[(foot, .55, L[1])], layers=[lay(U(taper(spine, [1.7]+[.55]*(len(spine)-2)+[1.0]), disc(foot, 1.2), Polygon(nose)), L, 'spring', .08)], screws=[(foot, L[1], .55)])
jumper('jumper_hour_star', '时星轮定位簧', (-23.4, 1.6), [(-23.4, 1.6), (-22.6, -3.8), (-20.0, -4.6), (-19.3, -2.9)], L1)
jumper('jumper_column', '导柱轮定位簧', (22.6, -13.4), [(22.6, -13.4), (20.0, -15.6), (17.4, -14.8), (16.6, -13.6)], L2)
jumper('jumper_cam', '凸轮定位簧', (27.4, 9.4), [(27.4, 9.4), (23.0, 11.0), (20.6, 10.2), (20.0, 8.8)], L1)
jumper('spring_hook_hour', '齿条钩簧', (-30.0, -11.4), [(-30.0, -11.4), (-31.4, -17.0), (-29.8, -19.4), (-28.4, -17.6)], L3, (-.6, .6))
jumper('spring_crescent', '杠杆回位长簧', (20.0, -28.2), [(20.0, -28.2), (26.6, -22.0), (30.8, -16.6), (31.0, -14.8)], L2, (-.6, .6))
jumper('spring_release', '解锁杆簧', (-5.4, -31.8), [(-5.4, -31.8), (-12.0, -32.4), (-16.0, -30.2), (-16.6, -27.8)], L1, (-.6, .6))
jumper('spring_upper', '上部回位簧', (-5.6, 30.6), [(-5.6, 30.6), (-13.0, 31.0), (-18.6, 27.4), (-19.6, 25.0)], L2, (-.6, .6))
# ---- bridges and cocks on top, with screws and jewels
bridge('bridge_drive', '传动轮夹板', [(-32.0, -3.4), W1, W2, W3, (-15.4, 12.6)], [2.0, 2.4, 1.8, 2.4, 2.0], [(-32.0, -3.4), (-15.4, 12.6), (-28.4, 9.8)], [W1, W2, W3])
bridge('bridge_control', '控制轮夹板', [(30.6, 3.8), W4, W5, (31.0, -7.0)], [2.0, 2.4, 1.7, 2.0], [(30.6, 3.8), (31.0, -7.0)], [W4, W5])
bridge('bridge_hour_snail', '时轮夹板', [(-21.2, -1.0), (-19.0, -1.6), S1, (-12.8, 3.6), (-11.0, 7.6)], [2.0, 1.7, 2.2, 1.5, 2.0], [(-21.2, -1.0), (-11.0, 7.6)], [S1])
bridge('bridge_lower_centre', '下中夹板', [(-13.4, -25.2), (-7.0, -21.4), (0, -23.6), (7.0, -21.0), (12.4, -24.4)], [2.2, 3.0, 1.8, 3.0, 2.2], [(-13.4, -25.2), (12.4, -24.4)], [(-6.6, -21.6), (6.6, -21.4)], extra_screws=[(0, -23.6)])
bridge('bridge_rim_bottom', '下缘夹板', [pol(33.6, a) for a in (241, 252, 263, 276, 287)], [1.8, 3.2, 1.6, 3.2, 1.8], [pol(32.8, 241), pol(32.8, 287)], [pol(33.4, 263)], extra_screws=[pol(33.6, 250), pol(33.6, 276)])
bridge('bridge_rim_left', '左下缘夹板', [pol(33.8, a) for a in (197, 205, 213, 221)], [1.8, 3.0, 1.7, 2.0], [pol(32.8, 197), pol(32.8, 221)], extra_screws=[pol(33.4, 207)])
bridge('bridge_rim_right', '右下缘夹板', [pol(33.6, a) for a in (300, 312, 322, 334, 344)], [2.0, 2.8, 1.5, 3.2, 1.8], [pol(33.4, 300), pol(33.4, 344)], [pol(33.4, 322)], extra_screws=[pol(33.6, 333)])
bridge('bridge_column', '导柱轮夹板', [(11.6, -5.4), (15.0, -5.0), (19.2, -6.4), (23.0, -4.4)], [2.0, 1.6, 2.6, 1.9], [(11.6, -5.4), (23.0, -4.4)])
bridge('cock_rack_quarter', '刻齿条上夹板', [(-11.0, 2.6), (-7.4, -1.0), Q2, (1.6, -7.6), (7.6, -8.4)], [2.0, 1.7, 2.8, 1.6, 2.2], [(-11.0, 2.6), (7.6, -8.4)], [(-2.6, -7.0)])
bridge('bridge_rim_upper_left', '左上缘夹板', [pol(33.2, a) for a in (118, 128, 138, 148)], [1.9, 3.1, 1.8, 2.0], [pol(33.2, 118), pol(33.2, 148)], [pol(33.0, 133)])
bridge('bridge_rim_upper_right', '右上缘夹板', [pol(33.2, a) for a in (30, 40, 50, 62)], [1.9, 1.7, 3.2, 2.0], [pol(33.2, 30), pol(33.2, 62)], [pol(33.0, 46)])
bridge('bridge_upper', '上部夹板', [(-12.4, 18.8), (-5.0, 21.4), (1.8, 14.4), (10.4, 20.6), (18.4, 24.4)], [2.0, 2.6, 2.0, 2.4, 2.0], [(-12.4, 18.8), (18.4, 24.4)], [(-4.6, 21.0), (9.6, 20.2)])
# ---- lower layer: thin steel plates and blades that fill the floor of the mechanism
def rim(id, zh, a0, a1, f0=4, f1=4, r0=30.4, r1=36.2, L=L1):
    am = (a0+a1)/2
    g = Polygon(cr([pol(r1, a) for a in (a0, am, a1)], 24)+cr([pol(r0+1.8, a1-2), pol(r0, a1-(a1-a0)*.28), pol(r0+2.6, am), pol(r0, a0+(a1-a0)*.26), pol(r0+1.6, a0+2)], 10)).buffer(0)
    plate(id, zh, g, [pol(r1-4.0, a0+f0), pol(r1-4.0, a1-f1)], L)
    SPEC[-1]['multi'] = True
rim('rim_plate_sw', '外缘压板', 190, 232); rim('rim_plate_s', '外缘压板', 234, 290, 11, 13); rim('rim_plate_se', '外缘压板', 292, 350, 4, 10); rim('rim_plate_e', '外缘压板', 354, 396); rim('rim_plate_ne', '外缘压板', 40, 80, 4, 11); rim('rim_plate_nw', '外缘压板', 100, 140, 8, 4); rim('rim_plate_w', '外缘压板', 144, 186, 11, 4)
plate('floor_bar_lower', '下部连杆板', U(taper([(-20, -17), (-13, -22.4), (-5, -24), (3, -30), (13, -26.4), (21, -17)], [1.6, 3.6, 1.8, 3.4, 1.8, 2.4]), taper([(-13, -22.4), (-13.6, -14), (-18, -12)], [1.8, 1.2, 1.6])), [(-20, -17), (21, -17)])
plate('floor_plate_right', '右侧压板', blob([(6, 6), (13, 4), (16, -3), (24, -1), (22, 6), (27, 16), (19, 20), (16, 12), (9, 12)]), [(8, 9), (22, 17.6)])
plate('floor_plate_left', '左侧压板', blob([(-6, 4), (-12, 1), (-19, 7), (-26, 12), (-25, 19), (-17, 17), (-14, 22), (-8, 16), (-11, 10)]), [(-24, 17), (-8.6, 6.6)])
plate('floor_plate_top', '上部压板', blob([(-12, 29), (-5, 26), (1, 23), (6, 27), (15, 31), (10, 33.6), (5, 31)]), [(-9, 28.6), (10, 31.4)], L2)
plate('floor_blade_centre', '中部簧片', taper([(-9, 9), (-4, 12.6), (4, 12.4), (8.6, 7), (7, 2)], [1.8, .7, 1.1, .7, 1.6]), [(-9, 9), (7, 2)], L2)

# ---- two long blade arms crossing over the tourbillon opening, above everything else
lever('lever_long_blade_a', '长拉杆', (-18.6, -5.4), [(-18.6, -5.4), (-9.6, -12.0), (-1.0, -17.4), (8.4, -18.2), (16.0, -22.2)], [2.0, .8, 1.3, .8, 1.4], L4, (-.5, .5), mat='polish')
lever('lever_long_blade_b', '长拉杆', (11.8, -12.6), [(11.8, -12.6), (6.0, -12.4), (-1.6, -12.0), (-10.0, -16.4), (-21.0, -13.6)], [1.9, .8, 1.2, .7, 1.2], L4, (-.5, .5), mat='polish')
# ---- build: studs and screw heads first (every plate is cut around them), then by priority
for s in SPEC:
    part(s['id'], s['zh'], s['src'], s['axis'], s['rate'], s['swing'])
    for q, r, top in s['posts']: post(s['id'], q, r, top)
Z = [(q, r, s['id']) for s in SPEC for q, r, _ in s['posts']]
for i, (q, r, a) in enumerate(Z):
    for q2, r2, b in Z[i+1:]:
        if a != b and math.dist(q, q2) < r+r2+.05: print('  STUD CLASH', a, b, [round(v, 1) for v in q], [round(v, 1) for v in q2])
for s in SPEC:
    for q, z, r in s['screws']: screw(s['id'], q, z, r, deg=(37*len(SCREWS)) % 180)
    for q, z, r in s['jewels']: jewel(s['id'], q, z, r)
for s in SPEC:
    id = s['id']
    for e in s['extra']:
        if e[0] == 'ring': emit(id, 'ring', *e[1]); occupy(disc((0, 0), .95), 0, 2.3, id)
        elif e[0] == 'prism_g':
            g, L, mat = e[1:]
            if s['rate']:
                emit(id, 'prism', rings(g)['ext'], L[0], L[1], rings(g)['holes'], mat, .1)
                c = s['axis']; occupy(disc(c, max(math.dist(c, q) for q in g.exterior.coords), 64), L[0], L[1], id)
            else: add(id, g, L[0], L[1], mat, .1, anchor=s['axis'], gap=.1, open_=0)
        elif e[0] == 'gear':
            teeth, m, L, mat, spokes, phase, ratchet = e[1:]; c = s['axis']
            emit(id, 'gear', teeth, m, L[0], L[1], spokes, mat, xy=c, phase=phase, hub=.3)
            if not spokes: emit(id, 'disc', c, m*teeth/2*.55, L[1], L[1]+.12, 0, 'polish', .03)
            occupy(disc(c, m*teeth/2+.9*m, 64), L[0], L[1]+(0 if spokes else .12), id)
    for g, z0, z1, mat, bev, k in s['layers']: add(id, g, z0, z1, mat, bev, zh=s['zh'], loose=s['axis'] is None, **k)
# snails turn on the bush
FITS += [('snail_minute', 'centre_bush'), ('snail_quarter', 'centre_bush')]
# meshes (teeth phase chosen so the outlines do not overlap at time 0)
def teeth_poly(teeth, m, c, phase):
    rp = m*teeth/2; ra, rf = rp+.9*m, rp-1.1*m; pt = 360/teeth
    return Polygon([pol(r, (i+f+phase)*pt, c) for i in range(teeth) for f, r in ((-.5, rf), (-.29, rf), (-.245, rp), (-.10, ra), (.10, ra), (.245, rp), (.29, rf))])
GE = {s['id']: (e[1], e[2], s['axis']) for s in SPEC for e in s['extra'] if e[0] == 'gear'}
PH = {}
def mesh(a, b):
    ta, ma, ca = GE[a]; tb, mb, cb = GE[b]; A = teeth_poly(ta, ma, ca, PH.get(a, 0))
    ov = [(A.intersection(teeth_poly(tb, mb, cb, k/40)).area, -A.distance(teeth_poly(tb, mb, cb, k/40)), k/40) for k in range(40)]
    lo = [o for o in ov if o[0] < 1e-9]; PH[b] = sorted(lo, key=lambda o: o[1])[len(lo)//2][2] if lo else min(ov)[2]
    for pr in PARTS[b]['prims']:
        if pr[0] == 'gear': pr[2]['phase'] = PH[b]
    MESH.append((a, b, 0, 0)); print('mesh', a, b, 'phase', PH[b], 'overlap', round(A.intersection(teeth_poly(tb, mb, cb, PH[b])).area, 4))
mesh('drive_wheel_1', 'drive_pinion'); mesh('drive_pinion', 'drive_wheel_2'); mesh('strike_control_wheel', 'strike_control_pinion')

# ---- pieces of a plate that were cut loose get their own stud and screw
def extras():
    for n, (bid, zh, z0, z1, mat, bev, q_) in enumerate(LOOSE):
        own = [q for sp in SPEC if sp['id'] == bid for q, _, _ in sp['posts'] if q_.contains(Point(q))]
        if own: emit(bid, 'prism', rings(q_)['ext'], z0, z1, rings(q_)['holes'], mat, bev); occupy(q_, z0, z1, bid); continue
        core = q_.buffer(-.75)
        cs = [g for g in (core.geoms if hasattr(core, 'geoms') else [core]) if g.area > .3]
        if not cs or q_.area < 5: continue
        pt = max(cs, key=lambda g: g.area).representative_point(); xy = (round(pt.x, 2), round(pt.y, 2))
        if blockers(0, z0, bid+'x', .05).intersects(disc(xy, .5)) or blockers(z1, z1+.3, bid+'x', .05).intersects(disc(xy, .5)): continue
        sid = f'{bid}_piece{n}'; part(sid, zh, 'inferred'); post(sid, xy, .5, z1); screw(sid, xy, z1, .5, deg=(53*n) % 180)
        emit(sid, 'prism', rings(q_)['ext'], z0, z1, rings(q_)['holes'], mat, bev); occupy(q_, z0, z1, sid)
extras()

# ---- filler: interlocking curved plates (floor) and small cover pieces, each on its own stud; they take only the room nothing else uses
circ12 = lambda x, y, r: [(round(x+r*math.cos(math.pi*i/6), 3), round(y+r*math.sin(math.pi*i/6), 3)) for i in range(12)]
def filler(kind, zh, g, L, mat, n, pin=True):
    z0, z1 = L; cut = g.intersection(FIELD).difference(blockers(z0, z1, '?', .16)).buffer(-.22, 6).buffer(.22, 6).simplify(.045)
    k = 0
    for q in (cut.geoms if hasattr(cut, 'geoms') else [cut]):
        if q.area < (2.4 if kind == 'base_plate' else 3.5): continue
        core = q.buffer(-.72).difference(blockers(0, z0, '?', .62)).difference(blockers(z1, z1+.3, '?', .62))
        cs = [c for c in (core.geoms if hasattr(core, 'geoms') else [core]) if c.area > .08]
        if not cs: continue
        cs.sort(key=lambda c: -c.area); pt = cs[0].representative_point(); xy = (round(pt.x, 2), round(pt.y, 2))
        sid = f'{kind}_{n}_{k}'; k += 1; part(sid, zh, 'inferred'); post(sid, xy, .5, z1); screw(sid, xy, z1, .52, deg=(67*len(SCREWS)) % 180)
        emit(sid, 'prism', rings(q)['ext'], z0, z1, rings(q)['holes'], mat, .16); occupy(q, z0, z1, sid)
        if pin:
            rest = q.buffer(-.55).difference(disc(xy, 1.5)).difference(blockers(z1, z1+.5, '?', .5))
            if not rest.is_empty:
                b = rest.bounds
                for fx, fy in ((.15, .2), (.85, .8)):
                    m = Point(b[0]+(b[2]-b[0])*fx, b[1]+(b[3]-b[1])*fy)
                    if rest.contains(m):
                        if (n+k) % 4 == 0 and fx < .5 and rest.contains(Point(m).buffer(.5)): jewel(sid, (round(m.x, 2), round(m.y, 2)), z1, .42); continue
                        emit(sid, 'prism', circ12(m.x, m.y, .34), z1-.05, z1+.22, [], 'polish', .1); occupy(disc((m.x, m.y), .34), z1, z1+.22, sid)
# small levers-like cover pieces in the middle layers
NL = 0
for r, a, da, w in ((10.5, 150, 40, 2.4), (10.0, 40, 46, 2.2), (15.5, 165, 30, 2.6), (15.0, 345, 34, 2.4), (20.5, 100, 26, 2.8), (21.0, 355, 30, 2.6), (27.0, 165, 24, 2.6), (27.5, 40, 22, 2.8),
                    (27.0, 100, 22, 2.4), (26.0, 300, 26, 2.4), (30.0, 250, 20, 2.2), (30.5, 340, 18, 2.4), (22.0, 205, 24, 2.2), (6.5, 260, 80, 1.8), (30.0, 65, 16, 2.6), (30.5, 115, 16, 2.4)):
    for L, dr, dA in ((L2, 0, 0), (L3, 1.6, 17)):
        pts = [pol(r+dr+x, a+dA+da*t) for t, x in ((-.5, -1.0), (-.15, .7), (.2, -.4), (.5, .9))]
        filler('cover_piece', '小压片', taper(pts, [w, w*.55, w*.95, w*.6]), L, 'cock' if L == L3 else 'spring', NL, pin=False); NL += 1
# floor plates
NF = 0
for r, n, half, a0 in ((33.0, 14, 2.6, 8), (27.6, 12, 2.5, 21), (22.4, 10, 2.5, 4), (17.2, 8, 2.5, 30), (11.8, 6, 2.5, 12), (6.2, 4, 2.3, 50)):
    for i in range(n):
        a = a0+360*i/n; d = 360/n
        pts = [pol(r+x*half, a+d*t) for t, x in ((-.48, -.3), (-.2, .35), (.15, -.25), (.46, .3))]
        filler('floor_plate', '下层压板', taper(pts, [half*1.7, half*1.1, half*1.9, half*1.2]), L1, ('perlage', 'plate', 'cock')[NF % 3], NF); NF += 1

# second pass: fill what is left of the floor with small plates, and set pins and pivot studs into the gaps
cells = [(5.2*i+(2.6 if j % 2 else 0), 4.5*j) for i in range(-8, 9) for j in range(-8, 9)]
for i, c in enumerate(cells):
    if math.hypot(*c) < 35: filler('base_plate', '底层小板', blob([pol(2.9+.8*((i*7+k*3) % 3)/2, 60*k+17*i, c) for k in range(6)], 5), L1, ('perlage', 'plate', 'cock')[i % 3], i, pin=True)
