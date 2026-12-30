"""One-off: serif glyph outlines -> glyphs.json (cap height = 1).  blender -b --factory-startup -P mkglyphs.py"""
import bpy, bmesh, json, os
H = os.path.dirname(os.path.abspath(__file__))
FONTS = dict(R=('/usr/share/fonts/liberation-serif/LiberationSerif-Regular.ttf', .011), B=('/usr/share/fonts/liberation-serif/LiberationSerif-Bold.ttf', 0.),
             H=('/usr/share/fonts/google-droid/DroidSansHebrew-Regular.ttf', 0.))
CHARS = dict(R='0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ½.|+-', H='אבגדהוזחטיךכלםמןנסעףפץצקרשת\'׳')
CHARS['B'] = CHARS['R']
def mesh(font, body, offset):
    c = bpy.data.curves.new('f', 'FONT'); c.body = body; c.font = font; c.size = 1; c.resolution_u = 3; c.offset = offset
    o = bpy.data.objects.new('t', c); bpy.context.scene.collection.objects.link(o)
    me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(o); return me
def loops(me):
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=2e-4)
    E = {e for e in bm.edges if len(e.link_faces) == 1}; out = []
    while E:
        e = E.pop(); a, b = e.verts; L = [a, b]
        while b != a:
            e = next((f for f in b.link_edges if f in E), None)
            if e is None: break
            E.discard(e); b = e.other_vert(b); L.append(b)
        out.append([(v.co.x, v.co.y) for v in L[:-1]])
    bm.free(); return out
def width(me): xs = [v.co.x for v in me.vertices]; return max(xs)-min(xs), min(xs)
res = {}
for key, (path, off) in FONTS.items():
    font = bpy.data.fonts.load(path); ref = 'H' if key != 'H' else 'ה'
    hs = loops(mesh(font, ref, 0.)); ys = [y for l in hs for x, y in l]; cap, base = max(ys)-min(ys), min(ys)
    w2, _ = width(mesh(font, ref+ref, 0.)); g = {}
    for ch in CHARS[key]:
        w3, _ = width(mesh(font, ref+ch+ref, 0.)); adv = (w3-w2)/cap
        one = mesh(font, ch, off); L = loops(one)
        g[ch] = dict(a=round(adv, 3), l=[[(round(x/cap, 4), round((y-base)/cap, 4)) for x, y in l] for l in L if len(l) > 2])
    res[key] = g
json.dump(res, open(H+'/glyphs.json', 'w'), separators=(',', ':'))
print('GLYPHS', {k: sum(len(l) for g in v.values() for l in g['l']) for k, v in res.items()})
