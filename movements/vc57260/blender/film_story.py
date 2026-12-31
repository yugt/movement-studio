"""Story film 《一缕发条的旅程》, data: story.json. blender -b --python-exit-code 1 -P film_story.py -- OUT GPU|CPU SAMPLES a:b|list
Frames are numbered from 1 over the whole film; existing frames are skipped.
Importing renders nothing:  ctx = setup(scene);  apply(ctx, f) -> dict(shot, t, N)   (matrices, hide_render, materials, camera of frame f)

Order. The film is assembled from the heart (the tourbillon) outwards. A shot lists only what it puts in ("land"); what is in stays in.
land entry: [names, t0, seconds, offset, side edge | null, stagger]  offset: z in mm, [x, y, z], or "r150" (radially outwards from the watch axis);
stagger > 0 spreads the t0 of the parts over that many seconds, the layer nearest the main plate first.

Clocks. Every moving wheel stands at rate * clock. A shot's N (times real time, ramped by "spin") drives the modules listed in its "drive";
all others run at real time. The tourbillon has its own two clocks: "rot" (cages) and "beat" (balance, escapement), each [v0, v1, on, ramp].
The chronograph has one (starts when it is "pressed"), the striking work one (snails end at the position strike_kin.json starts from).
Poses depend on f only, so frames may be rendered in any order."""
import bpy, sys, os, math, json, time, builtins, fnmatch
H = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [H, H+'/T_tourbillon']; import preview as V, kit, look, running, spring, split
from mathutils import Matrix, Vector, Quaternion
ss = lambda x: (lambda x: x*x*x*(x*(6*x-15)+10))(min(1, max(0, x)))
TURN = lambda c, a: Matrix.Translation((*c, 0)) @ Matrix.Rotation(math.radians(a), 4, 'Z')
BASE = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))        # watch (x, y, z) -> world (x, -z, y)
LENS = 70
HW, HH = 18/LENS*480/854, 18/LENS                                                 # half picture at unit distance
CTX = {}
MODULES = ['A_movement', 'T_tourbillon', 'B_strike', 'C_chrono', 'D_calendar', 'E_case']
CHRONO = {('C', 'chrono_drive_wheel'), ('C', 'chrono_pinion_idler'), ('C', 'chrono_wheel'), ('C', 'clamp_chrono'), ('E', 'hand_chrono')}
STILL = {('A', 'barrel_small'), ('A', 'strike_idle_wheel'), ('A', 'strike_governor')} | {('A', f'strike_wheel_{i}') for i in range(1, 5)}     # striking train of A: at rest


def build():
    mats = V.materials(); return mats, V.build(MODULES, mats)


# ---------------------------------------------------------------------------- time
def ramp_int(t, on, ramp):
    """integral from 0 to t of ss((x-on)/ramp)"""
    x = t-on
    if x <= 0: return 0.
    if not ramp: return x
    u = x/ramp
    return ramp*(u**6-3*u**5+2.5*u**4) if u < 1 else ramp*.5+(x-ramp)
def speed(s, t):
    on, rp = s.get('spin', [0, 0]); return 1. if not rp and t >= on else ss((t-on)/rp) if rp else 0.
def run(s, t):
    """watch seconds that pass in shot s up to shot time t"""
    return (s['N'] or 0)*ramp_int(t, *s.get('spin', [0, 0]))


def timeline(story):
    shots = story['shots']; fps = story['fps']; clk = dict(A=0., B=0., C=0., D=0., E=0.); rc = bc = tc = 0.; lag = {}
    k10 = next((s for s in shots if s['id'] == '10'), None)
    if k10: clk['B'] = -run(k10, k10['dur'])                                      # the snails arrive where the strike starts
    for s in shots:
        s['f0'] = round(s['start']*fps)+1; s['frames'] = round(s['dur']*fps)
        # the going train never jumps at a cut: it runs with the cage, a fast shot adds to that. "lock": the addition is a whole number of
        # tooth passes (seconds), so that the mesh which the fast shot runs at two speeds is in mesh again at its end
        s['extraA'] = ((s['N']-1)*ramp_int(s['dur'], *s.get('spin', [0, 0])) if 'A' in s.get('drive', []) else 0.)
        if s.get('lock'): s['extraA'] = round(s['extraA']/s['lock'])*s['lock']
        s['lag0'] = dict(lag)
        for n in s.get('realtime', []): lag[n] = lag.get(n, 0.)+s['extraA']
        if s['id'] == '11': clk['B'] = 0.
        s['clk0'], s['rc0'], s['bc0'], s['tc0'] = dict(clk), rc, bc, tc
        for k in clk: clk[k] += module_run(s, k, s['dur'])
        rc += turned(s, 'rot', s['dur']); bc += turned(s, 'beat', s['dur'])
        if s.get('chrono'): tc += module_run(s, 'C', s['dur'])


def turned(s, key, t):
    """seconds shown by one of the two tourbillon clocks after shot time t"""
    v0, v1, on, rp = s.get(key, [1, 1, 0, 0]); return v0*t+(v1-v0)*ramp_int(t, on, rp)


def module_run(s, k, t):
    if k == 'A': return turned(s, 'rot', t)+extra(s, t)
    if k in s.get('drive', []): return run(s, t)
    return 0. if k == 'B' else t


def extra(s, t):
    if not s.get('extraA'): return 0.
    sp = s.get('spin', [0, 0]); return s['extraA']*ramp_int(t, *sp)/ramp_int(s['dur'], *sp)


def clocks(s, t):
    return {k: v+module_run(s, k, t) for k, v in s['clk0'].items()}


def wind_angle(s, t):
    """winding wheel: quick start, then slower and slower to a stop -> degrees"""
    if 'wind' not in s: return 0.
    on, dur, total = s['wind']; u = min(1, max(0, (t-on)/dur))
    n = 200; v = lambda x: ss(x/.15)*(1-ss((x-.15)/.85)); acc = [0.]
    for i in range(n): acc.append(acc[-1]+v((i+.5)/n))
    i = min(n-1, int(u*n)); return total*(acc[i]+(acc[i+1]-acc[i])*(u*n-i))/acc[n]


# ---------------------------------------------------------------------------- setup
def setup(sc):
    story = json.load(open(H+'/story.json')); timeline(story)
    for o in list(sc.collection.all_objects): bpy.data.objects.remove(o)
    if bpy.context.scene != sc: bpy.context.window.scene = sc
    mats, O = build()
    KIN = json.load(open(H+'/B_strike/strike_kin.json')); A = KIN['angles']
    for i in range(5): A[f'hammer_arm_{i}'] = A[f'hammer_{i}']
    cd = bpy.data.cameras.new('c'); cam = bpy.data.objects.new('c', cd); sc.collection.objects.link(cam); sc.camera = cam
    cd.lens = LENS; cd.clip_end = 4000; cd.clip_start = 1
    look.rig(sc, 'film')
    r = sc.render; r.resolution_x, r.resolution_y = 480, 854; r.resolution_percentage = 100; r.fps = story['fps']
    r.engine = 'CYCLES'
    sc.cycles.use_denoising = True; sc.cycles.denoiser = 'OPENIMAGEDENOISE'; sc.cycles.max_bounces = 8; r.use_persistent_data = True
    r.image_settings.color_mode = 'RGB'; r.use_motion_blur = False; r.motion_blur_shutter = .5
    bpy.context.preferences.edit.keyframe_new_interpolation_type = 'LINEAR'
    ctx = dict(sc=sc, story=story, O=O, KIN=KIN, cam=cam, look=None, keyed=set(), mats=mats, card=make_card(sc))
    hs = O['T', 'hairspring'][0].data; ctx['rest'] = [tuple(v.co) for v in hs.vertices]; ctx['hs'] = hs
    parts = {i: p for (k, i), (o, p) in O.items() if k == 'B'}; gear = {'rack_gear': 1.}
    for a, za, b, zb in [('rack_gear', 34, 'train_1', 14), ('train_1', 30, 'train_2', 10), ('train_2', 28, 'train_3', 10), ('train_3', 24, 'fly', 8)]: gear[b] = -gear[a]*za/zb
    ctx['bparts'], ctx['gear'] = parts, gear
    materials(ctx)
    ctx['box'] = {k: box(*v) for k, v in O.items()}
    ctx['_rest'] = {k: local(ctx, story['shots'][0], 0, k[0], k[1], p) for k, (o, p) in O.items()}
    ctx['split'] = split.make(ctx); ctx['extra'] = {}
    for k in ctx['split']:
        e = bpy.data.objects.new('story:half:'+k[0]+':'+k[1], ctx['split'][k]['meshes'][1]); sc.collection.objects.link(e); e.hide_render = e.hide_viewport = True
        ctx['extra'][k] = e
    plan(ctx)
    return ctx


def match(key, pats):
    n = key[0]+':'+key[1]
    return any(fnmatch.fnmatchcase(n, p) for p in pats)
def expand(story, names):
    out = []
    for n in names: out += expand(story, story['sets'][n]) if n in story['sets'] else [n]
    return out


def plan(ctx):
    """per shot: which parts are there (everything put in so far), how each new one lands, which are heroes.
    A row is [names, t0, seconds, z | code, edge, stagger, {"g": group, "d": distance}]; rows with one "g" share the sideways path.
    z (number, vector, "r150"): the part comes from that offset; codes: "rad:x" from the side (split.directions), "halves" closing from both sides.
    s['_land'][part] = (t0, seconds, offset, side, x1); s['_half'][part] = (offset, side, x1) of the second half of a split part.
    The sideways shift "side" lies in the movement plane and is over (x = x1) while the group is still above everything that is in."""
    story, O = ctx['story'], ctx['O']; on = set(); CTX.update(ctx); DIRS = split.directions(ctx)
    for s in story['shots']:
        land, half, groups = {}, {}, {}
        for n, row in enumerate(s.get('land', [])):
            names, t0, dur, z, *more = row
            opt = more[2] if len(more) > 2 else {}
            pats = expand(story, names if isinstance(names, list) else [names])
            keys = [k for k in O if match(k, pats) and k not in on and k not in land]
            if not keys: continue
            def layer(k):
                zz = [c.z for c in ctx['box'][k]]; return (abs(min(zz)+max(zz))/2, k)
            keys.sort(key=layer); stagger = more[1] if len(more) > 1 else 0.
            for i, k in enumerate(keys):
                land[k] = None; groups.setdefault(opt.get('g', n), []).append((k, t0+stagger*i/max(1, len(keys)-1), dur, z, more[0] if more else None, opt.get('d'), opt.get('slide')))
        inside = set(on)
        for g in groups.values():
            keys = [e[0] for e in g]; t0g = min(e[1] for e in g); z, edge, d = g[0][3], g[0][4], g[0][5]
            corners = [c for k in keys for c in ctx['box'][k]]
            root, loc, q = view(s, t0g); inv = q.inverted()
            def cam(c): return inv @ (root @ c-loc)
            def outside(pts, u, only=None):
                """distance along the watch direction u that takes the points out of the picture -> (distance, side of the picture) or None"""
                ud = inv @ (root.to_3x3() @ u); best = None
                for i, hw, sg in ((0, HW, 1), (0, HW, -1), (1, HH, 1), (1, HH, -1)):
                    if only is not None and only != (i, sg): continue
                    den = sg*ud[i]+hw*ud.z
                    if den < .02: continue
                    lam = max((hw*-v.z-sg*v[i]+14.)/den for v in map(cam, pts))
                    if best is None or lam < best[0]: best = (lam, (i, sg))
                return best
            def sideways(off, sign):
                """offset along the watch axis -> (offset, side, x1)"""
                if edge == 'none': return off, Vector(), 1.
                want = dict(right=(0, 1), left=(0, -1), up=(1, 1), down=(1, -1)).get(edge); best = None
                for only in ([want, None] if want else [None]):
                    for i, hw, sg in ((0, HW, 1), (0, HW, -1), (1, HH, 1), (1, HH, -1)):
                        if only is not None and only != (i, sg): continue
                        w = root.to_3x3().inverted() @ (q @ Vector((sg if i == 0 else 0, sg if i == 1 else 0, 0))); w.z = 0
                        if w.length < .2: continue
                        w.normalize(); r = outside([c+off for c in corners], w, (i, sg))
                        if r and (best is None or max(0., r[0]) < best[0]): best = (max(0., r[0]), w)
                    if best and best[0] < 250: break
                if not best or best[0] <= 0: return off, Vector(), 1.
                side = best[1]*best[0]
                lo = [min(c[j] for c in corners)+min(0., side[j]) for j in (0, 1)]; hi = [max(c[j] for c in corners)+max(0., side[j]) for j in (0, 1)]
                zs = [sign*c.z for k in inside for c in ctx['box'][k]
                      if all(max(v[j] for v in ctx['box'][k]) > lo[j] and min(v[j] for v in ctx['box'][k]) < hi[j] for j in (0, 1))]
                need = max(zs)-min(sign*c.z for c in corners)+1. if zs else 0.
                if need <= 0: return off, side, .8
                if need > .65*off.length: off = off*(need/.65/off.length)
                return off, side, min(.8, max(.3, ss_inv(1-need/off.length)))
            if isinstance(z, str) and z.startswith('rad:'):
                u = DIRS[z][0]; r = outside(corners, u); dist = min(150., max(d or 30., r[0] if r else 0.))
                paths = {k: (u*dist, Vector(), 1.) for k in keys}
            elif z == 'halves':
                paths = {}
                for k in keys:
                    u = ctx['split'][k]['normal']
                    if k == ('T', 'crown_ring'):
                        r = [outside(corners, v*sg) for v, sg in ((u, 1), (u, -1))]
                        dist = min(90., max([d or 30.]+[x[0] for x in r if x]))
                        paths[k] = (u*dist, Vector(), 1.); half[k] = (u*-dist, Vector(), 1.)
                    else:
                        paths[k] = sideways(Vector((0, 0, d or 30.)), 1); half[k] = sideways(Vector((0, 0, -(d or 30.))), -1)
            else:
                def offset(k):
                    if isinstance(z, str):
                        c = sum(ctx['box'][k], Vector())/len(ctx['box'][k]); return Vector((c.x, c.y, 0)).normalized()*float(z[1:])
                    return Vector(z) if isinstance(z, list) else Vector((0, 0, z))
                def radial(k):                                                   # a button: straight in along its own radius, from outside
                    u = offset(k).normalized(); r = outside(ctx['box'][k], u)
                    return u*min(400., max(offset(k).length, r[0] if r else 0.))
                if isinstance(z, str): paths = {k: (radial(k), Vector(), 1.) for k in keys}
                elif isinstance(z, list): paths = {k: (offset(k), Vector(), 1.) for k in keys}
                else:
                    p = sideways(offset(keys[0]), 1 if z > 0 else -1); paths = {k: p for k in keys}
            # a group moves sideways as one: its parts appear together (no sideways motion between them), a later part just comes down slower
            for k, t0, dur, *_, sl in g:
                off, side, x1 = paths[k]; D = t0+dur-t0g; d0 = min(e[2] for e in g)
                land[k] = (t0g, D, off, side, x1*d0/D, Vector(sl) if sl else None)
                if k in half: half[k] = (*half[k][:2], half[k][2]*d0/D)
            inside |= set(keys)
        on = on | set(land)
        s['_on'] = on; s['_land'] = land; s['_half'] = half
        s['_hero'] = {k for k in on if match(k, expand(story, s.get('heroes', [])))}


def ss_inv(y):
    lo, hi = 0., 1.
    for _ in range(30):
        m = (lo+hi)/2; lo, hi = (m, hi) if ss(m) < y else (lo, m)
    return lo


SLIDE = .62                                      # with a slide: down beside the seat by this phase, then horizontally into mesh


def land_delta(off, side, x1, x, slide=None):
    """watch-frame displacement of a landing body at phase x of its landing -> (total, without the sideways shift).
    slide (dx, dy, dz): down to seat+slide, then sideways at dz beside the seat, then the last dz along the axis."""
    if slide:
        x1 *= SLIDE; over, lift = Vector((slide.x, slide.y, 0)), Vector((0, 0, slide.z))
        x2 = SLIDE+(1-SLIDE)*(.72 if slide.z else 1.)
        a = over*(1-ss((x-SLIDE)/(x2-SLIDE)))+lift*(1-ss((x-x2)/max(1e-9, 1-x2)))+(off-lift)*(1-ss(x/SLIDE))
    else: a = off*(1-ss(x))
    return a+side*(1-ss(x/x1)), a


def box(o, p):
    co = [v.co for v in o.data.vertices]; z = [v.z for v in co]
    if getattr(p, 'chain', None):
        c = V.pose(p, 0).translation; r = max(v.length for v in co)
        return [c+Vector((a*r, b*r, d*r)) for a in (-1, 1) for b in (-1, 1) for d in (-1, 1)]
    if p.axis: r = max(math.hypot(v.x, v.y) for v in co); x, y = [p.axis[0]-r, p.axis[0]+r], [p.axis[1]-r, p.axis[1]+r]
    else: x, y = [min(v.x for v in co), max(v.x for v in co)], [min(v.y for v in co), max(v.y for v in co)]
    return [Vector((a, b, c)) for a in x for b in y for c in (min(z), max(z))]


# ---------------------------------------------------------------------------- looks (one per shot, switched only at cuts)
def materials(ctx):
    """slot lists per object: as built, and the striking-work colours (coloured racks on a dark front plate)"""
    O = ctx['O']; ctx['base'] = {k: [sl.material for sl in o.material_slots] for k, (o, p) in O.items()}
    cache = {}
    def tint(m, col=None, rough=None, gain=None):
        key = (m.name, col, rough, gain)
        if key not in cache:
            n = m.copy(); b = n.node_tree.nodes['Principled BSDF']; c = b.inputs['Base Color']
            if col: c.default_value = (*col, 1)
            if gain: c.default_value = (*[min(.9, v*gain) for v in c.default_value[:3]], 1)
            if rough is not None and not b.inputs['Roughness'].is_linked: b.inputs['Roughness'].default_value = rough
            cache[key] = n
        return cache[key]
    ctx['tint'] = tint; strike = {}
    for (key, i), (o, p) in O.items():
        S = list(ctx['base'][key, i])
        def t(col, rough=.3, names=('steel', 'polish', 'spring', 'brushed')):
            for j, m in enumerate(S):
                if m.name.split('.')[0] in names: S[j] = tint(m, col, rough)
        if key == 'A' and i == 'main_plate': t((.20, .205, .22), .45, ('plate', 'cock', 'perlage'))
        if key == 'B':
            if i == 'rack_hour': t((.80, .80, .82), .22)
            elif i == 'rack_quarter': t((.018, .045, .17), .16)
            elif i == 'rack_minute': t((.62, .34, .20), .22)
            elif i.startswith('rim_plate'): t((.30, .31, .34), .45, ('plate', 'cock', 'perlage', 'steel'))
            elif i.startswith(('trip', 'rack_hook', 'release')): t((.62, .64, .68), .24)
        strike[key, i] = S
        if key == 'B' and i.startswith('rack_'): ctx['base'][key, i] = list(S)        # the racks keep their colour for the rest of the film
    ctx['slots'] = dict(base=ctx['base'], strike=strike)


def dress(ctx, s):
    kind = s.get('look', 'base'); dim = s.get('dim', 1.)
    for k, (o, p) in ctx['O'].items():
        out = list(ctx['slots'][kind][k])
        if dim < 1 and k not in s['_hero']:                                      # a few close-ups: the rest a shade darker
            out = [ctx['tint'](m, gain=dim) if m.name.split('.')[0] in ('plate', 'cock', 'perlage', 'steel', 'polish', 'silver', 'gold') else m for m in out]
        for sl, m in zip(o.material_slots, out):
            if sl.material != m: sl.material = m


# ---------------------------------------------------------------------------- the travelling softbox
def make_card(sc):
    """a soft luminous card that rides with the camera, in the mirror direction about the movement plane: flat tops light up, a dark band
    keeps their relief. Unseen by the camera. Unit square, object coordinates -.5 .. .5."""
    me = bpy.data.meshes.new('story:card'); me.from_pydata([(-.5, -.5, 0), (.5, -.5, 0), (.5, .5, 0), (-.5, .5, 0)], [], [(0, 1, 2, 3)])
    m = bpy.data.materials.new('story_card'); m.use_nodes = True; T = m.node_tree; T.nodes.remove(T.nodes['Principled BSDF']); N = look.Nodes.__new__(look.Nodes); N.t = T
    sep = N.node('ShaderNodeSeparateXYZ'); N.put(sep.inputs[0], N.node('ShaderNodeTexCoord').outputs['Object']); x, y = sep.outputs[0], sep.outputs[1]
    def soft(v, a, b):
        n = N.node('ShaderNodeMapRange', clamp=True, interpolation_type='SMOOTHSTEP'); N.put(n.inputs[0], v); N.put(n.inputs[1], a); N.put(n.inputs[2], b); return n.outputs[0]
    mask = N.math('MULTIPLY', soft(N.math('ABSOLUTE', x), .5, .34), soft(N.math('ABSOLUTE', y), .5, .30))
    band = soft(N.math('ABSOLUTE', N.math('ADD', N.math('SUBTRACT', x, .13), N.math('MULTIPLY', y, .35))), .03, .13)      # 0 on the band
    level = N.math('MULTIPLY', N.math('MULTIPLY_ADD', y, .7, .85), N.math('MULTIPLY_ADD', band, .9, .1))
    em = N.node('ShaderNodeEmission'); em.inputs['Color'].default_value = (.95, .97, 1., 1); tr = N.node('ShaderNodeBsdfTransparent'); mix = N.node('ShaderNodeMixShader')
    gain = N.node('ShaderNodeMath', operation='MULTIPLY'); gain.name = 'gain'; N.put(gain.inputs[0], level)
    N.put(em.inputs['Strength'], gain.outputs[0]); vis = N.node('ShaderNodeMath', operation='MULTIPLY'); vis.name = 'vis'; N.put(vis.inputs[0], mask); N.put(mix.inputs[0], vis.outputs[0]); N.put(mix.inputs[1], tr.outputs[0]); N.put(mix.inputs[2], em.outputs[0])
    N.put(T.nodes['Material Output'].inputs['Surface'], mix.outputs[0]); me.materials.append(m)
    o = bpy.data.objects.new('story:card', me); sc.collection.objects.link(o); o.visible_camera = False; o.visible_shadow = False; return o


def place_card(ctx, s, t):
    o = ctx['card']; tg, D, az, el = camera(s, t); a, e = math.radians(az), math.radians(el)
    d = Vector((math.sin(a)*math.cos(e), math.sin(e), math.cos(a)*math.cos(e)))  # towards the camera, watch frame
    theta = math.degrees(math.acos(min(1., abs(d.z))))                           # 0 = straight view: leave the lighting alone
    k = ss((theta-1)/9)*(1-.5*ss((theta-65)/20))*s.get('card', 1.)
    o.hide_render = k < 1e-3; o.hide_viewport = o.hide_render
    if o.hide_render: return
    root = view(s, t)[0]; r = Vector((-d.x, -d.y, d.z)); L = max(90., min(D, 260.)); size = .72*min(.62*D, 90.)*(1+L/D)
    c = root @ (tg+r*L); o.location = c; o.rotation_mode = 'QUATERNION'; o.rotation_quaternion = (c-root @ tg).to_track_quat('Z', 'Y'); o.scale = (size, size, 1)
    n = o.data.materials[0].node_tree.nodes; n['gain'].inputs[1].default_value = 1.35*max(k, .5); n['vis'].inputs[1].default_value = min(1., 2*k)   # fades in as a veil: a dark card would shade the lamps


# ---------------------------------------------------------------------------- camera
def follow(v, s, t):
    """a camera target: watch coordinates, or the name of a tourbillon part (its moving centre)"""
    if not isinstance(v, str): return Vector(v)
    k = tuple(v.split(':')); return V.pose(CTX['O'][k][1], s['rc0']+turned(s, 'rot', t)).translation


def camera(s, t):
    """-> target (watch), distance, azimuth (0 front, 180 back), elevation.
    Keys [t, target, distance, azimuth, elevation]; a monotone cubic through them (no overshoot, continuous speed, still at both ends).
    A shot with "ease" instead eases every leg on its own (the strike's six set views)."""
    K = s['cam']; i = 0
    while i < len(K)-2 and t >= K[i+1][0]: i += 1
    a, b = K[i], K[i+1] if len(K) > 1 else K[i]
    h = b[0]-a[0]; u = min(1, max(0, (t-a[0])/h)) if h > 0 else 0.
    if 'ease' in s:
        e = s['ease']; u = u*(1-e)+ss(u)*e; mix = lambda x, y: x+(y-x)*u
        return Vector([mix(x, y) for x, y in zip(a[1], b[1])]), mix(a[2], b[2]), mix(a[3], b[3]), mix(a[4], b[4])
    T = [k[0] for k in K]
    def curve(Y):
        def slope(j):
            if j == 0 or j == len(Y)-1: return 0.
            d0 = (Y[j]-Y[j-1])/(T[j]-T[j-1]); d1 = (Y[j+1]-Y[j])/(T[j+1]-T[j])
            return 0. if d0*d1 <= 0 else 2*d0*d1/(d0+d1)
        m0, m1 = slope(i)*h, slope(i+1)*h; u2, u3 = u*u, u*u*u
        return (2*u3-3*u2+1)*Y[i]+(u3-2*u2+u)*m0+(-2*u3+3*u2)*Y[i+1]+(u3-u2)*m1
    pts = [follow(k[1], s, t) for k in K]
    return (Vector([curve([q[c] for q in pts]) for c in range(3)]), math.exp(curve([math.log(k[2]) for k in K])),
            curve([k[3] for k in K]), curve([k[4] for k in K]))
def view(s, t):
    """-> watch root matrix, camera position, camera rotation"""
    tg, D, az, el = camera(s, t); root = Matrix.Rotation(math.radians(-az), 4, 'Z') @ BASE; el = math.radians(el)
    tg = root @ tg; loc = tg+Vector((0, -D*math.cos(el), D*math.sin(el)))
    return root, loc, (tg-loc).to_track_quat('-Z', 'Y')


# ---------------------------------------------------------------------------- poses
def beat(p, t):                            # 2.5 Hz balance; the escapement steps twice per swing
    return running.beat(p.id, max(t, 0))


def local(ctx, s, t, key, i, p):
    """pose of a part in watch coordinates (without landing)"""
    if getattr(p, 'chain', None):
        rc, bc = s['rc0']+turned(s, 'rot', t), s['bc0']+turned(s, 'beat', t)
        return V.pose(p, rc, lambda q, _t: beat(q, bc)+(60*(rc-bc) if q.id == 'escape_wheel' else 0))
    clk = clocks(s, t)
    tc = s['tc0']+(module_run(s, 'C', t) if s.get('chrono') else 0)
    if key == 'A':                                                               # "realtime": out of the picture in a fast shot
        clk[key] -= s['lag0'].get('A:'+i, 0.)+(extra(s, t) if 'A:'+i in s.get('realtime', []) else 0.)
    clock = tc if (key, i) in CHRONO else 0 if (key, i) in STILL else clk.get(key, 0.)
    if key == 'B':                                                               # the solved striking train
        A = ctx['KIN']['angles']; n = ctx['KIN']['frames']
        k = 0 if s['id'] < '11' else min(n-1, int(round(t*ctx['KIN']['fps']))) if s['id'] == '11' else n-1
        if i.startswith('pawl_'):
            q = ctx['bparts']['trip_'+i[5:]]; c = q.axis
            return TURN(c, A[q.id][k]) @ Matrix.Translation((p.axis[0]-c[0], p.axis[1]-c[1], 0)) @ Matrix.Rotation(math.radians(A[i][k]), 4, 'Z')
        if i in ctx['gear']: return TURN(p.axis, ctx['gear'][i]*A['rack_gear'][k])
        if i in A: return TURN(p.axis, A[i][k])
    if key == 'C' and i in ('clamp_lever62', 'clamp_spring64'):                  # split-seconds lever and blade spring follow the heart cam
        from C_chrono import clamp_kin
        th, d = clamp_kin.pose(ctx['O']['C', 'clamp_chrono'][1].rate*tc)
        if i == 'clamp_lever62': return TURN(p.axis, th)
        c = clamp_kin.table()['spring_root']
        return TURN(c, d) @ Matrix.Translation((p.axis[0]-c[0], p.axis[1]-c[1], 0))
    if key == 'A':                                                               # hand winding: ratios of the tooth counts
        w = ctx.get('_wind', 0.); O = ctx['O']; big = O['A', 'winding_wheel'][1].hand[0]
        about = lambda c, a: Matrix.Translation((*c, 0)) @ Matrix.Rotation(math.radians(a), 4, 'Z') @ Matrix.Translation((-c[0], -c[1], 0))
        tag = next((t for t in ('great', 'small') if f'_{t}' in i and ('ratchet' in i or 'click' in i or 'barrel_arbor' in i)), None)
        if tag:                                                                  # a winding wheel turns its arbor only the way its clicks bite; the other way they ride over the teeth
            ring = O['A', f'ratchet_ring_{tag}'][1]; f, pitch = O['A', f'ratchet_{tag}'][1].wind; a = ring.hand[0]*w/big; drive = a if a*f > 0 else 0.
            if getattr(p, 'click', None):
                q, s_, amax = p.click; held = i.startswith('hold_'); n = O['A', f'hold_ratchet_{tag}'][1].wind[1]
                rise = about(q, -s_*kit.lift((drive/n if held else (drive-a)/pitch)*f, amax))
                return rise if held else about(ring.axis, a) @ rise
            if i == f'ratchet_ring_{tag}': return TURN(p.axis, a)
            if i in (f'ratchet_{tag}', f'hold_ratchet_{tag}'): return TURN(p.axis, drive)
            if i == f'barrel_arbor_{tag}' or i.startswith(f'ratchet_screw_{tag}'): return about(ring.axis, drive)
        if getattr(p, 'hand', None) and not i.startswith(('winding_wheel', 'winding_screw_')):      # the train that turns it, by the parts' own ratios
            r, ax, c = p.hand; d = math.radians(r*w/big); o = Vector((*c, 0) if ax == 'z' else (c[0], 0, c[1]))
            if p.axis: return TURN(p.axis, math.degrees(d))
            return Matrix.Translation(o) @ Matrix.Rotation(d, 4, ax.upper()) @ Matrix.Translation(-o)
        if i == 'winding_wheel': return TURN(p.axis, w)
        if i.startswith('winding_screw_'): return about(O['A', 'winding_wheel'][1].axis, w)      # the three eccentric screws turn with the wheel
    if p.axis: return TURN(p.axis, p.rate*clock)
    return Matrix()


def world_matrix(ctx, s, t, key, i, p, root, second=False):
    """-> matrix, hidden; second: the other half of a split part"""
    L = local(ctx, s, t, key, i, p); hidden = False
    if (key, i) in s['_land']:
        t0, dur, off, side, x1, slide = s['_land'][key, i]
        if second: off, side, x1 = s['_half'][key, i]
        hidden = t < t0-1e-6
        L = Matrix.Translation(land_delta(off, side, x1, (t-t0)/dur, slide)[0]) @ L
    return root @ L, hidden


def shot_at(ctx, f):
    for s in ctx['story']['shots']:
        if f < s['f0']+s['frames']: return s
    return s


def apply(ctx, f):
    """set everything for frame f (1-based, whole film)"""
    sc, O, cam = ctx['sc'], ctx['O'], ctx['cam']; fps = ctx['story']['fps']
    s = shot_at(ctx, f); t = (f-s['f0'])/fps
    for k, sp in ctx['split'].items():
        if O[k][0].data != sp['full']: O[k][0].data = sp['full']
    if ctx['look'] != s['id']:
        dress(ctx, s); ctx['look'] = s['id']
        sc.view_settings.exposure = s.get('exposure', 0.)
    for o in ctx['keyed']: o.animation_data_clear()
    ctx['keyed'] = set()
    root, loc, q = view(s, t)
    place_card(ctx, s, t)
    cam.location = loc; cam.rotation_mode = 'QUATERNION'; cam.rotation_quaternion = q
    D = camera(s, t)[1]; cam.data.dof.use_dof = s.get('kind') == 'strike' or 'dof' in s
    if cam.data.dof.use_dof:                                                     # the camera looks at the hero mesh: focus there
        cam.data.dof.focus_distance = D
        cam.data.dof.aperture_fstop = cam.data.lens/1000/(2*s['dof']) if 'dof' in s else 1.0 if D > 90 else 2.2
    ctx['_wind'] = wind_angle(s, t) if 'wind' in s else (ctx['story']['wound'] if s['id'] > '08' else 0.)
    for (key, i), (o, p) in O.items():
        on = (key, i) in s['_on']
        M, hidden = world_matrix(ctx, s, t, key, i, p, root)
        o.matrix_world = M; o.hide_render = not on or hidden; o.hide_viewport = o.hide_render
    for k, sp in ctx['split'].items():                                           # while it lands, a split part is its two halves
        e = ctx['extra'][k]; e.hide_render = e.hide_viewport = True
        if k not in s['_half'] or t >= s['_land'][k][0]+s['_land'][k][1]-1e-6: continue
        o, p = O[k]
        for me in sp['meshes']:
            for j, m in enumerate(sp['full'].materials): me.materials[j] = m
        o.data = sp['meshes'][0]
        e.matrix_world, hidden = world_matrix(ctx, s, t, *k, p, root, True); e.hide_render = e.hide_viewport = hidden
    a = beat(O['T', 'balance'][1], s['bc0']+turned(s, 'beat', t))
    ctx['hs'].vertices.foreach_set('co', [c for v in ctx['rest'] for c in spring.twist(v, a)]); ctx['hs'].update()
    sc.render.use_motion_blur = bool(s.get('blur'))
    bo, bp = O['T', 'balance']
    if s.get('blur') and not bo.hide_render:                                     # the balance turns ~110 deg a frame: give the renderer its path
        last = None; bo.rotation_mode = 'QUATERNION'
        for df in (-1, 0, 1):
            r2 = view(s, t+df/fps)[0]
            M = world_matrix(ctx, s, t+df/fps, 'T', 'balance', bp, r2)[0]
            loc2, rot, _ = M.decompose()
            if last: rot.make_compatible(last)
            last = rot; bo.location = loc2; bo.rotation_quaternion = rot
            bo.keyframe_insert('location', frame=f+df); bo.keyframe_insert('rotation_quaternion', frame=f+df)
        ctx['keyed'] = {bo}
    sc.frame_set(f)
    N = {m: s['N']*speed(s, t) if m in s.get('drive', []) else 1. for m in 'ABCDET'}
    return dict(shot=s['id'], t=t, N=N)


if __name__ == '__main__':
    OUT, DEV, SAMP, FR = sys.argv[sys.argv.index('--')+1:]; bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
    ctx = setup(sc); sc.cycles.samples = int(SAMP)
    print('BUILT', len(ctx['O']), 'parts', sum(s['frames'] for s in ctx['story']['shots']), 'frames', flush=True)
    if DEV == 'GPU':
        p = bpy.context.preferences.addons['cycles'].preferences; p.compute_device_type = 'OPTIX'; p.get_devices()
        if not [d for d in p.devices if d.type == 'OPTIX']: raise SystemExit('no OptiX GPU')
        for d in p.devices: d.use = d.type == 'OPTIX'
        sc.cycles.device = 'GPU'; sc.cycles.denoising_use_gpu = True
    else: sc.render.threads_mode = 'FIXED'; sc.render.threads = 2
    os.makedirs(OUT, exist_ok=True)
    for f in (range(*map(int, FR.split(':'))) if ':' in FR else map(int, FR.split(','))):
        fp = f'{OUT}/f{f:04d}.png'
        if os.path.exists(fp): continue
        apply(ctx, f); t0 = time.time(); sc.render.filepath = fp; bpy.ops.render.render(write_still=True); print('FRAME', f, round(time.time()-t0, 1), flush=True)
