import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); import bpy, preview
bpy.ops.wm.read_factory_settings(use_empty=True); O = preview.build(['A_movement'], preview.materials()); print('FACES', sum(len(o.data.polygons) for o, p in O.values()), 'PARTS', len(O))
