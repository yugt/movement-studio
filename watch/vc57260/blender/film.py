"""Integration film, 28.5 s. blender -b --python-exit-code 1 -P film.py -- OUT GPU|CPU SAMPLES a:b|list"""
import bpy, sys, os, math, json, time
H = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [H, H+'/T_tourbillon']; import preview as V, look, spring
from mathutils import Matrix, Vector, Quaternion
FPS, DUR = 30, 28.5
ss = lambda x: (lambda x: x*x*x*(x*(6*x-15)+10))(min(1, max(0, x)))
def track(K, t):
    for (a, va), (b, vb) in zip(K, K[1:]):
        if t < b: return va+(vb-va)*ss((t-a)/(b-a))
    return K[-1][1]
RUN = 2.3                                  # the train starts when the tourbillon is seated
def slot(key, i, p=None):
    """-> (offset, start, duration) of a part's landing"""
    f, b = lambda t, d=1., z=120: ((0,0,z), t, d), lambda t, d=1., z=-110: ((0,0,z), t, d)
    if key == 'A': return ((0,0,0), 0, 0)
    if i == 'base_ring': return f(.1, 1.0, 60)          # goes in from the front: from the back it would hit the driver wheel
    if key == 'T': return b(.6, 1.6, -58)
    if key == 'C': return f(9.2)
    if key in 'BD':
        q = p.prims[0]; zs = [v for r in p.prims for v in ([r['z0'], r['z1']] if 'z0' in r else [x[2] for x in r['pts']] if 'pts' in r else [x[1] for x in r['prof']])]; pts = [v for r in p.prims for v in (r.get('ext') or r.get('pts') or [r['xy']])]; rmin = min(math.hypot(*v[:2]) for v in pts)
        if key == 'D': return b(16.0) if min(zs) < -5 else f(12.7, 1.1)
        if 'gong' in i: return f(4.2, 1.1, 130)
        if min(zs) < -5: return b(2.0, 1.0, -60)
        return f(4.2, 1.1, 130) if rmin > 36.4 else f(6.0)      # the alarm work is mounted in the case ring beforehand
    if i.startswith(('case_middle','post_back')): return f(4.2, 1.1, 130)
    if i.startswith('post_front'): return f(12.0, .8)
    if i.startswith('bracket'): return f(5.8, .9)
    if i.startswith(('winding_stem','pendant','crown','bow')): return ((0,75,0), 18.0, .9)
    if i in ('bezel_back','crystal_back'): return b(19.4, .9, -150)
    if 'back' in i or i in ('tourbillon_bezel','sky_disc'): return b(18.7, .9, -120)
    if i in ('bezel_front','crystal_front'): return f(22.4, .9, 150)
    if i.startswith(('hand_','stub_','centre_cap')): return f(21.8, .9)
    if i in ('dial_front','dial_ring_front'): return f(21.2, .9)
    return f(17.2, 1.1, 150)                             # band with its pushers and slides
if __name__ == '__main__':
    OUT, DEV, SAMP, FR = sys.argv[sys.argv.index('--')+1:]; bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; mats = V.materials(); O = V.build(['A_movement','T_tourbillon','B_strike','C_chrono','D_calendar','E_case'], mats)
    print('BUILT', len(O), 'parts', sum(len(o.data.polygons) for o, _ in O.values()), 'faces', flush=True)
    YAW = [(0, 212), (3.0, 192), (4.4, 52), (7.0, 42), (8.4, 22), (9.8, 26), (10.8, 5), (11.9, 12), (13.6, 36), (14.4, 12), (15.2, 8), (16.4, -128), (19.6, -140), (21.2, -314), (22.8, -322), (24.0, -358), (25.4, -364), (27.2, -540), (28.5, -546)]
    PIT = [(0, 15), (7.0, 15), (8.4, 9), (9.8, 12), (10.8, 6), (11.9, 9), (13.6, 13), (14.4, 8), (16.4, 12), (22.8, 12), (24, 6), (29, 6)]
    DST = [(0, 390), (1.2, 370), (2.4, 230), (3.0, 240), (4.4, 520), (6.2, 480), (8.2, 330), (8.7, 340), (9.8, 380), (10.8, 215), (11.9, 230), (13.6, 480), (14.4, 340), (15.0, 350), (16.4, 560), (19.6, 580), (23, 580), (24.0, 540), (29, 540)]
    FOC = [(0, 0), (1.4, 0), (2.4, .6), (3.0, .6), (4.0, 0)]; UP = [(0, 0), (17.6, 0), (18.8, 13), (29, 13)]
    base = Matrix(((1,0,0),(0,0,-1),(0,1,0))).to_4x4(); cd = bpy.data.cameras.new('c'); cam = bpy.data.objects.new('c', cd); sc.collection.objects.link(cam); sc.camera = cam; cd.lens = 70; cd.clip_end = 4000
    look.rig(sc, 'film')
    sc.render.resolution_x, sc.render.resolution_y = 854, 480; sc.view_settings.view_transform = 'AgX'; sc.view_settings.look = 'AgX - Medium High Contrast'; sc.render.engine = 'CYCLES'; sc.cycles.samples = int(SAMP); sc.cycles.use_denoising = True; sc.cycles.denoiser = 'OPENIMAGEDENOISE'; sc.cycles.max_bounces = 8; sc.render.use_persistent_data = True; sc.render.image_settings.color_mode = 'RGB'; sc.render.use_motion_blur = False
    if DEV == 'GPU':
        p = bpy.context.preferences.addons['cycles'].preferences; p.compute_device_type = 'OPTIX'; p.get_devices()
        if not [d for d in p.devices if d.type == 'OPTIX']: raise SystemExit('no OptiX GPU')
        for d in p.devices: d.use = d.type == 'OPTIX'
        sc.cycles.device = 'GPU'; sc.cycles.denoising_use_gpu = True
    else: sc.render.threads_mode = 'FIXED'; sc.render.threads = 2
    def beat(p, t):                        # 2.5 Hz balance; escapement steps twice per swing
        if t <= 0: return 0
        if p.id == 'balance': return 210*math.sin(2*math.pi*2.5*t)
        if p.id == 'pallet_fork': return 6*max(-1, min(1, 4*math.sin(2*math.pi*2.5*t)))
        if p.id == 'escape_wheel': n = t*5; k = math.floor(n); return -12*(k+ss((n-k)/.3))+60*t
        return 0
    SL = {k: slot(*k, p) for k, (o, p) in O.items()}
    # striking work: the solved train of film_strike.py (strike_kin.json). One short run while the layer is in sight, at rest before, held after.
    KIN = json.load(open(H+'/B_strike/strike_kin.json')); A, FPS = KIN['angles'], KIN['fps']
    for _i in range(5): A[f'hammer_arm_{_i}'] = A[f'hammer_{_i}']
    parts = {i: p for (k, i), (o, p) in O.items() if k == 'B'}; gear = {'rack_gear': 1.}
    G_ = [('rack_gear', 34, 'train_1', 14), ('train_1', 30, 'train_2', 10), ('train_2', 28, 'train_3', 10), ('train_3', 24, 'fly', 8)]
    for a, za, b, zb in G_: gear[b] = -gear[a]*za/zb
    turn = lambda c, a: Matrix.Translation((*c, 0)) @ Matrix.Rotation(math.radians(a), 4, 'Z')
    def strike(i, p, t):                   # -> pose of a part the solution moves, else None
        k = round((1.7+min(2.1, max(0, t-7.1)))*KIN['fps'])      # release, racks fall, first hammer blow
        if i.startswith('pawl_'):
            q = parts['trip_'+i[5:]]; c = q.axis; return Matrix.Translation((*c, 0)) @ Matrix.Rotation(math.radians(KIN['angles'][q.id][k]), 4, 'Z') @ Matrix.Translation((p.axis[0]-c[0], p.axis[1]-c[1], 0)) @ Matrix.Rotation(math.radians(KIN['angles'][i][k]), 4, 'Z')
        a = gear[i]*KIN['angles']['rack_gear'][k] if i in gear else KIN['angles'][i][k] if i in KIN['angles'] else None
        return None if a is None else Matrix.Translation((*p.axis, 0)) @ Matrix.Rotation(math.radians(a), 4, 'Z')
    def clamp(i, p, tr):                   # split-seconds lever and blade spring follow the heart cam (split hand held)
        from C_chrono import clamp_kin
        th, d = clamp_kin.pose(O['C', 'clamp_chrono'][1].rate*tr)
        if i == 'clamp_lever62': return Matrix.Translation((*p.axis, 0)) @ Matrix.Rotation(math.radians(th), 4, 'Z')
        c = clamp_kin.table()['spring_root']
        return Matrix.Translation((*c, 0)) @ Matrix.Rotation(math.radians(d), 4, 'Z') @ Matrix.Translation((p.axis[0]-c[0], p.axis[1]-c[1], 0))
    hs = O['T', 'hairspring'][0].data; rest = [tuple(v.co) for v in hs.vertices]
    def breathe(angle):                    # inner end follows the balance, outer end stays on its stud
        hs.vertices.foreach_set('co', [c for v in rest for c in spring.twist(v, angle)]); hs.update()
    bright, dark = {}, {}
    for (key, i), (o, p) in O.items():     # hammers, racks, release lever: brushed steel (black mirrors otherwise); chronograph levers lighter than their plates
        for sl in o.material_slots:
            n = sl.material.name
            if n not in ('steel', 'polish'): continue
            if key == 'B' and (i.startswith('hammer_') and i[7:].isdigit() or i.startswith(('rack_', 'release'))): sl.material = mats['brushed']
            elif key == 'C':
                if n not in bright: m = sl.material.copy(); m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (.86, .87, .88, 1); bright[n] = m
                sl.material = bright[n]
    for (key, i), (o, p) in O.items():     # separate the layers by tone
        g = dict(B=.62, C=.30, D=.55).get(key)
        for sl in (o.material_slots if g else ()):
            n = sl.material.name
            if key == 'B' and n == 'steel' and min(v[1] for q in p.prims for v in [(0, q.get('z0', 0))]) >= -.1: n = 'steel'; g = 1.25 if i.startswith('rack') else .5
            elif n not in ('plate', 'cock', 'perlage'): continue
            if (key, n, g) not in dark: m = sl.material.copy(); c = m.node_tree.nodes['Principled BSDF'].inputs['Base Color']; c.default_value = (*[min(.8, v*g) for v in c.default_value[:3]], 1); dark[key, n, g] = m
            sl.material = dark[key, n, g]
    def view(t):                           # -> watch root, camera position, camera rotation at time t
        root = Matrix.Rotation(math.radians(track(YAW, t)), 4, 'Z') @ base; fo = track(FOC, t); tg = (root @ Vector((0, -18.6, -9)))*fo+Vector((0, 0, track(UP, t)))*(1-fo)
        e = math.radians(track(PIT, t)); loc = tg+Vector((0, -track(DST, t)*math.cos(e), track(DST, t)*math.sin(e))); return root, loc, (tg-loc).to_track_quat('-Z', 'Y')
    # Entrances: every part that is not there on frame 1 starts outside the picture. It keeps its landing direction and time (slot), but sets out
    # earlier and, while still far from its seat, also comes in from the nearest frame edge (a shift in the camera plane that is gone before it seats).
    ENTER, SIDE = 1.8, .75                 # least flight time (s); share of it in which the sideways shift dies out
    HW, HH = 18/70, 18/70*480/854          # half picture at unit distance
    shift = lambda x: max(0., 1-x/SIDE)**1.7
    def box(o, p):                         # corners that hold the part at any rotation, watch coordinates at rest
        co = [v.co for v in o.data.vertices]; z = [v.z for v in co]
        if p.axis: r = max(math.hypot(v.x, v.y) for v in co); x, y = [p.axis[0]-r, p.axis[0]+r], [p.axis[1]-r, p.axis[1]+r]
        else: x, y = [min(v.x for v in co), max(v.x for v in co)], [min(v.y for v in co), max(v.y for v in co)]
        return [Vector((a, b, c)) for a in x for b in y for c in (min(z), max(z))]
    groups, ENTRY = {}, {}
    for k, (off, a, d) in SL.items():
        if d and k[0] != 'T' and a >= .15: groups.setdefault((off, a, d), []).append(k)
    for (off, a, d), keys in groups.items():
        dur = max(d, ENTER); start = a+d-dur; t0 = math.ceil(start*FPS-1e-6)/FPS; x = (t0-start)/dur; corners = [c for k in keys for c in box(*O[k])]
        for reach in (1., .7, .45, .3):      # shorten the axial run where it would sweep past the lens or fill the frame
            ok = True
            for j in range(13):
                root, loc, q = view(t0+(a+d-t0)*j/12); u = (t0-start+(a+d-t0)*j/12)/dur; inv = q.inverted()
                pts = [inv @ (root @ (c+Vector(off)*(reach*(1-ss(u))))-loc) for c in corners]; z = [-v.z for v in pts]
                ok = ok and (reach == .3 or min(z) > 150 and (max(v.x for v in pts)-min(v.x for v in pts))/(2*HW*min(z)) < .9)
            if ok: break
        root, loc, q = view(t0); inv = q.inverted(); pts = [inv @ (root @ (c+Vector(off)*(reach*(1-ss(x))))-loc) for c in corners]
        need = [(max(hw*-v.z-s*v[i] for v in pts)+4., i, s) for i, hw, s in ((0, HW, 1), (0, HW, -1), (1, HH, 1), (1, HH, -1))]     # right, left, up, down
        dist, i, s = min(need); side = q @ Vector((s if i == 0 else 0, s if i == 1 else 0, 0))
        for k in keys: ENTRY[k] = (start, dur, side*(max(0., dist)/shift(x)), reach)
    def land(o, key, i, t, root, L):
        off, a, d = SL[key, i]; start, dur, side, reach = ENTRY.get((key, i), (a, d, Vector(), 1.)); x = (t-start)/dur if dur else 1.
        o.hide_render = (key, i) in ENTRY and t < start-1e-6
        return Matrix.Translation(side*shift(max(0., x))) @ root @ Matrix.Translation(Vector(off)*(reach*(1-ss(x)))) @ L
    os.makedirs(OUT, exist_ok=True)
    for f in (range(*map(int, FR.split(':'))) if ':' in FR else map(int, FR.split(','))):
        fp = f'{OUT}/f{f:04d}.png'
        if os.path.exists(fp): continue
        t = (f-1)/FPS; tr = max(0, t-RUN); root, cam.location, rot = view(t); cam.rotation_mode = 'QUATERNION'; cam.rotation_quaternion = rot
        for (key, i), (o, p) in O.items():
            if getattr(p, 'chain', None): L = V.pose(p, tr, beat)
            elif key == 'B' and (L := strike(i, p, t)) is not None: pass
            elif key == 'C' and i in ('clamp_lever62', 'clamp_spring64'): L = clamp(i, p, tr)
            elif p.axis: L = Matrix.Translation((*p.axis, 0)) @ Matrix.Rotation(math.radians(p.rate*tr), 4, 'Z')
            else: L = Matrix()
            o.matrix_world = land(o, key, i, t, root, L)
        breathe(beat(O['T', 'balance'][1], tr))
        s = time.time(); sc.render.filepath = fp; bpy.ops.render.render(write_still=True); print('FRAME', f, round(time.time()-s, 1), flush=True)
