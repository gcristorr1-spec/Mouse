import bpy, sys, importlib

# Ensure extension enabled
try:
    bpy.ops.preferences.addon_enable(module="bl_ext.user_default.mpfb")
    print("MPFB enabled via bl_ext path")
except Exception as e:
    print("addon_enable direct failed:", e)
    import addon_utils
    print([m.__name__ for m in addon_utils.modules() if 'mpfb' in m.__name__])

def dynamic_import(absolute_package_str, key):
    for amod in sys.modules:
        if amod.endswith(absolute_package_str):
            m = importlib.import_module(amod)
            if hasattr(m, key):
                return getattr(m, key)
    raise ValueError(f"No module found ending {absolute_package_str}")

HumanService = dynamic_import("mpfb.services.humanservice", "HumanService")
print("HumanService OK:", HumanService)
human = HumanService.create_human()
print("HUMAN CREATED:", human.name, "verts:", len(human.data.vertices))
rig = HumanService.add_builtin_rig(human, "game_engine")
print("RIG ADDED:", rig.name if rig else None, "bones:", len(rig.data.bones) if rig else 0)
print("TEST MPFB OK")
