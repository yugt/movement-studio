"""Strike close-up, driven by B_strike/strike_kin.json. blender -b --python-exit-code 1 -P film_strike.py -- OUT GPU|CPU SAMPLES a:b|list"""
import bpy, sys, os, math, json, time
H = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [H, H+'/T_tourbillon']; import preview as V, contract as C, look, spring
from mathutils import Matrix, Vector
OUT, DEV, SAMP, FR = sys.argv[sys.argv.index('--')+1:]
KIN = json.load(open(H+'/B_strike/strike_kin.json')); A, FPS = KIN['angles'], KIN['fps']
for _i in range(5): A[f'hammer_arm_{_i}'] = A[f'hammer_{_i}']
ss = lambda x: (lambda x: x*x*x*(x*(6*x-15)+10))(min(1, max(0, x)))
# shots: start, end, target a, target b (mm, watch coordinates), distance a, b, azimuth a, b (0 = front, 180 = back), elevation a, b, lens
SHOT = [(0, 2.95, (-2, -4, 2), (-2, -6, 2), 175, 140, -14, -6, 24, 20, 70),
        (2.95, 4.85, (7, -25, 2), (6, -25.5, 2), 62, 54, 16, 8, 34, 34, 70),
        (4.85, 8.6, (-20, -13, 2), (-22, -14, 2), 104, 92, -26, -14, 30, 28, 70),
        (8.6, 10.75, (-27, -10.5, 2.4), (-26, -10.5, 2.4), 50, 44, -24, -14, 34, 32, 70),
        (10.75, 13.45, (-33, -6, -9), (-33.5, -5, -9), 84, 70, 206, 194, 24, 20, 70),
        (13.45, 99, (-1, -8, 2), (-1, -4, 2), 150, 185, -4, 6, 22, 18, 70)]
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; mats = V.materials(); O = V.build(['A_movement', 'T_tourbillon', 'B_strike', 'E_case'], mats)
KEEP_E = ('case_middle', 'bracket', 'post_back')
for (k, i), (o, p) in list(O.items()):
    if k == 'E' and not i.startswith(KEEP_E): bpy.data.objects.remove(o); del O[k, i]
print('BUILT', len(O), flush=True)
def tint(o, col, rough=.3, names=('steel', 'polish', 'spring')):
    for sl in o.material_slots:
        if sl.material.name.split('.')[0] in names: m = sl.material.copy(); b = m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value = (*col, 1); b.inputs['Roughness'].default_value = rough; sl.material = m
for (k, i), (o, p) in O.items():
    if k == 'A' and i in ('main_plate',): tint(o, (.13, .135, .15), .5, ('plate', 'cock', 'perlage'))
    if k != 'B': continue
    if i == 'rack_hour': tint(o, (.80, .80, .82), .22)
    elif i == 'rack_quarter': tint(o, (.05, .13, .55), .25)
    elif i == 'rack_minute': tint(o, (.72, .36, .20), .28)
    elif i.startswith('rim_plate'): tint(o, (.20, .21, .23), .5, ('plate', 'cock', 'perlage', 'steel'))
    elif i.startswith('hammer_') and 'arm' not in i: tint(o, (.88, .87, .84), .42)
    elif i.startswith(('trip', 'hammer', 'rack_hook', 'release')): tint(o, (.62, .64, .68), .24)
base = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
cd = bpy.data.cameras.new('c'); cam = bpy.data.objects.new('c', cd); sc.collection.objects.link(cam); sc.camera = cam; cd.clip_end = 4000; cd.dof.use_dof = True
look.rig(sc, 'strike')
r = sc.render; r.resolution_x, r.resolution_y = 854, 480; sc.view_settings.view_transform = 'AgX'; sc.view_settings.look = 'AgX - Medium High Contrast'; r.engine = 'CYCLES'; sc.cycles.samples = int(SAMP); sc.cycles.use_denoising = True; sc.cycles.denoiser = 'OPENIMAGEDENOISE'; sc.cycles.max_bounces = 8; r.use_persistent_data = True; r.image_settings.color_mode = 'RGB'
if DEV == 'GPU':
    q = bpy.context.preferences.addons['cycles'].preferences; q.compute_device_type = 'OPTIX'; q.get_devices()
    if not [d for d in q.devices if d.type == 'OPTIX']: raise SystemExit('no OptiX GPU')
    for d in q.devices: d.use = d.type == 'OPTIX'
    sc.cycles.device = 'GPU'; sc.cycles.denoising_use_gpu = True
else: r.threads_mode = 'FIXED'; r.threads = 2
turn = lambda c, a: Matrix.Translation((*c, 0)) @ Matrix.Rotation(math.radians(a), 4, 'Z')
def beat(p, t):
    if p.id == 'balance': return 210*math.sin(2*math.pi*2.5*t)
    if p.id == 'pallet_fork': return 6*max(-1, min(1, 4*math.sin(2*math.pi*2.5*t)))
    if p.id == 'escape_wheel': n = t*5; k = math.floor(n); return -12*(k+ss((n-k)/.3))+60*t
    return 0
parts = {i: p for (k, i), (o, p) in O.items() if k == 'B'}; gear = {'rack_gear': 1.}
G_ = [('rack_gear', 34, 'train_1', 14), ('train_1', 30, 'train_2', 10), ('train_2', 28, 'train_3', 10), ('train_3', 24, 'fly', 8)]
for a, za, b, zb in G_: gear[b] = -gear[a]*za/zb
hs = O['T', 'hairspring'][0].data; rest = [tuple(v.co) for v in hs.vertices]
def breathe(angle):                    # inner end follows the balance, outer end stays on its stud
    hs.vertices.foreach_set('co', [c for v in rest for c in spring.twist(v, angle)]); hs.update()
os.makedirs(OUT, exist_ok=True)
for f in (range(*map(int, FR.split(':'))) if ':' in FR else map(int, FR.split(','))):
    fp = f'{OUT}/f{f:04d}.png'
    if os.path.exists(fp): continue
    k0 = min(f-1, KIN['frames']-1); t = (f-1)/FPS; s = next(q for q in SHOT if t < q[1]); u = ss((t-s[0])/(min(s[1], KIN['frames']/FPS)-s[0])); mix = lambda a, b: a+(b-a)*u
    az, el, D = mix(s[6], s[7]), math.radians(mix(s[8], s[9])), mix(s[4], s[5]); root = Matrix.Rotation(math.radians(-az), 4, 'Z') @ base
    for (key, i), (o, p) in O.items():
        if getattr(p, 'chain', None): L = V.pose(p, t, beat)
        elif key == 'B' and i.startswith('pawl_'):
            q = parts['trip_'+i[5:]]; c = q.axis; L = turn(c, A[q.id][k0]) @ Matrix.Translation((p.axis[0]-c[0], p.axis[1]-c[1], 0)) @ Matrix.Rotation(math.radians(A[i][k0]), 4, 'Z')
        elif key == 'B' and i in gear: L = turn(p.axis, gear[i]*A['rack_gear'][k0])
        elif key == 'B' and i in A: L = turn(p.axis, A[i][k0])
        elif p.axis: L = turn(p.axis, p.rate*t)      # snail arbor keeps time with the centre arbor
        else: L = Matrix()
        o.matrix_world = root @ L
    breathe(beat(O['T', 'balance'][1], t))
    tg = root @ Vector([mix(a, b) for a, b in zip(s[2], s[3])]); cam.location = tg+Vector((0, -D*math.cos(el), D*math.sin(el))); cam.rotation_mode = 'QUATERNION'; cam.rotation_quaternion = (tg-cam.location).to_track_quat('-Z', 'Y')
    cd.lens = s[10]; cd.dof.focus_distance = D; cd.dof.aperture_fstop = 1.0 if D > 90 else 2.2      # scene unit is read as metres, so these are gentle
    t0 = time.time(); r.filepath = fp; bpy.ops.render.render(write_still=True); print('FRAME', f, round(time.time()-t0, 1), flush=True)
