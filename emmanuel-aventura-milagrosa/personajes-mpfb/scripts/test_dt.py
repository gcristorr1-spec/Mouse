import bpy, sys, importlib
bpy.ops.wm.read_factory_settings(use_empty=True)
try:
    bpy.ops.preferences.addon_enable(module="bl_ext.user_default.mpfb")
except Exception as e:
    print("warn", e)

def dyn(pkg, key):
    for amod in sys.modules:
        if amod.endswith(pkg):
            m = importlib.import_module(amod)
            if hasattr(m, key):
                return getattr(m, key)
    raise ValueError(pkg)

HumanService = dyn("mpfb.services.humanservice", "HumanService")
human = HumanService.create_human()
rig = HumanService.add_builtin_rig(human, "game_engine")
print("human vgroups:", len(human.vertex_groups))

bpy.ops.mesh.primitive_cube_add(size=0.4, location=(0, 0, 1.0))
cube = bpy.context.active_object
dt = cube.modifiers.new("weights", 'DATA_TRANSFER')
dt.object = human
dt.use_vert_data = True
dt.data_types_verts = {'VGROUP_WEIGHTS'}
print("dt props:", dt.data_types_verts, "mix mode:", getattr(dt, 'mix_mode', None),
      "vgroup src:", getattr(dt, 'layers_vgroup_select_src', 'N/A'))
bpy.context.view_layer.objects.active = cube
cube.select_set(True)
res = bpy.ops.object.modifier_apply(modifier="weights")
print("apply result:", res, "cube vgroups now:", len(cube.vertex_groups))
if len(cube.vertex_groups):
    print("sample groups:", [g.name for g in list(cube.vertex_groups)[:8]])
    w = [cube.vertex_groups[0].weight(v.index) if False else None]
    # check a vertex weight sum
    import itertools
    tot = 0.0
    v0 = cube.data.vertices[0]
    for g in cube.vertex_groups:
        try:
            tot += g.weight(0)
        except Exception:
            pass
    print("vert0 total weight:", tot)
