"""Materials and studio lighting for preview.py and the films. 1 unit = 1 mm.
materials(): name -> material; 'Base Color' stays an unlinked value (the films retint it), textures drive only roughness / normal / tangent.
rig(sc, mode): mode 'film' | 'strike' -> list of created lights (also sets the world, the AgX look and two black absorber cards)."""
import bpy, math
from mathutils import Vector

#           base colour         rough  metal
COL = dict(steel=((.46, .47, .49), .25, 1), polish=((.84, .85, .87), .035, 1), spring=((.17, .185, .22), .17, 1), gold=((.90, .62, .215), .18, 1),
           plate=((.655, .647, .62), .27, 1), cock=((.70, .69, .665), .22, 1), perlage=((.66, .655, .63), .31, 1), silver=((.85, .84, .81), .22, 1),
           blue=((.010, .028, .12), .14, 1), ruby=((.40, .012, .26), .03, 0), dial=((.80, .80, .78), .40, .25), ink=((.015, .015, .02), .5, 0), glass=((1, 1, 1), .0, 0),
           dark=((.11, .115, .13), .07, 1), navy=((.012, .03, .11), .35, .2), well=((.19, .20, .22), .50, 1), red=((.55, .02, .03), .5, 0), sky=((.80, .84, .90), .45, 0))
PX = 6.0e-4          # mm per pixel per mm of view distance (854 px wide, 70 mm lens on 36 mm)

class Nodes:
    def __init__(s, m): s.t = m.node_tree; s.b = s.t.nodes['Principled BSDF']
    def node(s, kind, **kw):
        n = s.t.nodes.new(kind)
        for k, v in kw.items(): setattr(n, k, v)
        return n
    def put(s, socket, v):
        if isinstance(v, (int, float, tuple)): socket.default_value = v
        else: s.t.links.new(v, socket)
    def math(s, op, a, b=0., c=None):
        n = s.node('ShaderNodeMath', operation=op); s.put(n.inputs[0], a); s.put(n.inputs[1], b)
        if c is not None: s.put(n.inputs[2], c)
        return n.outputs[0]
    def vec(s, x, y, z=0.):
        n = s.node('ShaderNodeCombineXYZ'); [s.put(n.inputs[i], v) for i, v in enumerate((x, y, z))]; return n.outputs[0]
    def coords(s):
        n = s.node('ShaderNodeSeparateXYZ'); s.put(n.inputs[0], s.node('ShaderNodeTexCoord').outputs['Object']); return n.outputs
    def fade(s, period):
        """1 while the pattern period covers >= 4 px, 0 below 2 px"""
        d = s.node('ShaderNodeCameraData').outputs['View Distance']
        px = s.math('DIVIDE', period/PX, s.math('MAXIMUM', d, 1.))
        n = s.node('ShaderNodeMapRange', clamp=True); s.put(n.inputs[0], px); s.put(n.inputs[1], 2.); s.put(n.inputs[2], 4.); return n.outputs[0]
    def noise(s, vec, scale=1.):
        n = s.node('ShaderNodeTexNoise'); s.put(n.inputs['Vector'], vec); n.inputs['Scale'].default_value = scale; n.inputs['Detail'].default_value = 1.
        return s.math('SUBTRACT', n.outputs['Fac'], .5)
    def world(s, vec):
        n = s.node('ShaderNodeVectorTransform', vector_type='VECTOR', convert_from='OBJECT', convert_to='WORLD'); s.put(n.inputs[0], vec); return n.outputs[0]
    def radial(s): return s.node('ShaderNodeTangent', direction_type='RADIAL', axis='Z').outputs[0]
    def bump(s, height, prev=None):
        n = s.node('ShaderNodeBump'); n.inputs['Strength'].default_value = 1.; n.inputs['Distance'].default_value = 1.; s.put(n.inputs['Height'], height)
        if prev is not None: s.put(n.inputs['Normal'], prev)
        return n.outputs[0]
    def aniso(s, amount, tangent): s.put(s.b.inputs['Anisotropic'], amount); s.put(s.b.inputs['Tangent'], tangent)

def brushed(N, rough, along, amount, tangent, period=.6):
    """fine straight or random streaks: roughness only, gone before they can alias"""
    x, y, z = N.coords(); u, v = (x, y) if along == 'x' else (y, x)
    g = N.noise(N.vec(N.math('MULTIPLY', u, .25), N.math('MULTIPLY', v, 1/period), N.math('MULTIPLY', z, 1/period)))
    N.put(N.b.inputs['Roughness'], N.math('MULTIPLY_ADD', N.math('MULTIPLY', g, N.fade(period)), amount, rough))
    N.aniso(.4, tangent)
    return N

def geneva(N, rough, pitch=3.2):
    """Cotes de Geneve: stripes across x, each a shallow cylindrical sweep with a crisp seam"""
    x, y, z = N.coords(); f = N.math('FRACT', N.math('DIVIDE', x, pitch)); k = N.fade(pitch)
    u = N.math('SUBTRACT', f, .5); u2 = N.math('MULTIPLY', u, u)
    N.put(N.b.inputs['Normal'], N.bump(N.math('MULTIPLY', N.math('MULTIPLY', u2, -.125), k)))      # slope +-4.5 deg at the seams
    g = N.noise(N.vec(N.math('MULTIPLY', x, 2.2), N.math('MULTIPLY', y, .25), z))
    r = N.math('MULTIPLY_ADD', N.math('MULTIPLY', u, k), .16, rough)                                # one flank glossier than the other
    N.put(N.b.inputs['Roughness'], N.math('MULTIPLY_ADD', N.math('MULTIPLY', g, N.fade(.6)), .08, r))
    N.aniso(.5, N.world(N.vec(0., 1.)))

def perlage(N, rough, sx=2.2, sy=1.9):
    """rows of overlapping circular graining spots"""
    x, y, z = N.coords(); v = N.math('DIVIDE', y, sy); row = N.math('FLOOR', v)
    u = N.math('MULTIPLY_ADD', N.math('PINGPONG', row, 1.), .5, N.math('DIVIDE', x, sx))
    qx = N.math('MULTIPLY', N.math('SUBTRACT', N.math('FRACT', u), .5), sx); qy = N.math('MULTIPLY', N.math('SUBTRACT', N.math('FRACT', v), .5), sy)
    r2 = N.math('ADD', N.math('MULTIPLY', qx, qx), N.math('MULTIPLY', qy, qy)); k = N.fade(sy)
    N.put(N.b.inputs['Normal'], N.bump(N.math('MULTIPLY', N.math('MULTIPLY', r2, .0014), k)))
    N.put(N.b.inputs['Roughness'], N.math('MULTIPLY_ADD', N.math('MULTIPLY', N.math('SINE', N.math('MULTIPLY', r2, 7.)), N.fade(.7)), .01, rough))
    N.aniso(.06, N.world(N.vec(N.math('MULTIPLY', qy, -1.), qx)))

def materials():
    out = {}
    for name, (c, rough, metal) in COL.items():
        m = bpy.data.materials.new(name); m.use_nodes = True; N = Nodes(m); b = N.b; out[name] = m
        b.inputs['Base Color'].default_value = (*c, 1); b.inputs['Roughness'].default_value = rough; b.inputs['Metallic'].default_value = metal
        if name == 'plate': geneva(N, rough)
        elif name == 'perlage': perlage(N, rough)
        elif name == 'cock': brushed(N, rough, 'x', .09, N.world(N.vec(1., 0.)))
        elif name == 'steel': brushed(N, rough, 'x', .07, N.radial())
        elif name == 'gold': brushed(N, rough, 'y', .06, N.radial())
        elif name == 'silver': brushed(N, rough, 'x', .06, N.radial())
        elif name == 'dial':
            x, y, z = N.coords(); g = N.noise(N.vec(x, y, z), 2.2)
            N.put(b.inputs['Normal'], N.bump(N.math('MULTIPLY', N.math('MULTIPLY', g, N.fade(.45)), .02)))
            b.inputs['Coat Weight'].default_value = .15; b.inputs['Coat Roughness'].default_value = .2
        elif name == 'ink': b.inputs['Specular IOR Level'].default_value = .0       # print stays black under the softboxes
        elif name == 'ruby':
            b.inputs['Transmission Weight'].default_value = .85; b.inputs['IOR'].default_value = 1.77
        elif name == 'glass':
            b.inputs['Transmission Weight'].default_value = 1; b.inputs['IOR'].default_value = 1.77
            b.inputs['Specular IOR Level'].default_value = .1                      # anti-reflective coating on both faces
            # mostly clear, so only a faint sheen veils the dial; shadow rays pass (no caustics needed)
            t = N.node('ShaderNodeBsdfTransparent'); mix = N.node('ShaderNodeMixShader'); lp = N.node('ShaderNodeLightPath')
            N.put(mix.inputs[0], N.math('MAXIMUM', lp.outputs['Is Shadow Ray'], .965)); N.put(mix.inputs[1], b.outputs[0]); N.put(mix.inputs[2], t.outputs[0])
            N.put(N.t.nodes['Material Output'].inputs['Surface'], mix.outputs[0])
    m = bpy.data.materials.new('brushed'); m.use_nodes = True; N = Nodes(m); out['brushed'] = m      # white mirror-bright hammer and rack faces
    N.b.inputs['Base Color'].default_value = (.80, .81, .83, 1); N.b.inputs['Metallic'].default_value = 1; brushed(N, .22, 'x', .10, N.radial())
    m = bpy.data.materials.new('sunray'); m.use_nodes = True; N = Nodes(m); b = N.b; out['sunray'] = m     # sun-brushed ratchet faces
    b.inputs['Base Color'].default_value = (.78, .78, .77, 1); b.inputs['Metallic'].default_value = 1
    x, y, z = N.coords(); a = N.math('ARCTAN2', y, x)
    g = N.noise(N.vec(N.math('MULTIPLY', a, 24.), N.math('MULTIPLY', N.math('SQRT', N.math('ADD', N.math('MULTIPLY', x, x), N.math('MULTIPLY', y, y))), .15)))
    N.put(b.inputs['Roughness'], N.math('MULTIPLY_ADD', N.math('MULTIPLY', g, N.fade(1.0)), .30, .30)); N.aniso(.8, N.radial())
    return out

# ---------------------------------------------------------------- studio: the camera looks along +y, z is up
# environment softboxes: (direction, half width, half height in radians-ish, radiance).  Flat faces that look at the camera mirror (0,-1,0).
ENV = [((-.75, -.55, .35), .13, .75, 4.0), ((.82, -.45, .10), .06, .65, 3.0), ((.05, -.55, .83), .65, .12, 2.4),
       ((-.30, -.90, .32), .34, .30, 1.45), ((.02, -.97, .24), .55, .09, 1.0), ((.55, -.82, .12), .10, .55, .9), ((-.50, -.84, -.20), .28, .14, .45),
       ((.96, .20, -.18), .40, .55, 1.3), ((.35, .75, .55), .30, .12, 2.0), ((-.90, .30, -.10), .06, .60, 1.6),
       ((0, -1., -.05), .55, .42, .27)]                                                                   # broad soft fill: no flat face falls to black
# black flags: (direction, half width, half height, how much of the environment they swallow)
FLAG = [((.48, -.87, -.06), .16, .60, .55), ((-.05, -.82, -.58), .80, .22, .65), ((-.62, -.78, .06), .07, .60, .8)]
# area softboxes: (position, width, height, power); long narrow strips give crisp highlights on chamfers
LAMP = dict(film=[((-230, -240, 210), 45, 320, 1.6e6), ((290, -170, 40), 26, 300, 6.0e5), ((0, 200, 260), 340, 45, 1.1e6), ((-260, 60, -130), 40, 220, 3.5e5), ((40, -620, 380), 520, 90, 4.0e5)],
            strike=[((-230, -240, 210), 45, 320, 1.6e6), ((290, -170, 40), 26, 300, 6.0e5), ((0, 200, 260), 340, 45, 1.1e6), ((-260, 60, -130), 40, 220, 3.5e5), ((40, -620, 380), 520, 90, 4.0e5)])
GAIN = dict(film=.82, strike=1.2)

def world(sc, gain):
    W = bpy.data.worlds.new('studio'); sc.world = W; W.use_nodes = True; T = W.node_tree; bg = T.nodes['Background']
    class N_(Nodes):
        def __init__(s): s.t = T
    N = N_(); d = N.node('ShaderNodeTexCoord').outputs['Generated']
    sep = N.node('ShaderNodeSeparateXYZ'); N.put(sep.inputs[0], d)
    total = N.math('MULTIPLY_ADD', N.math('MAXIMUM', sep.outputs[2], 0.), .09, .035)      # dim floor, faint sky
    def dot(a):
        n = N.node('ShaderNodeVectorMath', operation='DOT_PRODUCT'); N.put(n.inputs[0], d); N.put(n.inputs[1], tuple(a)); return n.outputs['Value']
    for c, w, h, L, flag in [(*e, False) for e in ENV]+[(*f, True) for f in FLAG]:
        c = Vector(c).normalized(); r = c.cross(Vector((0, 0, 1))).normalized(); u = r.cross(c)
        edge = []
        for axis, s in ((r, w), (u, h)):
            n = N.node('ShaderNodeMapRange', clamp=True, interpolation_type='SMOOTHSTEP'); N.put(n.inputs[0], N.math('ABSOLUTE', dot(axis)))
            N.put(n.inputs[1], s*1.25); N.put(n.inputs[2], s*.75); edge.append(n.outputs[0])
        front = N.math('GREATER_THAN', dot(c), 0.)
        mask = N.math('MULTIPLY', N.math('MULTIPLY', edge[0], edge[1]), front)
        total = N.math('MULTIPLY', total, N.math('SUBTRACT', 1., N.math('MULTIPLY', mask, L))) if flag else N.math('MULTIPLY_ADD', mask, L, total)
    bg.inputs[0].default_value = (.93, .95, 1.0, 1); N.put(bg.inputs[1], N.math('MULTIPLY', total, gain))
    seen = N.node('ShaderNodeBackground'); seen.inputs[0].default_value = (.022, .027, .036, 1)       # plain dark backdrop for camera rays
    mix = N.node('ShaderNodeMixShader'); N.put(mix.inputs[0], N.node('ShaderNodeLightPath').outputs['Is Camera Ray'])
    N.put(mix.inputs[1], bg.outputs[0]); N.put(mix.inputs[2], seen.outputs[0]); N.put(T.nodes['World Output'].inputs['Surface'], mix.outputs[0])

def card(sc, loc, w, h):
    """black absorber facing the origin, seen only in reflections"""
    me = bpy.data.meshes.new('look:card'); me.from_pydata([(-w/2, -h/2, 0), (w/2, -h/2, 0), (w/2, h/2, 0), (-w/2, h/2, 0)], [], [(0, 1, 2, 3)])
    m = bpy.data.materials.new('look_black'); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (.004, .004, .004, 1); b.inputs['Roughness'].default_value = 1; b.inputs['Specular IOR Level'].default_value = 0
    me.materials.append(m); o = bpy.data.objects.new('look:card', me); o.location = loc; o.rotation_mode = 'QUATERNION'; o.rotation_quaternion = Vector(loc).to_track_quat('-Z', 'Y')
    o.visible_camera = False; o.visible_shadow = False; sc.collection.objects.link(o); return o

def rig(sc, mode='film'):
    world(sc, GAIN[mode]); out = []
    for loc, sx, sy, power in LAMP[mode]:
        l = bpy.data.lights.new('look:soft', 'AREA'); l.shape = 'RECTANGLE'; l.size, l.size_y, l.energy = sx, sy, power*GAIN[mode]
        o = bpy.data.objects.new('look:soft', l); o.location = loc; o.rotation_mode = 'QUATERNION'; o.rotation_quaternion = (-Vector(loc)).to_track_quat('-Z', 'Y')
        sc.collection.objects.link(o); o.visible_camera = False; out.append(o)
    card(sc, (430, -300, -60), 140, 420); card(sc, (-40, -430, -300), 520, 180)
    sc.view_settings.view_transform = 'AgX'; sc.view_settings.look = 'AgX - High Contrast'
    return out
