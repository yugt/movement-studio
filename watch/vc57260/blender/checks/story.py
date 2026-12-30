"""Story film checks, measured on the matrices film_story.setup/apply really produce (story.json only supplies the shot list and mesh pairs).
blender -b --factory-startup --python-exit-code 1 -P story.py -- [shot id ...] | --selftest
Last line: RESULT <ids> PASS | RESULT <ids> FAIL (n). Levels: FAIL sets the exit code, REVIEW is for a human.

Angles are taken relative to A:main_plate (the watch may be turned instead of the camera). Frame = global film frame, t = seconds in the shot.

Camera smoothness thresholds (second differences between adjacent frames, watch frame). A quintic ease of amplitude A over T frames peaks at 5.77*A/T^2:
35 deg in the shortest 4 s shot = .014 deg/f^2, a 180 deg turn in 5 s = .046. DIR2 = .12 deg/f^2 is 2.5x the latter and still catches a velocity kink of
.12 deg/frame (3.6 deg/s). Position (divided by distance to the watch centre): the same 180 deg turn needs theta'^2 + theta'' ~ .0018 rad/f^2, so POS2 = .004."""
import bpy, sys, os, json, math, builtins, fnmatch
import numpy as np
from mathutils import Matrix, Vector
H = os.path.dirname(os.path.abspath(__file__)); MOD = os.path.dirname(H)
sys.dont_write_bytecode = True; sys.path[:0] = [H, MOD, MOD+'/T_tourbillon']
import common, kit, preview as V

PITCH_LIM, RATIO_TOL, MIN_PITCH, MIN_PX, VIS_MIN, NEAR, DIR2, POS2, ORBIT_MIN, TELEPORT = .35, .1, 1.5, 25., .60, 4., .12, .004, 6., 25.
BOX = (60, 794, 30, 450)                                    # where a mesh point has to be, pixels, y down
CUTS = (2.95, 4.85, 8.6, 10.75, 13.45)                      # film_strike.py's six views: the only cuts allowed inside a shot
# the couplings the storyboard promises (REVIEW when story.json does not list them)
PLAN = {'05': 'drive_wheel>cage_outer', '06': 'third_wheel>fourth_wheel fourth_wheel>drive_wheel', '07': 'barrel_great>centre_arbor',
        '08': 'winding_wheel>ratchet_ring_great winding_wheel>ratchet_ring_small', '10': 'strike_cannon>snail_arbor',
        '12': 'seconds_wheel>drive_six', '13': 'chrono_wheel>chrono_drive_wheel',
        '14': 'day_input>wheel_24h day_input>date_idler date_idler>date_reduction_wheel', '15': 'back_input>back_wheel_a back_wheel_a>back_date_wheel'}
wrap = lambda a: (a+180) % 360-180

class Item:
    def __init__(s, obj, name, part):
        s.obj, s.name, s.part = obj, name, part; s.R0 = Matrix(); s.n = Vector((0, 0, 1)); s.teeth = 0
        if part is None: return
        if getattr(part, 'chain', None):
            s.R0 = V.pose(part, 0); s.n = Vector([float(c == part.chain[-1][1]) for c in 'xyz'])
        elif part.axis: s.R0 = Matrix.Translation((*part.axis, 0))
        s.teeth = max((t['teeth'] for t in part.teeth), default=0)
    @property
    def rate(s):
        p = s.part
        return 0. if p is None else p.chain[-1][3] if getattr(p, 'chain', None) else p.rate

class World:
    def __init__(s, sc, items, apply, declared=None, kin=None):
        s.sc, s.items, s.apply = sc, items, apply; s.declared = declared or {}; s.kin = kin
        s.by = {it.name: i for i, it in enumerate(items)}; s.obj = {it.obj: i for i, it in enumerate(items)}

def twist(rot_prev, rot_now, n):
    """signed angle (deg) about the local axis n turned between two 3x3 rotations"""
    q = (rot_prev.transposed() @ rot_now).to_quaternion()
    return wrap(math.degrees(2*math.atan2(Vector((q.x, q.y, q.z)).dot(n), q.w)))

def cast(w, origin, target, hidden):
    """index of the first rendered, opaque object on the ray (None: nothing)"""
    d = (target-origin).normalized(); dg = bpy.context.evaluated_depsgraph_get(); o = origin.copy()
    for _ in range(300):
        hit, loc, _n, _i, ob, _m = w.sc.ray_cast(dg, o, d)
        if not hit: return None
        i = w.obj.get(ob.original)
        if i is not None and not hidden[i] and ':crystal' not in w.items[i].name: return i
        o = loc+d*2e-3
    return None

def gear_pair(w, a, b):
    """-> (tooth dict of a, of b) that mesh, or None"""
    A, B = w.items[a], w.items[b]; an, bn = A.name.split(':'), B.name.split(':')
    if an[0] == bn[0]:
        for (x, y, ia, ib) in w.declared.get(an[0], ()):
            if (x, y) == (an[1], bn[1]): return A.part.teeth[ia], B.part.teeth[ib]
            if (y, x) == (an[1], bn[1]): return A.part.teeth[ib], B.part.teeth[ia]
    best = None
    for s in A.part.teeth:
        for t in B.part.teeth:
            if abs(s['m']-t['m']) > 1e-6 or min(s['z1'], t['z1'])-max(s['z0'], t['z0']) < .1: continue
            inner = s['internal'] or t['internal']
            d = abs(math.dist(s['xy'], t['xy'])-(abs(s['teeth']-t['teeth']) if inner else s['teeth']+t['teeth'])*s['m']/2)
            if d < .1 and (best is None or d < best[0]): best = (d, s, t)
    return best and best[1:]

def mesh_point(s, t):
    a, b = Vector(s['xy']), Vector(t['xy']); ra, rb = s['m']*s['teeth']/2, t['m']*t['teeth']/2
    if s['internal'] or t['internal']:
        big, small = (a, b) if s['internal'] else (b, a); return small+(small-big).normalized()*min(ra, rb)
    return a+(b-a)*(ra/(ra+rb))

def samples(w, i, tooth, P, rel, cam_rel, want=13):
    """points (watch frame) on the camera side face and teeth of gear i near the mesh point"""
    it = w.items[i]; inv = rel.inverted(); z0w = (tooth['z0']+tooth['z1'])/2
    c = inv @ Vector((*tooth['xy'], z0w)); p = inv @ Vector((*P, z0w)); cl = inv @ cam_rel
    m, rp, pt = tooth['m'], tooth['m']*tooth['teeth']/2, 2*math.pi/tooth['teeth']; base = math.atan2(p.y-c.y, p.x-c.x)
    up = 1 if cl.z > c.z else -1; h = (tooth['z1']-tooth['z0'])/2+.06; got = []
    radii = (-.9, -.4, .1, .6) if not tooth['internal'] else (.9, .4, -.1, -.6)
    for k in range(11):
        a = base+(k/5-1)*1.2*pt
        for dr in radii:
            r = rp+dr*m; q = Vector((c.x+r*math.cos(a), c.y+r*math.sin(a), c.z+up*h))
            hit, loc, _n, _f = it.obj.ray_cast(q, Vector((0, 0, -up)), distance=2*h)
            if hit: got.append(rel @ loc)
    return [got[int((k+.5)*len(got)/want)] for k in range(want)] if len(got) > want else got

def check_shot(w, shot, fps):
    sid = str(shot['id']); found = []; fail = lambda t: found.append(('FAIL', f'{sid} {t}')); review = lambda t: found.append(('REVIEW', f'{sid} {t}'))
    f0 = round(shot['start']*fps)+1; f1 = round((shot['start']+shot['dur'])*fps)+1; n = f1-f0; N_ = len(w.items)
    is_strike = shot.get('kind') == 'strike' or sid.startswith('11')
    ref = w.by.get('A:main_plate')
    if ref is None: fail('接口: A:main_plate 不在场景里，无法定表的坐标系'); return found
    gears = [i for i, it in enumerate(w.items) if it.teeth]
    # ---- mesh pairs
    pairs = []
    for names in shot.get('mesh', []):
        a, b = (w.by.get(x) for x in names)
        if a is None or b is None: fail(f'啮合: {names} 场景里没有这个零件'); continue
        g = gear_pair(w, a, b) if w.items[a].part and w.items[b].part else None
        if not g: fail(f'啮合: {names} 找不到能啮合的齿对'); continue
        s, t = g; inner = s['internal'] or t['internal']
        pairs.append(dict(name=f'{names[0]}>{names[1]}', a=a, b=b, s=s, t=t, k=(1 if inner else -1)*s['teeth']/t['teeth'], P=mesh_point(s, t),
                          A=0., B=0., err=0., px=0., seated=0, occ=[], out=[]))
    have = {tuple(x.split(':')[-1] for x in p) for p in shot.get('mesh', [])}
    miss = [p for p in PLAN.get(sid, '').split() if tuple(p.split('>')) not in have]
    if miss: review(f'分镜约定的啮合对没有列进 mesh: {" ".join(miss)}')
    corners = np.array([[(*c, 1) for c in it.obj.bound_box] for it in w.items])          # n,8,4
    W, Hh = w.sc.render.resolution_x, w.sc.render.resolution_y
    BOX = globals()['BOX'] if W > Hh else (34, 446, 53, 801)              # portrait: the same margins, in parts of the picture
    rel_rot, rel_pos, hid, inview, visf, cam_p, cam_v, info_all = [], [], [], [], [], [], [], []
    near = {}
    for k in range(n):
        f = f0+k; info = w.apply(f) or {}; bpy.context.view_layer.update(); info_all.append(info)
        if 'shot' in info and str(info['shot']) != sid: fail(f'接口: 帧 {f} apply() 返回镜头 {info["shot"]}，story.json 为 {sid}'); return found
        M = np.array([it.obj.matrix_world for it in w.items]); hd = np.array([it.obj.hide_render for it in w.items])
        cam = w.sc.camera; Cm = cam.matrix_world.normalized(); cd = cam.data; cpos = Cm.translation
        half = math.tan(cd.angle/2)
        tx, ty = (half, half*Hh/W) if cd.sensor_fit != 'VERTICAL' and W >= Hh else (half*W/Hh, half)
        fx = W/(2*tx)
        def proj(p, inv=Cm.inverted(), fx=fx, sx=cd.shift_x*W, sy=cd.shift_y*W):
            q = inv @ p
            return None if q.z > -.1 else (W/2+fx*q.x/-q.z-sx, Hh/2-fx*q.y/-q.z+sy)
        world = np.einsum('nij,nkj->nki', M, corners)
        q = np.einsum('ij,nkj->nki', np.array(Cm.inverted()), world); d = -q[..., 2]; X = q[..., 0]; Y = q[..., 1]
        out = (d <= .1).all(1) | (X > tx*d).all(1) | (X < -tx*d).all(1) | (Y > ty*d).all(1) | (Y < -ty*d).all(1)
        iv = ~out; vis = iv & ~hd; hid.append(hd); inview.append(iv); visf.append(vis)
        R = w.items[ref].obj.matrix_world.normalized(); Ri = R.inverted()
        rels = [Ri @ it.obj.matrix_world for it in w.items]
        rel_pos.append(np.array([m.translation for m in rels])); rel_rot.append({i: rels[i].to_3x3().normalized() for i in gears})
        cam_p.append(Ri @ cpos); cam_v.append((Ri.to_3x3() @ (Cm.to_3x3() @ Vector((0, 0, -1)))).normalized())
        if is_strike: info['_strike'] = strike_angles(w, rels)
        # ---- camera clearance
        lo, hi = world[..., :3].min(1), world[..., :3].max(1); c = np.array(cpos)
        dist = np.linalg.norm(np.maximum(0, np.maximum(lo-c, c-hi)), axis=1)
        for i in np.nonzero((dist < NEAR) & ~hd)[0]:
            ob = w.items[i].obj; hit, loc, _n, _f = ob.closest_point_on_mesh(ob.matrix_world.inverted() @ cpos, distance=NEAR*1.01)
            if hit:
                dd = (ob.matrix_world @ loc-cpos).length
                if dd < NEAR:
                    e = near.setdefault(w.items[i].name, [f, dd]); e[1] = min(e[1], dd)
        # ---- meshes
        for m in pairs:
            a, b = m['a'], m['b']
            seated = all(not hd[i] and (rels[i].translation-w.items[i].R0.translation).length < .05 for i in (a, b))
            if seated and m.get('prev'):
                pa, pb = m['prev']; da = twist(pa, rel_rot[-1][a], w.items[a].n); db = twist(pb, rel_rot[-1][b], w.items[b].n)
                m['A'] += da; m['B'] += db; m['err'] = max(m['err'], abs(m['B']-m['k']*m['A']))
                t = m['t']; c2 = Vector(t['xy']); u = (Vector(m['P'])-c2).normalized(); ra = t['m']*(t['teeth']/2+(-1.1 if t['internal'] else .9))
                tip = c2+u*ra; prev = Matrix.Rotation(math.radians(-db), 2) @ (u*ra)+c2; z = (t['z0']+t['z1'])/2
                p1, p2 = proj(R @ Vector((*tip, z))), proj(R @ Vector((*prev, z)))
                if p1 and p2 and 0 <= p1[0] <= W and 0 <= p1[1] <= Hh: m['px'] += math.dist(p1, p2)
            m['prev'] = (rel_rot[-1][a], rel_rot[-1][b]) if seated else None
            if not seated: continue
            m['seated'] += 1
            if (m['seated']-1) % 6: continue
            if k/fps > shot.get('mesh_until', 1e9): continue          # the camera then leaves the mesh on purpose; motion and size limits still hold
            zc = (max(m['s']['z0'], m['t']['z0'])+min(m['s']['z1'], m['t']['z1']))/2; cr = cam_p[-1]
            zf = min(m['s']['z1'], m['t']['z1']) if cr.z > zc else max(m['s']['z0'], m['t']['z0'])
            sp = proj(R @ Vector((*m['P'], zf)))
            if not sp or not (BOX[0] <= sp[0] <= BOX[1] and BOX[2] <= sp[1] <= BOX[3]): m['out'].append((f, sp and (round(sp[0]), round(sp[1]))))
            pts = samples(w, a, m['s'], m['P'], rels[a], cr)+samples(w, b, m['t'], m['P'], rels[b], cr)
            good = sum(cast(w, cpos, R @ p, hd) in (a, b) for p in pts)
            m['occ'].append((good/len(pts) if pts else 0., f))
    # ---- allowed cuts (strike shot only)
    offset = strike_check(w, info_all, fail) if is_strike else None
    cut = set()
    if is_strike:
        for b in CUTS:
            i = (offset or 0)+math.ceil(b*fps-1e-6); cut.update(range(i-2, i+3))
    # ---- 1 strobing
    for i in gears:
        it = w.items[i]; limit = PITCH_LIM*360/it.teeth; bad = []
        for k in range(1, n):
            if not (visf[k][i] or visf[k-1][i]) or (hid[k][i] or hid[k-1][i]): continue
            a = twist(rel_rot[k-1][i], rel_rot[k][i], it.n); N = info_all[k].get('N')
            if isinstance(N, dict): N = N.get(it.name.split(':')[0])              # film_story: the rate differs from module to module
            if isinstance(N, (int, float)):               # a whole turn or more per frame looks still: compare with what N asks for
                e = it.rate*N/fps
                if abs(e) > 180 and abs(wrap(a-e)) < .5: a = e
            if abs(a) > limit+1e-6: bad.append((abs(a), f0+k))
        if bad: fail(f'频闪: {it.name} ({it.teeth} 齿) 每帧最多 {max(bad)[0]:.2f} 度 = {max(bad)[0]*it.teeth/360:.2f} 齿距 (限 {PITCH_LIM})，{len(bad)} 帧，首帧 {bad[0][1]}')
    # ---- 2, 3 meshes
    for m in pairs:
        nm, zb = m['name'], m['t']['teeth']
        if not m['seated']: fail(f'啮合: {nm} 整镜没有两轮同时落位可见的帧'); continue
        if m['err'] > RATIO_TOL: fail(f'啮合: {nm} 累计转角与齿数比差 {m["err"]:.2f} 度 (主动 {m["A"]:.2f}，从动 {m["B"]:.2f}，应为 {m["k"]*m["A"]:.2f})')
        if abs(m['B']) < MIN_PITCH*360/zb or m['px'] < MIN_PX:
            fail(f'啮合: {nm} 看不出在转: 从动轮 {abs(m["B"])*zb/360:.2f} 齿距 (需 {MIN_PITCH})，齿顶画面位移 {m["px"]:.0f} px (需 {MIN_PX:.0f})')
        if 'mesh_until' in shot and len(m['occ']) < 6: fail(f'啮合: {nm} mesh_until 之前只看到 {len(m["occ"])} 个抽样帧 (需 6，约 1 秒)')
        if m['out']: fail(f'遮挡: {nm} 啮合点在画面 x{BOX[0]}-{BOX[1]} y{BOX[2]}-{BOX[3]} 之外，{len(m["out"])}/{len(m["occ"])} 个抽样帧，首帧 {m["out"][0][0]} 位置 {m["out"][0][1]}')
        low = [o for o in m['occ'] if o[0] < VIS_MIN]
        if low: fail(f'遮挡: {nm} 啮合点可见率最低 {min(low)[0]*100:.0f}% (需 {VIS_MIN*100:.0f}%)，{len(low)}/{len(m["occ"])} 个抽样帧，首帧 {low[0][1]}')
        print(f'MEASURE {sid} {nm}: ratio err {m["err"]:.3f} deg, follower {abs(m["B"])*zb/360:.1f} teeth, {m["px"]:.0f} px, visible min {min(o[0] for o in m["occ"])*100:.0f}%')
    # ---- 4 camera
    for name, (f, d) in sorted(near.items(), key=lambda x: x[1][1])[:6]: fail(f'相机: 离 {name} 只有 {d:.2f} mm (需 {NEAR:.0f})，首帧 {f}')
    jd, jp = [], []
    for k in range(1, n-1):
        if k in cut or k+1 in cut: continue
        dd = math.degrees((cam_v[k+1]-2*cam_v[k]+cam_v[k-1]).length); pp = (cam_p[k+1]-2*cam_p[k]+cam_p[k-1]).length/max(20, cam_p[k].length)
        if dd > DIR2: jd.append((dd, f0+k))
        if pp > POS2: jp.append((pp, f0+k))
    if jd: fail(f'相机: 视线方向突跳 最大 {max(jd)[0]:.2f} 度/帧² (限 {DIR2})，{len(jd)} 帧，首帧 {jd[0][1]}')
    if jp: fail(f'相机: 机位突跳 最大 {max(jp)[0]:.4f}×距离/帧² (限 {POS2})，{len(jp)} 帧，首帧 {jp[0][1]}')
    edges = [0]+[k for k in range(1, n) if k in cut and (cam_p[k]-cam_p[k-1]).length > .05*max(20, cam_p[k].length)]+[n]
    orbit = max((math.degrees(math.acos(max(-1, min(1, cam_v[i].dot(cam_v[j]))))) for a, b in zip(edges, edges[1:]) for i in range(a, b, 3) for j in [*range(i, b, 3), b-1]), default=0)
    if orbit < ORBIT_MIN: review(f'相机: 环绕量只有 {orbit:.1f} 度 (<{ORBIT_MIN:.0f})')
    # ---- 5 popping
    pop = {}
    for k in range(1, n):
        if is_strike and any(e == k for e in edges[1:-1]): continue
        step = np.linalg.norm(rel_pos[k]-rel_pos[k-1], axis=1)
        for i in np.nonzero(hid[k] != hid[k-1])[0]:
            shown = k-1 if hid[k][i] else k
            if inview[shown][i]: pop.setdefault(('消失' if hid[k][i] else '出现', w.items[i].name), f0+k)
        for i in np.nonzero((step > TELEPORT) & ~hid[k] & ~hid[k-1])[0]:
            if visf[k][i] or visf[k-1][i]: pop.setdefault((f'瞬移 {step[i]:.0f} mm', w.items[i].name), f0+k)
    for (what, name), f in list(pop.items())[:12]: fail(f'穿帮: {name} 在画面内{what}，帧 {f}')
    if len(pop) > 12: fail(f'穿帮: 另有 {len(pop)-12} 处出现/消失/瞬移')
    return found

def strike_angles(w, rels):
    if not w.kin: return None
    return {nm: math.degrees(math.atan2(rels[w.by[nm]][1][0], rels[w.by[nm]][0][0])) for nm in w.kin['want'] if nm in w.by}

def load_kin(data):
    """strike_kin.json -> expected z angle of every part it drives, per solved frame (the gear train and pawls derived as in film_strike.py)"""
    A = dict(data['angles'])
    for i in range(5):
        if f'hammer_{i}' in A: A[f'hammer_arm_{i}'] = A[f'hammer_{i}']
    want = {'B:'+i: np.array(v, float) for i, v in A.items() if not i.startswith('pawl_')}
    for i, v in A.items():
        if i.startswith('pawl_'): want['B:'+i] = np.array(v, float)+np.array(A['trip_'+i[5:]], float)
    g = 1.
    if 'rack_gear' in A:
        for name, za, zb in (('train_1', 34, 14), ('train_2', 30, 10), ('train_3', 28, 10), ('fly', 24, 8)):
            g = -g*za/zb; want['B:'+name] = g*np.array(A['rack_gear'], float)
    return dict(want=want, frames=data.get('frames', len(next(iter(A.values())))))

def strike_check(w, infos, fail):
    """every solved frame 0..frames-1 must appear, in order, one per film frame -> first film frame (in shot) of solved frame 0"""
    if not w.kin: fail('报时: 没有 strike_kin 数据'); return None
    K = w.kin['frames']; names = [x for x in w.kin['want'] if x in w.by]; absent = sorted(set(w.kin['want'])-set(names))
    if absent: fail(f'报时: 场景缺少 {len(absent)} 个动件: {absent[:5]}')
    if not names: return None
    exp = np.stack([w.kin['want'][x][:K] for x in names], 1); got = np.array([[i['_strike'][x] for x in names] for i in infos]); n = len(got)
    def bad(s):                                  # solved frames not shown when solved frame 0 sits at shot frame s
        ok = np.zeros(K, bool); a, b = max(0, -s), min(K, n-s)
        if b > a: ok[a:b] = (np.abs(wrap(got[a+s:b+s]-exp[a:b])) < .02).all(1)
        return np.nonzero(~ok)[0]
    s = min(range(-12, max(1, n-K+13)), key=lambda s: (len(bad(s)), abs(s))); miss = bad(s)
    if len(miss):
        worst = names[int(np.argmax(np.abs(wrap(got[min(n-1, max(0, miss[0]+s))]-exp[miss[0]]))))]
        fail(f'报时: strike_kin 帧 0-{K-1} 有 {len(miss)} 帧没有按原速出现 (首个缺帧 {miss[0]}，镜长 {n} 帧，起点偏移 {s}，相差最大 {worst})')
    return s

# ------------------------------------------------------------------------------------------------ order of assembly
def stays(before, now, allowed):
    """parts rendered at the end of the previous shot must still be there when this one starts (allowed: story "exits" of this shot)"""
    return sorted(n for n in before-now if not any(fnmatch.fnmatchcase(n, p) for p in allowed))

def arrives(before, after, landing):
    """parts new in this shot that were not put in (they would pop up)"""
    return sorted(after-before-landing)

def pressed(presses, arrive, mine):
    """(cover, under) pairs where a cover landing in this shot (mine) is seated before something it presses on; arrive: name -> seating time"""
    bad = []
    for over, under in presses:
        us = [n for n in arrive if fnmatch.fnmatchcase(n, under)]
        for c in sorted(n for n in mine if fnmatch.fnmatchcase(n, over)):
            late = [u for u in us if u != c and arrive[u] > arrive[c]+1e-6 and not fnmatch.fnmatchcase(u, over)]
            if late or not us: bad.append((c, late[0] if late else under+' (not there)', arrive[c], arrive[late[0]] if late else None)); break
    return bad

def order_check(ctx, apply, items, shots, fps, sc):
    story = ctx['story']; allshots = story['shots']; found = []
    name = lambda k: k[0]+':'+k[1]
    def rendered(f):
        apply(f); return {it.name for it in items if it.part is not None and not it.obj.hide_render}
    arrive = {}
    for s in allshots:
        for k, v in s['_land'].items(): arrive[name(k)] = s['start']+v[0]+v[1]
    for s in shots:
        i = next(j for j, q in enumerate(allshots) if q['id'] == s['id']); sid = s['id']
        f0 = round(s['start']*fps)+1; last = rendered(f0+round(s['dur']*fps)-1); mine = {name(k) for k in s['_land']}
        if i:
            before = rendered(f0-1); now = rendered(f0)
            allowed = [p for p, shot, *_ in story.get('exits', []) if shot == sid]
            for n in stays(before, now | mine, allowed)[:6]: found.append(('FAIL', f'{sid} 次序: {n} 上一镜在场，本镜没有了 (不在 exits 名单)'))
        else: before = set()
        for n in arrives(before, last, mine)[:6]: found.append(('FAIL', f'{sid} 次序: {n} 本镜凭空出现 (没有落位)'))
        for n in sorted(mine-last)[:6]: found.append(('FAIL', f'{sid} 次序: {n} 本镜落位后到镜尾仍看不到'))
        for c, u, tc, tu in pressed(story.get('presses', []), arrive, mine)[:6]:
            found.append(('FAIL', f'{sid} 次序: {c} ({tc:.2f}s) 早于它压住的 {u} ({tu if tu is None else round(tu, 2)}s)'))
    return found

def order_selftest():
    a = {'A:wheel': 1., 'A:bridge': 2.}; rules = [['A:bridge', 'A:wheel']]
    cases = [('7 part vanishes', stays({'A:a', 'A:b'}, {'A:a'}, []) == ['A:b']), ('7 listed exit is allowed', stays({'A:a', 'A:b'}, {'A:a'}, ['A:b']) == []),
             ('7 part pops up', arrives({'A:a'}, {'A:a', 'A:b'}, set()) == ['A:b']), ('7 landed part is fine', arrives(set(), {'A:b'}, {'A:b'}) == []),
             ('8 cover after wheel is fine', pressed(rules, a, {'A:bridge'}) == []), ('8 cover before wheel', len(pressed(rules, dict(a, **{'A:wheel': 3.}), {'A:bridge'})) == 1),
             ('8 wheel missing', len(pressed(rules, {'A:bridge': 2.}, {'A:bridge'})) == 1)]
    for label, ok in cases: print('SELFTEST', 'ok ' if ok else 'BAD', label, flush=True)
    if not all(ok for _, ok in cases): raise SystemExit('SELFTEST FAIL')

def run(w, shots, all_shots, fps):
    found = []
    for a, b in zip(all_shots, all_shots[1:]):
        if round((a['start']+a['dur'])*fps) != round(b['start']*fps) and b in shots: found.append(('FAIL', f'{b["id"]} 接口: 与上一镜 {a["id"]} 不是无缝衔接'))
    for s in shots: found += check_shot(w, s, fps)
    return found

def real(ids):
    story = json.load(open(os.environ.get('STORY') or MOD+'/story.json')); shots = story['shots']; fps = story.get('fps', 30)
    pick = [s for s in shots if not ids or str(s['id']) in ids]
    unknown = set(ids)-{str(s['id']) for s in shots}
    if unknown or not pick: return [('FAIL', f'接口: story.json 没有镜头 {sorted(unknown)}')], ids
    import film_story
    bpy.ops.wm.read_factory_settings(use_empty=True); ctx = film_story.setup(bpy.context.scene); sc = bpy.context.scene
    mods = {k: common.load(f) for k, f in common.C.FOLDER.items()}
    items = []
    for o in sc.objects:
        if o.type != 'MESH' or o.name.startswith('story:'): continue           # story:card is the travelling softbox, not a part
        nm = o.name[:-4] if o.name[-4:-3] == '.' and o.name[-3:].isdigit() else o.name
        k, _, i = nm.partition(':')
        items.append(Item(o, nm, mods[k].parts.get(i) if k in mods else None))
    kin = load_kin(json.load(open(MOD+'/B_strike/strike_kin.json')))
    w = World(sc, items, lambda f: film_story.apply(ctx, f), {k: M.meshes for k, M in mods.items()}, kin)
    print(f'scene: {len(items)} meshes, {sum(bool(it.teeth) for it in items)} toothed', flush=True)
    return run(w, pick, shots, fps)+order_check(ctx, w.apply, items, [q for q in ctx['story']['shots'] if str(q['id']) in {str(p['id']) for p in pick}], fps, sc), [str(s['id']) for s in pick]

# ------------------------------------------------------------------------------------------------ selftest: synthetic film, one fault per rule
def toy(da=1.5, ratio=-.5, orbit=10., cover=False, aim=(10, 0), dist=100., kick=0, pop=False, jump=False, frames=60, strike=None):
    if strike: frames = len(strike)
    bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; sc.render.resolution_x, sc.render.resolution_y = 854, 480
    def add(name, part, prims):
        import bmesh
        bm = bmesh.new()
        for q in prims:
            me = V.mesh_of(q); bm.from_mesh(me); bpy.data.meshes.remove(me)
        me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
        if part and part.axis: me.transform(Matrix.Translation((-part.axis[0], -part.axis[1], 0)))
        o = bpy.data.objects.new(name, me); sc.collection.objects.link(o)
        if part and part.axis: o.location = (*part.axis, 0)
        it = Item(o, name, part); items.append(it); return it
    def part(name, xy, teeth=0, z=(0, 1)):
        p = kit.Part(name.split(':')[1], name, 'inferred', xy)
        if teeth: p.gear(teeth, 1., *z, spokes=0)
        else: p.disc(xy or (0, 0), 3., *z)
        return p
    def make(name, xy, teeth=0, z=(0, 1)):
        p = part(name, xy, teeth, z); return add(name, p, p.prims)
    items = []; make('A:main_plate', None, z=(-6, -5)); a = make('A:a', (0, 0), 20); b = make('A:b', (30, 0), 40)
    if cover: make('A:cover', None, z=(5, 6)).obj.location = (10, 0, 0)
    extra = make('A:extra', None, z=(0, 1)) if pop or jump else None
    cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.lens = 70; cam.data.clip_end = 4000
    kin = None; movers = {}
    if strike:
        kin = load_kin(dict(angles={'rack_hour': [k*.1 for k in range(490)]}, frames=490)); movers['B:rack_hour'] = make('B:rack_hour', (0, -20), 0)
    def apply(f):
        k = f-1
        a.obj.matrix_world = Matrix.Translation((0, 0, 0)) @ Matrix.Rotation(math.radians(da*k), 4, 'Z')
        b.obj.matrix_world = Matrix.Translation((30, 0, 0)) @ Matrix.Rotation(math.radians(da*ratio*k), 4, 'Z')
        u = k/(frames-1); th = math.radians(orbit*u*u*u*(u*(6*u-15)+10)+(kick if k >= frames//2 else 0))
        tg = Vector((*aim, .5)); cam.location = tg+Vector((math.sin(th), 0, math.cos(th)))*dist
        cam.rotation_mode = 'QUATERNION'; cam.rotation_quaternion = (tg-cam.location).to_track_quat('-Z', 'Y')
        if pop: extra.obj.location = (10, 8, 2); extra.obj.hide_render = k < 20
        if jump: extra.obj.location = (10, 8, 2) if k >= 20 else (500, 8, 2)
        if strike: movers['B:rack_hour'].obj.matrix_world = Matrix.Translation((0, -20, 0)) @ Matrix.Rotation(math.radians(.1*strike[k]), 4, 'Z')
        return dict(shot='t', N=1, t=k/30)
    w = World(sc, items, apply, {'A': [('a', 'b', 0, 0)]}, kin)
    shot = dict(id='t', start=0, dur=frames/30, mesh=[] if strike else [['A:a', 'A:b']])
    if strike: shot.update(kind='strike', dur=len(strike)/30)
    return run(w, [shot], [shot], 30)

def selftest():
    def case(label, want, level='FAIL', **kw):
        got = toy(**kw); hit = [t for l, t in got if l == level and want in t] if want else [t for l, t in got if l == 'FAIL']
        ok = bool(hit) == bool(want); print('SELFTEST', 'ok ' if ok else 'BAD', label, '|', (hit or [t for _, t in got] or ['-'])[0], flush=True); return ok
    seq = list(range(490))
    ok = [case('good film passes', None),
          case('1 strobe', '频闪', da=8.), case('1 whole-pitch turn', '频闪', da=36.),
          case('2 wrong ratio', '齿数比差', ratio=-.6), case('2 hardly turns', '看不出在转', da=.02),
          case('3 covered mesh', '可见率', cover=True), case('3 mesh point near the bottom is allowed', None, aim=(10, 11)), case('3 mesh point too low in frame', '之外', aim=(10, 13.5)),
          case('4 too close', '只有', dist=3., aim=(10, 0)), case('4 camera kick', '突跳', kick=2.), case('4 no orbit', '环绕量', 'REVIEW', orbit=0.),
          case('5 appears from nothing', '出现', pop=True), case('5 teleports in', '瞬移', jump=True),
          case('6 strike complete', None, strike=seq), case('6 one frame missing', '报时', strike=seq[:100]+seq[101:]+[489]),
          case('6 shot one frame short', '报时', strike=seq[:-1])]
    if not all(ok): raise SystemExit('SELFTEST FAIL')
    print('SELFTEST PASS', len(ok), 'cases')

if __name__ == '__main__':
    args = [a for x in (sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []) for a in x.split(',') if a]
    if '--selftest' in args: order_selftest(); selftest(); print('RESULT selftest PASS', flush=True); sys.exit(0)
    found, ids = real(args)
    for level, text in found: print(level, text)
    n = sum(l == 'FAIL' for l, _ in found)
    print(f'RESULT {",".join(ids)} ' + (f'FAIL ({n})' if n else 'PASS'), flush=True)
    sys.exit(int(bool(n)))
